# ==============================================================================
# AUTOMATIC LONG LISTING ON DIRECTORY CHANGE (~/.zshrc)
# ==============================================================================
# After a successful `cd`, `pushd`, `popd`, AUTO_CD, zoxide jump, etc., run the
# user's `ll` (eza long listing). A chpwd hook is used instead of redefining
# cd/pushd/popd, so every path that changes directory is covered and the
# builtins keep their normal semantics.
#
# Sourced after functions.zsh, so auto_tmux_project runs first; in project
# directories where it attaches to tmux, the shell is replaced and no listing
# is printed.
#
# Skipped for:
#   - non-interactive shells (scripts, `zsh -c`)
#   - subshells and command substitutions (keeps `$(...)` output clean)
#   - shells with ZSH_AUTO_LS=0
# ==============================================================================

# Only register when a long-listing command exists. `ll` comes from
# aliases.zsh, which is sourced before this file.
if (( $+aliases[ll] || $+functions[ll] || $+commands[ll] )); then
  _zsh_auto_ls() {
    [[ -o interactive ]] || return 0
    (( ZSH_SUBSHELL == 0 )) || return 0
    [[ ${ZSH_AUTO_LS:-1} == 1 ]] || return 0

    # Explicit "." keeps eza from reading stdin as a file list when the hook's
    # stdin is not a TTY; </dev/null is belt-and-braces.
    ll . < /dev/null
    return 0
  }

  autoload -Uz add-zsh-hook
  add-zsh-hook chpwd _zsh_auto_ls
fi
