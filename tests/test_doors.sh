#!/bin/sh
# test_doors.sh — every door listed in README "Requirements and floor" must probe WORKS or
# REASON at the base floor (never CRASH, never SILENT), and a REASON for a missing core
# dependency must name a root-free route (Task 2 finding: the old "npm not found on PATH"
# die named no install route). Run: sh tests/test_doors.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
fail=0
STEPS=$(mktemp)
trap 'rm -f "$STEPS"' EXIT
printf 'true\n' > "$STEPS"

probe() { # <name> <cmd> [need_route]
  name=$1; cmd=$2; need_route=${3:-}
  out=$(floor-sandbox.sh macos "$STEPS" --probe "$cmd" 2>/dev/null | tail -1)
  case $out in
    WORKS*)
      printf 'ok   %s: %s\n' "$name" "$out" ;;
    REASON*)
      case $out in
        *needs*|*install*|*"not found"*|*"run "*)
          if [ -n "$need_route" ]; then
            case $out in
              *fnm*|*mise*|*rustup*|*root-free*|*"no admin"*)
                printf 'ok   %s: %s\n' "$name" "$out" ;;
              *)
                printf 'FAIL %s: REASON names no root-free route: %s\n' "$name" "$out"; fail=1 ;;
            esac
          else
            printf 'ok   %s: %s\n' "$name" "$out"
          fi ;;
        *)
          printf 'FAIL %s: REASON without reason text: %s\n' "$name" "$out"; fail=1 ;;
      esac ;;
    *)
      printf 'FAIL %s: %s\n' "$name" "$out"; fail=1 ;;
  esac
}

probe_works() { # <name> <cmd> — doors that must not depend on any missing tool
  name=$1; cmd=$2
  out=$(floor-sandbox.sh macos "$STEPS" --probe "$cmd" 2>/dev/null | tail -1)
  case $out in
    WORKS*) printf 'ok   %s: %s\n' "$name" "$out" ;;
    *) printf 'FAIL %s: must be WORKS, got: %s\n' "$name" "$out"; fail=1 ;;
  esac
}

probe_works help "bash '$ROOT/bin/echoprism' --help"
probe web  "bash '$ROOT/bin/echoprism' web" route
if [ "$fail" -eq 0 ]; then
  echo "all doors WORKS/REASON at the base floor, missing-dep reasons name a root-free route"
fi
exit "$fail"
