#!/usr/bin/env bash
# Verify a fresh source tree with only the MoonBit and system build tools on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .work
sandbox=$(mktemp -d "$PWD/.work/native.XXXXXXXX")
trap 'rm -r -- "$sandbox"' EXIT
mkdir "$sandbox/bin" "$sandbox/project"
for tool in cc gcc ld as ar ranlib strip uname; do
  ln -s "$(command -v "$tool")" "$sandbox/bin/$tool"
done
cp moon.mod README.md LICENSE "$sandbox/project/"
cp -R src "$sandbox/project/"
(
  cd "$sandbox/project"
  export PATH="$(dirname "$(command -v moon)"):$sandbox/bin"
  unset PYTHONPATH PYTHONHOME VIRTUAL_ENV
  if command -v python || command -v python3; then exit 1; fi
  moon check
  moon build
  moon test
  log=$(moon run src/examples/train -- train)
  moon run src/cmd/inspect -- "$log" --tag train/loss --from 5 --to 6 --csv > loss.csv
  mapfile -t rows < loss.csv
  [[ ${#rows[@]} == 3 && ${rows[0]} == 'step,tag,value,wall_time' ]]
  [[ ${rows[1]} == '5,"train/loss",'* && ${rows[2]} == '6,"train/loss",'* ]]
  [[ -z $(moon run src/cmd/inspect -- "$log" --tag missing) ]]
  moon run src/examples/demo -- run
  moon run src/cmd/inspect -- run/events.out.tfevents.* > inspection.txt
)
grep -q 'loss_plot.*image 480x240' "$sandbox/project/inspection.txt"
grep -q 'labeled.*image 160x160' "$sandbox/project/inspection.txt"
echo 'PASS  isolated MoonBit Native build, tests, writer and reader'
