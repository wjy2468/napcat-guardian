# 贡献指南（CONTRIBUTING）

感谢关注 **NapCat Guardian**。本项目是一套面向 Windows 的 QQ 机器人（NapCat + AstrBot）保活守护方案，
欢迎提交问题、改进建议与代码。

## 提交问题

- 使用 issue 描述：**环境**（Windows 版本、PowerShell 版本、NapCat / AstrBot 版本、QQ 版本）、**复现步骤**、
  **期望结果与实际结果**、**相关日志片段**（`guardian.log`、`kick.log`、AstrBot 控制台日志）。
- 日志请先脱敏：删除 QQ 号、WebUI token、隧道域名、邮箱与授权码等信息。
- 安全问题请**不要**公开提交，按 [SECURITY.md](SECURITY.md) 中的私密渠道报告。

## 提交代码

1. Fork 仓库并新建短分支（例如 `fix/qr-refresh-guard`）。
2. 改动范围约定：
   - 运行脚本 → `scripts/runtime/`
   - 安装脚本 → `scripts/install/`
   - 工具与校验 → `scripts/ops/`、`scripts/research/`
   - 配置模板 → `config/`（只放占位值）
   - 文档 → `docs/`、`README.md`
3. 提交前跑完三项验证，并在 PR 中贴上输出：

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\ops\validate-repo.ps1
   powershell -ExecutionPolicy Bypass -File scripts\runtime\guardian.ps1 -SelfTest
   powershell -ExecutionPolicy Bypass -File scripts\research\recovery-sim.ps1
   ```

4. 提交信息采用 `type(scope): 说明`，一个提交只做一件事：

   ```
   fix(guardian): 修复扫码等待期间被误判为掉线
   docs(readme): 补充三信号判定说明
   ```

5. PR 描述写清：**问题**、**改动**、**验证结果**、**是否需要重新扫码**。

## 代码约定

- 兼容 **Windows PowerShell 5.1**：不要使用 `??`、三元运算符、`-Parallel`、`ForEach-Object -Parallel`。
- `.ps1` / `.py` 文件保存为 **UTF-8 with BOM**，否则 5.1 会按 GBK 解析导致中文乱码或语法错误。
- 不写死个人数据：QQ 号、token、邮箱、授权码一律外置到 `guardian.config.json`；`*.example.json` 只放占位值
  （如 `YOUR_BOT_QQ`、`CHANGE_ME`）。
- 不假设 QQ 版本：默认适配的 QQ NT 版本以 `README.md` 为准，不要引入"自动升级 QQ"的行为。
- 不要使用 `taskkill /f /im QQ.exe` 这类宽泛击杀，应按进程树精确结束（参考 `Get-NapCatOwnedPids`）。
- 不要修改或重启 3080 端口上的 DSH Web GUI（会话本身运行在其上）。

## 文档与版本

- 行为变更需同步更新 `docs/更新日志.md` 与相关文档（`docs/安装部署.md`、`docs/常见问题.md`、`docs/前端控制台.md`）。
- 数值类描述请给出**口径与截止时间**，避免"永远在线""完全无人值守"等无法验证的表述。

## 许可证

提交代码即表示同意以本仓库的 **MIT** 许可证发布。
