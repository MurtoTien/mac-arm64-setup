#!/usr/bin/env bash
# 常用 macOS 系统偏好设置（开发者友好配置，可按个人习惯增删）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_section "应用 macOS 系统偏好设置"

# --- Finder ---
# 显示所有文件扩展名
run_cmd defaults write NSGlobalDomain AppleShowAllExtensions -bool true
# 显示路径栏与状态栏
run_cmd defaults write com.apple.finder ShowPathbar -bool true
run_cmd defaults write com.apple.finder ShowStatusBar -bool true
# 文件夹优先排在最前
run_cmd defaults write com.apple.finder _FXSortFoldersFirst -bool true
# 搜索默认从当前文件夹开始
run_cmd defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"
# 禁止在网络卷和 USB 卷生成 .DS_Store
run_cmd defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
run_cmd defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# --- 键盘与输入 ---
# 加快按键重复速度，缩短重复延迟（写代码移动光标更顺手）
run_cmd defaults write NSGlobalDomain KeyRepeat -int 2
run_cmd defaults write NSGlobalDomain InitialKeyRepeat -int 15
# 关闭自动首字母大写、自动纠错与智能引号（避免写代码/文档被误改）
run_cmd defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
run_cmd defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# --- 截屏 ---
# 将截屏保存到 ~/Pictures/Screenshots，保持桌面整洁
SCREENSHOT_DIR="$HOME/Pictures/Screenshots"
run_cmd mkdir -p "$SCREENSHOT_DIR"
run_cmd defaults write com.apple.screencapture location -string "$SCREENSHOT_DIR"
run_cmd defaults write com.apple.screencapture type -string "png"

# --- 重启受影响的系统进程使配置立即生效 ---
if [[ "$DRY_RUN" != "1" ]]; then
  killall Finder >/dev/null 2>&1 || true
  killall SystemUIServer >/dev/null 2>&1 || true
fi

log_ok "macOS 系统偏好设置完成（部分键盘设置可能需要重新登录后完全生效）"
