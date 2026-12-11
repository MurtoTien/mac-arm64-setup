#!/usr/bin/env bash
# ==============================================================================
# mac-arm64-setup — Apple Silicon (arm64) Mac 自动化初始化入口脚本
#
# 安装顺序设计：
#   Stage 0 (前置)  : Xcode Command Line Tools + Homebrew
#   Stage 1 (核心)  : 高优先级核心 CLI/运行时/终端/浏览器/VS Code + Shell + Dotfiles
#   Stage 2 (轻量)  : 体积适中的常用开发与日常软件 + VS Code 插件 + macOS 偏好
#   Stage 3 (重型)  : 体积大/依赖多的软件（MySQL 8.4 / CocoaPods / IntelliJ IDEA）
#   Stage 4 (可选)  : Xcode（十几 GB，仅在传入 --with-xcode 时自动通过 mas 安装）
# ==============================================================================

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$REPO_ROOT/scripts/lib.sh"

STAGE="all"
WITH_XCODE=0
SKIP_HEAVY=0
SKIP_MACOS=0

usage() {
  cat <<'EOF'
用法: ./install.sh [选项]

选项:
  --stage <name>   仅执行指定阶段，可选值：
                     all      完整流程（默认，按 P1 -> P2 -> P3 顺序执行）
                     core     仅 P1 核心基础（核心 Brewfile + Shell + Dotfiles + 运行时）
                     apps     仅 P2 轻量常用应用（常用 Brewfile + VS Code 插件）
                     heavy    仅 P3 重型/耗时软件（MySQL / CocoaPods / IntelliJ IDEA）
                     dotfiles 仅部署 dotfiles 软链接
                     macos    仅应用 macOS 系统偏好设置
                     xcode    仅通过 mas 安装 Xcode（需先登录 App Store）
  --with-xcode     在 all 模式下，于最后自动通过 mas 安装 Xcode（体积十几 GB）
  --skip-heavy     在 all 模式下，跳过 P3 重型软件（可稍后单独 --stage heavy 安装）
  --skip-macos     在 all 模式下，跳过 macOS 系统偏好设置
  --dry-run        预览模式：仅打印将执行的命令，不做实际修改
  -h, --help       显示帮助信息

示例:
  ./install.sh --dry-run                 # 预检执行计划
  ./install.sh                           # 按优先级依次安装 P1 -> P2 -> P3（不含 Xcode）
  ./install.sh --skip-heavy              # 先装核心与轻量软件，立刻开始干活
  ./install.sh --stage heavy             # 稍后补装 IntelliJ IDEA / MySQL / CocoaPods
  ./install.sh --stage xcode             # 单独安装 Xcode
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --stage)
      if [[ $# -lt 2 ]]; then
        log_err "--stage 需要一个参数"
        exit 1
      fi
      STAGE="$2"
      shift 2
      ;;
    --with-xcode)
      WITH_XCODE=1
      shift
      ;;
    --skip-heavy)
      SKIP_HEAVY=1
      shift
      ;;
    --skip-macos)
      SKIP_MACOS=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      log_err "未知选项: $1"
      usage
      exit 1
      ;;
  esac
done

export DRY_RUN

check_macos() {
  if [[ "$(uname -s)" != "Darwin" ]]; then
    log_err "本脚本仅适用于 macOS。"
    exit 1
  fi
}

ensure_clt() {
  log_section "Stage 0: 检查前置依赖 (Command Line Tools + Homebrew)"
  if xcode-select -p >/dev/null 2>&1; then
    log_ok "Xcode Command Line Tools 已安装: $(xcode-select -p)"
  else
    log_warn "未检测到 Xcode Command Line Tools，正在触发系统安装弹窗..."
    run_cmd xcode-select --install
    log_warn "请在弹出的系统窗口中完成 Command Line Tools 安装后，重新运行 ./install.sh"
    [[ "$DRY_RUN" == "1" ]] || exit 1
  fi

  if [[ -n "${http_proxy:-}${https_proxy:-}${HTTP_PROXY:-}${HTTPS_PROXY:-}${all_proxy:-}${ALL_PROXY:-}" ]]; then
    log_info "检测到终端代理环境变量，安装过程将自动沿用当前代理。"
  else
    log_info "未检测到终端代理环境变量（如需走 Clash Verge 代理，可先导出 http_proxy / https_proxy）。"
  fi

  ensure_homebrew
}

