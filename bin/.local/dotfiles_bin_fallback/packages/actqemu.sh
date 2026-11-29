#!/bin/bash
#
# actqemu (https://github.com/LucasAVasco/actqemu) package.

set -e

source ../lib/git.sh
source ../lib/bin.sh

case "$1" in
	i | u)
		install_git_init
		install_git_clone https://github.com/LucasAVasco/actqemu
		install_git_cd actqemu
		make install
		actqemu completion zsh > "$HOME/.local/share/zsh_completions/_actqemu"
		;;

	r)
		install_git_init
		install_git_clone https://github.com/LucasAVasco/actqemu
		install_git_cd actqemu
		make uninstall
		trash "$HOME/.local/share/zsh_completions/_actqemu"
		;;
esac
