#!/bin/bash
# prune-releases.sh: keep the newest KEEP releases and the newest KEEP tags,
# delete the rest. Run by the build after it publishes a release.
#
#   prune-releases.sh <owner/repo> <keep> <version just published> [--dry-run]
#
# "Newest" is by version, from the tag name: YYYY.MM.DD.RR, and the old
# vYYYY-MM-DD tags (as YYYY.MM.DD.0). Never by a GitHub date: a release's
# created_at is its commit's date, and many releases share one commit.
# A tag of any other form, and draft releases, are never touched.
#
# Before anything is deleted, the keep and delete lists are printed and it
# stops (exit 1, nothing deleted) unless: the version just published and
# GitHub's latest release are both kept, both are the newest version, and
# the counts add up. A kept release's tag is always kept. Deleting is one
# at a time, the latest release checked again before each.
set -euo pipefail

repo=${1:?owner/repo}
keep=${2:?keep}
must=${3:?version just published}
dry=${4:-}

fail() { echo "REFUSED: $*" >&2; echo "Nothing more deleted." >&2; exit 1; }

[[ $keep =~ ^[1-9][0-9]*$ ]] || fail "keep '$keep' is not a number of 1 or more"

# key <tag>: "YYYY MM DD RR" (sortable), or nothing for a tag of another form
key() {
	if [[ $1 =~ ^([0-9]{4})\.([0-9]{2})\.([0-9]{2})\.([0-9]+)$ ]]; then
		echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]} ${BASH_REMATCH[3]} ${BASH_REMATCH[4]}"
	elif [[ $1 =~ ^v([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]]; then
		echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]} ${BASH_REMATCH[3]} 0"
	fi
}

# newest_first: tag names on stdin, ours only, newest version first
newest_first() {
	local t k
	while read -r t; do
		[ -n "$t" ] || continue
		k=$(key "$t")
		if [ -n "$k" ]; then
			echo "$k $t"
		else
			echo "Not a version, left alone: $t" >&2
		fi
	done | sort -k1,1nr -k2,2nr -k3,3nr -k4,4nr | awk '{print $5}'
}

in_list() { grep -qxF -- "$1" <<<"$2"; }

latest() { gh api "repos/$repo/releases/latest" -q .tag_name; }

releases=$(gh api --paginate "repos/$repo/releases" -q '.[] | select(.draft | not) | .tag_name' | newest_first)
tags=$(gh api --paginate "repos/$repo/git/matching-refs/tags/" -q '.[].ref' | sed 's|^refs/tags/||' | newest_first)
drafts=$(gh api --paginate "repos/$repo/releases" -q '.[] | select(.draft) | .tag_name')
cur=$(latest)

keep_rel=$(head -n "$keep" <<<"$releases")
del_rel=$(tail -n +"$((keep + 1))" <<<"$releases")
# Tags: the newest KEEP, and every kept release's
keep_tag=$( (head -n "$keep" <<<"$tags"; echo "$keep_rel") | grep -v '^$' | newest_first 2>/dev/null | awk '!seen[$0]++')
del_tag=$(grep -vxF -f <(echo "$keep_tag") <<<"$tags" || true)

count() { grep -c . <<<"$1" || true; }
echo "Latest release: $cur; just published: $must; keeping $keep of each"
show() { local l; while read -r l; do [ -z "$l" ] || printf '  %-7s %s\n' "$1" "$l"; done; }
echo "== Releases: keep $(count "$keep_rel")"; show keep <<<"$keep_rel"
echo "== Releases: delete $(count "$del_rel")"; show delete <<<"$del_rel"
echo "== Tags: keep $(count "$keep_tag")"; show keep <<<"$keep_tag"
echo "== Tags: delete $(count "$del_tag")"; show delete <<<"$del_tag"

# Checks: on any surprise, nothing is deleted
[ -n "$(key "$must")" ] || fail "just published '$must' is not a version"
[ "$(head -n 1 <<<"$releases")" = "$must" ] || fail "the newest release is $(head -n 1 <<<"$releases"), not $must"
[ "$cur" = "$must" ] || fail "GitHub's latest release is $cur, not $must"
in_list "$must" "$keep_rel" || fail "$must is not in the releases kept"
in_list "$must" "$keep_tag" || fail "$must is not in the tags kept"
[ "$(head -n 1 <<<"$tags")" = "$must" ] || fail "the newest tag is $(head -n 1 <<<"$tags"), not $must"
[ $(( $(count "$keep_rel") + $(count "$del_rel") )) -eq "$(count "$releases")" ] || fail "release counts do not add up"
[ "$(count "$keep_rel")" -eq "$(( $(count "$releases") < keep ? $(count "$releases") : keep ))" ] || fail "not keeping $keep releases"
while read -r t; do
	[ -z "$t" ] || ! in_list "$t" "$keep_rel" || fail "release $t is both kept and deleted"
done <<<"$del_rel"
while read -r t; do
	[ -z "$t" ] || ! in_list "$t" "$keep_rel" || fail "tag $t belongs to a kept release"
done <<<"$del_tag"

if [ "$dry" = "--dry-run" ]; then
	echo "Dry run: nothing deleted."
	exit 0
fi

while read -r t; do
	[ -n "$t" ] || continue
	[ "$(latest)" = "$must" ] || fail "latest release is no longer $must"
	echo "Deleting release $t"
	gh release delete "$t" -R "$repo" --yes
done <<<"$del_rel"

while read -r t; do
	[ -n "$t" ] || continue
	[ "$(latest)" = "$must" ] || fail "latest release is no longer $must"
	if in_list "$t" "$drafts"; then
		echo "Tag $t has a draft release: left alone"
		continue
	fi
	if gh api "repos/$repo/releases/tags/$t" >/dev/null 2>&1; then
		fail "tag $t still has a release"
	fi
	echo "Deleting tag $t"
	gh api --method DELETE "repos/$repo/git/refs/tags/$t"
done <<<"$del_tag"

echo "Done."
