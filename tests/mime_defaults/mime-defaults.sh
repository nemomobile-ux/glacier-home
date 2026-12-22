#!/bin/bash
# In the Glacier session (XDG_CURRENT_DESKTOP=Glacier) GIO opens pictures and videos with the gallery, also when another
# viewer is the default of the distribution (mimeapps.list next to it), as Koko is for image/png in openSUSE.
# Stand-in desktop files run "true", because GIO skips a desktop file whose program is missing.
# Usage: mime-defaults.sh GLACIER_MIMEAPPS_LIST WORKDIR
set -e
LIST=$1
WORKDIR=$2
IMAGE_TYPES="image/bmp image/gif image/jpeg image/png image/svg+xml image/tiff image/webp"
VIDEO_TYPES="video/mp4 video/mpeg video/ogg video/quicktime video/webm video/x-matroska"
TYPES="$IMAGE_TYPES $VIDEO_TYPES"

rm -rf "$WORKDIR"
mkdir -p "$WORKDIR/applications"
for app in glacier-gallery-openfile other-viewer; do
    printf '[Desktop Entry]\nType=Application\nName=%s\nExec=true %%f\nMimeType=%s;\n' "$app" "${TYPES// /;}" \
        > "$WORKDIR/applications/$app.desktop"
done
printf '[Default Applications]\n' > "$WORKDIR/applications/mimeapps.list"
for type in $TYPES; do
    printf '%s=other-viewer.desktop\n' "$type" >> "$WORKDIR/applications/mimeapps.list"
done
cp "$LIST" "$WORKDIR/applications/glacier-mimeapps.list"
update-desktop-database "$WORKDIR/applications"

FAILED=0
for type in $TYPES; do
    default=$(env -i PATH="$PATH" HOME="$WORKDIR/home" XDG_CONFIG_HOME="$WORKDIR/home/config" \
        XDG_DATA_HOME="$WORKDIR/home/data" XDG_DATA_DIRS="$WORKDIR:/usr/share" XDG_CURRENT_DESKTOP=Glacier \
        gio mime "$type" | head -1)
    if [[ $default == *glacier-gallery-openfile.desktop* ]]; then
        echo "PASS  $type"
    else
        echo "FAIL  $type: $default"
        FAILED=1
    fi
done
exit $FAILED
