#!/bin/bash
# Sign the music CLI with MusicKit entitlements

IDENTITY="Apple Development: Purav Manot (8K26SXKYNF)"
BINARY=".build/release/music"
ENTITLEMENTS="music.entitlements"

echo "Building release..."
swift build -c release

if [ $? -ne 0 ]; then
    echo "Build failed"
    exit 1
fi

echo "Signing with: $IDENTITY"
codesign --force --sign "$IDENTITY" --entitlements "$ENTITLEMENTS" "$BINARY"

if [ $? -eq 0 ]; then
    echo "✓ Signed successfully"
    echo ""
    echo "Install with:"
    echo "  ln -sf $(pwd)/$BINARY ~/.local/bin/music"
else
    echo "✗ Signing failed"
    exit 1
fi
