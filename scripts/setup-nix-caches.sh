#!/usr/bin/env bash
set -euo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

sudo bash -s -- "$repo_dir/nix/binary-caches.conf" <<'ROOT'
set -euo pipefail

cache_source=$1
config_dir=/etc/nix
nix_config=$config_dir/nix.conf
cache_config=$config_dir/binary-caches.conf
restart_pending=/run/dotfiles-nix-caches.restart

exec 9>>/run/dotfiles-nix-caches.lock
flock 9

if [[ ! -r $cache_source ]]; then
  printf 'Cannot read %s\n' "$cache_source" >&2
  exit 1
fi

mkdir -p -- "$config_dir"
temporary=
trap 'if [[ -n $temporary ]]; then rm -f -- "$temporary"; fi' EXIT

if [[ ! -f $cache_config || -L $cache_config ]] ||
   [[ $(stat -c '%u:%a' -- "$cache_config") != "$EUID:644" ]] ||
   ! cmp -s -- "$cache_source" "$cache_config"; then
  # Record the pending restart before changing either file.
  touch -- "$restart_pending"
  temporary=$(mktemp "$config_dir/.binary-caches.conf.XXXXXX")
  install -m 0644 -- "$cache_source" "$temporary"
  mv -fT -- "$temporary" "$cache_config"
fi

if [[ ! -f $nix_config ]] || ! awk -v path="$cache_config" '
  ($1 == "include" || $1 == "!include") &&
  ($2 == path || $2 == "binary-caches.conf" || $2 == "./binary-caches.conf") {
    found = 1
  }
  END { exit !found }
' "$nix_config"; then
  touch -- "$restart_pending"
  # Write through a symlink without replacing it.
  target=$(realpath -m -- "$nix_config")
  temporary=$(mktemp "$target.XXXXXX")
  if [[ -e $target ]]; then
    cp --preserve=mode,ownership -- "$target" "$temporary"
  else
    chmod 0644 "$temporary"
  fi
  printf '\ninclude %s\n' "$cache_config" >> "$temporary"
  mv -fT -- "$temporary" "$target"
fi

if [[ -e $restart_pending ]]; then
  systemctl restart nix-daemon.service
  rm -f -- "$restart_pending"
  printf 'Configured Nix binary caches and restarted nix-daemon.service.\n'
else
  printf 'Nix binary caches are already configured.\n'
fi
ROOT
