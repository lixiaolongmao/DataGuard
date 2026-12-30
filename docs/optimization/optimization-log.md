# 优化日志

本文按时间倒序记录 DataGuard 的优化工作。每条记录应区分计划、实际改动和验证证据。

## 2026-12-30：v0.2.0 发布准备与文档一致性审查

- **版本/分支**：v0.2.0 / `docs/v0.2.0-release-preparation`。
- **目标**：在准备版本发布说明前，对照已合并实现、测试结果和项目文档，避免将计划功能误写为已实现能力。
- **检查范围**：根目录 README、CHANGELOG、`moon.mod`、优化档案及阶段 A–D 的已合并记录。
- **发现与处理**：
  - README 原有功能介绍已包含大部分阶段成果，但缺少清晰的当前版本状态，并未突出带行号 API、CLI 运行时错误退出码和自动化 CLI 测试入口。
  - CHANGELOG 中阶段 A–D 的已完成变更仍位于 `[Unreleased]`，本轮将其归档至 `[0.2.0]`，并保留空的 Unreleased 占位区。
  - 优化计划中阶段 D 仍标注 PR 等待合并，与 PR #7 已合并的事实不一致；本轮将同步修正状态。
  - 明确保留尚未实现的功能限制：正则、CSV、嵌套字段路径、流式处理和自动化 CI 不作为 v0.2.0 已有能力宣传。
- **文档变更**：更新 README、CHANGELOG、版本计划和优化总览；新增独立的 v0.2.0 发布准备审查记录。
- **验证边界**：本轮为文档与版本元数据整理，不修改 MoonBit 实现；既有测试结果引用阶段 D 的本地记录，不宣称本轮重新运行了测试。
- **状态**：文档修订已提交到发布准备分支，等待 PR 审查；尚未创建 Git Tag 或 GitHub Release。

## 2026-12-30：v0.2.0 功能清单与发布说明整理

- **目标**：把阶段 A–D 的实际交付整理为面向使用者的功能说明和版本变更记录。
- **README 整理**：突出严格 Schema 校验、四类 CLI 退出码、UTF-8 BOM 处理、JSONL 物理行号、Unicode 码点长度语义、带行号 API 和 CLI 集成测试命令。
- **CHANGELOG 整理**：按新增、变更、兼容性说明和验证四类归档 v0.2.0 内容；不把未实现的路线图项目写入版本功能。
- **版本元数据**：将 `moon.mod` 包版本从 `0.1.0` 更新为 `0.2.0`，使包元数据与本次版本文档一致。此项仅为版本元数据更新，不代表已发布 Git Tag 或 Release。
- **验证依据**：引用阶段 D 已完成的 `moon check`、20 项 MoonBit 测试、Native 构建和 8 项 CLI 集成测试结果。
- **状态**：文档与版本元数据整理完成，等待发布准备 PR 审查。

## 2026-12-30：解析体验与文本语义（阶段 C）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-parser-compatibility`（基于阶段 B 合并后的 `main`）。
- **目标**：修复 JSONL 空行导致的问题行号偏移，兼容 UTF-8 BOM，并明确字符串长度的 Unicode 计数语义。
- **实施内容**：
  - 新增 `parse_records_with_line_numbers`，为解析出的记录保留一基源文件物理行号；JSONL 空行会被跳过，但不会压缩后续行号。
  - 新增 `validate_with_line_numbers`，使校验问题使用原始行号；CLI 改用这组带行号 API。
  - 保留既有 `parse_records` 和 `validate` API，避免强迫现有嵌入式调用方迁移。
  - `parse_json` 与记录解析会忽略输入开头的 UTF-8 BOM。
  - `min_length` / `max_length` 改为按 Unicode 码点计数；补充字符（如 emoji）计为一个码点，组合附加符分别计数。
- **新增回归测试**：覆盖 JSONL 空行后的物理行号、带 BOM 的 JSON/JSONL 输入，以及补充平面字符的长度边界。
- **自动化验证结果**（Windows / MoonBit Native）：
  - `moon check`：通过，命令显示已是最新状态。
  - `moon test`：15 passed，0 failed。
  - `moon build --target native`：成功，生成 Native 可执行文件。
- **CLI 手动验证结果**：
  - 使用带 UTF-8 BOM 的 JSONL 数据文件和带 BOM 的 Schema 文件，二者均正常解析。
  - 数据文件包含两条记录，中间有一个空行；第二条记录违反 `min_length`，报告准确指出 `row: 3`。
  - 该数据校验失败的 CLI 退出码为 `1`，符合约定。
- **生成接口文件**：`pkg.generated.mbti` 新增 `parse_records_with_line_numbers` 与 `validate_with_line_numbers` 两个公开 API 声明，已同步纳入本阶段分支。
- **状态**：阶段 C 实现、自动化测试、Native 构建及上述 CLI 手动验证均已完成；PR #6 已合并。
- **语义说明**：Unicode 码点长度不等于用户感知字符（字素簇）数量；例如字母加组合附加符会计为多个码点。

