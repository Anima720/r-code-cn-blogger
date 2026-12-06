# 随机森林：AS 的影响因素
# 数据：data1.xlsx，Sheet1

library(readxl)
library(randomForest)
library(ggplot2)

df <- read_excel("data1.xlsx", sheet = "Sheet1")

response_var <- "AS"
predictor_vars <- c("pH", "SOC", "TN", "DOC", "MBC", "Clay")

analysis_df <- as.data.frame(df[c(response_var, predictor_vars)])
analysis_df <- na.omit(analysis_df)

set.seed(42)
rf_model <- randomForest(
  AS ~ .,
  data = analysis_df,
  ntree = 500,
  mtry = 3,
  importance = TRUE
)

# 模型预测精度
pred <- predict(rf_model, analysis_df)
r2_train <- cor(pred, analysis_df$AS)^2
cat("预测精度 R2 =", round(r2_train, 3), "\n")

imp <- as.data.frame(importance(rf_model, type = 1))
imp$Variable <- rownames(imp)
names(imp)[1] <- "IncMSE"
imp <- imp[order(imp$IncMSE, decreasing = TRUE), ]

write.csv(imp, "AS_rf_importance.csv", row.names = FALSE)

p <- ggplot(imp, aes(x = reorder(Variable, IncMSE), y = IncMSE)) +
  geom_col(fill = "#4C72B0") +
  coord_flip() +
  labs(x = NULL, y = "%IncMSE", title = paste0("AS (R2 = ", round(r2_train, 2), ")")) +
  theme_classic()

ggsave("AS_rf_importance.pdf", p, width = 5, height = 4)
