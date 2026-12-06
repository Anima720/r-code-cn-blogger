# r-code-cn-blogger

`r-code-cn-blogger` 是一个给 Claude Code、Codex、Antigravity 等工具使用的 R 语言 Agent Skill，面向生态学、农学与土壤科学、微生物生态、生物统计和科研绘图场景。

平时让 AI 写或改科研 R 脚本，常见问题往往出在语法之外：

- **擅自做统计决定**：没打招呼就删 NA、整表标准化、取 log、把不显著的 Pearson 换成 Spearman，或自动套用 BH 校正；
- **统计概念混用**：随机森林把训练集拟合当成预测精度，把 RDA/CCA、PCoA/NMDS、Mantel 与 PERMANOVA 的适用场景混在一起，SEM 只出图不说明 Fisher's C、d-sep 和路径系数该怎么看；
- **改一处动一片**：只要求换一个变量名或输入表，AI 却把整段分析逻辑顺手重构了；
- **脚本过度膨胀**：一提“严谨、可复跑”，就把文件哈希、版本锁、JSON 配置、十几张审计表和没要求的敏感性分析全写进 `.R` 文件，几百行就能讲清的分析长成一两千行，人工维护不动；
- **注释没说到点子上**：逐行翻译函数名，却没标清哪几行需要按自己的数据修改、哪几个参数不能随便动。

这个 Skill 用来约束 AI 的输出习惯，让生成的脚本从上到下能跑、关键位置有中文提醒、方法逻辑受保护，篇幅也控制在人能读完和改得动的范围内。

## 安装

Claude Code：

```bash
git clone https://github.com/Anima720/r-code-cn-blogger.git ~/.claude/skills/r-code-cn-blogger
```

Codex：

```bash
git clone https://github.com/Anima720/r-code-cn-blogger.git ~/.codex/skills/r-code-cn-blogger
```

Antigravity（或共用 `.agents/skills` 的工具）：

```bash
git clone https://github.com/Anima720/r-code-cn-blogger.git ~/.agents/skills/r-code-cn-blogger
```

其他支持 Agent Skills 的工具，把整个仓库目录放到对应的 skills 路径下即可；仓库内 `SKILL.md` 开头的 `name` 和 `description` 已按标准字段写好。

## 使用方式

直接描述分析需求即可：

```text
请使用 r-code-cn-blogger 风格生成这段 R 分析代码。
要求从读取数据到结果导出完整可运行，并在容易出错的位置用中文提醒。
不要擅自改变我的统计方法。
```

有明确参数要求时，直接写清：

```text
我有一个 Excel 数据表，CFSI 为因变量，其余变量为解释变量。
请按照 r-code-cn-blogger 的规范生成随机森林分析代码。
随机森林 1000 棵树，rfPermute 置换 1000 次，原始 P 值，不做 BH 校正。
```

修改已有脚本时，把保护范围说清楚，Skill 会把原代码当作不可随意改动的分析协议处理：

```text
只修改输入变量和文件读取部分，其他统计分析逻辑全部保持不变。
```

## 适用范围与约束规则

### 常见适用场景

- 生态学与群落生态、农业与土壤科学、微生物生态数据分析
- 排序与群落检验：PCA / PCoA / NMDS / RDA / CCA、Mantel / Partial Mantel / PERMANOVA、方差分解与层次分割
- 模型与汇总：随机森林与变量重要性、混合效应模型与重复测量、piecewise SEM / 结构方程模型、贝叶斯模型、Meta-analysis 后续回归或机器学习
- 科研绘图与代码维护：ggplot2 科研绘图、论文 R 代码摘取/复现与最小改动、R 报错排查

### 冲突时的决策优先级

规则之间发生冲突时，按以下顺序取舍：

1. 用户明确要求
2. 用户原有分析逻辑和研究设计
3. 统计与数学正确性
4. 从上到下能运行
5. 结果可复现、可核查
6. 代码容易理解和修改
7. 中文科研教程式表达
8. 代码形式上的漂亮和简洁

