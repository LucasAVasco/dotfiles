#!/bin/bash
#
# Marker (https://github.com/datalab-to/marker) package.

set -e

source ~/.local/lib/dotfiles/bash/install/uv.sh

case "$1" in
	i | u)
		install_uv_install_tool 'marker-pdf[full]'
		;;

	r)
		install_uv_remove_tool 'marker-pdf[full]'
		;;
esac
