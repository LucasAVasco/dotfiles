#!/bin/bash
#
# Library to manage Direnv and '.envrc' files.

# Get the path of the '.envrc' file in the current shell
direnv_get_file_path() {
	path=$(direnv status --json | jq .state.foundRC.path --join-output)
	if [[ "$path" == 'null' ]]; then
		path=''
	fi

	printf '%s' "$path"
}
