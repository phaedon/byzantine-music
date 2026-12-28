#!/bin/bash
# render.sh NEANES SCORE PDF [FONT...]
#
# Neanes writes the PDF next to the score, hides failures from its exit code, and on a Mac
# keeps running afterwards. This works around all three.
set -euo pipefail

neanes=$PWD/$1 score=$2 pdf=$3
shift 3

work=$(mktemp -d "${TMPDIR:-/tmp}/neanes.XXXXXX")
pid=
trap '[[ -z $pid ]] || kill "$pid" 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work"' EXIT
cp -L "$score" "$work/score.byzx"
chmod u+w "$work/score.byzx"

# Its own home folder, so that several can run at once.
export HOME=$work/home
mkdir -p "$HOME/.local/share/fonts"
for font in "$@"; do
  cp -L "$font" "$HOME/.local/share/fonts/"
done

"$neanes" --no-sandbox --no-update --user-data-dir="$work/profile" \
  --silent-pdf "$work/score.byzx" > "$work/log" 2>&1 &
pid=$!

# Up to two minutes.
for ((i = 0; i < 1200; i++)); do
  if grep -q '^Successfully wrote' "$work/log" || ! kill -0 "$pid" 2>/dev/null; then
    break
  fi
  sleep 0.1
done

if ! grep -q '^Successfully wrote 1 files' "$work/log" || [[ ! -s $work/score.pdf ]]; then
  echo "Neanes didn't make a PDF of $score:" >&2
  cat "$work/log" >&2
  exit 1
fi
cp "$work/score.pdf" "$pdf"
