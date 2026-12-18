#!/usr/bin/env bash
# Rebuild tensorboardX binary bindings. Pass -I/path/to/protobuf/include
# or --descriptor_set_in=... when struct.proto is outside protoc's search path.
set -euo pipefail
cd "$(dirname "$0")/.."
src=${UPSTREAM:-.work/upstream}
mkdir -p .work
temp=$(mktemp -d "$PWD/.work/schema.XXXXXXXX")
trap 'rm -r -- "$temp"' EXIT
cat > "$temp/generator" <<'GEN'
#!/bin/sh
exec moonx moonbitlang/protoc-gen-mbt@0.3.0 "$@"
GEN
chmod +x "$temp/generator"
"${PROTOC:-protoc}" -I"$src" "$@" --plugin=protoc-gen-mbt="$temp/generator" \
  --mbt_out="$temp" --mbt_opt=project_name=generated "$src"/tensorboardX/proto/*.proto
bindings="$temp/generated/src/tensorboardX"
# 0.3.0 treats repeated bytes like a single bytes field in ToJson.
sed -i -E 's/Json\(@lib.base64_encode\(self\.(s|string_val)\)\)/Json(self.\1.map(@lib.base64_encode))/g' \
  "$bindings"/{attr_value,tensor}.mbt
for file in "$bindings"/*.mbt "$bindings"/*/*.mbt; do
  name=$(basename "$file" .mbt)
  if [[ $name == top ]]; then name=plugin_mesh; fi
  {
    echo "// Generated from tensorboardX/proto/$name.proto by protoc-gen-mbt 0.3.0."
    grep -i 'Copyright .*The TensorFlow Authors' "$src/tensorboardX/proto/$name.proto" | sed 's|^/\* |// |' || true
    echo '// See src/proto/NOTICE for licenses and generator adjustments.'
    cat "$file"
  } > "$temp/file"
  mv "$temp/file" "$file"
done
(cd "$temp/generated" && moon fmt && moon check)
mkdir -p src/proto
cp -R "$bindings/." src/proto/
moon fmt
moon info
