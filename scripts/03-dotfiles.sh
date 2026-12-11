#!/usr/bin/env bash
# 将仓库中的 dotfiles 以软链接方式部署到 $HOME（自动备份原有文件）
# 并交互式引导配置本机私有的 ~/.gitconfig.local（user.name / user.email）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

log_section "部署个人配置文件 (Dotfiles)"

DOTFILES_DIR="$REPO_ROOT/dotfiles"
BACKUP_DIR="$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)"
BACKUP_CREATED=0

FILES=(
  ".zshrc"
  ".gitconfig"
  ".gitignore_global"
)

link_file() {
  local filename="$1"
  local src="$DOTFILES_DIR/$filename"
  local dst="$HOME/$filename"

  if [[ ! -f "$src" ]]; then
    log_warn "源文件不存在，跳过: $src"
    return 0
  fi

  # 如果目标已经是正确的软链接，直接跳过
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
    log_ok "已链接（无需变更）: $dst -> $src"
    return 0
  fi

  # 若目标已存在（普通文件或指向别处的软链接），先备份
  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ "$BACKUP_CREATED" == "0" ]]; then
      run_cmd mkdir -p "$BACKUP_DIR"
      BACKUP_CREATED=1
    fi
    log_info "备份已有文件: $dst -> $BACKUP_DIR/$filename"
    run_cmd mv "$dst" "$BACKUP_DIR/$filename"
  fi

  run_cmd ln -s "$src" "$dst"
  log_ok "已创建软链接: $dst -> $src"
}

setup_git_local_identity() {
  local git_local="$HOME/.gitconfig.local"

  # 幂等检测：若 ~/.gitconfig.local 已配置 name 和 email 则跳过
  if [[ -f "$git_local" ]]; then
    local existing_name existing_email
    existing_name="$(git config --file "$git_local" --get user.name 2>/dev/null || true)"
    existing_email="$(git config --file "$git_local" --get user.email 2>/dev/null || true)"
    if [[ -n "$existing_name" && -n "$existing_email" ]]; then
      log_ok "Git 个人身份已存在于 $git_local ($existing_name <$existing_email>)，跳过录入"
      return 0
    fi
  fi

  if [[ "$DRY_RUN" == "1" ]]; then
    echo -e "${COLOR_YELLOW}[DRY-RUN]${COLOR_RESET} 引导录入 Git user.name / user.email 并写入 $git_local"
    return 0
  fi

  # 若刚刚备份了旧的 ~/.gitconfig，提取里面的 name/email 作为默认值
  local default_name="${GIT_USER_NAME:-}"
  local default_email="${GIT_USER_EMAIL:-}"
  if [[ -z "$default_name" && -f "$BACKUP_DIR/.gitconfig" ]]; then
    default_name="$(git config --file "$BACKUP_DIR/.gitconfig" --get user.name 2>/dev/null || true)"
  fi
  if [[ -z "$default_email" && -f "$BACKUP_DIR/.gitconfig" ]]; then
    default_email="$(git config --file "$BACKUP_DIR/.gitconfig" --get user.email 2>/dev/null || true)"
  fi

  local input_name="$default_name"
  local input_email="$default_email"

  # 环境变量已提供完整值时免交互直接写入；否则在交互终端中引导输入
  if [[ -n "${GIT_USER_NAME:-}" && -n "${GIT_USER_EMAIL:-}" ]]; then
    log_info "检测到环境变量 GIT_USER_NAME / GIT_USER_EMAIL，自动写入 $git_local"
  elif [[ -t 0 ]]; then
    echo ""
    log_info "配置本机 Git 身份（将写入 $git_local，不会被提交到公开仓库）"

    local prompt_name="请输入 Git 用户名 (user.name)"
    [[ -n "$default_name" ]] && prompt_name+=" [默认: $default_name]"
    read -r -p "${prompt_name}: " reply_name || true
    [[ -n "$reply_name" ]] && input_name="$reply_name"

    local prompt_email="请输入 Git 邮箱 (user.email)"
    [[ -n "$default_email" ]] && prompt_email+=" [默认: $default_email]"
    read -r -p "${prompt_email}: " reply_email || true
    [[ -n "$reply_email" ]] && input_email="$reply_email"
  else
    log_warn "当前为非交互模式且未设置 GIT_USER_NAME/GIT_USER_EMAIL，跳过 $git_local 录入。"
    return 0
  fi

  if [[ -z "$input_name" && -z "$input_email" ]]; then
    log_warn "未输入 Git 身份信息，已跳过（稍后可重新运行 ./install.sh --stage dotfiles 补录）。"
    return 0
  fi

  [[ -n "$input_name" ]] && git config --file "$git_local" user.name "$input_name"
  [[ -n "$input_email" ]] && git config --file "$git_local" user.email "$input_email"
  log_ok "已将 Git 个人身份保存至 $git_local"
}

for f in "${FILES[@]}"; do
  link_file "$f"
done

if [[ "$BACKUP_CREATED" == "1" ]]; then
  log_info "旧配置已安全备份至: $BACKUP_DIR"
fi

setup_git_local_identity
