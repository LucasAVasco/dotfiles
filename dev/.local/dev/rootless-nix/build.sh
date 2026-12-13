#!/bin/bash
#
# Create shim binaries that execute 'nix' commands with 'nix-user-chroot'

set -e

# Does not run this scripts if the user can not install external software
[ "$ALLOW_EXTERNAL_SOFTWARE" != 'y' ] && return

# All operations are relative to the current directory
current_dir=$(dirname `realpath "${BASH_SOURCE[0]}"`)
cd "$current_dir"

# Nix commands to be masked (run with `nix-user-chroot`)
declare -a nix_commands=(
	nix
	nix-build
	nix-channel
	nix-collect-garbage
	nix-copy-closure
	nix-daemon
	nix-env
	nix-hash
	nix-instantiate
	nix-prefetch-url
	nix-shell
	nix-store
)

# Creates the bin directory
test -d ./bin && rm -r ./bin
mkdir ./bin
for command in "${nix_commands[@]}"; do
	if [ "$command" = "nix-env" ]; then
		cat <<-EOF > ./bin/"$command"
			#!/bin/bash

			nix-user-chroot ~/.nix 'nix-env' "\$@"
			status=\$?
			[ "\$status" -eq 0 ] && nix-reshim >/dev/null 2>&1 || true
			exit \$status
EOF
	elif [ "$command" = "nix" ]; then
		cat <<-EOF > ./bin/"$command"
			#!/bin/bash

			if [ -z "\$NIX_GET_COMPLETIONS" ] && [ "\$1" = "profile" ]; then
				case "\$2" in
					list|history|diff-closures|-h|--help|"")
						;;
					*)
						nix-user-chroot ~/.nix 'nix' "\$@"
						status=\$?
						[ "\$status" -eq 0 ] && nix-reshim >/dev/null 2>&1 || true
						exit \$status
						;;
				esac
			fi

			exec nix-user-chroot ~/.nix 'nix' "\$@"
EOF
	else
		cat <<-EOF > ./bin/"$command"
			#!/bin/bash

			exec nix-user-chroot ~/.nix '$command' "\$@"
EOF
	fi

	chmod +x ./bin/"$command"
done

# Copy the `nix-reshim` command to expose `~/.nix-profile/bin` binaries on the host PATH
cp ./nix-reshim.sh ./bin/nix-reshim
chmod +x ./bin/nix-reshim
