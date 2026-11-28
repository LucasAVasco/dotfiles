# Opens the default file manager in the current directory. After closing it, it changes to the last directory visited by the file manager.
#
# Based in the official documentation at https://wiki.vifm.info/index.php/How_to_set_shell_working_directory_after_leaving_Vifm
#
# $@: Arguments to pass to file manager.
default_term_file_manager_cd() {
	# Choose a directory
	cwd_file="$(mktempdir --tmpdir "vimf-choose-dir-$USER" cwd-XXXXXXX)"
	command vifm --choose-dir "$cwd_file" "$@" < /dev/tty >/dev/tty
	chosen="$(cat $cwd_file)"
	rm "$cwd_file"

	# Validation
	if [[ -z "$chosen" ]]; then
		echo "Chosen directory empty" >&2
		return 1
	elif [[ ! -d "$chosen" ]]; then
		echo "$chosen is not a directory" >&2
		return 1
	fi

	# Change to the chosen directory
	cd "$chosen"
}
