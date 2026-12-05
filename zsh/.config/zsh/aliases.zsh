# Clear history. There are a copy of the current history in the memory. So the user need to close all terminals and run it
# again to complete the remove
alias clear_history='echo "" > "$HISTFILE" && history -p'

# Alias to manage the dot files and custom scripts
alias dotfiles='make --quiet -C ~/.local/dotfiles SD=$(pwd) CD_SHELL=/bin/zsh'
alias dotfiles-cd='cd "$(dotfiles get-root-dir)"'
alias custom-script-cd='cd "$(custom-script get-root-dir)"'

# Applications
alias v='nvim'
alias c='code'
alias k='kubectl'
alias y='default_term_file_manager_cd'
alias p='run-performance'

# Overwrite default command line applications
alias mv='mv -i'
alias rm='rm -i'
alias cp='cp -i'
alias less='/bin/less --RAW-CONTROL-CHARS --clear-screen --quit-if-one-screen --chop-long-lines'
alias rlwrap='rlwrap --complete-filenames --case-insensitive'

# Automation aliases
t-cd() {
	if (( "$#" == 0 )); then
		echo 'Incorrect number of arguments, expected at least one' >&2
		return 1
	fi

	# List of folders to create
	local -a folders=()
	for folder in "$@"; do
		folders+=("$folder/")
	done

	# Creates the folders
	t "${folders[@]}"

	# Changes directory to the created folder, or open new terminals in each one if multiple are provided
	if (( "${#folders}" == 1)); then
		cd "${folders[1]}"
	else
		for folder in "${folders[@]}"; do
			default_term --cwd "$folder"
		done
	fi
}

# Git aliases

# This alias is created by 'Oh My Zsh', but I also want it outside of the plugin (make it available to users that can not install external
# software)
alias gloga='git log --oneline --graph --all'
