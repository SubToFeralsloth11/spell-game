#!/bin/bash
# Exports the web build. Usage: tools/build_web.sh [--deploy | --publish]
# --deploy exports and publishes to the gh-pages branch. --publish only publishes the last export.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
if [[ "${1:-}" != "--publish" ]]; then
python3 - <<'P'
head = open('web/head.html').read().replace('\\', '\\\\').replace('"', "'")
open('export_presets.cfg', 'w').write('''[preset.0]

name="Web"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="data/*.bin, data/*.json"
exclude_filter="tests/*, tools/*, web/*, assets/music/*"
export_path="build/web/index.html"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]

custom_template/debug=""
custom_template/release=""
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/export_icon=true
html/custom_html_shell=""
html/head_include="%s"
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
progressive_web_app/enabled=false
progressive_web_app/ensure_cross_origin_isolation_headers=false
''' % head)
P
rm -rf build/web && mkdir -p build/web
touch build/.gdignore   # keeps store art and old builds out of the game
~/.agents/bin/heavy 400 godot --headless --path . --export-release "Web" build/web/index.html
mkdir -p build/web/music
for f in assets/music/*.ogg; do ffmpeg -y -loglevel error -i "$f" -c:a libmp3lame -b:a 96k "build/web/music/$(basename "$f" .ogg).mp3"; done
cp web/manifest.json web/icon-*.png build/web/
cp web/apple-touch-icon.png build/web/index.apple-touch-icon.png
touch build/web/.nojekyll
ls -la build/web
fi
if [[ "${1:-}" == "--deploy" || "${1:-}" == "--publish" ]]; then
	TMP=$(mktemp -d)
	git worktree prune
	git worktree add -f "$TMP" gh-pages 2>/dev/null || { git worktree add -f --detach "$TMP"; (cd "$TMP" && git checkout --orphan gh-pages && git rm -rfq .); }
	(cd "$TMP" && find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} + && cp -R "$ROOT/build/web/." . && git add -A && git commit -qm "Deploy web build $(date -u +%Y-%m-%dT%H:%MZ)" && git push -q -u origin gh-pages)
	git worktree remove --force "$TMP"
	echo "Deployed to gh-pages"
fi
