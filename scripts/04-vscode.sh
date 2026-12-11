#!/usr/bin/env bash
# 批量安装 VS Code 扩展

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

EXT_FILE="$REPO_ROOT/config/vscode-extensions.txt"

log_section "安装 VS Code 扩展"

CODE_BIN=""
if command -v code >/dev/null 2>&1; then
  CODE_BIN="$(command -v code)"
elif [[ -x "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" ]]; then
  CODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
fi

if [[ ! -f "$EXT_FILE" ]]; then
  log_warn "找不到扩展清单: $EXT_FILE，跳过"
  exit 0
fi

if [[ -z "$CODE_BIN" && "$DRY_RUN" != "1" ]]; then
  log_warn "未检测到 VS Code CLI，跳过扩展安装（请先安装 visual-studio-code）。"
  exit 0
fi

CODE_BIN="${CODE_BIN:-code}"

while IFS= read -r line || [[ -n "$line" ]]; do
  # 去除首尾空白并跳过注释与空行
  ext="$(echo "$line" | sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [[ -z "$ext" ]] && continue

  log_info "安装扩展: $ext"
  run_cmd "$CODE_BIN" --install-extension "$ext" --force
done < "$EXT_FILE"

log_ok "VS Code 扩展处理完成"
