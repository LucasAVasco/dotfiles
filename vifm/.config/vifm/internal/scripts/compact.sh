#!/bin/bash
#
# Compact files
#
# Usage: compact.sh [format] [output] -- <files...>
#
# 'format' and 'output' are optional. The '--' and 'files' are required.

source ~/.local/lib/dotfiles/bash/strict.sh

# Command line arguments
format=''
if [[ "${1:-}" != '--' ]]; then
	format="${1:-}"
	shift
fi

output=''
if [[ "${1:-}" != '--' ]]; then
	output="${1:-}"
	shift
fi

# End of arguments (separator between command line and files)
if [[ "${1:-}" == "--" ]]; then
	shift
fi

# Compact the files
archive pack --format "$format" --output "$output" -- "$@"
