# ==============================================================================
# FZF Theme & Core Settings (Solarized Osaka Glass + Nerd Icons)
# ==============================================================================

command -v fzf >/dev/null || return

export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

export FZF_DEFAULT_OPTS=" \
  --color=bg:-1,bg+:-1,gutter:-1 \
  --color=fg:#839496,fg+:#ffffff \
  --color=hl:#2aa198,hl+:#00ffff \
  --color=prompt:#859900,header:#93a1a1 \
  --color=info:#b58900,pointer:#d33682 \
  --color=marker:#cb4b16,spinner:#6c71c4 \
  --color=border:#586e75,label:#2aa198 \
  --border='rounded' \
  --prompt='󰁔 ' \
  --pointer='󰅂' \
  --marker='󰄬 ' \
  --height 50% \
  --layout=reverse \
  --info=inline"

export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --theme=Solarized\ \(dark\) --line-range :500 {} 2>/dev/null || eza --tree --icons --level=2 --color=always {} 2>/dev/null'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --icons --level=2 --color=always {} 2>/dev/null'"
export FZF_CTRL_R_OPTS="--preview 'echo {}' --preview-window down:3:wrap"

# Sourcing shell integration AFTER defining options
source <(fzf --zsh)

# ------------------------------------------------------------------------------
# Clean-cancel wrappers: vendored Ctrl-T/Alt-T (files) and Ctrl-R (history)
# widgets return fzf's non-zero status on ESC/Ctrl-C, which made the starship
# status module flash "exited with 1/130". Wrap them to return 0 on cancel.
# Alt-C (fzf-cd-widget) already returns 0 on cancel upstream; fzf-git and the
# custom functions are handled elsewhere.
# ------------------------------------------------------------------------------
_fzf_clean_file()    { fzf-file-widget;    return 0 }
_fzf_clean_history() { fzf-history-widget; return 0 }
zle -N _fzf_clean_file
zle -N _fzf_clean_history
bindkey '^T' _fzf_clean_file
bindkey '\et' _fzf_clean_file
bindkey '^R' _fzf_clean_history

# Josean's Interactive Git bindings (fzf-git)
if [[ -r ~/.config/zsh/fzf-git/fzf-git.sh ]]; then
  source ~/.config/zsh/fzf-git/fzf-git.sh
fi

# Use fd for **<Tab> completion generator
if command -v fd >/dev/null 2>&1; then
  _fzf_compgen_path() {
    fd --hidden --follow --exclude ".git" . "$1"
  }

  _fzf_compgen_dir() {
    fd --type d --hidden --follow --exclude ".git" . "$1"
  }
fi

# ------------------------------------------------------------------------------
# fzf-tab: fuzzy-search completion candidates on <Tab> instead of cycling.
#
# Sourced last so it owns ^I. fzf's own `**` completion widget is detached
# first, so fzf-tab wraps the normal completer instead of nesting a second fzf.
# ------------------------------------------------------------------------------
_fzf_tab="$HOME/.local/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh"
if [[ -r "$_fzf_tab" ]]; then
  # Give fzf-tab the ordinary Tab completer to wrap.
  if (( $+functions[expand-or-complete-with-dots] )); then
    bindkey -M emacs '^I' expand-or-complete-with-dots
    bindkey -M viins '^I' expand-or-complete-with-dots
    bindkey -M vicmd '^I' expand-or-complete-with-dots
  fi

  # Reuse the Solarized Osaka fzf look. The shared FZF_DEFAULT_OPTS has no
  # --bind/--multi/--expect flags, so it is safe for fzf-tab to inherit them.
  zstyle ':fzf-tab:*' use-fzf-default-opts yes
  # fzf-tab draws the picker itself: stop compsys drawing its own menu and
  # label completion groups in the header.
  zstyle ':completion:*' menu no
  zstyle ':completion:*:descriptions' format '[%d]'

  # Show a useful number of candidates even when only a few match (fzf-tab
  # otherwise sizes the window to the match count, capped at 2/3 of screen).
  zstyle ':fzf-tab:*' fzf-min-height 20
  # Alt-T-style preview: eza tree for directories, bat for files.
  zstyle ':fzf-tab:complete:*' fzf-preview \
    '~/.config/zsh/bin/fzf-tab-preview "${realpath:-$word}"'
  zstyle ':fzf-tab:*' fzf-flags --preview-window=right:60%:wrap

  source "$_fzf_tab"
fi
unset _fzf_tab
