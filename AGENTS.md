# AGENTS.md

本文件是 `fandych/authenticator` 仓库级协作指南，适用于在本仓库工作的所有编码 Agent。开始改动前先阅读相关源码和测试；遵循本文件及目录中的更具体指引（如有）。

## 项目与技术架构

- 本项目是面向 HarmonyOS 手机和平板的原生 OTP 验证器，使用 ArkTS（`.ets`）、ArkUI、Hvigor 和 HarmonyOS SDK；不是 Android APK 项目。当前只有 `entry` 应用模块。
- `entry/src/main/ets/entryability/EntryAbility.ets` 处理应用生命周期和系统配置；`pages/Index.ets` 是主要 ArkUI 页面，`pages/Localization.ets` 提供系统语言识别和本地化辅助。
- `entry/src/main/ets/model/` 按职责拆分业务逻辑：`otp.ets` 定义验证器数据、校验、OTP 计算和 URI；`store.ets` 使用 HarmonyOS Preferences 保存本地数据与设置；`backup.ets` 处理备份加解密；`backupParser.ets` 解析兼容备份；`imports.ets` 转换外部备份；`migration.ets` 解析 Google Authenticator 迁移 URI；`iconcatalog.ets`、`iconpack.ets`、`iconresolver.ets` 管理图标。
- `entry/src/main/resources/base/` 和 `zh_Hans/` 保存英文及简体中文资源。`entry/src/test/` 是本地 Hypium 单元测试；`entry/src/ohosTest/` 是设备/模拟器测试。
- 业务数据保存在应用私有 Preferences 中。导出的 FUN 备份使用 Argon2id 和 AES-GCM 加密；本地 Preferences 没有额外的用户密码加密。不要将这两种数据保护边界混为一谈。

## 技术规范

- 延续 ArkTS/ArkUI 和 HarmonyOS 原生 API 的现有实现方式，优先使用 `@kit.*` 系统 Kit；保持类型明确，并按邻近代码的命名、格式与错误处理风格编写。
- UI、生命周期与平台交互留在相应页面/Ability；OTP、持久化、导入导出、迁移及图标转换逻辑放在 `model/`，避免把复杂业务逻辑堆进页面。
- 对持久化数据、URI、导入文件和备份输入进行验证；保持现有导入/恢复语义和格式兼容性。改动备份格式或密码学行为时，必须明确版本与兼容策略，并添加覆盖加解密、错误输入和往返恢复的测试。
- OTP 密钥、PIN、备份密码、明文备份及导入文件内容均为敏感数据：不得写入日志、错误消息、测试输出或提交到仓库。错误应可诊断但不暴露密钥材料；处理敏感字节缓冲区时，沿用现有清零模式。
- 不得降低现有密码学强度、移除能力检查，或使用非密码学安全随机数生成器生成密钥/IV。新增系统能力调用前检查目标 SDK/API 与设备能力；不要为离线 OTP 功能擅自添加网络权限。
- 用户可见文案要同时维护英文 `base` 与简体中文 `zh_Hans` 资源，并检查 `Localization` 相关测试。新增或变更 ArkTS 代码需符合 `code-linter.json5` 中的 TypeScript、性能和安全规则。
- 仅在确有需要时调整依赖，并同步 OHPM 清单/锁文件；优先复用现有 HarmonyOS API 和依赖。不要提交生成物、个人签名配置、证书、密钥库或任何凭据。

## 验收要求

根据改动范围运行检查；不能执行的设备测试应明确说明，不得将其描述为已通过。

1. 变更可编译为 HarmonyOS HAP。按本地 DevEco Studio 安装位置设置 SDK 环境后运行：

   ```powershell
   $env:DEVECO_SDK_HOME = 'C:\Program Files\Huawei\DevEco Studio\sdk'
   & 'C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat' assembleHap
   ```

2. 涉及业务逻辑时，至少编译本地 Hypium 单元测试目标：

   ```powershell
   & 'C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat' --mode module -p module=entry@default -p product=default -p isLocalTest=true -p unitTestMode=true UnitTestBuild
   ```

3. 涉及平台生命周期、资源、本地化或设备 API 的行为改动时，在可用的 HarmonyOS 模拟器/设备上构建并运行 `ohosTest`。安装与运行命令见 [`README.md`](README.md) 的“Build and tests”。
4. 对新增或修改的业务行为补充有意义的回归测试；密码学、导入、迁移及 OTP 改动应覆盖成功路径和关键无效输入/边界条件。
5. 检查最终差异仅包含预期源码/文档/测试；不得包含签名材料、密钥、真实账户数据或构建产物。

## 官方文档

- [HarmonyOS Developer Documentation 索引（llms.txt）](https://developer.huawei.com/config/llms.txt)：官方文档索引及专题入口。
- [架构指南](https://developer.huawei.com/consumer/cn/llms/docs-architecture.txt)：应用架构、模块化与生命周期。
- [UI 开发](https://developer.huawei.com/consumer/cn/llms/docs-ui-dev.txt)：ArkUI、布局、组件和界面适配。
- [API 参考](https://developer.huawei.com/consumer/cn/llms/docs-references.txt)：HarmonyOS Kit/API 定义与示例。
- [DevEco Studio](https://developer.huawei.com/consumer/cn/llms/docs-deveco-studio.txt)：环境、构建、调试和工具使用。
- [测试](https://developer.huawei.com/consumer/cn/llms/docs-testing.txt)：单元测试、UI 测试与自动化。
- [应用安全](https://developer.huawei.com/consumer/cn/llms/docs-app-security.txt)：权限、隐私和数据保护。
- [应用质量](https://developer.huawei.com/consumer/cn/llms/docs-app-quality.txt)：性能、稳定性、兼容性与发布质量。

本仓库的功能范围、构建方式、测试设备要求和已知限制以 [`README.md`](README.md) 及实际配置为准；遇到 HarmonyOS API 版本差异时，查阅适配目标 SDK 的官方文档，不要凭其他平台经验推断。
