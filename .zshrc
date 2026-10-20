#alias ls='ls -GF'
#alias la='ls -la'
alias f='ls -F'
alias l='ls -l'
alias a='ls -a'
alias lh='ls -lh'
alias ipynb='ipython notebook'
alias ipnb='ipynb'
alias jpnb='jupyter notebook'
alias nv='nvim'
alias emacs='sl'
alias brewup='brew update && brew upgrade && brew cleanup'

case "${OSTYPE}" in 
darwin*)
	alias ls='ls -G'
	alias ll='ls -lG'
	alias la='ls -laG'
	;;
linux*)
	alias ls='ls --color'
	alias ll='ls -l --color'
	alias la='ls -la --color'
	;;
esac

# LANG
# localeに該当項目がないと見えにくいエラーを引き起こす
export LANG=ja_JP.UTF-8
export LANGUAGE=ja_JP.UTF-8
export LC_ALL=ja_JP.UTF-8
case ${UID} in
	0)
		LANG=C
		;;
esac


# Homebrew / Linuxbrew
# brew shellenv は Homebrew のパスを PATH 先頭に prepend する。
#   - macOS: path_helper (/etc/zprofile) が /usr/bin を先に並べ、/opt/homebrew/bin が
#            後ろになる ("brew doctor" が警告する状態) のを直す。
#   - WSL/Linux: path_helper が無いので brew を PATH に載せる役割も兼ねる。
# 下の antidote ブロックは brew を使うため、必ずそれより前で実行する。
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew \
             /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
    if [ -x "$_brew" ]; then
        eval "$("$_brew" shellenv)"
        break
    fi
done
unset _brew

# antidote (plugin manager) — replaces zplug.
# Plugin list lives in ~/.zsh_plugins.txt; a static bundle is cached for fast startup.
zsh_plugins=${ZDOTDIR:-$HOME}/.zsh_plugins
if (( ${+commands[brew]} )); then
    source "$(brew --prefix)/share/antidote/antidote.zsh"

    # Regenerate the static bundle whenever the plugin list changes.
    # clone に失敗しても antidote はそのプラグインを抜いた bundle を書き出す。
    # そのままだと .txt より新しいので二度と再生成されず、欠けたまま固定される
    # (xiang が欠けると seraph が見つからず prompt が usage を出す)。失敗時は
    # mtime を 1970 年に戻し、今回は欠けた bundle で起動しつつ次回起動で再試行する。
    if [[ ! ${zsh_plugins}.zsh -nt ${zsh_plugins}.txt ]]; then
        if ! antidote bundle <${zsh_plugins}.txt >| ${zsh_plugins}.zsh; then
            touch -t 197001010000 ${zsh_plugins}.zsh
            print -u2 "zshrc: antidote bundle failed; will retry on next shell start."
        fi
    fi
    source ${zsh_plugins}.zsh

    # Autoload prezto module functions (git-info, etc.); antidote loads each
    # module's root but not its functions/ subdir like prezto's own init.zsh does.
    if [[ -n "$ZPREZTODIR" ]]; then
        # prezto の外部テーマ等は submodule。初回 clone で submodule だけ失敗すると
        # 壊れた symlink が残り (antidote は既存ディレクトリを再 clone しない)、
        # promptinit が "Couldn't read file ... containing theme" を出し続ける。
        # 壊れた symlink があれば submodule を取り直す (次回起動から直る)。
        _broken=( ${ZPREZTODIR}/modules/*/functions/*(-@N[1]) )
        if (( $#_broken )); then
            print -u2 "zshrc: prezto submodules missing; fetching them..."
            git -C "$ZPREZTODIR" submodule update --init --recursive --force --depth 1 >/dev/null 2>&1 \
                || print -u2 "zshrc: failed; run: git -C $ZPREZTODIR submodule update --init --recursive --force"
        fi
        unset _broken
        fpath=(${ZPREZTODIR}/modules/*/functions(/FN) $fpath)
        autoload -Uz ${ZPREZTODIR}/modules/*/functions/^([_.]*|prompt_*_setup|README*)(-.N:t)
    fi
fi


#use prompt from prezto
autoload -Uz promptinit
promptinit
# テーマが無い時に `prompt seraph` は usage を延々と表示するだけなので、原因を出す。
if (( ${prompt_themes[(Ie)seraph]} )); then
    prompt seraph
else
    print -u2 "zshrc: prompt theme 'seraph' not found (shohei1029/xiang not loaded; check antidote / brew)."
fi
zstyle ':prezto:module:prompt' pwd-length 'long' #do not abbreviate working directory path


# other settings

#path
# ~/.local/bin: claude などユーザーローカルにインストールされるツール置き場。
# ~/bin: dotfiles 同梱スクリプト。全プラットフォーム共通で通す。
path=(~/.local/bin(N-/) ~/bin(N-/) ~/opt/bin(N-/) $path)
#path=($path ~/opt/bin(N-/))
# 末尾の空要素は MANPATH に trailing colon を残し、man のデフォルト検索パスを
# 維持するため (元の MANPATH が空でも system default が効く)。
manpath=(~/opt/share/man(N-/) $manpath '')

if (( ${+commands[nvim]} )); then
    export EDITOR="nvim"
else
    export EDITOR="vim"
fi

# nvim
export XDG_CONFIG_HOME=~/.config


# zcompile for faster zsh launch.
# Compile *this* file (the tracked repo .zshrc), not ~/.zshrc — the latter is
# now just a stub that sources us. ${(%):-%N} resolves to the sourced file's
# path (must be read at file scope, not inside a function where %N is the
# function name), so this works whether reached via the stub or directly.
# zsh's `source` auto-uses <file>.zwc when it's newer.
_zshrc_self=${(%):-%N}
if [[ ! -e ${_zshrc_self}.zwc || ${_zshrc_self} -nt ${_zshrc_self}.zwc ]]; then
  zcompile ${_zshrc_self}
fi
unset _zshrc_self

### Command history configuration (overwrite a part of prezto:history module settings)
HISTFILE=~/.zsh_history
HISTSIZE=20000
SAVEHIST=20000000
#setopt hist_ignore_dups     # ignore duplication command history list
#setopt share_history        # share command history data
setopt BANG_HIST                 # Treat the '!' character specially during expansion.
setopt EXTENDED_HISTORY          # Write the history file in the ':start:elapsed;command' format.
setopt INC_APPEND_HISTORY        # Write to the history file immediately, not when the shell exits.
setopt SHARE_HISTORY             # Share history between all sessions.
setopt HIST_EXPIRE_DUPS_FIRST    # Expire a duplicate event first when trimming history.
setopt HIST_IGNORE_DUPS          # Do not record an event that was just recorded again.
setopt HIST_IGNORE_ALL_DUPS      # Delete an old recorded event if a new event is a duplicate.
setopt HIST_FIND_NO_DUPS         # Do not display a previously found event.
setopt HIST_IGNORE_SPACE         # Do not record an event starting with a space.
setopt HIST_SAVE_NO_DUPS         # Do not write a duplicate event to the history file.
setopt HIST_VERIFY               # Do not execute immediately upon history expansion.
setopt HIST_BEEP                 # Beep when accessing non-existent history.

# history search with fzf (^r). Dedup, keep most-recent order.
# fzf のデフォルトでは ^k が「選択を上へ」なので、emacs 流のクエリ編集に再割り当てする
# (^a: 行頭へ / ^k: カーソル以降を削除)。
fzf-select-history() {
    BUFFER=$(fc -rl 1 | sed -E 's/^[[:space:]]*[0-9]+\*?[[:space:]]*//' | awk '!seen[$0]++' \
        | fzf --query "$LBUFFER" +s --bind 'ctrl-a:beginning-of-line,ctrl-k:kill-line')
    CURSOR=${#BUFFER}
    zle reset-prompt
}
zle -N fzf-select-history
bindkey '^r' fzf-select-history

