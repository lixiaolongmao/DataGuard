# DataGuard v0.2.0 发布准备审查

## 审查目的

核对 v0.2.0 已合并实现、项目对外说明、版本变更记录和包元数据，确保正式发布前的信息准确，不将计划功能误报为已交付能力。

## 审查范围

- 根目录 `README.md`
- 根目录 `CHANGELOG.md`
- 根目录 `moon.mod`
- `docs/optimization/README.md`
- `docs/optimization/v0.2.0.md`
- `docs/optimization/optimization-log.md`
- 已合并的阶段 A–D：PR #3 至 PR #7

## 审查结论与本轮修订

### README

- 增加 v0.2.0 当前版本状态，并明确仍处于发布准备阶段。
- 按实际交付整理严格 Schema 校验、CLI 退出码 0/1/2/3、文件/解析错误处理、UTF-8 BOM、JSONL 物理行号和 Unicode 码点长度语义。
- 补充带行号 API 的介绍和 Windows PowerShell CLI 集成测试命令。
- 保留 JSONL 非流式、未实现 CSV/嵌套路径/正则/自定义 null 策略等限制。

### CHANGELOG

- 将已完成的阶段 A–D 变更从 `[Unreleased]` 归档至 `[0.2.0]`。
- 按新增、变更、兼容性说明和验证分类。
- 保留空的 `[Unreleased]` 区域，供后续开发使用。
- 兼容性说明明确指出严格 Schema 校验和 Unicode 长度语义的变化。

### 版本元数据

- 将 `moon.mod` 的 package version 从 `0.1.0` 更新为 `0.2.0`。
- 该修改只对齐项目包元数据，不表示 Git Tag 或 GitHub Release 已创建。

### 优化档案

- 将阶段 D 的 PR 状态修正为已合并。
- 汇总阶段 A–D 已交付内容和测试证据。
- 将未纳入 v0.2.0 的功能保留为后续候选任务。
- 在优化日志中分别记录版本说明整理与发布一致性审查过程。

## 已有验证证据

以下为阶段 D 已完成的本地验证记录，并非本次文档修改后重新执行的结果：

- Windows / MoonBit Native：`moon check` 通过。
- `moon test`：20 passed，0 failed。
- `moon build --target native`：成功。
- `scripts/test-cli.ps1`：8 个 CLI 场景全部通过，覆盖退出码 0、1、2、3。
- PowerShell 5.1 stderr 兼容性已实际验证。

## 发布边界与待办

- 本轮只整理文档和 package version 元数据，不修改 MoonBit 实现。
- 当前分支 PR 尚待审查和合并。
- 合并后仍建议在干净的 `main` 上重新运行 `moon check`、`moon test`、`moon build --target native` 和 `scripts/test-cli.ps1`。
- Git Tag `v0.2.0` 与 GitHub Release 尚未创建；需由维护者在审查通过后另行决定。
