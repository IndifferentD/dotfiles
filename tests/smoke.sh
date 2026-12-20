#!/usr/bin/env bash
set -euo pipefail

commands=(
  nvim
  tmux
  fastfetch
  rg
  fd
  fzf
  jq
  uv
  lazygit
  node
  pnpm
  go
  golangci-lint
  kubectl
  gcx
  gh
  sesh
  atuin
)

for cmd in "${commands[@]}"; do
  command -v "$cmd" >/dev/null || {
    echo "missing: $cmd"
    exit 1
  }

  echo "ok: $cmd"
done
