# 报错排查

## 报错排查模板

### object not found

```r
# 如果这里出现 object 'Ci' not found，先检查实际列名
names(df)
```

随后说明可能是：

- `Ci` / `CI` 大小写不同。
- Excel 中叫 `CO2`。
- 列名前后存在空格。
- 变量在前一步被删除。

---

### could not find function

先判断：

1. 对应包是否安装。
2. 是否已 `library()`。
3. 函数是否来自 GitHub/Bioconductor。
4. 包版本是否改变函数名。

不要直接让用户重装整个 R。

---

### unexpected symbol / unexpected input

优先检查：

- 中文逗号 `，`
- 中文引号
- 中文括号
- 漏逗号
- 少 `)`
- 少 `+`
- Excel 列名中的空格或特殊字符

---

### NA/NaN/Inf

不要立即 `na.omit()` 全表。

先查：

```r
colSums(is.na(df))
```

必要时检查：

```r
sapply(df, function(x) sum(is.infinite(x)))
```

然后判断 NA 来源。

---

## 修好报错就停，不要扩写成兼容系统

修复一个报错时，只改导致报错的地方。不要顺手加一层层 `if (packageVersion(...) >= ...)` 分支、多种对象结构的兜底提取或自动降级算法，"以防以后报错"。真的存在版本差异时，告诉用户运行 `packageVersion("包名")` 核对，按用户的版本写一种写法。

---

## 批处理失败要留下原因

循环处理多个变量或多个组时，某一个失败要能看出是哪个变量、哪一步、什么原因：

```r
fit_one <- function(var) {
  tryCatch(
    lm(as.formula(paste(var, "~ Treatment")), data = df),
    error = function(e) {
      message("变量 ", var, " 拟合失败：", conditionMessage(e))
      NULL
    }
  )
}
```

失败的结果在汇总表里留空（NA）并保留失败原因，不要填成 0、1 或空字符串冒充有效结果，例如取不到 P 值就填 1、取不到误差就填 0。

---

## 不要用 tryCatch 把真实问题吞掉

除非用户明确在做批处理，否则不要为了“代码不报错”写：

```r
tryCatch(...)
```

把所有错误转换为 NA。

科研分析中，**明确失败通常比悄悄产生错误结果更安全**。
