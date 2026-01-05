#!/bin/bash
# Setup script for MusicCLI

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BINARY_PATH="$SCRIPT_DIR/.build/release/music"
INSTALL_DIR="$HOME/.local/bin"
INSTALL_PATH="$INSTALL_DIR/music"

echo "MusicCLI Setup"
echo "=============="
echo

# Build
echo "Building release..."
cd "$SCRIPT_DIR"
swift build -c release

if [ $? -ne 0 ]; then
    echo "Build failed"
    exit 1
fi
echo "Build complete."
echo

# Create install directory if needed
if [ ! -d "$INSTALL_DIR" ]; then
    echo "Creating $INSTALL_DIR..."
    mkdir -p "$INSTALL_DIR"
fi

# Create symlink
echo "Installing to $INSTALL_PATH..."
ln -sf "$BINARY_PATH" "$INSTALL_PATH"
echo "Installed."
echo

# Check if install dir is in PATH
add_to_path() {
    local rc_file="$1"
    local export_line='export PATH="$HOME/.local/bin:$PATH"'

    if [ -f "$rc_file" ]; then
        if ! grep -q '.local/bin' "$rc_file"; then
            echo "" >> "$rc_file"
            echo "# Added by MusicCLI setup" >> "$rc_file"
            echo "$export_line" >> "$rc_file"
            echo "Added ~/.local/bin to PATH in $rc_file"
            return 0
        else
            echo "~/.local/bin already in PATH ($rc_file)"
            return 1
        fi
    fi
    return 1
}

# Check if ~/.local/bin is in PATH
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo "Adding ~/.local/bin to PATH..."

    # Try zshrc first (more common on macOS), then bashrc
    if [ -f "$HOME/.zshrc" ]; then
        add_to_path "$HOME/.zshrc"
        echo "Run 'source ~/.zshrc' or restart your terminal."
    elif [ -f "$HOME/.bashrc" ]; then
        add_to_path "$HOME/.bashrc"
        echo "Run 'source ~/.bashrc' or restart your terminal."
    elif [ -f "$HOME/.bash_profile" ]; then
        add_to_path "$HOME/.bash_profile"
        echo "Run 'source ~/.bash_profile' or restart your terminal."
    else
        echo "Could not find shell config file."
        echo "Add this to your shell config:"
        echo '  export PATH="$HOME/.local/bin:$PATH"'
    fi
else
    echo "~/.local/bin is already in PATH."
fi

echo
echo "Setup complete!"
echo
echo "Usage:"
echo "  music              Show now playing"
echo "  music search <q>   Search your library"
echo "  music play         Resume playback"
echo "  music play <q>     Play a track by search"
echo "  music pause        Pause playback"
echo "  music next/prev    Skip tracks"
echo "  music volume [n]   Get/set volume"
echo "  music --help       Show all commands"
