lua="${XDG_CONFIG_HOME:-$HOME/.config}/nvim/lua/workspaces"
key='[A-Za-z]+-[0-9]+'

# Jira link -> its key; anything else unchanged.
if [[ "${1:-}" == "--key" ]]; then
	if [[ "$2" =~ ^https?:// && "$2" =~ ($key) ]]; then
		echo "${BASH_REMATCH[1]^^}"
	else
		echo "$2"
	fi
	exit 0
fi

fail() {
	read -rsn1 -p "press any key"
	exit 1
}

if [[ "${1:-}" == "--remove" ]]; then
	read -rp "Remove workspace $2 (worktrees and farm)? [y/N] " answer
	[[ "$answer" == [yY] ]] || exit 0
	nvim -l "$lua/cli.lua" remove "$2" || fail
	exit 0
fi

out=$(
	nvim -l "$lua/cli.lua" list |
		fzf --print-query \
			--prompt "workspace> " \
			--header "enter: open (or create from query)  ctrl-d: remove" \
			--bind "change:transform-query($0 --key {q})" \
			--bind "ctrl-d:execute($0 --remove {1})+reload(nvim -l $lua/cli.lua list)"
)
status=$?
# 1 = no match: the query names a new workspace.
[[ $status -eq 0 || $status -eq 1 ]] || exit 0

{
	read -r query
	read -r selection
} <<<"$out"
# A key-shaped query wins over the fuzzy selection.
if [[ "$query" =~ ^$key$ ]]; then
	ticket=$query
elif [[ -n "$selection" ]]; then
	ticket=${selection%% *}
else
	echo "invalid ticket: '$query' (expected letters-numbers, e.g. CLOUD-1234)"
	fail
fi
ticket=${ticket^^}

farm=$(nvim -l "$lua/sync.lua" "$ticket") || fail
if [[ ! -s "$farm/.title" ]]; then
	# JIRA_API_TOKEN is a fish universal variable.
	# shellcheck disable=SC2016
	title=$(fish -c 'jira issue view $argv[1] --raw' "$ticket" 2>/dev/null | jq -r '.fields.summary // empty')
	[[ -n "$title" ]] && printf '%s\n' "$title" >"$farm/.title"
fi
open -na WezTerm --args start --always-new-process --cwd "$farm" -- fish -l -c nvim
