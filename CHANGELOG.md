# 更新日志

本文档记录 DataGuard 各版本的重要变更。

## [Unreleased]

### 修复

- 修正 CLI 的 `--version` / `-V` 输出，使其与当前发布版本 `0.2.0` 一致。
- 在 CLI 集成测试中增加版本输出断言，防止版本信息回退。

### 文档

- 重写 README 的项目介绍、快速开始、功能说明、API 和版本限制。
- 新增使用指南，补充 JSON / JSONL 输入、Schema 规则、CLI 退出码、报告解释和常见问题。
- 更新架构、路线图、贡献指南及优化档案，使其与 v0.2.0 已发布状态一致。

## [0.2.0] - 2026-12-30

### 新增

- 新增严格 Schema 结构校验；校验根节点、`fields`、字段规则、属性和值类型、约束范围及 `unique_by` 引用。
- 新增 `SchemaError::InvalidSchema(path, code, message)`，无效 Schema 在核心 API 中明确抛错；CLI 对 Schema 结构错误返回退出码 `2`。
- 新增 `parse_records_with_line_numbers` 与 `validate_with_line_numbers`，使调用方能够保留并使用源文件行号。
- 新增核心回归测试，覆盖字符串长度边界、显式 `null` 与缺失字段、可选 `unique_by`、混合类型 `enum` 和空数据集。
- 新增 Windows PowerShell CLI 集成测试脚本 `scripts/test-cli.ps1`，覆盖四类退出码的关键场景。

### 变更

- CLI 退出码统一为：成功 `0`、数据校验失败 `1`、命令用法或 Schema 结构错误 `2`、文件 I/O 或 JSON/JSONL 语法解析错误 `3`。
- CLI 文件读取、数据/Schema JSON 解析及报告写入错误现在会输出稳定的错误提示到标准错误流，并返回退出码 `3`。
- JSON、JSONL 和 Schema JSON 输入支持忽略文件开头的 UTF-8 BOM。
- JSONL 报告使用原文件物理行号；空行不会造成后续记录行号偏移。
- `min_length` / `max_length` 改为按 Unicode 码点计数；补充平面字符（例如 emoji）计为一个码点。
- 保留原有 `parse_records` 与 `validate` API，并增加带行号 API，避免要求既有调用方立即迁移。
- CLI 参数错误和数据校验失败提示输出到标准错误流；报告仍输出到标准输出或指定文件。

### 兼容性说明

- Schema 校验变得更严格：此前可能被静默忽略的未知属性、错误类型或冲突规则现在会被拒绝。
- `validate(records, schema)` 现在可能抛出 `SchemaError`；调用方应处理该错误。
- 字符串长度按 Unicode 码点而非 UTF-16 代码单元计数；该定义也不等同于用户感知字素簇数量。
- JSONL 仍按行解析，每个非空行必须是一个完整 JSON 值；本版本没有实现流式处理。

### 验证

- `moon check`：通过。
- `moon test`：20 passed，0 failed。
- `moon build --target native`：成功。
- `scripts/test-cli.ps1`：8 个 CLI 场景全部通过，覆盖退出码 `0`、`1`、`2`、`3`；脚本已在 Windows PowerShell 5.1 环境验证。

## [0.1.0] - 初始版本

- 支持解析 JSON 数组、单个 JSON 值和逐行 JSONL 数据。
- 支持必填字段和基本类型校验。
- 支持数值范围和字符串长度约束。
- 支持枚举值校验，以及通过 `unique_by` 进行记录级重复值检测。
- 支持生成 JSON 和 Markdown 格式报告。
- CLI 支持帮助、版本、报告格式选择，以及通过 `--output` 将报告写入文件。
- 添加初始单元测试和示例数据、规则文件。
