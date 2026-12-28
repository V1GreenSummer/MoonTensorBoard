#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .work dist
stage=$(mktemp -d "$PWD/.work/release.XXXXXXXX")
trap 'rm -r -- "$stage"' EXIT
name=MoonTensorBoard
version=$(awk -F'"' '/^version = /{print $2}' moon.mod)
archive="$name-$version-native.tar.gz"
src="$stage/$name"
mkdir "$src" "$stage/check" "$stage/bin"
cp -R moon.mod src README.md LICENSE .gitignore "$src/"
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -czf "$stage/$archive" -C "$stage" "$name"
tar -xzf "$stage/$archive" -C "$stage/check"
for tool in cc gcc ld as ar ranlib strip uname; do
  ln -s "$(command -v "$tool")" "$stage/bin/$tool"
done
(
  cd "$stage/check/$name"
  test -z "$(find . -type f \( -name '*.py*' -o -name '*.so' -o -name '*.exe' \) -print)"
  test ! -e src/testsupport
  test -s LICENSE && test -s src/media/NOTICE && test -s src/proto/NOTICE && test -s src/proto/LICENSE-APACHE
  for file in NOTICE LICENSE-UNICODE LICENSE-PYTHON; do
    test -s "src/internal/textdata/$file"
  done
  mkdir src/cmd/readme
  sed "\|moonbitlang/core/env|d" src/examples/demo/moon.pkg > src/cmd/readme/base.pkg
  awk '/^```moonbit$/ {n++;inside=1;next} /^```$/ {inside=0} inside {print > ("src/cmd/readme/example" n ".txt")}' README.md
  export PATH="$(dirname "$(command -v moon)"):$stage/bin"
  unset PYTHONPATH PYTHONHOME VIRTUAL_ENV
  if command -v python || command -v python3; then exit 1; fi
  for example in src/cmd/readme/example*.txt; do
    printf 'Checking %s\n' "$example"
    printf '%s\n' "$(<"$example")" > src/cmd/readme/main.mbt
    printf '%s\n' "$(<src/cmd/readme/base.pkg)" > src/cmd/readme/moon.pkg
    if [[ $(<"$example") == *"@mtnn."* ]]; then
      printf '%s\n' 'import { "walkzzz/torch/nn" @mtnn, "walkzzz/torch/tensor" @mt }' >> src/cmd/readme/moon.pkg
    fi
    moon run src/cmd/readme
  done
  moon check
  moon build
  moon test
  moon run src/examples/demo -- run
  moon run src/cmd/inspect -- run/events.out.tfevents.* > inspection.txt
)
grep -q 'loss_plot.*image 480x240' "$stage/check/$name/inspection.txt"
mv "$stage/$archive" dist/
sha256sum "dist/$archive"
