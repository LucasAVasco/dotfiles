#!/bin/bash
#
# Dialog library. Supports both TUI and Rofi as user interface, depending on the environment.

# Checks if the current shell is interactive.
if [[ "${INTERACTIVE_SHELL:-}" == y ]]; then
	__dialog_is_in_tty='y'
else
	__dialog_is_in_tty='n'
fi

# Sources the appropriate UI library
if [[ $__dialog_is_in_tty == 'y' ]]; then
	source ~/.local/lib/dotfiles/bash/dialog/tui.sh
else
	source ~/.local/lib/dotfiles/bash/dialog/rofi.sh
fi

# Ask a yes/no question.
#
# $1: The question to ask.
# $2: The default value ('y' or 'n').
#
# Return 'y' or 'n'.
dialog_ask_boolean() {
	if [[ $__dialog_is_in_tty == 'y' ]]; then
		dialog_tui_ask_boolean "$@"
	else
		dialog_rofi_ask_boolean "$@"
	fi
}

# Ask a question to the user.
#
# $1: The question to ask.
#
# Return the user response.
dialog_ask_input() {
	if [[ $__dialog_is_in_tty == 'y' ]]; then
		dialog_tui_ask_input "$@"
	else
		dialog_rofi_ask_input "$@"
	fi
}

# Ask a selection question to the user.
#
# $1: The question to ask.
# $2..n: The options to choose.
#
# Return the user response or an empty string if no option is selected.
dialog_ask_selection() {
	if [[ $__dialog_is_in_tty == 'y' ]]; then
		dialog_tui_ask_selection "$@"
	else
		dialog_rofi_ask_selection "$@"
	fi
}

# Ask a file selection question to the user.
#
# $1: The question to ask.
# $2: The file to start the search.
#
# Return the user response or an empty string if no option is selected.
dialog_tui_ask_file() {
	if [[ $__dialog_is_in_tty == 'y' ]]; then
		dialog_tui_ask_file "$@"
	else
		dialog_rofi_ask_file "$@"
	fi
}
