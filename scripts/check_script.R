# =============================================================================
# R 脚本交付前体检（r-code-cn-blogger）
#
# 用法：Rscript scripts/check_script.R 要检查的脚本.R
# 只出报告，不修改文件，也不拦截交付；报告里需要说明的项写进给用户的回复。
# 只查形式问题，查不出统计方法对不对。
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("用法：Rscript check_script.R 要检查的脚本.R")
target <- args[[1]]
lines <- readLines(target, encoding = "UTF-8", warn = FALSE)

# 有效代码行：去掉空行和整行注释（行尾注释的代码行照常计数）
is_code <- !grepl("^\\s*(#|$)", lines)
cat(sprintf("文件：%s\n总行数：%d　有效代码行：%d（软上限约 300）\n",
            target, length(lines), sum(is_code)))

# 解析失败时只能报告行数
parsed <- tryCatch(parse(target, keep.source = TRUE, encoding = "UTF-8"),
                   error = function(e) e)
if (inherits(parsed, "error")) {
  cat("无法解析，其余项未检查：", conditionMessage(parsed), "\n")
  quit(status = 0)
}
pd <- utils::getParseData(parsed)

# 函数个数与最长函数（按函数定义所在表达式的起止行计算）
fun_ids <- pd$parent[pd$token == "FUNCTION"]
fun_rows <- pd[pd$id %in% fun_ids, c("line1", "line2")]
fun_len <- fun_rows$line2 - fun_rows$line1 + 1
cat(sprintf("函数定义（含匿名函数）：%d 个　最长函数：%d 行（建议约 40 行以内）\n",
            length(fun_len), if (length(fun_len)) max(fun_len) else 0L))

# 逐项找需要说明的写法，记下行号
calls <- pd[pd$token == "SYMBOL_FUNCTION_CALL", c("line1", "text")]
strings <- pd[pd$token == "STR_CONST", c("line1", "text")]
at_lines <- function(rows) unique(rows$line1)
n_flags <- 0
flag <- function(label, hit_lines) {
  if (!length(hit_lines)) return(invisible())
  n_flags <<- n_flags + 1
  cat(sprintf("- %s：第 %s 行\n", label, paste(sort(unique(hit_lines)), collapse = ", ")))
}

cat("\n需要说明的项：\n")
flag("自动安装包", at_lines(calls[calls$text %in% c("install.packages", "install_github", "install"), ]))
rm_lines <- intersect(at_lines(calls[calls$text == "rm", ]), at_lines(calls[calls$text == "ls", ]))
flag("rm(list = ls())", rm_lines)
flag("setwd()", at_lines(calls[calls$text == "setwd", ]))
flag("命令行参数", at_lines(calls[calls$text == "commandArgs", ]))
flag("JSON/YAML 配置", at_lines(calls[calls$text %in% c("fromJSON", "read_json", "read_yaml", "yaml.load_file"), ]))
flag("调用外部程序或 Python", c(at_lines(calls[calls$text %in% c("system", "system2", "py_run_string", "source_python"), ]),
                               at_lines(strings[grepl("python", strings$text, ignore.case = TRUE), ])))
flag("写死的哈希值", at_lines(strings[grepl("^[\"'][0-9A-Fa-f]{32,64}[\"']$", strings$text), ]))
flag("往全局环境写对象 assign()", at_lines(calls[calls$text == "assign", ]))
flag("eval(parse())", intersect(at_lines(calls[calls$text == "eval", ]), at_lines(calls[calls$text == "parse", ])))
flag("一行多个语句（分号）", unique(pd$line1[pd$token == "';'"]))
# 代码宽度不算行尾注释：鼓励写在行尾的"为什么"不该被当成超长
code_width <- nchar(sub("\\s+$", "", lines))
cmt <- pd[pd$token == "COMMENT" & pd$col1 > 1, c("line1", "col1")]
code_width[cmt$line1] <- nchar(sub("\\s+$", "", substr(lines[cmt$line1], 1, cmt$col1 - 1)))
flag("超过 100 字符的代码行（不含行尾注释）", which(is_code & code_width > 100))
if (n_flags == 0) cat("未发现。\n")
