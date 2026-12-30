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
- **状态**：阶段 C 实现、自动化测试、Native 构建及上述 CLI 手动验证均已完成；PR #6 等待审查和合并。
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
- **状态**：阶段 D 核心回归测试、CLI 退出码自动化测试及 Native 构建均已由本地验证通过；PR #7 等待最终审查与合并。

# 优化日志

本文按时间倒序记录 DataGuard 的优化工作。每条记录应区分计划、实际改动和验证证据。

## 2026-12-30：CLI 运行时错误处理（阶段 B）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-cli-runtime-errors`（基于阶段 A 分支）。
- **目标**：将文件读取、数据/Schema JSON 解析和报告写入失败从未定义的运行时退出行为统一为 CLI 退出码 `3`。
- **实施内容**：分别捕获数据文件读取、Schema 文件读取、JSON/JSONL 数据解析、Schema JSON 语法解析及报告文件写入错误；错误信息写入标准错误流并指出对应路径。
- **退出码边界**：成功为 `0`；数据校验失败为 `1`；用法错误或语法正确但结构无效的 Schema 为 `2`；文件 I/O 或 JSON/JSONL 语法解析失败为 `3`。
- **兼容性**：此前依赖 MoonBit 运行时默认错误退出行为的脚本，现在可依赖稳定的退出码 `3`。Schema JSON 语法解析错误与 Schema 结构校验错误明确区分。
- **自动化验证结果**：
  - `moon check`：通过。
  - `moon test`：12 passed，0 failed。
  - `moon build --target native`：成功，生成 Native 可执行文件。
- **CLI 手动验证结果**（PowerShell，临时测试文件位于系统临时目录）：
  - 数据文件不存在：退出码 `3`。
  - Schema 文件不存在：退出码 `3`。
  - 数据 JSON 解析失败：退出码 `3`。
  - Schema JSON 语法解析失败：退出码 `3`。
  - Schema 结构错误：输出 `$.unexpected [unknown_schema_property]`，退出码 `2`。
  - 报告输出目标为目录、写入失败：退出码 `3`。
  - 合法 Schema + 合法数据：报告显示 1 条有效记录，退出码 `0`。
  - 上述 7 个 CLI 场景的实际退出码均与预期一致。
- **验证状态**：本地自动化检查、测试、Native 构建及上述 CLI 手动场景全部通过。
- **限制**：当前 CLI 错误输出提供失败阶段和路径，不输出底层运行时异常文本，以保持稳定且避免泄露本地文件系统细节。

## 2026-12-30：严格 Schema 校验（阶段 A）

- **版本/分支**：v0.2.0 / `feat/v0.2.0-schema-validation`（基于 CLI 退出码分支）。
- **问题**：此前 Schema 根节点、`fields` 缺失或类型错误、字段规则类型错误及未知规则属性可能被静默忽略；错误的规则值也可能不生效。
- **实施内容**：增加 `SchemaError::InvalidSchema(path, code, message)`；`validate()` 在处理记录前先执行 Schema 校验；严格检查根节点、必需的 `fields`、字段规则、支持的属性和值类型、数值/长度范围冲突，以及 `unique_by` 引用；CLI 将 Schema 错误输出到标准错误流并返回退出码 `2`。
- **兼容性**：这是有意的严格化变更。此前被静默忽略的非法 Schema 现在会抛出错误；嵌入式 API 调用方需要处理 `SchemaError`。
- **涉及文件**：`dataguard.mbt`、`dataguard_test.mbt`、`cmd/main/main.mbt`、`pkg.generated.mbti`、`README.md`、`CHANGELOG.md` 和优化档案。
- **本地验证环境**：Windows PowerShell；MoonBit `0.1.20261218 (6ec65ea 2026-12-18)`；Native target。
- **自动化验证结果**：
  - `moon check`：通过，0 errors、0 warnings。
  - `moon test`：12 passed，0 failed。
  - `moon build --target native`：成功，生成 Native 可执行文件。
- **CLI 手动验证结果**（临时测试文件位于系统临时目录，未修改项目示例）：
  - Schema 顶层包含未知属性：输出路径和稳定错误码，退出码 `2`。
  - 字段规则包含未知属性：输出路径和稳定错误码，退出码 `2`。
  - 合法 Schema + 合法数据：报告为 1 条有效记录，退出码 `0`。
  - 合法 Schema + 无效数据：报告为 1 条无效记录，退出码 `1`。
  - CLI 的成功、数据校验失败和 Schema/用法错误三类退出状态均已手动验证；这些 CLI 场景尚未全部纳入自动化测试。
- **Git 状态**：阶段 A 分支已推送；本地与远端提交同步，工作区干净。
- **尚未覆盖**：本轮没有新增 CLI 专项自动化测试；文件读取失败、JSON 解析失败和报告写入失败等运行时错误不属于本阶段 Schema 错误处理范围，尚未在本轮单独验证。
- **状态**：实现、自动化检查、测试、Native 构建及上述 CLI 手动场景验证均已完成；等待阶段 A 最终审查和后续 PR 流程。

## 2026-12-30：建立长期优化档案

- **范围**：仅新增 `docs/optimization/` 文档目录。
- **目的**：集中维护版本优化计划、长期问题清单和每轮优化记录。
- **代码变更**：无。
- **测试情况**：未运行测试；本次仅新增文档。
- **状态**：文档目录已建立；后续优化任务尚待逐项评估和实施。

## 2026-12-30：为 CLI 增加退出码约定

- **版本/分支**：v0.2.0 / `feat/v0.2.0-cli-exit-codes`
- **问题**：原 CLI 在数据校验失败、未知命令和参数错误时只打印提示并正常返回，自动化脚本无法可靠区分成功与失败。
- **实施内容**：数据存在无效记录时退出码设为 `1`；命令或参数用法错误时退出码设为 `2`；成功和帮助/版本命令保持 `0`。参数错误与校验失败提示写入标准错误流。
- **涉及文件**：`cmd/main/main.mbt`、`cmd/main/moon.pkg`、`README.md`、`CHANGELOG.md`。
- **验证命令与结果**：
  - `moon check`：0 errors，4 warnings。警告均为测试文件中包内函数未显式使用 `@dataguard.` 限定，不影响检查通过。
  - `moon test`：4 passed，0 failed。
  - `moon build --target native`：成功，生成 Native 可执行文件。
  - `moon run cmd/main -- check examples/users.jsonl examples/schema.json`：报告显示 3 条无效记录，PowerShell `$LASTEXITCODE` 为 `1`。
  - `moon run cmd/main -- wrong-command`：`$LASTEXITCODE` 为 `2`。
  - `moon run cmd/main -- --help` 与 `moon run cmd/main -- --version`：均返回 `0`。
  - 使用临时 JSONL 文件验证一条符合 schema 的记录：`total=1`、`valid=1`、`invalid=0`、`issues=[]`，`$LASTEXITCODE` 为 `0`；临时文件随后已删除。
  - `git diff --check origin/main...HEAD`：通过；`git status --short`：工作区干净。
- **兼容性与已知限制**：CLI 自动化行为由原先校验失败时正常返回改为标准非零退出码；依赖旧行为的脚本需调整。当前测试验证了成功、校验失败和用法错误的退出码；文件读取失败、JSON 解析失败等运行时错误未在本轮单独验证。
- **相关提交/PR**：[PR #3：Define CLI exit codes for validation results](https://github.com/lixiaolongmao/DataGuard/pull/3)，提交 `368f0fb`。
- **状态**：本地检查、测试、Native 构建及上述 CLI 场景验证均已完成，等待 PR 审查与合并。
