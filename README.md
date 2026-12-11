# mac-arm64-setup

面向 Apple Silicon (arm64) Mac 的开发环境自动化初始化仓库，用于在新 Mac 到手后快速、可重复地还原整套开发环境与个人配置。

## 设计原则

1. **按优先级与耗时分层安装**
   - **Stage 1（高优先级核心）**：终端、字体、浏览器、VS Code、Shell（Oh My Zsh + 插件）、Dotfiles、Java / Node / Python 运行时。跑完即可立刻开工。
   - **Stage 2（轻量常用开发工具）**：Sourcetree、DBeaver、Obsidian、ChatGPT、VS Code 扩展、macOS 系统偏好设置。
   - **Stage 3（大体积/多依赖软件）**：MySQL 8.4、CocoaPods、IntelliJ IDEA（付费版）。
   - **Stage 4（最大体积，按需可选）**：Xcode（十几 GB，默认跳过，传入 `--with-xcode` 或单独运行 `--stage xcode` 时再装）。
2. **版本分层策略**
   - **桌面软件与通用 CLI**：不锁死版本，默认安装最新稳定版。
   - **开发运行时与数据库**：在 `versions.env` 中固定主/次版本号（Java `21`、Node.js `24`、Python `3.12`、MySQL `8.4`），兼顾兼容性与安全补丁。
3. **安全与幂等**
   - 所有脚本支持重复执行，已安装项自动跳过。
   - 软链接部署 dotfiles 前会自动备份本机已有文件到 `~/.dotfiles_backup_<时间>/`。
   - **严禁将敏感信息提交到仓库**：仓库中的 `.gitconfig` 不含个人姓名和邮箱，安装时会自动引导交互录入到本机 `~/.gitconfig.local`；本机私密变量与 API Key 写入 `~/.zshrc.local`。

---

## 目录结构

```text
.
├── README.md                     # 本说明文档与换机 Checklist
├── install.sh                    # 一键安装总入口脚本
├── versions.env                  # 开发运行时主/次版本配置
├── brew/
│   ├── 01-core.Brewfile          # P1 高优先级核心工具与运行时
│   ├── 02-dev-apps.Brewfile      # P2 轻量常用开发与效率工具
│   └── 03-heavy.Brewfile         # P3 大体积/多依赖软件（MySQL / CocoaPods / IDEA）
├── config/
│   └── vscode-extensions.txt     # VS Code 扩展清单
├── dotfiles/
│   ├── .zshrc                    # Zsh + Oh My Zsh (agnoster) + 工具链环境
│   ├── .gitconfig                # Git 全局配置（含 Sourcetree diff/merge）
│   └── .gitignore_global         # Git 全局忽略文件
└── scripts/
    ├── lib.sh                    # 通用日志、DRY_RUN 与 Homebrew 辅助函数
    ├── 01-shell.sh               # Oh My Zsh + autosuggestions / syntax-highlighting
    ├── 02-runtimes.sh            # nvm (Node 24) + uv (Python 3.12) + Java 21 检查
    ├── 03-dotfiles.sh            # dotfiles 备份、软链接部署与 Git 身份交互录入
    ├── 04-vscode.sh              # VS Code 扩展批量安装
    └── 05-macos-defaults.sh      # macOS 常用系统偏好设置
```

---

## 换新电脑使用步骤

### 第 1 步：前置手动准备
1. 手动下载并安装 **Clash Verge**，导入订阅并开启代理。
2. 在终端开启代理（按你本机代理端口调整）：
   ```bash
   export https_proxy=http://127.0.0.1:7897 http_proxy=http://127.0.0.1:7897 all_proxy=socks5://127.0.0.1:7897
   ```
3. 如后续需要安装 Xcode，请先在 **App Store** 登录 Apple ID。

### 第 2 步：克隆仓库并预览（推荐先 Dry-Run）
```bash
git clone https://github.com/MurtoTien/mac-arm64-setup.git ~/mac-arm64-setup
cd ~/mac-arm64-setup

# 预览将要执行的完整计划（不会修改系统）
./install.sh --dry-run
```

### 第 3 步：执行自动化安装

**方式 A：标准全量安装（推荐，按 P1 → P2 → P3 顺序，默认不含 Xcode）**
```bash
./install.sh
```

