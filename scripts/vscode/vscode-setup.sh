#!/usr/bin/env bash
set -euo pipefail

ROOT="${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
cd "$ROOT"

echo "[vscode-setup] Verifying devenv toolchain on PATH..."
REQUIRED_BINS=(
  ocamllsp
  ocamlformat
  dune
  guile
  nu
  elm
  elm-format
  elm-language-server
  typescript-language-server
  vue-language-server
  prettier
  nixfmt
  psql
)

missing=0
for bin in "${REQUIRED_BINS[@]}"; do
  if command -v "$bin" >/dev/null 2>&1; then
    printf "  [ok]   %-28s -> %s\n" "$bin" "$(command -v "$bin")"
  else
    printf "  [miss] %-28s\n" "$bin"
    missing=1
  fi
done

if command -v direnv >/dev/null 2>&1; then
  echo "[vscode-setup] Ensuring direnv is allowed for $ROOT..."
  direnv allow "$ROOT"
fi

if [[ "${1:-}" == "--install-extensions" ]]; then
  if ! command -v code >/dev/null 2>&1; then
    echo "[vscode-setup] 'code' CLI not found on PATH; skipping extension install." >&2
    exit 1
  fi
  echo "[vscode-setup] Installing recommended extensions from .vscode/extensions.json..."
  jq -r '.recommendations[]' .vscode/extensions.json | while read -r ext; do
    code --install-extension "$ext" --force
  done
else
  echo "[vscode-setup] Tip: run 'vscode-setup --install-extensions' to install all recommended VS Code extensions."
fi

if [[ "$missing" -ne 0 ]]; then
  echo "[vscode-setup] Some tools were missing. Enter the shell with 'direnv allow' or 'devenv shell' first." >&2
  exit 1
fi

echo "[vscode-setup] VS Code environment verified."
