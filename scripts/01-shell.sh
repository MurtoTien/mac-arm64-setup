#!/usr/bin/env bash
# 安装 Oh My Zsh 及其自定义插件（幂等，可重复执行）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_section "配置 Shell (Oh My Zsh + 自定义插件)"

ZSH_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH_DIR/custom}"

if [[ -d "$ZSH_DIR" ]]; then
  log_ok "Oh My Zsh 已安装，跳过"
else
  log_info "正在安装 Oh My Zsh..."
  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \"\$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\""
  else
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
      sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    log_ok "Oh My Zsh 安装完成"
  fi
fi

install_omz_plugin() {
  local name="$1"
  local repo="$2"
  local target="$ZSH_CUSTOM/plugins/$name"

  if [[ -d "$target" ]]; then
    log_ok "插件 $name 已存在，跳过"
  else
    log_info "正在安装插件: $name"
    run_cmd git clone --depth=1 "$repo" "$target"
    log_ok "插件 $name 安装完成"
  fi
}

install_omz_plugin "zsh-autosuggestions" "https://github.com/zsh-users/zsh-autosuggestions.git"
install_omz_plugin "zsh-syntax-highlighting" "https://github.com/zsh-users/zsh-syntax-highlighting.git"
