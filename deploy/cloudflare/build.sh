#!/usr/bin/env bash
set -euo pipefail

project="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project"

godot_version=4.5.1
noto_release=Sans2.004
tools_dir="$project/build/cloudflare-tools"
export_dir="$project/build/web"
assets_dir="$project/build/cloudflare-site"
mkdir -p "$tools_dir" "$export_dir" "$assets_dir"
export XDG_DATA_HOME="$tools_dir/data"

release="https://github.com/godotengine/godot-builds/releases/download/$godot_version-stable"
editor="Godot_v$godot_version-stable_linux.x86_64"
templates="$XDG_DATA_HOME/godot/export_templates/$godot_version.stable"
mkdir -p "$templates"
curl -fsSL --retry 3 "$release/$editor.zip" -o "$tools_dir/godot.zip"
curl -fsSL --retry 3 "$release/Godot_v$godot_version-stable_export_templates.tpz" -o "$tools_dir/templates.tpz"
unzip -oq "$tools_dir/godot.zip" -d "$tools_dir"
unzip -ojq "$tools_dir/templates.tpz" templates/web_nothreads_release.zip -d "$templates"

font_source="https://raw.githubusercontent.com/notofonts/noto-cjk/$noto_release"
curl -fsSL --retry 3 "$font_source/Sans/OTF/Korean/NotoSansCJKkr-Regular.otf" -o "$tools_dir/korean.otf"
curl -fsSL --retry 3 "$font_source/LICENSE" -o "$assets_dir/OFL-NotoSansCJK.txt"
python3 -m venv "$tools_dir/font-tools"
"$tools_dir/font-tools/bin/pip" --quiet install fonttools==4.59.2
git ls-files -z -- '*.gd' 'library/catalog.json' | xargs -0 cat > "$tools_dir/glyphs.txt"
"$tools_dir/font-tools/bin/pyftsubset" "$tools_dir/korean.otf" --text-file="$tools_dir/glyphs.txt" --output-file=web_korean.otf
trap 'rm -f web_korean.otf web_korean.otf.import' EXIT

"$tools_dir/$editor" --headless --editor --path . --import
"$tools_dir/$editor" --headless --path . --export-release Web "$export_dir/index.html"
for extension in html js pck wasm; do
  test -s "$export_dir/index.$extension"
done

for asset in "$export_dir"/index.*; do
  if [[ "$asset" != *.wasm && "$asset" != *.pck ]]; then
    cp "$asset" "$assets_dir/"
  fi
done
# The shared game pack exceeds the Workers single-asset limit.
split -n 2 --numeric-suffixes=0 --suffix-length=1 --additional-suffix=.bin "$export_dir/index.pck" "$assets_dir/pck-part-"
# Split the compressed engine to fit even the temporary Workers asset limit.
gzip -n -9 -c "$export_dir/index.wasm" > "$tools_dir/index.wasm.gz"
split -n 2 --numeric-suffixes=0 --suffix-length=1 --additional-suffix=.bin "$tools_dir/index.wasm.gz" "$assets_dir/wasm-part-"
for part in "$assets_dir"/wasm-part-*.bin; do
  test -s "$part"
  test "$(wc -c < "$part")" -le 5242880
done
