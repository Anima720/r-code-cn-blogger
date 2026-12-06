# =============================================================================
# 三个生态系统 value 的组间差异
# 数据：case1_groups.csv（列：group, value）
# =============================================================================

# 一、加载 R 包 -------------------------------------------------------------

library(ggplot2)

# 二、文件路径（★ 按自己的数据修改） -------------------------------------

input_file <- "case1_groups.csv"
output_dir <- "results"
dir.create(output_dir, showWarnings = FALSE)

# 三、读取并检查数据 --------------------------------------------------------

df <- read.csv(input_file)
stopifnot(all(c("group", "value") %in% names(df)), is.numeric(df$value))

# 固定组的显示顺序（只影响作图，不影响检验）
df$group <- factor(df$group, levels = c("cropland", "forest", "grassland"))
table(df$group)

# 四、Kruskal-Wallis 检验与两两比较 -----------------------------------------

# 数据右偏、各组样本量不等，这里用秩检验
kw <- kruskal.test(value ~ group, data = df)
kw

# 两两比较用 Wilcoxon 秩和检验，P 值按 BH 校正
pw <- pairwise.wilcox.test(df$value, df$group, p.adjust.method = "BH")
pw

# 结果怎么看：先看 Kruskal-Wallis 的 P 值判断三组是否有差异，
# 再看两两比较里哪几对组之间的校正 P < 0.05

# 五、作图 ------------------------------------------------------------------

p <- ggplot(df, aes(x = group, y = value)) +
  geom_boxplot(outlier.shape = NA, width = 0.6) +
  geom_jitter(width = 0.15, alpha = 0.4, size = 1.5) +
  labs(x = NULL, y = "Value") +
  theme_classic()
p

# 六、保存结果 --------------------------------------------------------------

ggsave(file.path(output_dir, "value_boxplot.pdf"), p, width = 4, height = 4)
write.csv(as.data.frame(pw$p.value), file.path(output_dir, "pairwise_p_BH.csv"))
