#!/bin/zsh

set -e

source "$(cd -- "$(dirname -- "$0")" && pwd)/base.sh"

FISH_CONFIG_DIR="$CONFIG_DIR/fish"
TARGET_FISH_DIR="$USER_CONFIG_DIR/fish"
FISH_VENDOR_COMPLETIONS_DIR="$HOME/.local/share/fish/vendor_completions.d"

messages=(
  "🐟 Starting Fish configuration setup..."
  "📁 Target directory: $TARGET_FISH_DIR"
  "📁 Source directory: $FISH_CONFIG_DIR"
)

for message in "${messages[@]}"; do
  INFO "$message"
done

if ! command -v fish > /dev/null 2>&1; then
  INFO "🍺 Installing fish via Homebrew..."
  brew install fish --quiet
else
  INFO "✅ Fish is already installed: $(command -v fish)"
fi

if [ ! -d "$USER_CONFIG_DIR" ]; then
  mkdir -p "$USER_CONFIG_DIR"
  INFO "📁 Successfully created directory: $USER_CONFIG_DIR"
fi

if [ -L "$TARGET_FISH_DIR" ]; then
  if rm -f "$TARGET_FISH_DIR"; then
    INFO "📁 Successfully removed existing symlink: $TARGET_FISH_DIR"
  else
    WARN "⚠️ Failed to remove existing symlink: $TARGET_FISH_DIR"
    exit 1
  fi
elif [ -d "$TARGET_FISH_DIR" ]; then
  BACKUP_DIR="${TARGET_FISH_DIR}.backup"
  if [ -d "$BACKUP_DIR" ]; then
    rm -rf "$BACKUP_DIR"
  fi

  if mv "$TARGET_FISH_DIR" "$BACKUP_DIR"; then
    INFO "✅ Successfully backed up directory: $TARGET_FISH_DIR -> $BACKUP_DIR"
  else
    WARN "⚠️ Failed to backup directory: $TARGET_FISH_DIR"
    exit 1
  fi
fi

if ln -s "$FISH_CONFIG_DIR" "$TARGET_FISH_DIR"; then
  INFO "🔗 Successfully created symlink: $TARGET_FISH_DIR -> $FISH_CONFIG_DIR"
else
  WARN "⚠️ Failed to create symlink from $FISH_CONFIG_DIR to $TARGET_FISH_DIR"
  exit 1
fi

if command -v uv > /dev/null 2>&1; then
  mkdir -p "$FISH_VENDOR_COMPLETIONS_DIR"
  if uv generate-shell-completion fish > "$FISH_VENDOR_COMPLETIONS_DIR/uv.fish" 2>/dev/null; then
    INFO "✨ Generated uv Fish completions: $FISH_VENDOR_COMPLETIONS_DIR/uv.fish"
  else
    WARN "⚠️ Failed to generate uv Fish completions"
  fi
fi

INFO "✅ Fish configuration setup completed! (~/.zshrc and login shell remain unchanged)"
INFO "💡 Run 'fish' to test interactively without changing your default login shell."
