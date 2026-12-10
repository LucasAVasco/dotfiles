#!/bin/bash
#
# Manage keyboard layouts and variants

source ~/.local/lib/dotfiles/bash/strict.sh

source ~/.local/lib/dotfiles/bash/help.sh
source ~/.local/lib/dotfiles/bash/linux/session.sh

help_handle y "$@" <<EOF
	Manage per-keyboard X11 keymap layouts and variants.

	Usage:
		$(basename "$0") <command> [arguments]

	Commands:
		set-layout [keyboard] [layout] [variant]
			Assign a layout and optional variant to a keyboard.
			Prompts via fzf if arguments are omitted.

		rm-layout [keyboard]
			Remove the saved layout for a keyboard.

		get-layout [keyboard]
			Print the saved layout and variant for a keyboard.

		list
			Print all saved keyboard mappings.

	Environment Variables:
		CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND
			Command run to list available keyboard names (one per line).

		CUSTOM_DESKTOP_ON_KEYBOARDS_UDPATED_COMMAND
			Optional hook executed as:
			<command> <keyboard> <layout> <variant>
			Layout and variant are empty on removal.

	Files:
		~/.local/state/custom-desktop/keyboard-layouts
			Tab-separated storage:
			keyboard <TAB> layout <TAB> variant

	Examples:
		$(basename "$0") set-layout "AT Translated Set 2 keyboard" us intl
		$(basename "$0") set-layout "AT Translated Set 2 keyboard" us
		$(basename "$0") set-layout
		$(basename "$0") get-layout
		$(basename "$0") rm-layout
		$(basename "$0") list
EOF

# Validation
if (( "$#" < 1 )); then
	echo "Main command not provided" >&2
	exit 1
fi

# Default environment variables for X11
if [[ $(linux_session_get_type) == x11 ]]; then
	if [[ -z "${CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND:-}" ]]; then
		CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND=~/.config/keyboard/get-x11-keyboards.sh
	fi
	if [[ -z "${CUSTOM_DESKTOP_ON_KEYBOARDS_UDPATED_COMMAND:-}" ]]; then
		CUSTOM_DESKTOP_ON_KEYBOARDS_UDPATED_COMMAND=~/.config/keyboard/update-x11-keyboards.sh
	fi
fi

# Run all commands relative to the current directory
current_dir=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
cd "$current_dir"

# Create keyboard layout file
KEYBOARD_LAYOUT_FILE=~/.local/state/custom-desktop/keyboard-layouts
mkdir -p "$(dirname "$KEYBOARD_LAYOUT_FILE")"
touch "$KEYBOARD_LAYOUT_FILE"

# Main command
main_command="$1"
shift

# Prompt user to select a keyboard if not provided
#
# $1: optional keyboard name
# $2: fzf header prompt
select_keyboard() {
	local keyboard="${1:-}"
	local header="${2:-Select keyboard}"

	if [[ -z "$keyboard" ]]; then
		if [[ -z "${CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND:-}" ]]; then
			echo "CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND must be set" >&2
			exit 1
		fi

		keyboard=$(bash -c "$CUSTOM_DESKTOP_GET_KEYBOARDS_NAMES_COMMAND" | fzf --header="$header")
	fi

	printf "%s" "$keyboard"
}

# Prompt for a keyboard with an existing configuration
#
# $1: optional keyboard name
# $2: fzf header prompt
select_already_registered_keyboard() {
	local keyboard="${1:-}"
	local header="${2:-Select keyboard}"

	if [[ -z "$keyboard" ]]; then
		keyboard=$(cut -f1 "$KEYBOARD_LAYOUT_FILE" | fzf --header="$header") || exit 1
	fi

	printf "%s" "$keyboard"
}

# Remove a keyboard entry from the configuration file.
#
# $1: name of the keyboard to remove.
remove_keyboard_from_file() {
	local keyboard="$1"

	[[ -z "$keyboard" ]] && return 0

	KEYBOARD="$keyboard" perl -i -ne '
		print unless index($_, $ENV{KEYBOARD} . "\t") == 0
	' "$KEYBOARD_LAYOUT_FILE"
}

# Get the layout and variant for a keyboard.
#
# $1: name of the keyboard to look up.
get_keyboard_layout() {
	local keyboard="$1"

	KEYBOARD="$keyboard" perl -ne '
		my $prefix = $ENV{KEYBOARD} . "\t";

		if (index($_, $prefix) == 0) {
			print substr($_, length($prefix));
			$found = 1;
			last;
		}

		END { exit($found ? 0 : 1); }
	' "$KEYBOARD_LAYOUT_FILE"
}

# Call the keyboard update callback
call_on_keyboard_change_callback() {
	local keyboard="$1"
	local layout="${2:-}"
	local variant="${3:-}"

	if [[ -n "${CUSTOM_DESKTOP_ON_KEYBOARDS_UDPATED_COMMAND:-}" ]]; then
		bash -c "$CUSTOM_DESKTOP_ON_KEYBOARDS_UDPATED_COMMAND \"\$1\" \"\$2\" \"\$3\"" \
			_ "$keyboard" "$layout" "$variant"
	fi
}

case "$main_command" in
	set-layout)
		keyboard=$(select_keyboard "${1:-}" "Select keyboard to set layout")

		# Select layout
		layout="${2:-}"
		if [[ -z "$layout" ]]; then
			layout=$(localectl list-x11-keymap-layouts | fzf --header='Select keyboard layout') || exit 1
		fi

		# Select optional variant
		variant="${3:-}"
		if [[ -z "$variant" ]]; then
			variants=$(localectl list-x11-keymap-variants "$layout" 2>/dev/null)

			if [[ -n "$variants" ]]; then
				variant=$(printf "%s\n" "$variants" |
					fzf --header="Select variant for $layout (ESC for none)" || true)
			fi
		fi

		# Remove previous configuration
		remove_keyboard_from_file "$keyboard"

		# Save layout and variant
		printf "%s\t%s\t%s\n" "$keyboard" "$layout" "$variant" >> "$KEYBOARD_LAYOUT_FILE"

		# Notify callback
		call_on_keyboard_change_callback "$keyboard" "$layout" "$variant"
		;;

	rm-layout)
		keyboard=$(select_already_registered_keyboard "${1:-}" "Select keyboard to remove layout")

		remove_keyboard_from_file "$keyboard"
		call_on_keyboard_change_callback "$keyboard" "" ""
		;;

	get-layout)
		keyboard=$(select_keyboard "${1:-}" "Select keyboard to get layout")

		if ! get_keyboard_layout "$keyboard"; then
			echo "No layout configured for keyboard: $keyboard" >&2
			exit 1
		fi
		;;

	list)
		cat "$KEYBOARD_LAYOUT_FILE"
		;;

	*)
		echo "Unknown command: $main_command" >&2
		exit 1
		;;
esac
