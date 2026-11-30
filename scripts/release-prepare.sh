#!/usr/bin/env bash
# Opens the release-prep merge request (RELEASING.md): works out the version
# from the fragments since the last tag, renders them into CHANGELOG.md,
# commits it on release-prep/<version> and opens the merge request into main,
# or refreshes the one already open from that branch. CI runs it in the manual
# prepare_release job on main, as the release bot. Without the bot's token it
# stops after the commit: release-prep.patch holds the commit and
# release-prep-mr.md the merge request text.
#
# Usage: scripts/release-prepare.sh
#   The version is not an input. The fragment types decide it, counted from
#   the latest tag: a breaking-change entry a major, a feature, enhancement
#   or deprecation entry a minor, anything else a patch. A new MAJOR.MINOR
#   bumps versions.env in the same commit, so that the release workflow tags
#   the same number when the candidate merges. For another version, correct
#   the type in the fragment through a merge request and run again.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
. scripts/release-common.sh
require_tools git jq
if bot_available; then require_tools curl base64 ssh-keygen; fi   # the push and the merge request

if ! git diff --quiet -- "$CHANGELOG" "$VERSIONS_FILE"; then
  echo "release-prepare: ${CHANGELOG} or ${VERSIONS_FILE} has uncommitted changes; commit or discard them first" >&2
  exit 1
fi
check_go_mod_replace

fetch_release_tags || echo "release-prepare: warning, could not fetch the release tags from GitHub; using local tags" >&2

last=$(release_tags | head -n 1)
if [[ -z "$last" ]]; then
  echo "release-prepare: no vX.Y.Z tag found; the version is counted from the latest release" >&2
  exit 1
fi
if [[ -z "$(fragments_since "$last")" ]]; then
  echo "release-prepare: no fragments in .changelog since ${last}; nothing to release" >&2
  echo "release-prepare: a release needs at least one entry; add a fragment for it first" >&2
  exit 1
fi

# The fragments decide the version (RELEASING.md, "The version comes from the
# fragments"): nobody types it, so the log and the merge request say which
# entries it comes from and how to change it.
kind=$(fragments_bump "$last")
version=$(bump_version "$kind" "$last")
IFS=. read -r major minor _ <<< "${version#v}"
branch="release-prep/${version}"
title="Prepare release ${version}"

case "$kind" in
  major) why="a \`breaking-change\` entry calls for a major: $(bump_drivers major "$last"). The merge request of each links its plan (\`Breaking change plan:\`)." ;;
  minor)
    if [[ "${last#v}" == 0.* ]]; then
      why="below 1.0 a \`breaking-change\`, \`feature\`, \`enhancement\` or \`deprecation\` entry calls for a minor: $(bump_drivers minor "$last")."
    else
      why="a \`feature\`, \`enhancement\` or \`deprecation\` entry calls for a minor: $(bump_drivers minor "$last")."
    fi ;;
  *) why="none calls for more than a patch." ;;
esac
why="the fragments since \`${last}\` decide the version ($(fragment_type_counts "$last")), and ${why}"
echo "release-prepare: preparing ${version}, a ${kind} release: ${why//\`/}"
echo "release-prepare: for another version, correct the type in the fragment through a merge request into main and run prepare_release again (RELEASING.md, \"The version comes from the fragments\")"

# The branch comes first: go-changelog reads the repository through an
# in-memory clone that only follows branches and tags, so a detached HEAD,
# which every CI checkout is, fails with "object not found".
git checkout -q -B "$branch"
# versions.env follows the version: forward for a new MAJOR.MINOR, so that
# the release workflow tags the same number when the candidate merges, and
# back when a minor or major in flight returns to a smaller release.
if [[ "$(versions_env_major_minor)" != "${major}.${minor}" ]]; then
  set_versions_env "$major" "$minor"
  echo "release-prepare: ${VERSIONS_FILE} set to ${major}.${minor}"
fi
# The top section names a release in flight when it was prepared but never
# tagged: a different version replaces it (changelog-build.sh), and its
# candidate into release is closed below.
top=$(top_section_version)
replaced=""
if [[ -n "$top" && "$top" != "$version" ]] && ! tag_exists "$top"; then
  replaced=$top
  echo "release-prepare: ${top} was prepared but never tagged; ${version} replaces it, and rc/${top} is closed when this merges"
fi
scripts/changelog-build.sh

if git diff --quiet -- "$CHANGELOG"; then
  echo "release-prepare: ${CHANGELOG} already has the ${version} section for these fragments; nothing to do"
  # A corrected fragment that brings the version back to this one leaves the
  # other one's merge request behind.
  ! bot_available || close_superseded_mrs release-prep/ "${CI_DEFAULT_BRANCH:-main}" "$branch" "$version"
  exit 0
fi

if bot_available; then
  configure_bot_identity
else
  configure_fallback_identity
fi

git add "$CHANGELOG" "$VERSIONS_FILE"
git commit -q -m "$title" ${CI_PIPELINE_URL:+-m "Rendered by the prepare_release job: ${CI_PIPELINE_URL}"}
git format-patch -1 --stdout > release-prep.patch

{
  # shellcheck disable=SC2016 # markdown backticks, not a command
  printf '> **Why %s.** %s%s\n>\n> **Not the version you expected?** A fragment has the wrong type. Correct it in `.changelog/<MR>.txt` through a merge request into `main` (`.changelog/README.md`, "Types"), then run prepare_release again: it opens the merge request for the new version and closes this one.\n\n' "$version" "$(tr '[:lower:]' '[:upper:]' <<< "${why:0:1}")" "${why:1}"
  # shellcheck disable=SC2016 # markdown backticks, not a command
  [[ -z "$replaced" ]] || printf '> **Note.** This replaces the `%s` section, prepared but never tagged. When this merges, the candidate for `%s` opens and `rc/%s` is closed; do not merge `rc/%s` meanwhile.\n\n' "$replaced" "$version" "$replaced" "$replaced"
  cat <<MR
The \`${version}\` section of \`CHANGELOG.md\`, rendered from the fragments merged since \`${last}\`: this is what the release announces. Opened by the prepare_release job${CI_PIPELINE_URL:+ (${CI_PIPELINE_URL})}.

Review the wording and merge. A wrong entry is fixed in its fragment, through a merge request into \`main\`, and prepare_release run again: the release manifest is built from the fragments, and the next run replaces this section. The next pipeline on \`main\` cuts \`rc/${version}\` and opens the merge request into \`release\`. If more work should ship, merge it first and run prepare_release again: the section is rendered again and this merge request updated, or replaced by one for another version when the new fragments call for it.

### ${version}

MR
  RELEASE_VERSION='' scripts/release-notes.sh
} > release-prep-mr.md

if ! bot_available; then
  echo "release-prepare: committed ${title} on ${branch}; the commit is in release-prep.patch and the merge request text in release-prep-mr.md"
  echo "release-prepare: no bot token, so nothing was pushed. Push the branch and open the merge request into main yourself: git push -u origin ${branch}"
  exit 0
fi

bot_push HEAD "$branch"
open_or_update_mr "$branch" "${CI_DEFAULT_BRANCH:-main}" "$title" release-prep-mr.md \
  "$(jq -n --argjson assignees "$(assignee_ids)" '{ remove_source_branch: true, squash: true, assignee_ids: $assignees }')"
close_superseded_mrs release-prep/ "${CI_DEFAULT_BRANCH:-main}" "$branch" "$version"
