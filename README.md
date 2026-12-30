# DataGuard

**使用 MoonBit 编写的轻量级数据质量校验工具。**

<text></text>

**当前版本：v0.2.0（发布准备中）**

DataGuard 使用简洁的声明式规则文件，对 JSON 和 JSONL 数据记录进行校验。项目面向本地开发场景，提供可复用的校验核心库和命令行工具。

## v0.2.0 功能特性

- 支持 JSON 数组、单个 JSON 对象，以及逐行存储的 JSONL 数据（每行一个完整 JSON 值）；JSONL 问题行号对应原文件物理行号。
- JSON、JSONL 和 Schema JSON 输入支持忽略文件开头的 UTF-8 BOM。
- 支持必填字段和基本类型校验：`string`、`number`、`integer`、`boolean`、`array`、`object`、`null`。
- 支持数值范围约束：`min` / `max`。
- 支持字符串长度约束：`min_length` / `max_length`，按 Unicode 码点计数。
- 支持通过 `enum` 限定字段可选值，允许混合 JSON 类型。
- 支持通过记录级规则 `unique_by` 检测重复值。
- 对 Schema 执行严格结构校验；未知属性、错误类型和冲突约束会明确报错。
- 提供带源行号的解析与校验 API，同时保留原有不带行号的 API。
- 支持生成 JSON 或 Markdown 格式报告，可输出到终端或文件。
- CLI 提供稳定退出码：成功 `0`、数据校验失败 `1`、用法或 Schema 错误 `2`、文件读写或 JSON 解析错误 `3`。
- 核心校验逻辑与 CLI 文件读写操作分离。

## 环境要求

- 已安装 MoonBit 工具链。
- 已安装 MoonBit native 后端所需的本机构建工具。
- 首次解析依赖时可能需要网络连接。

## 构建与测试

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

## 快速开始

校验示例 JSONL 文件，并在终端输出 JSON 报告：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json
```

输出 Markdown 报告：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown
```

将报告保存到文件：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md
moon run cmd/main -- check examples/users.jsonl examples/schema.json json --output report.json
```

查看命令帮助和版本：

```bash
moon run cmd/main -- --help
moon run cmd/main -- --version
```

CLI 命令格式：

```text
moon run cmd/main -- check <data-file> <schema-file> [json|markdown] [--output <report-file>]
```

报告格式默认为 `json`。可选格式参数为 `json` 或 `markdown`。

### CLI 退出码

| 退出码 | 含义 |
|---:|---|
| `0` | 命令成功；数据全部通过校验，或成功显示帮助/版本信息。 |
| `1` | 数据校验完成，但存在一条或多条无效记录。 |
| `2` | 命令、参数、格式用法错误或 Schema 无效。 |
| `3` | 输入/Schema 文件读取失败、JSON/JSONL 解析失败或报告文件写入失败。 |

文件读取失败、JSON/JSONL 解析失败和报告文件写入失败均输出到标准错误流，并返回退出码 `3`。其中 Schema JSON 语法解析失败属于解析错误（`3`）；JSON 语法正确但结构或规则无效属于 Schema 错误（`2`）。

## 规则文件

规则文件必须是 JSON 对象，包含 `fields` 字段规则对象，以及可选的记录级 `unique_by` 配置。以下是一个有效示例：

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

| 规则 | 说明 |
|---|---|
| `required` | 可选布尔值；设置为 `true` 时，字段缺失会产生校验问题。 |
| `type` | 可选类型：`string`、`number`、`integer`、`boolean`、`array`、`object` 或 `null`。 |
| `min`、`max` | 可选数值约束，仅适用于 `number` 或 `integer` 字段，边界值包含在允许范围内。 |
| `min_length`、`max_length` | 可选非负整数长度约束，仅适用于 `string` 字段；长度按 Unicode 码点计数，不按 UTF-16 代码单元或用户感知字素簇计数。 |
| `enum` | 可选 JSON 值数组；允许混合 JSON 类型。 |
| `unique_by` | 可选非空字符串，必须引用 `fields` 中已声明的字段。 |

顶层只允许 `fields`、`unique_by`；字段规则只允许 `type`、`required`、`min`、`max`、`min_length`、`max_length`、`enum`。未知属性会导致 Schema 错误。数值和长度范围的最小值不得大于最大值。字段规则中的 `type` 可以省略；省略时不施加类型限制。空 `fields` 对象合法。

同一个字段可以配置多项约束；当多个约束同时不满足时，可能产生多条问题记录。

## Schema 错误

核心 API `validate(records, schema)` 在 Schema 无效时抛出 `SchemaError::InvalidSchema(path, code, message)`，不会生成数据报告。每次抛出第一个 Schema 错误。CLI 将 Schema 错误写入标准错误流并返回退出码 `2`。

## 报告字段

JSON 报告包含 `total`、`valid`、`invalid`、`duplicate`、`pass_rate` 和 `issues`。每条问题明细包含从 1 开始计数的行号（JSONL 使用原文件物理行号，JSON 数组使用记录序号）、字段名、机器可读错误码和说明信息。

- `valid`：没有字段校验问题、也没有重复键问题的记录数。
- `invalid`：记录总数减去有效记录数。
- `duplicate`：除首次出现外，被判定为重复的记录数；该数值属于无效记录数的一部分。
- `pass_rate`：有效记录数 / 总记录数 × 100。空输入的通过率按 100% 计算。

## MoonBit 核心 API

- `parse_json(source)`
- `parse_records(source)`
- `parse_records_with_line_numbers(source)`：解析记录并保留源文件行号。
- `validate(records, schema)`（可能抛出 `SchemaError`）
- `validate_with_line_numbers(records, schema)`（可能抛出 `SchemaError`）
- `Report::to_json()`
- `markdown_report(report)`

核心校验函数不执行文件读写。输入文件读取和报告写入由 CLI 负责。带行号 API 与原有 API 并存，调用方可按需要选择。

## 当前版本范围与限制

- 尚未实现正则表达式或 `pattern` 规则校验。
- JSONL 按行解析：每个非空行必须是一个完整 JSON 值。多行格式化 JSON 对象应放入 JSON 数组文档中。
- 当前会将输入文件整体读入内存，尚未实现流式校验。
- 尚未实现 CSV 输入、嵌套字段路径、可配置的 null 处理方式和自定义规则扩展。
- `min_length` / `max_length` 统计 Unicode 码点，不等同于用户感知字素簇数量。
- 自动化 CI 流水线尚未建立；应在目标环境中运行 `moon check`、`moon test` 和 `moon build --target native`。

## 项目文档

- [项目架构](docs/architecture.md)
- [开发路线图](docs/roadmap.md)
- [优化档案](docs/optimization/README.md)
- [项目申报书](docs/project-proposal.md)
- [更新日志](CHANGELOG.md)
- [贡献指南](CONTRIBUTING.md)

## 开源协议

本项目采用 Apache-2.0 协议，详见 [LICENSE](LICENSE)。
