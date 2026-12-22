#!/usr/bin/env bash
# Reproducible single-thread export, isolated from the native renderer.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="${AOD_TOOLCHAIN_CACHE:-${HOME}/.cache/aod-godot-4.3}"
GODOT="${GODOT_BIN:-$CACHE/Godot_v4.3-stable_linux.x86_64}"
BASE=https://github.com/godotengine/godot-builds/releases/download/4.3-stable
mkdir -p "$CACHE"
if [[ ! -x "$GODOT" ]]; then
  curl --fail --location --retry 2 "$BASE/Godot_v4.3-stable_linux.x86_64.zip" -o "$CACHE/editor.zip"
  unzip -oq "$CACHE/editor.zip" -d "$CACHE"
fi
[[ "$("$GODOT" --version)" == 4.3.stable.official.77dcf97d8* ]]
export XDG_DATA_HOME="${XDG_DATA_HOME:-$CACHE/data}"
TEMPLATES="$XDG_DATA_HOME/godot/export_templates/4.3.stable"
mkdir -p "$TEMPLATES"
if [[ ! -s "$TEMPLATES/web_nothreads_release.zip" || ! -s "$TEMPLATES/web_nothreads_debug.zip" ]]; then
  ARCHIVE="${GODOT_TEMPLATES_ARCHIVE:-$CACHE/templates.tpz}"
  if [[ ! -s "$ARCHIVE" ]]; then
    curl --fail --location --retry 2 "$BASE/Godot_v4.3-stable_export_templates.tpz" -o "$ARCHIVE.part"
    mv "$ARCHIVE.part" "$ARCHIVE"
  fi
  unzip -jo "$ARCHIVE" templates/web_nothreads_release.zip templates/web_nothreads_debug.zip -d "$TEMPLATES"
  unzip -tq "$TEMPLATES/web_nothreads_release.zip"
  unzip -tq "$TEMPLATES/web_nothreads_debug.zip"
fi
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
# Only the runtime resources. The source project and Android settings stay intact.
for path in project.godot export_presets.cfg icon.svg ai assets audio combat core data presentation scenes shaders tests ui; do
  cp -a "$ROOT/$path" "$STAGE/"
done
python3 - "$STAGE/project.godot" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
assert 'renderer/rendering_method="mobile"' in s
s = s.replace('renderer/rendering_method="mobile"', 'renderer/rendering_method="gl_compatibility"')
s = s.replace('renderer/rendering_method.mobile="mobile"', 'renderer/rendering_method.mobile="gl_compatibility"')
s = s.replace('"4.3", "Mobile"', '"4.3", "GL Compatibility"')
s += '\n[input_devices]\n\npointing/emulate_mouse_from_touch=true\n'
p.write_text(s)
PY
"$GODOT" --headless --path "$STAGE" --import 2>&1 | tee "$STAGE/import.log"
if grep -E "SCRIPT ERROR:|Parse Error:|Shader compilation failed" "$STAGE/import.log"; then exit 1; fi
"$GODOT" --headless --path "$STAGE" --script res://tests/test_runner.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_viewport.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_hud.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_rival_report.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_expansion_flow.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_attack_motion.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_faction_vfx.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_hero_art_wave.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_solar_wardrobe.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_lunar_wardrobe.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_card_draft_ui.gd
"$GODOT" --headless --path "$STAGE" --script res://tests/test_captain_visuals.gd
mkdir -p "$STAGE/build/web"
"$GODOT" --headless --path "$STAGE" --export-release Web "$STAGE/build/web/index.html" 2>&1 | tee "$STAGE/export.log"
if grep -E "SCRIPT ERROR:|Parse Error:|Shader compilation failed" "$STAGE/export.log"; then exit 1; fi
python3 "$ROOT/scripts/pack_pages.py" "$STAGE/build/web"
mkdir -p "$ROOT/build"
rm -rf "$ROOT/build/web"
mv "$STAGE/build/web" "$ROOT/build/web"
python3 - "$ROOT" <<'PYVERSION'
import json, re, sys
from pathlib import Path
root = Path(sys.argv[1])
version = re.search(r'config/version="([^"]+)"', (root / "project.godot").read_text()).group(1)
(root / "build/web/version.json").write_text(json.dumps({"version": version, "arena": "Fortaleza de la Luna Roja"}) + "\n")
PYVERSION
echo "Cloudflare Pages: build/web/index.html"
