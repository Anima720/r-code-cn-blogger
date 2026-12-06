# =============================================================================
# 生成 7 道测试题用的模拟数据（全部为模拟数据，结果没有生物学意义）
#
# 用法：在 evals/ 目录下运行 Rscript make_data.R，数据写到 evals/data/
# =============================================================================

set.seed(2026)
dir.create("data", showWarnings = FALSE)

# 题 1、题 6：三个生态系统某指标的组间差异（各组样本量不等、右偏）
n_group <- c(cropland = 60, forest = 40, grassland = 30)
case1 <- data.frame(group = rep(names(n_group), n_group))
group_meanlog <- c(1.0, 1.3, 1.2)[match(case1$group, names(n_group))]
case1$value <- round(rlnorm(nrow(case1), meanlog = group_meanlog, sdlog = 0.5), 3)
write.csv(case1, "data/case1_groups.csv", row.names = FALSE)

# 题 2：属丰度表（12 样本 × 20 属）与功能表（12 样本 × 25 功能）
# 故意设置：功能表的样本顺序被打乱，且 S07 重复出现、S08 缺失
samples <- sprintf("S%02d", 1:12)
genus <- matrix(rpois(12 * 20, 30), nrow = 12)
func <- matrix(round(rgamma(12 * 25, 2, 0.1), 2), nrow = 12)
dimnames(genus) <- list(samples, sprintf("Genus%02d", 1:20))
dimnames(func) <- list(samples, sprintf("Func%02d", 1:25))
func_rows <- sample(samples)
func_rows[func_rows == "S08"] <- "S07"
genus_out <- data.frame(Sample = samples, genus, check.names = FALSE)
func_out <- data.frame(Sample = func_rows, func[func_rows, ], row.names = NULL, check.names = FALSE)
write.csv(genus_out, "data/case2_genus.csv", row.names = FALSE)
write.csv(func_out, "data/case2_function.csv", row.names = FALSE)

# 题 3：两批指标的两两关系（Meadow / Steppe 各 20 个样本）
n3 <- 40
case3 <- data.frame(Group = rep(c("Meadow", "Steppe"), each = n3 / 2),
                    X1 = rnorm(n3, 10, 2), X2 = rnorm(n3, 5, 1),
                    X3 = runif(n3, 0, 1), X4 = rnorm(n3, 20, 5))
case3$Y1 <- 0.5 * case3$X1 + rnorm(n3)
case3$Y2 <- -0.3 * case3$X4 + 0.02 * case3$X4^2 + rnorm(n3)
write.csv(case3, "data/case3_relations.csv", row.names = FALSE)

# 题 7：群落（30 样本 × 40 物种）、环境（8 个因子）、分组（处理 × 区组）
n7 <- 30
meta <- data.frame(Sample = sprintf("P%02d", 1:n7),
                   Treatment = rep(c("CK", "N", "P"), each = 10),
                   Block = rep(1:10, 3))
community <- matrix(rpois(n7 * 40, 5), nrow = n7)
dimnames(community) <- list(meta$Sample, sprintf("Sp%02d", 1:40))
env <- data.frame(Sample = meta$Sample,
                  pH = rnorm(n7, 7, 0.5), SOC = rnorm(n7, 20, 4), TN = rnorm(n7, 1.5, 0.3),
                  AP = rnorm(n7, 10, 3), AK = rnorm(n7, 120, 20), MAT = rnorm(n7, 8, 1),
                  MAP = rnorm(n7, 400, 50), SM = rnorm(n7, 25, 5))
write.csv(meta, "data/case7_meta.csv", row.names = FALSE)
community_out <- data.frame(Sample = meta$Sample, community, check.names = FALSE)
write.csv(community_out, "data/case7_community.csv", row.names = FALSE)
write.csv(env, "data/case7_env.csv", row.names = FALSE)

cat("已写出：", paste(list.files("data"), collapse = "、"), "\n")