因此，不能以“写法更现代、更简洁”为由改动用户的统计方法，也不能以“更严谨”为由往脚本里塞入用户没要求的附加分析、审计表或额外检查代码。

### 代码习惯对照

写完整脚本时，会按流程分节，在数据格式、必改参数和结果判读处就地提醒，不把每行 R 语法机械翻译成中文：

```r
# 三、数据预处理 ------------------------------------------------------------

# 注意：下面的列名必须与 Excel 第一行完全一致，包括大小写

# ★ 如果你的处理名称不同，只修改下面这个向量即可

# 这里之所以这样处理，是因为……

# 结果怎么看：重点查看……
```

同时尽量避免下面这类常见的 AI 写法：

```r
install.packages("xxx")   # 每次运行都自动安装

df <- na.omit(df)         # 不解释就删除缺失样本

df <- scale(df)           # 整张表直接标准化

# Pearson 不显著，自动换 Spearman

# 原始 P 不显著，自动改 BH 或筛掉路径
```

## v4.0 的主要更新

- **划清交付边界**（[`references/delivery-scope.md`](references/delivery-scope.md)）：默认产出在 RStudio 里能从头运行、方便手工维护的脚本，有效代码设约 300 行软上限，超出前先说明或按阶段拆成编号脚本，修改时报告净增减行数。核验由 AI 在对话中完成并报告，“可复跑”采用轻量做法，用户没要求的附加分析（如敏感性分析、审计表等）默认不加。
- **增加交付前体检**（[`scripts/check_script.R`](scripts/check_script.R)）：统计有效代码行数和最长函数，并标记自动装包与清环境（`rm(list = ls())`、`setwd()`）、命令行与 JSON/YAML 包装、外部程序或 Python 调用，以及写死哈希、`assign()`、`parse(text = )`、一行多语句等写法。只出报告，不拦截交付。
- **压缩主文件结构**：合并 `SKILL.md` 里相互重复的章节（约 650 行减至约 320 行，字数与 v3 基本持平，原有条文未删减），避免规则过长导致模型顾此失彼。
- **发现原代码有统计问题时**：先指出问题并询问是否需要修正版，不再默认附送第二套分析。
- **更新风格画像与统计提醒**：依据 23 篇推文全文修订 6 个号的画像，并补充误差棒来源说明、同源变量循环解释警告、间接效应区间、中介分析与零模型解读边界、Meta 分析森林图置信区间等提醒。
- **补充实测版本差异**：在 R 4.5.1 上核实并记录了 piecewiseSEM 2.3 的 `AIC()` 默认算法变化、igraph 2.x 弃用的点号函数，以及 dplyr/tidyr 被取代的旧写法。
- **加入回归测试集**（`evals/`）：包含 7 道典型题目，覆盖从零写分析、只改变量名、报错与静默异常排查（如无报错空导出）、多轮“再严谨一点”及超长复杂分析等场景。

完整变更记录见 [`CHANGELOG.md`](CHANGELOG.md)。

## 目录结构

主文件只放所有任务共用的规矩，具体统计方法、绘图和报错规则放在 `references/` 下按需读取：

```text
r-code-cn-blogger/
├── SKILL.md                       # 主文件：所有任务都适用的规矩（约 320 行）
├── references/                    # 按需加载的参考文件，遇到具体任务才读
│   ├── delivery-scope.md          #   交付边界：脚本写多大、核验放在哪、什么不该加（v4.0 新增）
│   ├── data-and-script.md         #   包管理、排版、读数据、检查、转换、缺失值、输出、版本变化
│   ├── ecology-stats.md           #   排序分析、PERMANOVA、Mantel、随机森林、SEM、中介、零模型、网络、Meta 等
│   ├── plotting.md                #   ggplot2（含 4.x 写法变化）、保存、显著性标记、双 Y 轴
│   ├── troubleshooting.md         #   报错排查、批处理失败的处理
│   ├── examples.md                #   合格/不合格代码对照、RDA 完整模板
│   └── style-sources.md           #   已收录 10 个公众号的风格画像（6 个读过全文，另含 1 个未检索到的待补充号）与证据清单
├── scripts/
│   └── check_script.R             # 交付前体检：有效代码行数和需要说明的写法，只报告不拦截
├── examples/
│   └── piecewise_sem_example.R    # 可直接运行的 piecewise SEM 完整示例
├── evals/                         # 7 道回归测试题，用来检验 Skill 改动是否真的有效
├── agents/openai.yaml             # Codex 等工具用的元数据
├── assets/icon.svg
├── CHANGELOG.md
├── README.md
└── LICENSE
```

