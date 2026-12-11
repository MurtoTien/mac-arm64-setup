#!/usr/bin/env bash
# 安装固定主/次版本的开发语言运行时（Node.js / Python / 检查 Java）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"
# shellcheck source=../versions.env
source "$REPO_ROOT/versions.env"

load_brew_env

log_section "配置开发语言运行时 (Node ${NODE_VERSION} / Python ${PYTHON_VERSION} / Java ${JAVA_MAJOR_VERSION})"

# 1. Node.js (via nvm)
export NVM_DIR="$HOME/.nvm"
run_cmd mkdir -p "$NVM_DIR"

NVM_SH=""
if [[ -s "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh" ]]; then
  NVM_SH="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh"
elif [[ -s "$NVM_DIR/nvm.sh" ]]; then
  NVM_SH="$NVM_DIR/nvm.sh"
fi

if [[ "$DRY_RUN" == "1" ]]; then
  echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} nvm install ${NODE_VERSION} && nvm alias default ${NODE_VERSION}"
elif [[ -n "$NVM_SH" ]]; then
  # nvm 内部脚本在 nounset 模式下可能报错，临时关闭 -u
  set +u
  # shellcheck disable=SC1090
  source "$NVM_SH"
  log_info "正在通过 nvm 安装 Node.js ${NODE_VERSION}..."
  nvm install "$NODE_VERSION"
  nvm alias default "$NODE_VERSION"
  nvm use "$NODE_VERSION"
  log_ok "Node.js 已就绪: $(node -v)"
  set -u
else
  log_warn "未找到 nvm.sh，跳过 Node.js 安装（请先执行 core 阶段安装 nvm）。"
fi

# 2. Python (via uv)
if [[ "$DRY_RUN" == "1" ]]; then
  echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} uv python install ${PYTHON_VERSION}"
elif command -v uv >/dev/null 2>&1; then
  log_info "正在通过 uv 安装 Python ${PYTHON_VERSION}..."
  uv python install "$PYTHON_VERSION"
  log_ok "uv Python ${PYTHON_VERSION} 已就绪"
else
  log_warn "未检测到 uv，跳过 Python 安装（请先执行 core 阶段安装 uv）。"
fi

# 3. Java 检查 (由 01-core.Brewfile 的 temurin@21 安装)
if [[ "$DRY_RUN" == "1" ]]; then
  echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} 检查 Java ${JAVA_MAJOR_VERSION} (/usr/libexec/java_home -v ${JAVA_MAJOR_VERSION})"
elif /usr/libexec/java_home -v "$JAVA_MAJOR_VERSION" >/dev/null 2>&1; then
  log_ok "Java ${JAVA_MAJOR_VERSION} 已就绪: $(/usr/libexec/java_home -v "$JAVA_MAJOR_VERSION")"
else
  log_warn "尚未检测到 Java ${JAVA_MAJOR_VERSION}，请确认 temurin@${JAVA_MAJOR_VERSION} 已安装。"
fi
