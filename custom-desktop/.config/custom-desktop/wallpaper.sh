#!/bin/bash
#
# Update the wallpaper on startup.

source ~/.local/lib/dotfiles/bash/linux/session.sh

if [[ "$(linux_session_get_type)" == "x11" ]]; then
	~/.config/wallpaper/update-x11-wallpapaer.sh
fi
