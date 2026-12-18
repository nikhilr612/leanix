#!/usr/bin/env bash
# Runs after the container is created.
set -euo pipefail

cat <<'MSG'
leanix ready.
  VS Code : open a .lean file; the infoview is the usual Lean 4 extension one.
  Terminal: run `lean-dev Leanix/Basic.lean` for Helix + lean-tui side by side.
  SSH     : ssh -p 2222 vscode@127.0.0.1 (key from LEANIX_SSH_PUBKEY)
MSG