## 2026-12-30：测试覆盖补强（阶段 D）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-test-coverage`。
- **目标**：将核心规则边界与 CLI 四类退出码纳入可重复测试。
- **新增核心测试**：字符串长度上下边界、显式 null 与缺失字段区别、可选 `unique_by`、混合类型 enum、空数据集。
- **新增 CLI 测试**：`scripts/test-cli.ps1`，覆盖退出码 0/1/2/3；运行时错误包含缺失文件、数据 JSON 语法错误、Schema JSON 语法错误和报告写入失败。
- **语义边界**：`unique_by` 对象/数组当前使用 JSON 序列化文本作为去重键。本阶段不改变对象键顺序语义，后续需先定义结构相等规则再实施。
- **自动化验证结果**（Windows / MoonBit Native）：
  - `moon check`：通过。
  - `moon test`：20 passed，0 failed。
  - `moon build --target native`：成功。
  - `scripts/test-cli.ps1`：8 个场景全部通过，覆盖退出码 0（合法数据）、1（数据校验失败）、2（Schema 结构错误、CLI format 错误）、3（数据文件缺失、数据 JSON 语法错误、Schema JSON 语法错误、报告写入失败）。
  - PowerShell 脚本已针对 Windows PowerShell 5.1 的原生 stderr 行为修复，并在当前 Windows 环境实际运行通过。
- **状态**：阶段 D 核心回归测试、CLI 退出码自动化测试及 Native 构建均已由本地验证通过；PR #7 已合并。

## 2026-12-30：CLI 运行时错误处理（阶段 B）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-cli-runtime-errors`（基于阶段 A 合并后的分支）。
- **目标**：将文件读取、数据/Schema JSON 解析和报告写入失败从未定义的运行时退出行为统一为 CLI 退出码 `3`。
- **实施内容**：分别捕获数据文件读取、Schema 文件读取、JSON/JSONL 数据解析、Schema JSON 语法解析及报告文件写入错误；错误信息写入标准错误流并指出对应路径。
- **退出码边界**：成功为 `0`；数据校验失败为 `1`；用法错误或语法正确但结构无效的 Schema 为 `2`；文件 I/O 或 JSON/JSONL 语法解析失败为 `3`。
- **兼容性**：此前依赖 MoonBit 运行时默认错误退出行为的脚本，现在可依赖稳定的退出码 `3`。Schema JSON 语法解析错误与 Schema 结构校验错误明确区分。
- **自动化验证结果**：`moon check` 通过；`moon test` 为 12 passed、0 failed；`moon build --target native` 成功。
- **CLI 手动验证结果**：数据文件缺失、Schema 文件缺失、数据 JSON 解析失败、Schema JSON 语法解析失败、Schema 结构错误、报告写入失败及合法数据共 7 个场景，实际退出码均符合预期。
- **限制**：当前 CLI 错误输出提供失败阶段和路径，不输出底层运行时异常文本，以保持稳定且避免泄露本地文件系统细节。
- **状态**：阶段 B 已完成并合并，PR #5。

## 2026-12-30：严格 Schema 校验（阶段 A）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-schema-validation`。
- **问题**：此前 Schema 根节点、`fields` 缺失或类型错误、字段规则类型错误及未知规则属性可能被静默忽略；错误的规则值也可能不生效。
- **实施内容**：增加 `SchemaError::InvalidSchema(path, code, message)`；`validate()` 在处理记录前先执行 Schema 校验；严格检查根节点、必需的 `fields`、字段规则、支持的属性和值类型、数值/长度范围冲突，以及 `unique_by` 引用；CLI 将 Schema 错误输出到标准错误流并返回退出码 `2`。
- **兼容性**：这是有意的严格化变更。此前被静默忽略的非法 Schema 现在会抛出错误；嵌入式 API 调用方需要处理 `SchemaError`。
- **自动化验证结果**：`moon check` 通过，0 errors、0 warnings；`moon test` 为 12 passed、0 failed；`moon build --target native` 成功。
- **状态**：阶段 A 已完成并合并，PR #4。

## 2026-12-30：建立长期优化档案

- **范围**：仅新增 `docs/optimization/` 文档目录。
- **目的**：集中维护版本优化计划、长期问题清单和每轮优化记录。
- **代码变更**：无。
- **测试情况**：未运行测试；本次仅新增文档。
- **状态**：文档目录已建立。

## 2026-12-30：为 CLI 增加退出码约定

- **版本/分支**：v0.2.0 / `feat/v0.2.0-cli-exit-codes`。
- **问题**：原 CLI 在数据校验失败、未知命令和参数错误时只打印提示并正常返回，自动化脚本无法可靠区分成功与失败。
- **实施内容**：数据存在无效记录时退出码设为 `1`；命令或参数用法错误时退出码设为 `2`；成功和帮助/版本命令保持 `0`。参数错误与校验失败提示写入标准错误流。
- **验证结果**：`moon check` 通过（当时有 4 条非阻断 warning）；`moon test` 为 4 passed、0 failed；Native 构建成功；CLI 成功、校验失败、用法错误及帮助/版本场景手动验证符合预期。
- **相关 PR**：[PR #3：Define CLI exit codes for validation results](https://github.com/lixiaolongmao/DataGuard/pull/3)。
- **状态**：阶段已完成并合并，PR #3。
