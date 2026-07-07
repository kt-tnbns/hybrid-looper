#!/usr/bin/env bash
# gate.sh — the layer gate as one command (evidence included).
# Runs your full gate chain, then the names-manifest audit, and prints a
# GATE RESULT block. Paste that block into the tracker's handoff block as gate
# evidence — "gate passed" is a claim; the output is proof.
#
# Usage: gate.sh [--e2e]     (--e2e adds E2E_CMD, for the persistence/E2E steps)
set -uo pipefail
ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

# ⟨PLUG⟩ your gate chain — every command your project must pass per layer, e.g.:
#   "pnpm typecheck"
#   "pnpm lint"
#   "pnpm test"
CMDS=(
)
# ⟨PLUG⟩ your E2E suite, appended when called with --e2e, e.g. "pnpm test:e2e"
E2E_CMD=""

[[ ${#CMDS[@]} -gt 0 ]] || { echo "ERROR: fill the ⟨PLUG⟩ CMDS array in $0 with your gate chain" >&2; exit 1; }
[[ "${1:-}" == "--e2e" && -n "$E2E_CMD" ]] && CMDS+=("$E2E_CMD")

FAILED=()
for c in "${CMDS[@]}"; do
  echo "▶ $c"
  if ! $c; then FAILED+=("$c"); fi
done

echo "▶ names-manifest audit"
AUDIT_OUT="$(python3 "$(dirname "$0")/spec-tools.py" audit 2>&1)"; AUDIT_RC=$?
echo "$AUDIT_OUT"
if [[ $AUDIT_RC -ne 0 ]]; then
  if echo "$AUDIT_OUT" | grep -q 'no ```names-manifest``` block\|cannot resolve feature'; then
    echo "(audit skipped — no manifest for this feature)"
  else
    FAILED+=("spec-tools.py audit")
  fi
fi

echo
echo "== GATE RESULT $(date +"%Y-%m-%d %H:%M") =="
if [[ ${#FAILED[@]} -eq 0 ]]; then
  echo "PASS — all $((${#CMDS[@]} + 1)) checks green"
else
  echo "FAIL — ${#FAILED[@]} check(s):"
  printf '  ✗ %s\n' "${FAILED[@]}"
  exit 1
fi
