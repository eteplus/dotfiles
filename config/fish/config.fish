# Base environment variables
set -gx XDG_CONFIG_HOME "$HOME/.config"
set -gx CONFIG_DIR "$HOME/Workspace/Github/Personal/dotfiles/config"
set -gx LDFLAGS "-L/opt/homebrew/opt/ruby/lib"
set -gx CPPFLAGS "-I/opt/homebrew/opt/ruby/include"

# Ollama
set -gx OLLAMA_NUM_PARALLEL 2
set -gx OLLAMA_MAX_LOADED_MODELS 2
set -gx OLLAMA_ORIGINS "moz-extension://*,chrome-extension://*,safari-web-extension://*"
set -gx OLLAMA_HOST "0.0.0.0"

# pnpm
set -gx PNPM_HOME "$HOME/Library/pnpm"

# PATH (each iteration prepends, mirroring zshrc precedence)
for dir in \
    "$HOME/bin" \
    /opt/homebrew/bin \
    /opt/homebrew/sbin \
    /opt/homebrew/opt/ruby/bin \
    "$HOME/.local/bin" \
    "$HOME/.cargo/bin" \
    "$PNPM_HOME" \
    "$PNPM_HOME/bin" \
    "$HOME/.vite-plus/bin"
    if test -d "$dir"
        fish_add_path --path --prepend "$dir"
    end
end

# Vite+ Fish env if provided
if test -f "$HOME/.vite-plus/env.fish"
    source "$HOME/.vite-plus/env.fish"
end

# Keep Rex's bundled CLI at the front of PATH inside Rex terminals
if set -q REX_BIN_DIR; and test -d "$REX_BIN_DIR"
    fish_add_path --path --prepend "$REX_BIN_DIR"
end

# Interactive-only setup
if status is-interactive
    set -g fish_greeting ""

    # autojump
    if test -f /opt/homebrew/share/autojump/autojump.fish
        source /opt/homebrew/share/autojump/autojump.fish
    end

    # Reuse existing gitignored POSIX files (env, tokens, aliases-internal)
    for file in env tokens aliases-internal
        _load_posix_file "$CONFIG_DIR/$file"
    end

    # Optional prompt: uncomment if using Starship instead of Tide
    # if type -q starship
    #     starship init fish | source
    # end
end
