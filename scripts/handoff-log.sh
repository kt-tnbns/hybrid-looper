#!/usr/bin/env bash
# handoff-log.sh — the Hybrid Looper handoff logger.
# Appends a timestamped row to the feature tracker's Handoff Log and syncs the
# tracker header. Also owns the ACTIVE feature pointer and the pipeline MODE.
# Models never hand-write timestamps — they guess them.
# (Work-time/overtime measurement is out of scope — use dedicated
# time-tracking software for that.)
#
# Features dir: $HYBRID_FEATURES_DIR, else <git-root>/.cursor/features
#
# Usage:
#   handoff-log.sh active <feature-name>          # set/show the active feature pointer
#   handoff-log.sh active                          # show current pointer
#   handoff-log.sh mode [hybrid|solo]              # set/show pipeline mode
#   handoff-log.sh <tool> "<step>" "<summary>"     # log a handoff (Tool: Architect|Executor|Medic|Human)
#
# Example:
#   handoff-log.sh Executor "Step 5" "application layer done; gate passed; next: Step 6"
# Avoid literal '|' in step/summary (markdown table delimiter).

set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
FEATURES_DIR="${HYBRID_FEATURES_DIR:-$ROOT/.cursor/features}"
ACTIVE_FILE="$FEATURES_DIR/ACTIVE"

if [[ "${1:-}" == "mode" ]]; then
  MODE_FILE="$FEATURES_DIR/MODE"
  if [[ -n "${2:-}" ]]; then
    [[ "$2" == "hybrid" || "$2" == "solo" ]] || { echo "ERROR: mode is hybrid or solo" >&2; exit 1; }
    mkdir -p "$FEATURES_DIR"; printf '%s\n' "$2" > "$MODE_FILE"
    echo "pipeline mode -> $2"
  else
    cat "$MODE_FILE" 2>/dev/null || echo "hybrid (default)"
  fi
  exit 0
fi

if [[ "${1:-}" == "active" ]]; then
  if [[ -n "${2:-}" ]]; then
    [[ -d "$FEATURES_DIR/$2" ]] || { echo "ERROR: no feature dir $FEATURES_DIR/$2" >&2; exit 1; }
    printf '%s\n' "$2" > "$ACTIVE_FILE"
    echo "active feature -> $2"
  else
    cat "$ACTIVE_FILE" 2>/dev/null || echo "(no active feature set)"
  fi
  exit 0
fi

[[ $# -eq 3 ]] || { grep '^#' "$0" | head -19; exit 1; }
TOOL="$1"; STEP="$2"; SUMMARY="$3"

# Resolve feature: current git branch containing exactly one feature-dir name
# wins (multiplayer/worktree-safe, zero shared state); ACTIVE file is fallback.
FEATURE=""
BRANCH="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
if [[ -n "$BRANCH" && -d "$FEATURES_DIR" ]]; then
  MATCHES=()
  for d in "$FEATURES_DIR"/*/; do
    n="$(basename "$d")"
    [[ "$n" == "_archive" ]] && continue
    [[ "$BRANCH" == *"$n"* ]] && MATCHES+=("$n")
  done
  [[ ${#MATCHES[@]} -eq 1 ]] && FEATURE="${MATCHES[0]}"
fi
[[ -n "$FEATURE" ]] || FEATURE="$(cat "$ACTIVE_FILE" 2>/dev/null || true)"
[[ -n "$FEATURE" ]] || { echo "ERROR: no feature resolved (branch '$BRANCH' matched no feature dir; no ACTIVE set). Run: handoff-log.sh active <feature-name>" >&2; exit 1; }
TRACKER="$FEATURES_DIR/$FEATURE/FEATURE_TRACKER.md"
[[ -f "$TRACKER" ]] || { echo "ERROR: $TRACKER not found" >&2; exit 1; }

NOW="$(date +"%Y-%m-%d %H:%M")"

# Sync header fields (best-effort — GNU/BSD sed differ on -i).
if sed --version >/dev/null 2>&1; then SEDI=(sed -i); else SEDI=(sed -i ''); fi
"${SEDI[@]}" \
  -e "s#^| \*\*Current phase\*\* .*#| **Current phase** | $STEP |#" \
  -e "s#^| \*\*Active tool\*\* .*#| **Active tool** | $TOOL |#" \
  -e "s#^| \*\*Last updated\*\* .*#| **Last updated** | $NOW by $TOOL |#" \
  "$TRACKER" 2>/dev/null || true

# Append the log row (Handoff Log table is the last section; newest at bottom).
printf '| %s | %s | %s | %s |\n' "$NOW" "$TOOL" "$STEP" "$SUMMARY" >> "$TRACKER"
echo "logged: $NOW | $TOOL | $STEP"
