#!/bin/bash
#
# Update the wallpaper by setting the custom_desktop's normal wallpaper.

source ~/.local/lib/dotfiles/bash/strict.sh

wallpapaer_file=~/.local/share/custom_desktop/wallpaper/normal.jpg
if [[ ! -f "$wallpapaer_file" ]]; then
	exit 0
fi

exec xwallpaper --zoom "$wallpapaer_file"
