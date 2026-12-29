# DataGuard 项目申报书

## 一、项目基本信息

- **项目名称：** DataGuard
- **项目定位：** 基于 MoonBit 的轻量级 JSON / JSONL 数据质量校验工具
- **当前版本：** v0.1.0
- **主要形态：** 可复用校验核心库 + 命令行工具
- **代码仓库：** https://github.com/lixiaolongmao/DataGuard
- **许可证：** Apache-2.0

## 二、项目背景与要解决的问题

在数据导入、接口联调和离线数据处理过程中，开发者经常需要检查 JSON 数据是否缺少必填字段、字段类型是否正确、数值是否越界，以及关键字段是否重复。手工检查成本高，而引入完整的数据治理平台又可能超出小型项目或本地开发场景的实际需要。

DataGuard 希望提供一个轻量、易集成、可在本地运行的解决方案：用户通过 JSON 规则文件描述基本约束，再用命令行或 MoonBit API 对 JSON / JSONL 数据进行校验，并获得机器可读或便于阅读的报告。

## 三、项目目标

1. 提供简单明确的规则格式，降低数据质量检查的配置成本。
2. 实现常见字段级校验，包括必填、类型、数值范围、字符串长度和枚举。
3. 支持按指定字段检查记录间重复值。
4. 输出 JSON 和 Markdown 两种报告，便于后续处理和人工查看。
5. 将校验核心与文件 I/O、命令行逻辑分离，方便测试和复用。

## 四、技术方案与架构

项目使用 MoonBit 实现，分为两个主要部分：

- **核心库（dataguard）：** 提供 JSON 解析、记录解析、规则校验和报告渲染 API。核心校验过程不负责文件读写。
- **命令行入口（cmd/main）：** 负责解析参数、读取数据文件和规则文件、调用核心 API，并将报告输出到标准输出或指定文件。

主要处理流程：

```text
JSON / JSONL 数据文件       JSON 规则文件
        |                       |
        v                       v
  parse_records()           parse_json()
        |                       |
        +-----------+-----------+
                    v
                 validate()
                    |
                    v
                  Report
                 /      \
                v        v
           JSON 报告  Markdown 报告
                 \      /
                  v    v
             stdout / --output 文件
```

## 五、已实现功能（v0.1.0）

- 支持 JSON 数组、单个 JSON 值以及逐行 JSONL 输入。
- 支持必填字段检查。
- 支持 string、number、integer、boolean、array、object 类型检查。
- 支持数值 min / max 约束。
- 支持字符串 min_length / max_length 约束。
- 支持 enum 枚举值检查。
- 支持通过 unique_by 检查跨记录重复值。
- 支持 JSON 与 Markdown 报告。
- CLI 支持 --help、--version 和 --output。
- 暴露 parse_json、parse_records、validate、Report::to_json、markdown_report 等核心 API。

## 六、规则与报告示例

规则文件示例：

```json
{
  "fields": {
    "id": { "type": "string", "required": true, "min_length": 2 },
    "age": { "type": "integer", "min": 0, "max": 120 },
    "status": { "type": "string", "enum": ["active", "inactive"] }
  },
  "unique_by": "id"
}
```

命令行示例：

```bash
moon run cmd/main -- check examples/users.jsonl examples/schema.json
moon run cmd/main -- check examples/users.jsonl examples/schema.json markdown --output report.md
```

JSON 报告提供记录总数、有效数、无效数、重复记录数、通过率和问题明细。问题明细包含记录行号、字段、机器可读错误码及说明。

## 七、阶段性验证

仓库中的 run_log.txt 记录了当前开发阶段的验证情况：

- MoonBit 测试：4 项通过，0 项失败。
- 示例数据检查：共 5 条记录，其中 2 条有效、3 条无效。
- 检测到 1 条重复记录，示例通过率为 40%。
- JSON 与 Markdown 报告均完成文件导出验证。

以上为仓库运行记录中的阶段性结果，不代表已建立持续集成流水线或覆盖全部边界情况。

## 八、项目特点与应用场景

**轻量易用：** 通过单个 JSON 规则文件描述常见约束，适合本地开发和小规模数据预检。

**核心可复用：** 将校验逻辑与命令行文件操作分离，既可作为 CLI 使用，也可从 MoonBit 程序调用核心 API。

**报告清晰：** JSON 报告便于工具继续处理，Markdown 报告便于开发者阅读和归档。

潜在应用场景包括：导入前检查 JSON 数据、验证接口样例、检查离线 JSONL 数据集、在开发阶段发现字段缺失和重复记录。

## 九、当前限制与后续计划

当前版本尚未实现正则表达式约束、嵌套字段路径、可配置 null 处理、CSV、流式处理和自定义规则扩展。输入文件目前整体读入内存；JSONL 按行解析，每个非空行必须是完整 JSON 值。CLI 尚未定义面向 CI 门禁的非零退出码约定。

后续计划分阶段推进：

- **v0.2.0：** 改进 JSONL 错误定位，增加嵌套字段路径和 null 策略，完善边界测试，并定义适合 CI 的退出码。
- **v0.3.0：** 探索流式 JSONL、CSV、pattern 约束、自定义规则扩展和大数据量基准测试。

## 十、开源协议

项目采用 Apache License 2.0，详见仓库根目录的 LICENSE 文件。
