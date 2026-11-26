#!/bin/bash
#
# Forcefully pull the current repository from another user.
# Preserves the current HEAD in a backup branch and any
# uncommitted changes in a Git stash before resetting.

source ~/.local/lib/dotfiles/bash/strict.sh

source ./lib/sync_repo.sh
source ~/.local/custom_scripts/libs/scripts.sh
source ~/.local/lib/dotfiles/bash/dialog/dialog.sh

# Runs all commands in the current directory.
scripts_cd_to_invoke_dir

# Select the user to pull.
user_to_copy=$(cd "$SYNC_FOLDER" && find -maxdepth 1 -regex './\w*' -type d | fzf)

if [[ -z "$user_to_copy" ]]; then
	echo 'User to copy not provided. Aborting' >&2
	exit 1
fi

# Fetch the selected user's repository.
remote=$(sync_folder_git_set_remote_current_repo "$user_to_copy")
git fetch "$remote"

if [[ $(dialog_ask_boolean "Force pull?" 'n') == 'n' ]]; then
	echo 'Operation aborted...' >&2
	exit 1
fi

# Preserve the current HEAD.
backup_branch="backup/force-pull-$(date +%Y%m%d-%H%M%S)"
git branch "$backup_branch" HEAD

# Preserve staged, unstaged and untracked changes.
if [[ -n $(git status --porcelain) ]]; then
	git stash push --include-untracked -m "Backup before force pull"

	echo "Working tree changes preserved in stash."
fi

# Synchronize with the remote.
if ! git reset --hard "$remote/main"; then
	echo "Reset failed. Previous HEAD preserved in branch: $backup_branch" >&2
	echo "Any stashed changes remain available through git stash." >&2
	exit 1
fi

echo "Repository synchronized successfully."
echo "Previous HEAD preserved in branch: $backup_branch"
