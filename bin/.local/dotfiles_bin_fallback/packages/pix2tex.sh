#!/bin/bash
#
# pix2tex (https://github.com/lukas-blecher/LaTeX-OCR/) package.

set -e

source ~/.local/lib/dotfiles/bash/install/uv.sh

case "$1" in
	i | u)
		install_uv_install_tool 'pix2tex[gui]'
		;;

	r)
		install_uv_remove_tool 'pix2tex'
		;;
esac
