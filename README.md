# DataGuard

**使用 MoonBit 编写的轻量级 JSON / JSONL 数据质量校验工具。**

<p align="center">
  <strong>声明式规则 · 严格 Schema 校验 · 可复用核心 API · 稳定 CLI 退出码</strong>
</p>

**当前稳定版本：v0.2.0**

DataGuard 用 JSON 格式的 Schema 描述数据规则，检查 JSON 或 JSONL 记录中的字段、类型、数值范围、字符串长度、枚举值和重复键。项目采用轻量的本地优先设计，将纯校验逻辑与命令行文件操作分离，既可以作为 CLI 工具使用，也可以从 MoonBit 代码中调用核心 API。

## 目录

- [功能概览](#功能概览)
- [环境要求](#环境要求)
- [快速开始](#快速开始)
- [输入格式](#输入格式)
- [Schema 规则](#schema-规则)
- [报告与退出码](#报告与退出码)
- [MoonBit API](#moonbit-api)
- [当前范围与限制](#当前范围与限制)
- [开发与测试](#开发与测试)
- [项目文档](#项目文档)
- [许可证](#许可证)

## 功能概览

- **多种 JSON 输入形式**：支持 JSON 数组、单个 JSON 对象和 JSONL；JSONL 问题定位保留原文件物理行号。
- **常用字段约束**：支持必填、类型、数值范围、字符串长度和枚举值校验。
- **记录级去重**：通过 `unique_by` 检查指定字段的重复值。
- **严格 Schema 检查**：拒绝未知属性、错误配置类型和相互冲突的约束，并提供明确的 Schema 错误。
- **Unicode 与文件兼容性**：支持输入开头的 UTF-8 BOM；字符串长度按 Unicode 码点计数。
- **可读报告**：支持 JSON 和 Markdown 报告，可输出到终端或文件。
- **适合脚本集成**：CLI 使用稳定的退出码区分数据无效、配置错误和文件/解析错误。
- **可复用核心**：解析、校验和报告构建 API 不负责文件系统 I/O。

## 环境要求

- MoonBit 工具链。
- 当前平台所需的 MoonBit Native 后端构建工具。
- 首次解析依赖时可能需要网络连接。

## 快速开始

在仓库根目录运行以下命令，检查仓库自带的示例：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json
```

默认输出 JSON 报告。若希望输出 Markdown：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown
```

将报告写入文件：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json json --output report.json
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md
```

查看帮助和版本：

```bash
moon run cmd/main -- --help
moon run cmd/main -- --version
```

更完整的输入格式、Schema 示例、报告解释和错误排查说明见[使用指南](docs/usage.md)。

## 输入格式

DataGuard 接受以下输入：

| 格式 | 说明 |
|---|---|
| JSON 数组 | 数组中的每个元素作为一条记录；报告行号按记录序号从 1 开始。 |
| 单个 JSON 对象 | 将对象作为一条记录处理。 |
| JSONL | 每个非空物理行必须是一个完整 JSON 值；报告使用原文件物理行号。 |

JSON、JSONL 和 Schema JSON 输入均支持忽略文件开头的 UTF-8 BOM。JSONL 不是多行 JSON 格式：如果一个对象需要跨多行书写，请将记录放入 JSON 数组文档中。

## Schema 规则

Schema 必须是 JSON 对象，并包含 `fields` 对象。每个字段名对应一个规则对象：

```json
{
  "fields": {
    "id": {
      "type": "string",
      "required": true,
      "min_length": 2
    },
    "age": {
      "type": "integer",
      "min": 0,
      "max": 120
    },
    "status": {
      "type": "string",
      "enum": ["active", "inactive"]
    }
  },
  "unique_by": "id"
}
```

| 属性 | 作用 | 适用范围 |
|---|---|---|
| `required` | 为 `true` 时要求字段存在 | 所有字段 |
| `type` | 限定 JSON 类型 | `string`、`number`、`integer`、`boolean`、`array`、`object`、`null` |
| `min` / `max` | 数值最小值和最大值，边界包含在允许范围内 | `number`、`integer` |
| `min_length` / `max_length` | 字符串最小长度和最大长度 | `string`，非负整数 |
| `enum` | 限定允许的 JSON 值集合，可包含不同 JSON 类型 | 所有字段类型 |
| `unique_by` | 对多条记录中的指定字段执行去重检查 | 根节点记录级规则 |

Schema 使用严格模式：根节点只允许 `fields`、`unique_by`；字段规则只允许表中列出的字段属性。未知属性、错误类型、范围冲突以及无效的 `unique_by` 引用都会被报告为 Schema 错误。字段规则中的 `type` 可以省略；省略时不施加类型限制。

## 报告与退出码

JSON 报告提供 `total`、`valid`、`invalid`、`duplicate`、`pass_rate` 和 `issues` 等字段。问题明细包含行号、字段、机器可读错误码和说明。Markdown 报告适合人工阅读；JSON 报告适合脚本进一步处理。

| 退出码 | 含义 |
|---:|---|
| `0` | 命令成功，数据全部通过校验；帮助和版本信息正常显示时也返回此值。 |
| `1` | 数据已完成校验，但存在无效记录。 |
| `2` | 命令用法错误、参数错误或 Schema 结构/规则无效。 |
| `3` | 数据或 Schema 文件读取失败、JSON/JSONL 语法解析失败，或报告文件写入失败。 |

Schema JSON 语法错误属于解析错误，返回 `3`；语法正确但结构或规则无效属于 Schema 错误，返回 `2`。Schema 错误通过核心 API 的 `SchemaError` 抛出；一次校验抛出遇到的第一个 Schema 错误，不会生成数据报告。

## MoonBit API

核心包提供以下主要接口：

- `parse_json(source)`：解析 JSON 文本。
- `parse_records(source)`：解析记录，不附带源行号。
- `parse_records_with_line_numbers(source)`：解析记录并保留源行号。
- `validate(records, schema)`：校验记录；Schema 无效时可能抛出 `SchemaError`。
- `validate_with_line_numbers(records, schema)`：使用调用方提供的源行号校验记录。
- `Report::to_json()`：生成 JSON 报告。
- `markdown_report(report)`：生成 Markdown 报告。

核心 API 不读取或写入文件。文件路径、终端输出和退出码由 CLI 负责。带行号 API 与原有 API 并存，调用方可以按自身数据来源选择。

## 当前范围与限制

v0.2.0 聚焦于 JSON / JSONL 校验和本地 CLI 工作流，尚未覆盖所有数据质量场景：

- 尚未实现正则表达式或 `pattern` 规则。
- JSONL 每个非空行必须是一个完整 JSON 值；不支持跨多行 JSONL 记录。
- 当前将输入文件整体读入内存，尚未实现流式或增量校验。
- 尚未实现 CSV 输入、嵌套字段路径、可配置的 `null` 处理方式和自定义规则扩展。
- `min_length` / `max_length` 按 Unicode 码点计数，不等同于用户感知的字素簇数量。
- 仓库尚未配置自动化 CI；贡献者应在目标环境中手动运行检查、测试和构建命令。

这些是当前版本的明确边界，不影响已列出的 v0.2.0 功能正常使用。后续方向见[开发路线图](docs/roadmap.md)和[后续改进清单](docs/optimization/future-improvements.md)。

## 开发与测试

在仓库根目录执行：

```bash
moon check
moon test
moon build --target native
```

Windows PowerShell 环境还可运行 CLI 集成测试：

```powershell
.\scripts\test-cli.ps1
```

v0.2.0 发布验证记录：`moon check` 通过、MoonBit 测试 20/20 通过、Native 构建成功，CLI 集成脚本 8/8 场景通过。以上为本次版本发布前在 Windows / MoonBit Native 环境中的实际验证结果。

## 项目文档

- [使用指南](docs/usage.md)：输入文件、Schema、CLI、报告和常见错误。
- [项目架构](docs/architecture.md)：模块职责、处理流程和设计边界。
- [开发路线图](docs/roadmap.md)：已交付版本和后续方向。
- [优化档案](docs/optimization/README.md)：版本任务、过程日志和长期改进清单。
- [项目申报书](docs/project-proposal.md)：项目目标与参赛方案。
- [更新日志](CHANGELOG.md)：按版本记录功能与兼容性变化。
- [贡献指南](CONTRIBUTING.md)：开发环境、测试和 PR 要求。

## 许可证

DataGuard 使用 Apache-2.0 许可证，详见 [LICENSE](LICENSE)。
