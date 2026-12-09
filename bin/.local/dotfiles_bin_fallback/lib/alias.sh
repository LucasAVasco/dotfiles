#!/bin/bash
#
# Library to configure a package as an alias to another one.

# Configure the current package as an alias to another package.
#
# $1: target package. The current package will be an alias to this one.
# $@: commands given to the current package. They will be forwarded to the target package.
alias_configure() {
	~/.local/dotfiles_bin_fallback/run-alias.sh "$@"
}
