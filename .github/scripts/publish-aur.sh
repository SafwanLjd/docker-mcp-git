#!/usr/bin/env bash
#
# I work out the docker-mcp-git version from upstream and push a fresh PKGBUILD
# and .SRCINFO to the AUR, but only when something changed.
#
# This runs as a normal user from the publish-aur workflow. It looks for the
# SSH deploy key at ~/.ssh/aur, which the workflow puts there.
#
# Usage: publish-aur.sh <workspace-dir>

set -euo pipefail

workspace="${1:?usage: publish-aur.sh <workspace-dir>}"
export HOME="${HOME:-/home/builder}"

# I can override these for testing. The defaults are the real remotes.
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/docker/mcp-gateway.git}"
AUR_URL="${AUR_URL:-ssh://aur@aur.archlinux.org/docker-mcp-git.git}"

git config --global user.name  "Safwan Eljadi"
git config --global user.email "eljadisafwan@gmail.com"
git config --global --add safe.directory '*'

# Set up the SSH config for the AUR. Safe to run again if it already exists.
if [ ! -f "$HOME/.ssh/config" ] && [ -f "$HOME/.ssh/aur" ]; then
  cat > "$HOME/.ssh/config" <<'EOF'
Host aur.archlinux.org
  User aur
  IdentityFile ~/.ssh/aur
  IdentitiesOnly yes
EOF
  chmod 600 "$HOME/.ssh/config"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "==> Working out pkgver from upstream"
git clone --quiet --filter=blob:none "$UPSTREAM_URL" "$tmp/upstream"
# Same trick as pkgver() in the PKGBUILD: vX.Y.Z-N-ghhhh becomes X.Y.Z.rN.ghhhh
pkgver="$(
  git -C "$tmp/upstream" describe --long --tags --abbrev=7 2>/dev/null \
    | sed 's/^v//;s/\([^-]*-g\)/r\1/;s/-/./g'
)" || true
if [ -z "$pkgver" ]; then
  pkgver="r$(git -C "$tmp/upstream" rev-list --count HEAD).$(git -C "$tmp/upstream" rev-parse --short=7 HEAD)"
fi
echo "    pkgver = $pkgver"

echo "==> Writing PKGBUILD and .SRCINFO"
cp "$workspace/PKGBUILD" "$tmp/PKGBUILD"
sed -i "s/^pkgver=.*/pkgver=$pkgver/" "$tmp/PKGBUILD"
# I rebuild .SRCINFO from the PKGBUILD so any other edits stay in sync too.
( cd "$tmp" && makepkg --printsrcinfo -p PKGBUILD > .SRCINFO )

echo "==> Pushing to the AUR"
# Cloning a package that doesn't exist yet gives an empty repo, and the first
# push creates it. So this works the first time and every time after.
git clone --quiet "$AUR_URL" "$tmp/aur"
cp "$tmp/PKGBUILD" "$tmp/.SRCINFO" "$tmp/aur/"
cd "$tmp/aur"
git add PKGBUILD .SRCINFO
if git diff --cached --quiet; then
  echo "    AUR is already at $pkgver, nothing to push."
else
  git commit --quiet -m "chore: update to $pkgver"
  git push origin HEAD:master
  echo "    Pushed $pkgver to the AUR."
fi
