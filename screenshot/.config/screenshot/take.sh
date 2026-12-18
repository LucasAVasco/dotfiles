#!/bin/bash
#
# Screenshot utility. Works in Xorg and Wayland.
#
# The screenshots are saved at '~/Pictures/' folder (this behavior can be overridden with the '-o|--output_file' option). You can select the
# area to grab with the '-i|-interactive' option. You can send the screenshot to the clipboard with the '-c|--clipboard' option.
#
# Example:
#
# `./take.sh -o out-file-name.png -i -c`: Takes an interactive screenshot, copy to clipboard and save to 'out-file-name.png'
#
# Dependencies:
# - tee
# - notify-send
# - maim (Xorg)
# - slop (Xorg, interactive screenshot)
# - grim (Wayland)
# - slurp (Wayland, interactive screenshot)
# - My 'clipboard/.config/clipboard/copy.sh' script (copy to clipboard)

source ~/.local/lib/dotfiles/bash/strict.sh
source ~/.local/lib/dotfiles/bash/linux/clipboard.sh
source ~/.local/lib/dotfiles/bash/linux/session.sh
source ~/.local/lib/dotfiles/bash/security/external_software.sh

output_file=''
interactive='n'
save2clipboard='n'

while [[ $# -gt 0 ]]; do
	case "$1" in
		-o | --output_file )
			output_file="$2"
			shift
			;;

		-i | --interactive)
			interactive='y'
			;;

		-c | --clipboard )
			save2clipboard='y'
			;;

		*)
			echo "Unknow option: '$1'"
			exit 1
			;;
	esac

	shift
done

# Effective output file
effective_output_file="$output_file"
auto_delete_output_file=n
if [[ -z "$effective_output_file" ]]; then
	folder="$HOME/Pictures/screenshots"
	mkdir -p "$folder"
	effective_output_file="$folder/$(date '+%F_%Hh%Mmin%S').png"

elif [[ "$effective_output_file" == '/dev/null' || "$effective_output_file" == '-' ]]; then
	auto_delete_output_file=y
	effective_output_file="$(mktempdir --tmpdir screenshots-take-"$UID" screen-shoot-XXXXXXX.png)"
	trap "rm $effective_output_file" EXIT
fi

# Command to take a screenshot
screenshot_cmd=()

case $(linux_session_get_type) in
	x11)
		screenshot_cmd=(maim)
		if [[ $interactive == 'y' ]]; then
			screenshot_cmd+=(-g "$(slop)")
		fi
		;;

	wayland)
		screenshot_cmd=(grim)
		if [[ $interactive == 'y' ]]; then
			region=$(slurp -w 1 -f "%x %y %w %h")
			x=$(echo "$region" | cut -d ' ' -f 1)
			y=$(echo "$region" | cut -d ' ' -f 2)
			w=$(echo "$region" | cut -d ' ' -f 3)
			h=$(echo "$region" | cut -d ' ' -f 4)

			# Removes the border
			x=$((x+1))
			y=$((y+1))
			w=$((w-2))
			h=$((h-2))

			screenshot_cmd+=(-g "${x},${y} ${w}x${h}" -)
		else
			screenshot_cmd+=(-)
		fi
		;;

	*)
		echo "Unsupported session type: '$(linux_session_get_type)'" >&2
		exit 1
esac

# Takes the screenshot
if [[ $save2clipboard == 'y' ]]; then
	"${screenshot_cmd[@]}" | tee "$effective_output_file" | ~/.config/clipboard/copy.sh --stdin -t image/png
else
	"${screenshot_cmd[@]}" > "$effective_output_file"
fi

# Notifies
action_args=(--action=view=View --action=edit=Edit)
if [[ "$security_external_software_allowed" == y ]]; then
	action_args+=(--action=ocr=OCR)
fi
if [[ "$auto_delete_output_file" == n && "$save2clipboard" == y ]]; then
	message="Copied to clipboard and saved to: '$effective_output_file'"
elif [[ "$auto_delete_output_file" == n ]]; then
	message="Saved to: '$effective_output_file'"
elif [[ "$save2clipboard" == y ]]; then
	message="Copied to clipboard"
else
	message="Not saved"
fi
action=$(notify-send "Screenshot take" "$message" ${action_args[@]})

case "$action" in
	view)
		gthumb "$effective_output_file"
		linux_clipboard_copy -t image/png < "$effective_output_file"
		;;

	edit)
		gimp "$effective_output_file"
		linux_clipboard_copy -t image/png < "$effective_output_file"
		;;

	ocr) # Convert the image to text
		source ~/.local/lib/dotfiles/bash/dialog/dialog.sh

		# Target format
		selection=$(dialog_ask_selection 'Convert to' TeX-Math Markdown)
		if [[ -z "$selection" ]]; then
			echo 'User canceled selection, aborting...' >&2
			exit 0
		fi

		# Converted file
		extension=''
		case "$selection" in
			TeX-Math)
				extension=tex
				;;

			Markdown)
				extension=md
				;;

			*)
				echo "Unknow selection" >&2
				exit 1
				;;
		esac

		converted_file="$(mktempdir --tmpdir screenshots-take-OCR-"$UID" screen-shoot-XXXXXXX."$extension")"
		trap "rm $converted_file" EXIT

		# Converts in a new terminal instance, so the user can see the process and open the result with the default text editor
		case "$selection" in
			TeX-Math)
				default_term_synced convert-img -f tex-math -o "$converted_file" "$effective_output_file"
				default_text_editor_synced "$converted_file"
				;;

			Markdown)
				default_term_synced convert-img -f markdown -o "$converted_file" "$effective_output_file"
				default_text_editor_synced "$converted_file"
				;;

			*)
				echo "Unknow selection" >&2
				exit 1
				;;
		esac
		;;
esac

# Print the file to stdout
if [[ "$output_file" == '-' ]]; then
	cat "$effective_output_file"
fi
