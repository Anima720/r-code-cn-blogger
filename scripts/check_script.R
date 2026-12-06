# =============================================================================
# R 脚本交付前体检（r-code-cn-blogger）
#
# 用法：Rscript "<本 Skill 目录>/scripts/check_script.R" "<要检查的脚本.R>"
#       两个路径都写完整路径并加引号（兼容含空格的目录）。
# 只出报告，不修改文件，也不拦截交付；报告里需要说明的项写进给用户的回复。
# 只查形式问题，查不出统计方法对不对。
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop('用法：Rscript "<Skill目录>/scripts/check_script.R" "<要检查的脚本.R>"')
target <- args[[1]]
if (!file.exists(target)) stop("找不到要检查的文件：", target)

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

# 按语法树查函数调用及其参数子树，避免把普通字符串或同名后缀函数误判为违规写法
calls <- tok[tok$token == "SYMBOL_FUNCTION_CALL", , drop = FALSE]
call_lines <- function(fns) calls$line1[calls$text %in% fns]
parent_map <- setNames(pd$parent, pd$id)
find_calls <- function(fns) {
  hit <- calls[calls$text %in% fns, , drop = FALSE]
  if (!nrow(hit)) return(data.frame(expr_id = integer(0), line = integer(0)))
  fn_expr <- parent_map[as.character(hit$id)]
  data.frame(expr_id = unname(parent_map[as.character(fn_expr)]), line = hit$line1)
}
in_subtree <- function(root_id) {
  ids <- root_id
  repeat {
    ch <- pd$id[pd$parent %in% ids & !(pd$id %in% ids)]
    if (!length(ch)) break
    ids <- c(ids, ch)
  }
  pd[pd$id %in% ids, , drop = FALSE]
}

n_flags <- 0
flag <- function(label, hit_lines) {
  if (!length(hit_lines)) return(invisible())
  n_flags <<- n_flags + 1
  cat(sprintf("- %s：第 %s 行\n", label, paste(sort(unique(hit_lines)), collapse = ", ")))
}

cat("\n需要说明的项：\n")
flag("自动安装包", call_lines(c("install.packages", "install_github", "install_cran",
                                "install_bioc", "pkg_install", "p_load", "install")))

rm_calls <- find_calls(c("rm", "remove"))
rm_ls_lines <- rm_calls$line[vapply(rm_calls$expr_id, function(eid) {
  sub_pd <- in_subtree(eid)
  any(sub_pd$token == "SYMBOL_FUNCTION_CALL" & sub_pd$text %in% c("ls", "objects"))
}, logical(1))]
flag("rm(list = ls())", rm_ls_lines)

flag("setwd()", call_lines("setwd"))
flag("命令行参数", call_lines("commandArgs"))
flag("JSON/YAML 配置", call_lines(c("fromJSON", "read_json", "read_yaml", "yaml.load_file")))

pkg_calls <- find_calls(c("library", "require", "requireNamespace", "loadNamespace", "p_load"))
retic_load_lines <- pkg_calls$line[vapply(pkg_calls$expr_id, function(eid) {
  sub_pd <- in_subtree(eid)
  arg_txt <- gsub("^[\"']|[\"']$", "", sub_pd$text[sub_pd$token %in% c("SYMBOL", "STR_CONST")])
  "reticulate" %in% arg_txt
}, logical(1))]
retic_ns_lines <- tok$line1[tok$token == "SYMBOL_PACKAGE" & tok$text == "reticulate"]
py_fns <- c("system", "system2", "shell", "py_run_string", "py_run_file",
            "source_python", "use_python", "use_condaenv", "use_virtualenv", "py_eval")
if (length(retic_load_lines) || length(retic_ns_lines)) py_fns <- c(py_fns, "import")
flag("调用外部程序或 Python", c(call_lines(py_fns), retic_load_lines, retic_ns_lines))

is_hash <- tok$token == "STR_CONST" & grepl("^[\"'][0-9A-Fa-f]{32,64}[\"']$", tok$text)
flag("写死的哈希值", tok$line1[is_hash])
flag("往全局环境写对象 assign()", call_lines("assign"))

parse_calls <- find_calls("parse")
parse_text_lines <- parse_calls$line[vapply(parse_calls$expr_id, function(eid) {
  any(pd$parent == eid & pd$token == "SYMBOL_SUB" & pd$text == "text")
}, logical(1))]
flag("从字符串生成代码 parse(text = )", c(parse_text_lines, call_lines(c("str2lang", "str2expression"))))

flag("一行多个语句（分号）", tok$line1[tok$token == "';'"])

# 代码宽度不算行尾注释（行尾注释一定延伸到行末，用整行长度减去注释长度，不受制表符影响）
code_width <- nchar(sub("\\s+$", "", lines))
cmt <- tok[tok$token == "COMMENT", c("line1", "text"), drop = FALSE]
cmt <- cmt[is_code[cmt$line1], , drop = FALSE]
if (nrow(cmt) > 0) {
  trimmed <- sub("\\s+$", "", lines[cmt$line1])
  code_part <- substr(trimmed, 1, nchar(trimmed) - nchar(sub("\\s+$", "", cmt$text)))
  code_width[cmt$line1] <- nchar(sub("\\s+$", "", code_part))
}
flag("超过 100 字符的代码行（不含行尾注释）", which(is_code & code_width > 100))

if (n_flags == 0) cat("未发现。\n")