#history-substring-search-
bindkey -M emacs '^P' history-substring-search-up
bindkey -M emacs '^N' history-substring-search-down

# zoxide — smarter `cd` (replaces enhancd). Overrides the `cd` command.
if (( ${+commands[zoxide]} )); then
    eval "$(zoxide init zsh --cmd cd)"
fi

#emoji-cli
EMOJI_CLI_FILTER=fzf

# homebrew
export HOMEBREW_NO_AUTO_UPDATE=1


# fzf
# fh - repeat history
# functionaly same with above script. tmp
fh() {
  print -z $( ([ -n "$ZSH_NAME" ] && fc -l 1 || history) | fzf +s --tac | sed 's/ *[0-9]* *//')
}

# fkill - kill process
fkill() {
  pid=$(ps -ef | sed 1d | fzf -m | awk '{print $2}')

  if [ "x$pid" != "x" ]
  then
    kill -${1:-9} $pid
  fi
}

# Detect platform and load the matching OS-specific config.
#   mac   -> .zshrc.mac
#   wsl   -> .zshrc.wsl   (WSL is Linux but needs Windows interop tweaks)
#   linux -> .zshrc.linux (native Linux)
case "$(uname -s)" in
    Darwin) _os=mac ;;
    Linux)
        if grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null; then
            _os=wsl
        else
            _os=linux
        fi
        ;;
esac
[ -n "${_os}" ] && [ -f ~/.zshrc.${_os} ] && source ~/.zshrc.${_os}
unset _os

# load machine-local (untracked) overrides last
# (tool-appended settings like devbar/aisuite live here — keep them out of the
#  tracked repo file so this .zshrc stays clean)
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
