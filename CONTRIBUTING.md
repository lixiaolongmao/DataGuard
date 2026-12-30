# 贡献指南

感谢你愿意为 DataGuard 做出贡献！无论是报告问题、改进文档、补充测试还是提交代码，都欢迎参与。

## 开始之前

1. 阅读 [README](README.md)，了解当前版本能力和已知限制。
2. 查看 [开发路线图](docs/roadmap.md) 与 [后续改进清单](docs/optimization/future-improvements.md)，确认相关工作是否已有记录。
3. 对于较大的功能或 API 变化，建议先创建 Issue 讨论使用场景、范围和兼容性方案。

## 开发环境

项目使用 MoonBit 工具链，并以 Native 目标作为当前主要验证环境。准备好 MoonBit 工具链和平台所需的 Native 构建工具后，在仓库根目录运行：

```bash
moon check
moon test
moon build --target native
```

Windows PowerShell 环境还可以运行 CLI 集成测试：

```powershell
.\scripts\test-cli.ps1
```

提交前请确认命令针对当前工作分支执行，并检查工作区和补丁：

```bash
git status --short
git diff --check
```

## 代码设计约定

- 保持可复用的校验核心与 CLI、文件系统操作之间的职责分离。
- 核心校验和报告构建逻辑不应无故引入文件系统 I/O。
- 修改校验行为时，添加或更新覆盖正常情况、边界情况和错误输入的测试。
- 保持 Schema 属性、错误代码、报告字段和公开 API 文档一致。
- 新增公开 API 时，考虑是否需要更新生成接口、README 和使用指南。
- 不要将尚未实现的功能描述为当前已支持的能力。
- 对严格 Schema 校验、Unicode 长度语义或 CLI 退出码等行为变更，明确记录兼容性影响。

## 文档修改约定

文档应以实际实现为准：

- 面向使用者的功能、命令和限制更新到 README 或 [使用指南](docs/usage.md)。
- 模块职责和处理流程更新到 [项目架构](docs/architecture.md)。
- 版本功能和兼容性变化更新到 CHANGELOG。
- 计划状态和实施证据更新到 `docs/optimization/`。
- 示例命令应可在仓库根目录按说明执行；示例 Schema 应符合严格 Schema 规则。

## Pull Request

提交 PR 时，请尽量说明：

- **背景与目标**：解决什么问题，面向什么使用场景。
- **实现方案**：主要修改、设计取舍及影响范围。
- **验证方式**：执行了哪些命令，实际结果如何；未执行的检查也请说明。
- **文档更新**：是否同步更新 README、使用指南、CHANGELOG 或优化档案。
- **兼容性**：公开 API、Schema 语法、报告结构或 CLI 行为是否发生变化。

建议每个 PR 聚焦一个主题，便于审查和回滚。不要在 PR 描述中声称未实际执行的测试已经通过。

## 开源协议

向本项目提交贡献即表示，你同意所提交的贡献遵循项目采用的 Apache-2.0 开源协议。
