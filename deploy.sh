#!/bin/bash
# GitHub Pages 一键部署脚本
# 用法: GH_TOKEN=ghp_xxx ./deploy.sh <repo-name>
# 例如: GH_TOKEN=ghp_xxx ./deploy.sh r36s-mirror
set -e

TOKEN="${GH_TOKEN:-$1}"
REPO="${2:-r36s-mirror}"
USER=""

if [ -z "$TOKEN" ]; then
  echo "用法: GH_TOKEN=ghp_xxx $0 <repo-name>"
  exit 1
fi

# 1. 用 token 登录 gh
echo "$TOKEN" | gh auth login --with-token

# 2. 获取当前用户名
USER=$(gh api user --jq .login)
echo "已登录为: $USER"

# 3. 创建公开仓库（若不存在）
if ! gh repo view "$USER/$REPO" >/dev/null 2>&1; then
  gh repo create "$REPO" --public --description "R36S 游戏目录对比镜像" --confirm
  echo "已创建仓库: $USER/$REPO"
else
  echo "仓库已存在: $USER/$REPO"
fi

# 4. 初始化并推送
cd /workspace/r36s-mirror
rm -rf .git
git init -q
git config user.email "deploy@local"
git config user.name "$USER"
git add -A
git commit -qm "deploy R36S mirror"
git branch -M main
git remote add origin "https://github.com/$USER/$REPO.git" 2>/dev/null || git remote set-url origin "https://github.com/$USER/$REPO.git"
git push -f origin main

# 5. 开启 GitHub Pages（从 main 分支根目录）
gh api -X POST "/repos/$USER/$REPO/pages" \
  -f "build_type=workflow" 2>/dev/null || \
  gh api -X PUT "/repos/$USER/$REPO/pages" -f "build_type=workflow" 2>/dev/null || true

sleep 5
echo ""
echo "=== 部署完成 ==="
echo "仓库: https://github.com/$USER/$REPO"
echo "公开网址: https://$USER.github.io/$REPO/"
