#
# history: Set better history values
#

# Effectively unlimited: the file is ~160 KB after 5 months, and every command keeps its timestamp.
# Duplicates stay on disk (so you can see when you ran something) but are hidden when searching.
HISTSIZE="1000000"
SAVEHIST="1000000"
# Keep trivial commands out of the history file. zsh's equivalent of bash's
# HISTIGNORE is HISTORY_IGNORE, a pattern (applied when writing the file).
HISTORY_IGNORE="(pwd|ls|cd)"
HISTFILE="$HOME/.zsh_history"
# HISTFILE=${XDG_DATA_HOME:-$HOME/.local/share}/zsh/history

[[ -d ${HISTFILE:h} ]] || mkdir -p ${HISTFILE:h}
