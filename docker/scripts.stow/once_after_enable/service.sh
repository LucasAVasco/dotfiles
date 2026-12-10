#!/bin/bash

# Does not enable docker service if the user can not install external software
[ "$ALLOW_EXTERNAL_SOFTWARE" != 'y' ] && exit

if ! grep $USER /etc/subgid > /dev/null; then
	echo 'Your user is not in the "subgid" group. Please add it. See https://wiki.archlinux.org/title/Docker#Rootless_Docker_daemon' >&2
	exit 1
fi

if ! grep $USER /etc/subuid > /dev/null; then
	echo 'Your user is not in the "subuid" group. Please add it. See https://wiki.archlinux.org/title/Docker#Rootless_Docker_daemon' >&2
	exit 1
fi

# Starts the service
systemctl --user enable --now docker
docker info | grep rootless > /dev/null || {
	echo 'Can not find rootless Docker in the "docker info" command. This script may fail to enable rootless Docker...'
	exit 1
}

# Creates a rootless Docker context and switch to it (adapted from https://wiki.archlinux.org/title/Docker#Rootless_Docker_daemon)
docker context inspect rootless > /dev/null && echo 'Rootless Docker context already exists' || \
	docker context create rootless --description "Rootless mode" --docker "host=unix:///run/user/$(id -u)/docker.sock"
docker context use rootless
