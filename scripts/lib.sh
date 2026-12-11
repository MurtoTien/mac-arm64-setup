#!/usr/bin/env bash
# 公共工具函数（日志、幂等辅助、DRY_RUN 支持、Homebrew 环境初始化）

if [[ -t 1 ]]; then
  COLOR_RESET='\033[0m'
  COLOR_BLUE='\033[0;34m'
  COLOR_GREEN='\033[0;32m'
  COLOR_YELLOW='\033[0;33m'
  COLOR_RED='\033[0;31m'
  COLOR_BOLD='\033[1m'
else
  COLOR_RESET=''
  COLOR_BLUE=''
  COLOR_GREEN=''
  COLOR_YELLOW=''
  COLOR_RED=''
  COLOR_BOLD=''
fi

DRY_RUN="${DRY_RUN:-0}"

log_section() {
  echo ""
  echo -e "${COLOR_BOLD}${COLOR_BLUE}==> $1${COLOR_RESET}"
}

log_info() {
  echo -e "${COLOR_BLUE}[INFO]${COLOR_RESET} $1"
}

log_ok() {
  echo -e "${COLOR_GREEN}[ OK ]${COLOR_RESET} $1"
}

log_warn() {
  echo -e "${COLOR_YELLOW}[WARN]${COLOR_RESET} $1"
}

log_err() {
  echo -e "${COLOR_RED}[ERR ]${COLOR_RESET} $1" >&2
}

run_cmd() {
  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} $*"
    return 0
  fi
  "$@"
}

load_brew_env() {
  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x "/usr/local/bin/brew" ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
}

ensure_homebrew() {
  load_brew_env
  if command -v brew >/dev/null 2>&1; then
    if [[ "${HOMEBREW_VERIFIED:-0}" != "1" ]]; then
      log_ok "Homebrew 已安装: $(command -v brew)"
      export HOMEBREW_VERIFIED=1
    fi
    return 0
  fi

  log_info "未检测到 Homebrew，开始安装..."
  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    return 0
  fi

  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  load_brew_env

  if ! command -v brew >/dev/null 2>&1; then
    log_err "Homebrew 安装后仍未在 PATH 中找到，请检查输出日志。"
    return 1
  fi
  log_ok "Homebrew 安装完成"
}

run_brewfile() {
  local brewfile="$1"
  local label="$2"

  if [[ ! -f "$brewfile" ]]; then
    log_err "找不到 Brewfile: $brewfile"
    return 1
  fi

  log_section "$label ($brewfile)"
  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} brew bundle --file=\"$brewfile\""
    grep -E '^(brew|cask|tap|mas) ' "$brewfile" | sed 's/^/    /' || true
    return 0
  fi

  brew bundle --file="$brewfile"
  log_ok "$label 完成"
}
