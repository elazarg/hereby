#!/usr/bin/env bash
# The recorded trials run on the reviewed edition and on the live library.
set -euo pipefail
cd "$(dirname "$0")"
run_history() {
  python3 -B history/replay.py all
}
case "$*" in
  --history) run_history; exit 0 ;;
  --live) python3 -B history/replay.py all --verify ;;
  "") run_history ;;
  *) echo 'usage: bash check.sh [--history|--live]' >&2; exit 2 ;;
esac
printf 'Testing the current library against the earlier examples.\n'
bash trials/01/check.sh
for suite in relations procedure readings books applications; do
  bash "checks/$suite.sh"
done
printf "All twenty-two trials passed.\n"
bash experiments/check.sh
