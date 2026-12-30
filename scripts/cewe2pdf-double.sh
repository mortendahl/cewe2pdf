#!/usr/bin/env bash
# Convert a CEWE album to a PDF with DOUBLE pages (facing pages side by side),
# using the cewe2pdf Docker image.
#
# Usage: cewe2pdf-double.sh ALBUM CEWE_APP [HPS_FOLDER] [cewe2pdf options]
#
#   ALBUM       the .mcf or .mcfx file
#   CEWE_APP    the CEWE app, e.g. ~/Applications/CEWE.app (on Linux, the
#               CEWE folder that contains Resources)
#   HPS_FOLDER  CEWE's downloaded-content folder; default ~/.mcf/hps
#
# The PDF is written as <album name>-double.pdf in an exported folder next to
# the album.
#
# The album's folder needs a cewe2pdf.ini containing:
#   [DEFAULT]
#   cewe_folder = /cewe
#   hpsFolder = /hps
#
# Unpacked photos and converted fonts are kept in a new private temporary
# folder for each run, which is removed when the run ends.

set -euo pipefail

if [ $# -lt 2 ]; then
  sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
fi
album=$1 cewe=$2 hps="$HOME/.mcf/hps"
shift 2
# An optional third argument that isn't a cewe2pdf option is the hps folder.
if [ $# -gt 0 ] && [ "${1#-}" = "$1" ]; then hps=$1; shift; fi

[ -f "$album" ] || { echo "Album not found: $album" >&2; exit 1; }
for folder in "$cewe" "$hps"; do
  [ -d "$folder" ] || { echo "Folder not found: $folder" >&2; exit 1; }
done
# A macOS app keeps CEWE's Resources folder inside Contents.
if [ -d "$cewe/Contents" ]; then cewe="$cewe/Contents"; fi
out="$(dirname "$album")/exported"
mkdir -p "$out"
# A new private work folder for this run, removed however the run ends.
work=$(mktemp -d "${TMPDIR:-/tmp}/cewe2pdf.XXXXXX")
trap 'rm -rf "${work:?}"' EXIT

# docker run needs absolute paths.
abs() { (cd "$1" && pwd); }
albumFile=$(basename "$album")

docker run --rm --network none --read-only --tmpfs /tmp --cap-drop ALL \
  --security-opt no-new-privileges --user "$(id -u):$(id -g)" \
  -v "$(abs "$(dirname "$album")")":/data:ro \
  -v "$(abs "$out")":/out \
  -v "$(abs "$work")":/work \
  -v "$(abs "$cewe")":/cewe:ro \
  -v "$(abs "$hps")":/hps:ro \
  cewe2pdf --tmp-dir /work --appdata-dir /work/fonts --keepDoublePages \
  --outFile "/out/${albumFile%.*}-double.pdf" "$@" "/data/$albumFile"
