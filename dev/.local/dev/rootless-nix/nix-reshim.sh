#!/bin/bash
#
# Sync host-visible shims for packages installed in ~/.nix-profile/bin.

set -e

force=0
if [ "$1" = "--force" ] || [ "$1" = "-f" ]; then
	force=1
fi

shim_root="$HOME/.local/share/rootless-nix"
shim_bin="$shim_root/bin"
shim_runner="$shim_root/shim"
target_cache="$shim_root/.profile-target"

# Exit quietly if rootless Nix is not set up
if [ ! -d "$HOME/.nix" ] || ! command -v nix-user-chroot >/dev/null 2>&1; then
	exit 0
fi

resolve_profile_target() {
	local p="$HOME/.nix-profile"
	local next
	while [ -L "$p" ]; do
		next="$(readlink "$p")"
		if [[ "$next" == /* ]]; then
			p="$next"
		else
			p="$(dirname "$p")/$next"
		fi
		[[ "$p" == /nix/* ]] && break
	done
	echo "$p"
}

current_target="$(resolve_profile_target)"
if [ "$force" -eq 0 ] && [ -x "$shim_runner" ] && [ -f "$target_cache" ]; then
	if [ "$(cat "$target_cache")" = "$current_target" ]; then
		exit 0
	fi
fi

mkdir -p "$shim_bin"

cat <<'SHIM_EOF' > "$shim_runner"
#!/bin/bash
cmd="$(basename "$0")"

# Avoid nesting nix-user-chroot if already inside the chroot
if [ -d /nix/store ]; then
	exec "$HOME/.nix-profile/bin/$cmd" "$@"
fi

exec nix-user-chroot "$HOME/.nix" "$HOME/.nix-profile/bin/$cmd" "$@"
SHIM_EOF
chmod 700 "$shim_runner"

# Core nix commands are managed separately in ~/.local/dotfiles_bin_fallback/bin
declare -A excluded_cmds=(
	[nix]=1
	[nix-build]=1
	[nix-channel]=1
	[nix-collect-garbage]=1
	[nix-copy-closure]=1
	[nix-daemon]=1
	[nix-env]=1
	[nix-hash]=1
	[nix-instantiate]=1
	[nix-prefetch-url]=1
	[nix-reshim]=1
	[nix-shell]=1
	[nix-store]=1
)

if [ -d /nix/store ]; then
	profile_bins="$(ls -1A "$HOME/.nix-profile/bin" 2>/dev/null || true)"
else
	profile_bins="$(nix-user-chroot "$HOME/.nix" ls -1A "$HOME/.nix-profile/bin" 2>/dev/null || true)"
fi

declare -A desired_cmds=()
while IFS= read -r cmd; do
	[ -z "$cmd" ] && continue
	[ -n "${excluded_cmds[$cmd]}" ] && continue
	desired_cmds["$cmd"]=1
	ln -sf ../shim "$shim_bin/$cmd"
done <<< "$profile_bins"

shopt -s nullglob dotglob
for existing in "$shim_bin"/*; do
	cmd="$(basename "$existing")"
	if [ -z "${desired_cmds[$cmd]}" ]; then
		rm -f "$existing"
	fi
done

printf '%s\n' "$current_target" > "$target_cache"