stage_core() {
  ensure_clt
  run_brewfile "$REPO_ROOT/brew/01-core.Brewfile" "Stage 1 (P1): 安装高优先级核心工具与运行时"
  bash "$REPO_ROOT/scripts/01-shell.sh"
  bash "$REPO_ROOT/scripts/03-dotfiles.sh"
  bash "$REPO_ROOT/scripts/02-runtimes.sh"
  log_ok "Stage 1 (P1) 完成：终端、Shell、Git、VS Code 及 Java/Node/Python 核心环境已就绪！"
}

stage_apps() {
  ensure_homebrew
  run_brewfile "$REPO_ROOT/brew/02-dev-apps.Brewfile" "Stage 2 (P2): 安装轻量常用开发与日常软件"
  bash "$REPO_ROOT/scripts/04-vscode.sh"
}

stage_heavy() {
  ensure_homebrew
  run_brewfile "$REPO_ROOT/brew/03-heavy.Brewfile" "Stage 3 (P3): 安装大体积/多依赖软件 (MySQL / CocoaPods / IntelliJ IDEA)"
  log_info "提示：如需将 MySQL 8.4 设为开机后台服务，可运行: brew services start mysql@8.4"
}

stage_xcode() {
  ensure_homebrew
  log_section "Stage 4 (可选/最大体积): 通过 mas 安装 Xcode"
  if [[ -d "/Applications/Xcode.app" ]]; then
    log_ok "Xcode 已安装，跳过"
    return 0
  fi

  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} mas install 497799835  # Xcode"
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} sudo xcodebuild -license accept"
    return 0
  fi

  if ! command -v mas >/dev/null 2>&1; then
    log_info "正在安装 mas..."
    brew install mas
  fi

  log_info "开始从 Mac App Store 下载并安装 Xcode（体积较大，请耐心等待，确保已登录 App Store）..."
  mas install 497799835
  log_info "请执行 sudo xcodebuild -license accept 以接受 Xcode 许可协议。"
  log_ok "Xcode 安装完成"
}

main() {
  check_macos

  if [[ "$DRY_RUN" == "1" ]]; then
    log_warn "当前处于 --dry-run 预览模式，不会对系统做任何实际改动。"
  fi

  case "$STAGE" in
    all)
      stage_core
      stage_apps
      if [[ "$SKIP_MACOS" == "0" ]]; then
        bash "$REPO_ROOT/scripts/05-macos-defaults.sh"
      else
        log_info "已按 --skip-macos 跳过 macOS 系统偏好设置"
      fi
      if [[ "$SKIP_HEAVY" == "0" ]]; then
        stage_heavy
      else
        log_info "已按 --skip-heavy 跳过 P3 重型软件（稍后可运行 ./install.sh --stage heavy 补装）"
      fi
      if [[ "$WITH_XCODE" == "1" ]]; then
        stage_xcode
      else
        log_info "Xcode 体积较大默认跳过；需要时可运行: ./install.sh --stage xcode"
      fi
      ;;
    core)
      stage_core
      ;;
    apps)
      stage_apps
      ;;
    heavy)
      stage_heavy
      ;;
    dotfiles)
      bash "$REPO_ROOT/scripts/03-dotfiles.sh"
      ;;
    macos)
      bash "$REPO_ROOT/scripts/05-macos-defaults.sh"
      ;;
    xcode)
      stage_xcode
      ;;
    *)
      log_err "不支持的阶段: $STAGE"
      usage
      exit 1
      ;;
  esac

  echo ""
  log_ok "全部所选任务执行完毕！建议重启终端（或打开 iTerm2）使新环境完全生效。"
}

main "$@"