**方式 B：着急开工（先装核心与轻量软件，跳过重型软件）**
```bash
./install.sh --skip-heavy
# 等有空时再补装 IntelliJ IDEA / MySQL / CocoaPods
./install.sh --stage heavy
```

**方式 C：单独在最后安装 Xcode（十几 GB）**
```bash
./install.sh --stage xcode
# 安装完成后接受许可协议：
sudo xcodebuild -license accept
```

---

## 常用命令速查

| 命令 | 说明 |
| :--- | :--- |
| `./install.sh --dry-run` | 仅打印执行计划，不做任何修改 |
| `./install.sh` | 执行 P1 核心 + P2 轻量应用 + macOS 偏好 + P3 重型软件（不含 Xcode） |
| `./install.sh --with-xcode` | 全量执行并在最后自动通过 `mas` 安装 Xcode |
| `./install.sh --skip-heavy` | 跳过 P3 重型软件（MySQL / CocoaPods / IDEA） |
| `./install.sh --skip-macos` | 跳过 macOS 系统偏好修改 |
| `./install.sh --stage core` | 仅运行 P1 核心基础（核心 Brewfile + Shell + Dotfiles + 运行时） |
| `./install.sh --stage apps` | 仅运行 P2 轻量常用应用 + VS Code 插件 |
| `./install.sh --stage heavy` | 仅运行 P3 重型软件 |
| `./install.sh --stage dotfiles` | 仅重新同步 dotfiles 软链接 |
| `./install.sh --stage macos` | 仅应用 macOS 系统偏好设置 |
| `./install.sh --stage xcode` | 仅安装 Xcode |

---

## 换机收尾 Checklist（需少量手动操作）

自动化脚本跑完后，仅需做以下几步收尾即可达到 100% 还原：

- [ ] **终端字体**：打开 `iTerm2` → `Settings` → `Profiles` → `Text` → `Font`，选择 `MesloLGS Nerd Font`（让 `agnoster` 主题箭头图标正常显示）。
- [ ] **恢复 SSH 密钥**：将备份好的 `~/.ssh/id_ed25519` 与 `id_ed25519.pub` 放入 `~/.ssh/`，并修复权限：
  ```bash
  chmod 700 ~/.ssh && chmod 600 ~/.ssh/id_ed25519 && chmod 644 ~/.ssh/id_ed25519.pub
  ```
- [ ] **登录账号同步**：
  - IntelliJ IDEA（登录 JetBrains 账号激活 Ultimate 授权并开启 Settings Sync）
  - Visual Studio Code（开启 Settings Sync）
  - Obsidian（登录同步或关联笔记库）
  - Chrome / Sourcetree / ChatGPT
- [ ] **按需手动安装（日常软件与非 Homebrew 应用）**：
  - `Antigravity`（及 `agy` CLI）
  - `WeChat`（以及 QQ 音乐、腾讯视频、网易有道翻译、KuroCat 等日常/按需软件）
- [ ] **按需启动 MySQL 8.4 服务**：
  ```bash
  brew services start mysql@8.4
  ```
- [ ] **配置本机私密变量（可选）**：
  - 如需添加 API Key 或代理快捷别名，新建 `~/.zshrc.local`（`.zshrc` 会自动加载，且不会被 Git 追踪）。
  - Git 的 `user.name` 和 `user.email` 在执行 `./install.sh`（或 `./install.sh --stage dotfiles`）时已自动引导录入至 `~/.gitconfig.local`；如需免交互，也可提前导出 `GIT_USER_NAME` 和 `GIT_USER_EMAIL`。

---

## 日常维护建议

这套方案能否长期好用，关键在于**平时顺手维护**：
1. 新装了觉得长期有用的软件 → 顺手加一行到对应的 `brew/01-core.Brewfile` / `02-dev-apps.Brewfile` / `03-heavy.Brewfile`。
2. 调整了 `.zshrc` 或 `.gitconfig` → 由于已采用软链接，直接在 `$HOME` 修改就会自动反映到仓库里，`git commit && git push` 即可。
3. 新装了常用 VS Code 插件 → 追加其扩展 ID 到 `config/vscode-extensions.txt`。
4. 升级了常用语言主版本 → 更新 `versions.env`（以及对应的 `Brewfile`）。
