#!/usr/bin/env bash
# Builds the "Next Level Echoes" mod into dist/.
# Usage: ./build.sh [--install]
#   --install  also copy the built mod into INSTALL_DIR
#
# Settings, from the environment or from an optional build.env file (KEY=value lines;
# environment variables take priority). See build.env.example.
#   BB_DUMP      Bloodborne dump folder, the one holding dvdroot_ps4 (required)
#   INSTALL_DIR  mods folder to install into; the mod goes in INSTALL_DIR/Next Level Echoes (required with --install)
#   FFDEC_JAR    path to JPEXS FFDec's ffdec.jar (default: tools/ffdec/ffdec.jar)
#   JAVA         Java 11+ executable (default: java)
set -euo pipefail

cd "$(dirname "$0")"

if [[ -f build.env ]]; then
    while IFS='=' read -r key value || [[ -n "$key" ]]; do
        key="${key//[[:space:]]/}"
        [[ "$key" =~ ^[A-Z_][A-Z0-9_]*$ ]] || continue          # skips comments and blank lines
        value="${value%$'\r'}"; value="${value#\"}"; value="${value%\"}"
        [[ -z "${!key:-}" ]] && export "$key=$value"
    done < build.env
fi

die() { echo "build.sh: $*" >&2; exit 1; }

INSTALL=0
for arg in "$@"; do
    case "$arg" in
        --install) INSTALL=1 ;;
        *) die "unknown option: $arg (usage: ./build.sh [--install])" ;;
    esac
done

[[ -n "${BB_DUMP:-}" ]] || die "set BB_DUMP to your Bloodborne dump folder, the one holding dvdroot_ps4 (in the environment or build.env)"
if (( INSTALL )); then
    [[ -n "${INSTALL_DIR:-}" ]] || die "set INSTALL_DIR to the mods folder to install into (in the environment or build.env)"
    [[ -d "$INSTALL_DIR" ]] || die "INSTALL_DIR does not exist: $INSTALL_DIR"
fi
FFDEC_JAR="${FFDEC_JAR:-tools/ffdec/ffdec.jar}"
JAVA="${JAVA:-java}"

MOD_NAME='Next Level Echoes'
SRC="$BB_DUMP/dvdroot_ps4/menu/playerstatus.gfx"
BUILD='build'
OUT="dist/$MOD_NAME/dvdroot_ps4/menu/playerstatus.gfx"

[[ -f "$SRC" ]] || die "game file not found: $SRC (check BB_DUMP)"
[[ -f "$FFDEC_JAR" ]] || die "FFDec not found: $FFDEC_JAR (set FFDEC_JAR, or unpack FFDec into tools/ffdec)"
command -v "$JAVA" > /dev/null || die "Java not found: $JAVA (install Java 11+ or set JAVA)"

ffdec() { "$JAVA" -jar "$FFDEC_JAR" "$@" > /dev/null || die "ffdec failed: $*"; }

mkdir -p "$BUILD" "$(dirname "$OUT")"

# 1. Unpack the original menu to XML.
XML="$BUILD/playerstatus.xml"
ffdec -swf2xml "$SRC" "$XML"

# 2. Add the NextLevel row (a copy of the Blood Echoes row) to the layout.
#    See src/playerstatus/PatchLayout.java for what changes and why.
XML_MOD="$BUILD/playerstatus.mod.xml"
"$JAVA" src/playerstatus/PatchLayout.java "$XML" "$XML_MOD"

# 3. Rebuild the GFX, then compile the new timeline script into it.
STAGE="$BUILD/playerstatus.stage.gfx"
rm -f "$STAGE"
ffdec -xml2swf "$XML_MOD" "$STAGE"
[[ -f "$STAGE" ]] || die "xml2swf produced no output"
ffdec -replace "$STAGE" "$OUT" 'PlayerStatus_fla.MainTimeline' 'src/playerstatus/MainTimeline.as'

[[ "$(head -c 3 "$OUT")" == "GFX" ]] || die "output is not a GFX file"
echo "Built $OUT ($(wc -c < "$OUT") bytes)"

# 4. With --install, copy the mod into INSTALL_DIR.
if (( INSTALL )); then
    DEST="$INSTALL_DIR/$MOD_NAME"
    mkdir -p "$DEST"
    cp -r "dist/$MOD_NAME/." "$DEST/"
    echo "Installed to $DEST"
fi
