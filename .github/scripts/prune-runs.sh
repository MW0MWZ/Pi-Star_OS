#!/bin/bash
# prune-runs.sh: delete old workflow runs (and with them their artifacts
# and logs), keeping the build run behind every release, any run not yet
# finished, and the newest few runs of each workflow. Run by the build
# after prune-releases.sh, so the releases left are the ones kept.
#
#   prune-runs.sh <owner/repo> <this run's id> <newest runs kept per workflow> [--dry-run]
#
# A release's run is the one whose artifact is Pi-Star_OS-<its tag>: its
# artifact is the way back if the release is deleted by mistake.
#
# Before anything is deleted, the keep and delete lists are printed and it
# stops (exit 1, nothing deleted) unless: this run is kept, every run to
# delete has finished, and no run to delete is a release's. Deleting is one
# run at a time, each checked again first.
set -euo pipefail

repo=${1:?owner/repo}
self=${2:?this run id}
recent=${3:?newest runs kept per workflow}
dry=${4:-}

fail() { echo "REFUSED: $*" >&2; echo "Nothing more deleted." >&2; exit 1; }

[[ $self =~ ^[0-9]+$ ]] || fail "run id '$self' is not a number"
[[ $recent =~ ^[1-9][0-9]*$ ]] || fail "runs kept per workflow '$recent' is not a number of 1 or more"

# Releases (drafts too: a draft's run is kept) and the run behind each
releases=$(gh api --paginate "repos/$repo/releases" -q '.[].tag_name' | sort -u)
artifacts=$(gh api --paginate "repos/$repo/actions/artifacts" -q '.artifacts[] | [.name, (.workflow_run.id | tostring)] | @tsv')
release_runs=""
while read -r t; do
	[ -n "$t" ] || continue
	r=$(awk -F'\t' -v n="Pi-Star_OS-$t" '$1 == n {print $2}' <<<"$artifacts" | sort -u)
	if [ -z "$r" ]; then
		echo "Release $t: no build run found (artifact gone)"
	else
		while read -r id; do
			echo "Release $t: run $id"
			release_runs+="$id"$'\n'
		done <<<"$r"
	fi
done <<<"$releases"

# Runs: id, workflow, status, created, name, newest first
runs=$(gh api --paginate "repos/$repo/actions/runs" -q '.workflow_runs[] | [(.id | tostring), (.workflow_id | tostring), .status, .created_at, .name] | @tsv' | sort -t$'\t' -k1,1nr)

in_list() { grep -qxF -- "$1" <<<"$2"; }

keep="" del="" seen=""
while IFS=$'\t' read -r id wf status created name; do
	[ -n "$id" ] || continue
	n=$(grep -cxF -- "$wf" <<<"$seen" || true)
	seen+="$wf"$'\n'
	why=""
	if [ "$id" = "$self" ]; then why="this run"
	elif [ "$status" != "completed" ]; then why="$status"
	elif in_list "$id" "$release_runs"; then why="a release's build"
	elif [ "$n" -lt "$recent" ]; then why="newest $recent of $name"
	fi
	line="$id  $created  $name"
	if [ -n "$why" ]; then
		keep+="$line  ($why)"$'\n'
	else
		del+="$id"$'\n'
		dellines+="$line"$'\n'
	fi
done <<<"$runs"

count() { grep -c . <<<"$1" || true; }
show() { local l; while read -r l; do [ -z "$l" ] || printf '  %-7s %s\n' "$1" "$l"; done; }
echo "== Runs: keep $(count "$keep")"; show keep <<<"$keep"
echo "== Runs: delete $(count "$del")"; show delete <<<"${dellines:-}"

# Checks: on any surprise, nothing is deleted
in_list "$self" "$(cut -f1 <<<"$runs")" || fail "this run ($self) is not in the run list"
! in_list "$self" "$del" || fail "this run ($self) would be deleted"
while read -r id; do
	[ -n "$id" ] || continue
	! in_list "$id" "$release_runs" || fail "run $id is a release's build"
	st=$(awk -F'\t' -v i="$id" '$1 == i {print $3}' <<<"$runs")
	[ "$st" = "completed" ] || fail "run $id has not finished ($st)"
done <<<"$del"
[ $(( $(count "$keep") + $(count "$del") )) -eq "$(count "$runs")" ] || fail "run counts do not add up"

if [ "$dry" = "--dry-run" ]; then
	echo "Dry run: nothing deleted."
	exit 0
fi

while read -r id; do
	[ -n "$id" ] || continue
	# Checked again: finished, and not a release's
	st=$(gh api "repos/$repo/actions/runs/$id" -q .status)
	[ "$st" = "completed" ] || fail "run $id has not finished ($st)"
	if gh api "repos/$repo/actions/runs/$id/artifacts" -q '.artifacts[].name' | sed 's/^Pi-Star_OS-//' | grep -qxF -f <(echo "$releases"); then
		fail "run $id holds a release's artifact"
	fi
	echo "Deleting run $id"
	gh api --method DELETE "repos/$repo/actions/runs/$id"
done <<<"$del"

echo "Done."
