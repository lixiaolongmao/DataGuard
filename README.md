# DataGuard

**使用 MoonBit 编写的轻量级数据质量校验工具。**

DataGuard 使用简洁的声明式规则文件，对 JSON 和 JSONL 数据记录进行校验。项目面向本地开发场景，提供可复用的校验核心库和命令行工具。

## 功能特性

- 支持 JSON 数组、单个 JSON 对象，以及逐行存储的 JSONL 数据（每行一个完整 JSON 值）。
- 支持必填字段和基本类型校验：`string`、`number`、`integer`、`boolean`、`array`、`object`。
- 支持数值范围约束：`min` / `max`。
- 支持字符串长度约束：`min_length` / `max_length`。
- 支持通过 `enum` 限定字段可选值。
- 支持通过记录级规则 `unique_by` 检测重复值。
- 支持生成 JSON 或 Markdown 格式报告，可输出到终端或文件。
- CLI 为自动化脚本提供明确的退出码：校验通过为 `0`，存在无效记录为 `1`，命令用法错误为 `2`。
- 将可复用的校验逻辑与 CLI 文件读写操作分离。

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
| `2` | 命令、参数或格式用法错误。 |

文件读取失败、JSON 解析失败等运行时错误会以非零状态结束；具体状态由 MoonBit 运行时错误处理决定。

## 规则文件

规则文件是一个 JSON 对象，包含 `fields` 字段规则对象，以及可选的记录级 `unique_by` 配置：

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
| `required` | 设置为 `true` 时，字段缺失会产生校验问题。 |
| `type` | 期望的 JSON 类型：`string`、`number`、`integer`、`boolean`、`array` 或 `object`。 |
| `min`、`max` | 数值的最小值和最大值，边界值包含在允许范围内。 |
| `min_length`、`max_length` | 字符串长度的最小值和最大值。 |
| `enum` | 允许出现的 JSON 值组成的数组。 |
| `unique_by` | 指定一个字段，要求其值在多条记录之间保持唯一。 |

未配置的规则不会自动生效。同一个字段可以配置多项约束；当多个约束同时不满足时，可能产生多条问题记录。

## 报告字段

JSON 报告包含 `total`、`valid`、`invalid`、`duplicate`、`pass_rate` 和 `issues`。每条问题明细包含从 1 开始计数的记录行号、字段名、机器可读错误码和说明信息。

- `valid`：没有字段校验问题、也没有重复键问题的记录数。
- `invalid`：记录总数减去有效记录数。
- `duplicate`：除首次出现外，被判定为重复的记录数；该数值属于无效记录数的一部分。
- `pass_rate`：有效记录数 / 总记录数 × 100。空输入的通过率按 100% 计算。

## MoonBit 核心 API

核心库提供以下函数和类型，便于在其他 MoonBit 程序中集成：

- `parse_json(source)`
- `parse_records(source)`
- `validate(records, schema)`
- `Report::to_json()`
- `markdown_report(report)`

核心校验函数不执行文件读写。输入文件读取和报告写入由 CLI 负责。

## 当前版本范围与限制

- v0.1.0 尚未实现正则表达式或 `pattern` 规则校验。
- JSONL 按行解析：每个非空行必须是一个完整 JSON 值。多行格式化 JSON 对象应放入 JSON 数组文档中。
- 当前会将输入文件整体读入内存，尚未实现流式校验。
- 尚未实现 CSV 输入、嵌套字段路径、可配置的 null 处理方式和自定义规则扩展。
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