## 完整示例：piecewise SEM

仓库附带一份可直接运行的脚本 [`examples/piecewise_sem_example.R`](examples/piecewise_sem_example.R)，以玉米农田试验为背景，演示下面的路径关系：

```text
SOC / SWC
   ↓
  MBN
   ↓
Mineral N
   ↓
  Pn
   ↓
 Yield
```

脚本按完整分析流程编写，包含模拟数据、输入变量与缺失值检查、各子模型的生态学含义说明、`psem()` 组合拟合、Fisher's C、d-separation、标准化路径系数、内生变量 R²、指定间接效应计算、路径图绘制、CSV 结果导出，以及因果解释边界的中文提醒。

## 风格来源与证据边界

规范整理自中文生态学、生物统计和科研绘图类公众号教程中反复出现且实用的讲解习惯，不模仿任何单一作者的口吻；具体统计规则以统计学本身为依据。

参考账号列表：

- 生态R学社
- 清同趣科研
- Datasphere探索
- 小白鱼的生统笔记
- R语言生态小白
- 藻类生态学与R分析作图
- 植物功能生态
- 二傻统计（v3.0 新增）
- 红皇后学术（v3.0 新增）
- 小田的生信随笔（v3.0 新增）

**证据说明**：v3.0 阶段只检索到了标题和摘要。v4.0 补充精读了上述 6 个号的 23 篇推文全文并修订了对应画像，其余 4 个号仍只有标题证据，另有一个计划纳入的“地上地下生态学”未能检索到。推文原文受版权保护，不放进公开仓库，[`references/style-sources.md`](references/style-sources.md) 末尾仅保留标题与日期清单。

精读全文时发现，同一个号 2026 年的推文代码已明显带有 AI 生成痕迹（如几十个参数的通用函数、密集的输入校验和“以下代码无需修改”分区）。因此 v4.0 只吸收推文中的讲解顺序和统计提醒，代码组织以 [`references/delivery-scope.md`](references/delivery-scope.md) 为准。

主要吸收的做法包括：从论文图出发讲清图在回答什么问题、交代输入表与输出对象的含义、先讲概念和公式再给代码、标清需要修改的位置。明确避开的做法包括：引流式残缺代码、`rm(list = ls())`、把结果数字手抄进代码、黑箱通用函数，以及把相关性写成“决定”。各账号详细画像见 [`references/style-sources.md`](references/style-sources.md)。

## 协作者

本仓库由 [Anima720](https://github.com/Anima720) 维护。v4.0 的更新由多个 AI 模型分工完成，最终方案与取舍由维护者和主导模型决定：

| 模型 | 经由 | 做了什么 |
|---|---|---|
| Claude Opus 5.5（Anthropic） | Claude Code | 主导：问题诊断、方案设计、全部文件改写、合稿与取舍 |
| Claude Sonnet 5.5（Anthropic） | Claude Code 子代理 | 逐篇摘录推文证据卡；测试题执行者之一 |
| GPT-6.1 Sol（OpenAI） | pi | 独立出一份更新方案供合稿比对；测试题执行者之一 |
| Gemini 4 Neon（Google） | Antigravity | 推文图片逐页转写；测试题盲评；最终改动的盲审 |
| Gemini 4 Carbon（Google） | Antigravity | 接手收尾：体检脚本语法树重构与实测核验、v4.0 发布与多端同步 |

## License

MIT License，可用于个人科研、教学、实验室内部流程和二次修改。如果基于本仓库补充了新的科研分析模块，欢迎提交示例或完善规范。
