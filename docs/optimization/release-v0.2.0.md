# DataGuard v0.2.0 发布审查与结果记录

## 记录目的

归档 v0.2.0 正式发布前的一致性检查，以及最终 Tag 和 GitHub Release 的创建结果。本文是历史发布记录；其中“发布前检查”描述当时的审查范围，最终状态以本文“发布结果”为准。

## 审查范围

- 根目录 README、CHANGELOG、CONTRIBUTING。
- 根目录 `moon.mod` 版本元数据。
- `docs/optimization/` 中的版本计划和过程记录。
- 已合并的阶段 A–D：PR #3 至 PR #7。
- 发布准备文档 PR #8。

## 发布前检查结论

### 功能说明与 CHANGELOG

- 对照阶段 A–D 的已合并实现，整理严格 Schema 校验、CLI 退出码 0 / 1 / 2 / 3、文件与解析错误处理、UTF-8 BOM、JSONL 物理行号、Unicode 码点长度和带行号 API。
- 将 v0.2.0 已完成变更归档至 CHANGELOG 的 `[0.2.0]` 区域，并保留 `[Unreleased]` 供后续开发使用。
- 保留正则、CSV、嵌套字段路径、流式处理和自动化 CI 等尚未实现的范围说明。

### 版本元数据与文档

- `moon.mod` package version 更新为 `0.2.0`。
- README、CHANGELOG、优化计划和版本档案统一记录 v0.2.0 的交付范围。
- 发布准备文档 PR #8 已合并。

## 发布前验证证据

在 Windows / MoonBit Native 环境中完成：

- `moon check`：通过。
- `moon test`：20 passed，0 failed。
- `moon build --target native`：成功。
- `scripts/test-cli.ps1`：8 个 CLI 场景全部通过，覆盖退出码 0、1、2、3。
- `git diff --check`：通过；发布前工作区干净。

这些结果是发布前验证记录；后续纯文档修订不应被误读为重新执行了 MoonBit 测试。

## 发布结果

- Git Tag：`v0.2.0`，已创建并推送至远端。
- Tag 指向提交：`e066cbb2627f5c226bf024baa3d6484aaae39216`。
- GitHub Release：**DataGuard v0.2.0**，已正式发布。
- Release 状态：非预发布版本，并标记为最新 Release。
- Release 地址：[https://github.com/lixiaolongmao/DataGuard/releases/tag/v0.2.0](https://github.com/lixiaolongmao/DataGuard/releases/tag/v0.2.0)。

## 后续维护约定

- 面向使用者的当前能力以根目录 README 和[使用指南](../usage.md)为准。
- 版本变更以根目录 CHANGELOG 为准。
- 未承诺版本的候选方向维护在 [future-improvements.md](future-improvements.md)。
- 后续文档和实现变更应记录实际验证结果，不追溯性地声称历史测试覆盖了新改动。
