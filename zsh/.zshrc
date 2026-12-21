# --- ランタイム ---
eval "$(mise activate zsh)"

# --- プロンプト ---
eval "$(starship init zsh)"

# --- Tab 補完 ---
BREW_PREFIX=$(brew --prefix)
# The following lines have been added by Docker Desktop to enable Docker CLI completions.
fpath=(/Users/kazuya/.docker/completions $fpath)
autoload -Uz compinit bashcompinit
compinit
bashcompinit
# End of Docker CLI completions

zmodload zsh/complist
zstyle ':completion:*' menu select                          # Tab で候補メニューを矢印/Tab で選択
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'r:|[._-]=* r:|=*'  # 大文字小文字無視 + 部分一致
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}       # ファイル候補に色
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh_cache
setopt AUTO_MENU COMPLETE_IN_WORD ALWAYS_TO_END
bindkey -M menuselect '^[[Z' reverse-menu-complete         # Shift+Tab で逆順

# zsh 用補完がない CLI（bash 形式で登録）
complete -o nospace -C terraform terraform
[ -f $BREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc ] && source $BREW_PREFIX/share/google-cloud-sdk/completion.zsh.inc

# --- サジェスト・ハイライト（compinit の後に読む） ---
source $BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source $BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Tab: サジェストが出ていれば確定、なければ通常の補完
function _tab_accept_or_complete() {
  if [[ -n $POSTDISPLAY ]]; then
    zle autosuggest-accept
  else
    zle expand-or-complete
  fi
}
zle -N _tab_accept_or_complete
bindkey '^I' _tab_accept_or_complete

# --- 履歴 ---
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS SHARE_HISTORY

# --- エイリアス ---
alias ll='ls -la'
alias g='git'
# eza
alias ls='eza --icons --group-directories-first'
alias tree='eza -T --icons --git-ignore'

# --- ghq × ripgrep 横断検索 (WezTerm Cmd+G から呼ばれる) ---
function ghq-grep() {
  local ghq_root
  ghq_root=$(ghq root) || return 1

  local rg_prefix="rg --column --line-number --no-heading --color=always --smart-case "
  local selected
  selected=$(
    : | fzf --ansi --disabled --query "" \
        --bind "start:reload:$rg_prefix {q} $ghq_root" \
        --bind "change:reload:sleep 0.1; $rg_prefix {q} $ghq_root || true" \
        --delimiter : \
        --preview 'bat --style=numbers --color=always --highlight-line {2} {1} 2>/dev/null || cat {1}' \
        --preview-window 'right:60%:+{2}-/2'
  )

  [ -z "$selected" ] && return 0

  local file line
  file=$(cut -d: -f1 <<< "$selected")
  line=$(cut -d: -f2 <<< "$selected")
  nvim "+$line" "$file"
}

# --- ローカル設定（Git 管理しない） ---
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# --- コメントアウトの有効化 ---
setopt INTERACTIVE_COMMENTS
export PATH="$HOME/.local/bin:$PATH"

# zoxide (must come after compinit)
eval "$(zoxide init zsh)"
