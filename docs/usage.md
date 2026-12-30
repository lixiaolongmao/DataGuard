# 使用指南

本文介绍如何准备输入数据和 Schema、运行 DataGuard CLI，以及理解校验报告。命令均在仓库根目录执行。

## 1. 准备输入数据

DataGuard v0.2.0 支持三种输入形式。

### JSON 数组

将多条记录放入同一个 JSON 数组：

```json
[
  { "id": "u-001", "name": "Ada", "age": 36, "status": "active" },
  { "id": "u-002", "name": "Lin", "age": 28, "status": "inactive" }
]
```

数组中的元素各自作为一条记录，报告中的行号按记录序号从 1 开始。

### 单个 JSON 对象

单个对象也可以直接作为输入文件内容：

```json
{ "id": "u-001", "name": "Ada", "age": 36, "status": "active" }
```

它会被作为一条记录处理。

### JSONL

JSONL 文件每个非空物理行必须是一个完整 JSON 值：

```jsonl
{"id":"u-001","name":"Ada","age":36,"status":"active"}
{"id":"u-002","name":"Lin","age":28,"status":"inactive"}

{"id":"u-003","name":"Kai","age":19,"status":"active"}
```

空行会跳过，但不会压缩后续记录的物理行号。因此上例第三条记录对应原文件第 4 行。JSONL 不支持把一个对象拆成多行；多行格式化对象请改用 JSON 数组。

JSON、JSONL 和 Schema JSON 文件开头可以带 UTF-8 BOM。

## 2. 编写 Schema

Schema 是一个 JSON 对象，必须包含 `fields` 对象。下面的示例要求每条记录有唯一的字符串 `id`，并对年龄和状态施加约束：

```json
{
  "fields": {
    "id": {
      "type": "string",
      "required": true,
      "min_length": 2
    },
    "name": {
      "type": "string",
      "required": true,
      "min_length": 1,
      "max_length": 40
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

### 字段规则

| 属性 | 类型 | 说明 |
|---|---|---|
| `required` | Boolean | 可选；仅当值为 `true` 时要求字段存在。 |
| `type` | String | 可选；支持 `string`、`number`、`integer`、`boolean`、`array`、`object`、`null`。 |
| `min` / `max` | Number | 可选；仅用于 `number` 或 `integer` 字段，包含边界值。 |
| `min_length` / `max_length` | 非负整数 | 可选；仅用于 `string` 字段，按 Unicode 码点计数。 |
| `enum` | Array | 可选；字段值必须与数组中的某个 JSON 值匹配，数组可包含不同 JSON 类型。 |

根节点还可以包含可选的 `unique_by`，其值必须是非空字符串，并且指向 `fields` 中声明的字段。目标字段可以不是必填字段。

### Schema 严格校验

DataGuard 会在校验记录前检查 Schema：

- 根节点必须是 JSON 对象，且必须包含对象类型的 `fields`。
- 根节点只允许 `fields` 和 `unique_by`。
- 字段规则只允许 `type`、`required`、`min`、`max`、`min_length`、`max_length` 和 `enum`。
- 每个字段规则必须是对象；存在的属性必须使用正确类型。
- `min` / `max` 只适用于数值字段，`min_length` / `max_length` 只适用于字符串字段。
- 最小值或最小长度不得大于对应最大值。
- `unique_by` 必须引用已声明字段。

字段规则可以省略 `type`；省略时不施加类型限制。空的 `fields` 对象合法。未知属性或无效配置不会被静默忽略，而会产生 Schema 错误。

## 3. 运行 CLI

基本命令格式：

```text
moon run cmd/main -- check <data-file> <schema-file> [json|markdown] [--output <report-file>]
```

示例：

```bash
# 默认输出 JSON 到终端
moon run cmd/main -- check examples/users.jsonl examples/schema.json

# 输出 Markdown 到终端
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown

# 将 JSON 报告写入文件
moon run cmd/main -- check examples/users.jsonl examples/schema.json json --output report.json

# 将 Markdown 报告写入文件
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md
```

报告格式默认为 JSON。可通过以下命令查看参数说明和版本：

```bash
moon run cmd/main -- --help
moon run cmd/main -- --version
```

## 4. 理解校验报告

JSON 报告包含以下汇总字段：

| 字段 | 含义 |
|---|---|
| `total` | 输入记录总数。 |
| `valid` | 没有字段问题且没有重复键问题的记录数。 |
| `invalid` | 无效记录数，等于总记录数减去有效记录数。 |
| `duplicate` | 被判定为重复的记录数；首次出现的值不计为重复。 |
| `pass_rate` | 有效记录数占总记录数的百分比；空输入按 100% 计算。 |
| `issues` | 具体问题列表，包含行号、字段、错误码和说明。 |

JSONL 的 `row` 对应原文件物理行号；JSON 数组的 `row` 对应数组记录序号。若输入记录本身不是对象，问题字段使用根路径标识。

## 5. CLI 退出码

CLI 退出码适合在脚本或任务流水线中判断执行结果：

| 退出码 | 含义 | 建议处理 |
|---:|---|---|
| `0` | 命令成功，数据全部通过校验 | 继续后续任务。 |
| `1` | 数据校验完成，但存在无效记录 | 检查报告并修正数据。 |
| `2` | 命令用法错误或 Schema 结构/规则无效 | 检查命令参数和 Schema。 |
| `3` | 文件读取、JSON/JSONL 解析或报告写入失败 | 检查路径、文件权限和输入语法。 |

需要区分两种 Schema 失败：

- Schema 文件不是合法 JSON：属于 JSON 语法解析错误，返回 `3`。
- Schema 是合法 JSON，但结构或规则不符合要求：属于 Schema 错误，返回 `2`。

CLI 错误提示写入标准错误流；报告内容写入标准输出或指定的输出文件。

## 6. 从 MoonBit 代码调用

核心包提供解析、校验和报告 API：

- `parse_json(source)`
- `parse_records(source)`
- `parse_records_with_line_numbers(source)`
- `validate(records, schema)`
- `validate_with_line_numbers(records, schema)`
- `Report::to_json()`
- `markdown_report(report)`

若调用方需要保留 JSONL 的原始行号，应使用带行号的解析和校验 API。Schema 无效时，校验 API 会抛出 `SchemaError`；调用方应显式处理该错误。核心 API 不负责文件读取、报告写入或 CLI 退出码。

## 7. 常见问题

**为什么多行 JSON 对象不能直接作为 JSONL？**

JSONL 的记录边界是物理换行，每个非空行都必须是完整 JSON 值。请将多行对象放入 JSON 数组，或将对象压缩为单行 JSON。

**为什么一个字段同时出现多个问题？**

已配置的字段约束会分别检查。同一个值可能同时违反多个约束，因此报告可能包含多条问题明细。

**字符串长度为什么和屏幕上看到的字符数不同？**

`min_length` / `max_length` 按 Unicode 码点计数，不按 UTF-16 代码单元或用户感知字素簇计数。由基础字符和组合附加符组成的显示字符可能包含多个码点。

**为什么未知 Schema 属性会导致失败？**

Schema 采用严格模式，避免拼写错误或不支持的规则被静默忽略。请只使用本指南列出的属性。

**DataGuard 能否处理超大文件或 CSV？**

v0.2.0 尚未实现流式/增量处理或 CSV 输入；当前 CLI 会将输入文件整体读入内存。请在使用前评估输入规模和运行环境。

---

更多背景请参阅[项目架构](architecture.md)、[开发路线图](roadmap.md)和[更新日志](../CHANGELOG.md)。
