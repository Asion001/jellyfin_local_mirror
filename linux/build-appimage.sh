#!/bin/bash
set -e

# Script to create AppImage for Jellyfin Local Mirror
# Usage: ./build-appimage.sh <flutter_build_dir> <output_dir>

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${1:-$SCRIPT_DIR/../build/linux/x64/release/bundle}"
OUTPUT_DIR="${2:-$SCRIPT_DIR/../build/linux/appimage}"

APP_NAME="jellyfin_local_mirror"
APP_ID="com.asion.jellyfin_local_mirror"
APPIMAGE_NAME="JellyfinLocalMirror-x86_64.AppImage"

echo "Building Jellyfin Local Mirror AppImage..."
echo "Build directory: $BUILD_DIR"
echo "Output directory: $OUTPUT_DIR"

APPDIR="$OUTPUT_DIR/AppDir"
rm -rf "$APPDIR"
mkdir -p "$APPDIR"

# Copy application bundle
cp -r "$BUILD_DIR"/* "$APPDIR/"

# Create directory structure
mkdir -p "$APPDIR/usr/bin"
mkdir -p "$APPDIR/usr/lib"
mkdir -p "$APPDIR/usr/share/applications"
mkdir -p "$APPDIR/usr/share/icons/hicolor/scalable/apps"
mkdir -p "$APPDIR/usr/share/metainfo"

# Keep Flutter bundle layout intact to preserve relative asset/aot paths.
chmod +x "$APPDIR/$APP_NAME"

# Provide optional convenience links in usr/bin and usr/lib
ln -sf "../$APP_NAME" "$APPDIR/usr/bin/$APP_NAME"
if [ -d "$APPDIR/lib" ]; then
  for file in "$APPDIR/lib"/*; do
    ln -sf "../../lib/$(basename "$file")" "$APPDIR/usr/lib/$(basename "$file")"
  done
fi

# Copy desktop file
cp "$SCRIPT_DIR/$APP_ID.desktop" "$APPDIR/usr/share/applications/"
ln -sf "usr/share/applications/$APP_ID.desktop" "$APPDIR/$APP_ID.desktop"

# Copy metainfo
cp "$SCRIPT_DIR/$APP_ID.metainfo.xml" "$APPDIR/usr/share/metainfo/"

# Copy icons
cp "$SCRIPT_DIR/$APP_ID.svg" "$APPDIR/usr/share/icons/hicolor/scalable/apps/$APP_ID.svg"
ln -sf "usr/share/icons/hicolor/scalable/apps/$APP_ID.svg" "$APPDIR/$APP_ID.svg"

# Create AppRun script
cat > "$APPDIR/AppRun" << 'EOF'
#!/bin/bash
APPDIR="$(dirname "$(readlink -f "${0}")")"
export LD_LIBRARY_PATH="$APPDIR/lib:$APPDIR/usr/lib:$LD_LIBRARY_PATH"
export PATH="$APPDIR/usr/bin:$PATH"
export XDG_DATA_DIRS="$APPDIR/usr/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
exec "$APPDIR/jellyfin_local_mirror" "$@"
EOF
chmod +x "$APPDIR/AppRun"

# Download appimagetool if not present
APPIMAGETOOL_FILENAME="appimagetool-x86_64.AppImage"
APPIMAGETOOL="$OUTPUT_DIR/$APPIMAGETOOL_FILENAME"
APPIMAGETOOL_VERSION="1.9.1"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/${APPIMAGETOOL_VERSION}/appimagetool-x86_64.AppImage"
APPIMAGETOOL_SHA256="ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0"

if [ ! -f "$APPIMAGETOOL" ]; then
  echo "Downloading appimagetool v${APPIMAGETOOL_VERSION}..."
  wget -O "$APPIMAGETOOL" "$APPIMAGETOOL_URL"

  echo "Verifying checksum..."
  echo "${APPIMAGETOOL_SHA256}  ${APPIMAGETOOL}" | sha256sum -c -

  if [ $? -ne 0 ]; then
    echo "ERROR: Checksum verification failed!"
    rm -f "$APPIMAGETOOL"
    exit 1
  fi

  chmod +x "$APPIMAGETOOL"
  echo "✓ appimagetool downloaded and verified"
fi

# Build AppImage
cd "$OUTPUT_DIR"
ARCH=x86_64 "./$APPIMAGETOOL_FILENAME" AppDir "$APPIMAGE_NAME"

echo "AppImage created successfully: $OUTPUT_DIR/$APPIMAGE_NAME"
