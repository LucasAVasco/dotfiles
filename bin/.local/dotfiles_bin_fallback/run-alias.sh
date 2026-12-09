#!/bin/bash
#
# Internal script to run aliases. Used by the './lib/alias.sh' library.
#
# $1: target package.
# $@: commands that will be forwarded to the target package.

source ~/.local/lib/dotfiles/bash/strict.sh

source ~/.local/dotfiles_bin_fallback/lib.sh

run_package_script "$@"
