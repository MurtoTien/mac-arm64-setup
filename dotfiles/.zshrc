# ==============================================================================
# Zsh 配置（由 mac-arm64-setup 仓库统一托管）
# 私有配置 / Token / 本机专属环境变量请写入 ~/.zshrc.local（不入 Git）
# ==============================================================================

# Homebrew 环境初始化（兼容 Apple Silicon 与 Intel）
if [[ -x "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="agnoster"

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

# 用户级 CLI（uv 管理的 Python、agy 等）
export PATH="$HOME/.local/bin:$PATH"

# Java (Temurin 21)
if /usr/libexec/java_home -v 21 >/dev/null 2>&1; then
  export JAVA_HOME="$(/usr/libexec/java_home -v 21)"
  export PATH="$JAVA_HOME/bin:$PATH"
fi

# MySQL 8.4 (keg-only，需要手动加入 PATH)
if [[ -d "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/mysql@8.4/bin" ]]; then
  export PATH="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/mysql@8.4/bin:$PATH"
fi

# NVM (Node.js 版本管理)
export NVM_DIR="$HOME/.nvm"
if [[ -s "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh" ]]; then
  source "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh"
elif [[ -s "$NVM_DIR/nvm.sh" ]]; then
  source "$NVM_DIR/nvm.sh"
fi
if [[ -s "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/etc/bash_completion.d/nvm" ]]; then
  source "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/etc/bash_completion.d/nvm"
fi

# 加载本机私有配置（如 API Key、公司内网代理、自定义 alias）
if [[ -f "$HOME/.zshrc.local" ]]; then
  source "$HOME/.zshrc.local"
fi
