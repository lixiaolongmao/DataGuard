# 优化日志

本文按时间倒序记录 DataGuard 的优化工作。每条记录应区分计划、实际改动和验证证据。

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
  - 使用临时 JSONL 文件验证一条符合 schema 的记录：`total=1`、`valid=1`、`invalid=0`、`issues=[])，`$LASTEXITCODE` 为 `0`；临时文件随后已删除。
  - `git diff --check origin/main...HEAD`：通过；`git status --short`：工作区干净。
- **兼容性与已知限制**：CLI 自动化行为由原先校验失败时正常返回改为标准非零退出码；依赖旧行为的脚本需调整。当前测试验证了成功、校验失败和用法错误的退出码；文件读取失败、JSON 解析失败等运行时错误未在本轮单独验证。
- **相关提交/PR**：[PR #3：Define CLI exit codes for validation results](https://github.com/lixiaolongmao/DataGuard/pull/3)，提交 `368f0fb`。
- **状态**：本地检查、测试、Native 构建及上述 CLI 场景验证均已完成，等待 PR 审查与合并。
