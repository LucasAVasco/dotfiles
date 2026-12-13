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
zsh_comp_dir="$HOME/.local/share/zsh_completions"
zsh_comp_manifest="$shim_root/.zsh-completions"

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
			p="${p%/*}/$next"
		fi
		[[ "$p" == /nix/* ]] && break
	done
	current_target="$p"
}

resolve_profile_target
if [ "$force" -eq 0 ] && [ -x "$shim_runner" ] && [ -f "$target_cache" ]; then
	if IFS= read -r cached_target < "$target_cache" && [ "$cached_target" = "$current_target" ]; then
		exit 0
	fi
fi

mkdir -p "$shim_bin" "$zsh_comp_dir"

cat <<'SHIM_EOF' > "$shim_runner"
#!/bin/sh
cmd="${0##*/}"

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

sync_profile_cmd='
	ls -1A "$HOME/.nix-profile/bin" 2>/dev/null || true
	printf "__NIX_RESHIM_ZSH_COMPS__\n"
	comp_src="$HOME/.nix-profile/share/zsh/site-functions"
	if [ -d "$comp_src" ]; then
		for f in "$comp_src"/_*; do
			[ -f "$f" ] || continue
			name="${f##*/}"
			cp -L --remove-destination "$f" "$1/$name" 2>/dev/null || continue
			chmod 644 "$1/$name" 2>/dev/null || true
			printf "%s\n" "$name"
		done
	fi
'

if [ -d /nix/store ]; then
	sync_output="$(sh -c "$sync_profile_cmd" _ "$zsh_comp_dir" 2>/dev/null || true)"
else
	sync_output="$(nix-user-chroot "$HOME/.nix" sh -c "$sync_profile_cmd" _ "$zsh_comp_dir" 2>/dev/null || true)"
fi

profile_bins="${sync_output%%__NIX_RESHIM_ZSH_COMPS__*}"
zsh_comps="${sync_output#*__NIX_RESHIM_ZSH_COMPS__}"
if [ "$zsh_comps" = "$sync_output" ]; then
	zsh_comps=""
fi

declare -A desired_cmds=()
while IFS= read -r cmd; do
	[ -z "$cmd" ] && continue
	[ -n "${excluded_cmds[$cmd]}" ] && continue
	desired_cmds["$cmd"]=1
	if [ "$force" -eq 1 ] || [ ! -L "$shim_bin/$cmd" ]; then
		ln -sf ../shim "$shim_bin/$cmd"
	fi
done <<< "$profile_bins"

shopt -s nullglob dotglob
stale_shims=()
for existing in "$shim_bin"/*; do
	cmd="${existing##*/}"
	if [ -z "${desired_cmds[$cmd]}" ]; then
		stale_shims+=("$existing")
	fi
done
if [ "${#stale_shims[@]}" -gt 0 ]; then
	rm -f "${stale_shims[@]}"
fi

declare -A desired_comps=()
while IFS= read -r comp; do
	[ -z "$comp" ] && continue
	desired_comps["$comp"]=1
done <<< "$zsh_comps"

if [ -f "$zsh_comp_manifest" ]; then
	stale_comps=()
	while IFS= read -r prev_comp; do
		[ -z "$prev_comp" ] && continue
		if [ -z "${desired_comps[$prev_comp]}" ]; then
			stale_comps+=("$zsh_comp_dir/$prev_comp")
		fi
	done < "$zsh_comp_manifest"
	if [ "${#stale_comps[@]}" -gt 0 ]; then
		rm -f "${stale_comps[@]}"
	fi
fi

if [ "${#desired_comps[@]}" -gt 0 ]; then
	printf '%s\n' "${!desired_comps[@]}" > "$zsh_comp_manifest"
else
	rm -f "$zsh_comp_manifest"
fi

printf '%s\n' "$current_target" > "$target_cache"
