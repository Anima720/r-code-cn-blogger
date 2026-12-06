# =============================================================================
# R 脚本交付前体检（r-code-cn-blogger）
#
# 用法：Rscript <本 Skill 目录>/scripts/check_script.R <要检查的脚本.R>
#       两个路径都写完整路径最稳妥。
# 只出报告，不修改文件，也不拦截交付；报告里需要说明的项写进给用户的回复。
# 只查形式问题，查不出统计方法对不对。
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("用法：Rscript check_script.R 要检查的脚本.R")
target <- args[[1]]

# 读入：中文 Windows 上常见 GBK 编码，按 UTF-8 读不通时转码；去掉开头的 BOM
lines <- readLines(target, encoding = "UTF-8", warn = FALSE)
if (!all(validUTF8(lines))) lines <- iconv(lines, from = "GB18030", to = "UTF-8", sub = "?")
if (length(lines)) lines[1] <- sub("^\ufeff", "", lines[1])

# 有效代码行：去掉空行和整行注释（行尾注释的代码行照常计数）
is_code <- !grepl("^\\s*(#|$)", lines)
cat(sprintf("文件：%s\n总行数：%d　有效代码行：%d（软上限约 300）\n",
            target, length(lines), sum(is_code)))

# 解析失败时只能报告行数
parsed <- tryCatch(parse(text = lines, keep.source = TRUE), error = function(e) e)
if (inherits(parsed, "error")) {
  cat("无法解析，其余项未检查：", conditionMessage(parsed), "\n")
  quit(status = 0)
}
pd <- utils::getParseData(parsed)
tok <- pd[pd$terminal, ]
tok <- tok[order(tok$line1, tok$col1), ]

# 函数个数与最长函数：function() 和 R 4.1 起的 \(x) 都算
is_fun <- tok$token == "FUNCTION" | grepl("^'\\\\+'$", tok$token)
fun_rows <- pd[pd$id %in% tok$parent[is_fun], c("line1", "line2")]
fun_len <- fun_rows$line2 - fun_rows$line1 + 1
cat(sprintf("函数定义（含匿名函数）：%d 个　最长函数：%d 行（建议约 40 行以内）\n",
            length(fun_len), if (length(fun_len)) max(fun_len) else 0L))

# 逐项找需要说明的写法，记下行号
calls <- tok[tok$token == "SYMBOL_FUNCTION_CALL", ]
call_lines <- function(fns) calls$line1[calls$text %in% fns]
# 去掉注释后的记号流，用来查跨行的写法，如 rm(\n list = ls()\n)
code_tok <- tok[tok$token != "COMMENT", ]
stream <- paste(code_tok$text, collapse = "")
stream_lines <- function(pattern) {
  hits <- gregexpr(pattern, stream)[[1]]
  if (hits[1] == -1) return(integer(0))
  ends <- cumsum(nchar(code_tok$text))
  code_tok$line1[findInterval(hits - 1, ends) + 1]
}
n_flags <- 0
flag <- function(label, hit_lines) {
  if (!length(hit_lines)) return(invisible())
  n_flags <<- n_flags + 1
  cat(sprintf("- %s：第 %s 行\n", label, paste(sort(unique(hit_lines)), collapse = ", ")))
}

cat("\n需要说明的项：\n")
flag("自动安装包", call_lines(c("install.packages", "install_github", "install")))
flag("rm(list = ls())", stream_lines("rm\\(list=ls\\(\\)"))
flag("setwd()", call_lines("setwd"))
flag("命令行参数", call_lines("commandArgs"))
flag("JSON/YAML 配置", call_lines(c("fromJSON", "read_json", "read_yaml", "yaml.load_file")))
flag("调用外部程序或 Python", c(call_lines(c("system", "system2", "shell", "py_run_string", "py_run_file",
                                             "source_python", "use_python")),
                               tok$line1[tok$token == "SYMBOL_PACKAGE" & tok$text == "reticulate"]))
is_hash <- tok$token == "STR_CONST" & grepl("^[\"'][0-9A-Fa-f]{32,64}[\"']$", tok$text)
flag("写死的哈希值", tok$line1[is_hash])
flag("往全局环境写对象 assign()", call_lines("assign"))
flag("从字符串生成代码 parse(text = )", stream_lines("parse\\(text="))
flag("一行多个语句（分号）", tok$line1[tok$token == "';'"])

# 代码宽度不算行尾注释（行尾注释一定延伸到行末，用整行长度减去注释长度，不受制表符影响）
code_width <- nchar(sub("\\s+$", "", lines))
cmt <- tok[tok$token == "COMMENT", c("line1", "text")]
cmt <- cmt[is_code[cmt$line1], ]
trimmed <- sub("\\s+$", "", lines[cmt$line1])
code_part <- substr(trimmed, 1, nchar(trimmed) - nchar(sub("\\s+$", "", cmt$text)))
code_width[cmt$line1] <- nchar(sub("\\s+$", "", code_part))
flag("超过 100 字符的代码行（不含行尾注释）", which(is_code & code_width > 100))

if (n_flags == 0) cat("未发现。\n")
