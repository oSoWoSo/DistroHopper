#!/usr/bin/env bash
# Apply upstream quickemu changes to the vendored copies in this repository,
# preserving DistroHopper's local patches. Called by
# .github/workflows/sync-upstream.yml (runs locally for testing too).
#
# Model:
#   upstream/baseline/<file>  snapshot of the upstream file that the current
#                             local file is derived from.
#   upstream/stamp.json       upstream repo/branch/sha of the last applied sync.
#
# For every vendored file:
#   - local   == upstream        nothing to do
#   - local   == baseline        clean fast-forward to upstream
#   - otherwise                  three-way merge (ours, base, upstream HEAD);
#                                conflicts are left with markers for a PR.
#
# On the first run there is no baseline: the current upstream files are only
# recorded, so future upstream changes can be merged safely.
#
# Writes a shell-sourceable state file (default $RUNNER_TEMP/upstream-sync-state)
# used by the workflow to decide between commit / push and open-a-PR.
set -euo pipefail

UPSTREAM_REPO="${UPSTREAM_REPO:-quickemu-project/quickemu}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-master}"
VENDORED_FILES="${UPSTREAM_VENDORED_FILES:-quickemu quickget chunkcheck quickreport}"
BASELINE_DIR="${UPSTREAM_BASELINE_DIR:-upstream/baseline}"
STAMP_FILE="${UPSTREAM_STAMP_FILE:-upstream/stamp.json}"
STATE_FILE="${UPSTREAM_STATE_FILE:-/tmp/upstream-sync-state}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

CHANGED=()
CONFLICTED=()
BASELINE_CREATED=0

echo "== Fetching ${UPSTREAM_REPO} (${UPSTREAM_BRANCH}) =="
git remote remove upstream 2>/dev/null || true
git remote add upstream "https://github.com/${UPSTREAM_REPO}.git"
git fetch --depth=1 upstream "${UPSTREAM_BRANCH}" >/dev/null
UPSTREAM_SHA="$(git rev-parse "upstream/${UPSTREAM_BRANCH}")"
echo "Upstream HEAD: ${UPSTREAM_SHA}"

mkdir -p "${BASELINE_DIR}"

for file in ${VENDORED_FILES}; do
    if ! git cat-file -e "upstream/${UPSTREAM_BRANCH}:${file}" 2>/dev/null; then
        echo "WARN: upstream no longer ships '${file}'"
        if [ -f "${file}" ]; then
            CONFLICTED+=("${file} (removed upstream)")
        fi
        continue
    fi
    git show "upstream/${UPSTREAM_BRANCH}:${file}" > "${TMP}/${file}"

    baseline="${BASELINE_DIR}/${file}"
    if [ ! -f "${baseline}" ]; then
        cp "${TMP}/${file}" "${baseline}"
        BASELINE_CREATED=1
        echo "baseline recorded for ${file} (${UPSTREAM_SHA:0:12})"
        continue
    fi

    if cmp -s "${file}" "${TMP}/${file}"; then
        cp "${TMP}/${file}" "${baseline}"   # keep baseline pinned to upstream HEAD
        echo "already in sync: ${file}"
        continue
    fi

    if cmp -s "${file}" "${baseline}"; then
        cp "${TMP}/${file}" "${file}"
        cp "${TMP}/${file}" "${baseline}"
        CHANGED+=("${file}: updated")
        echo "updated ${file}"
        continue
    fi

    # DistroHopper patches live on top of the baseline -> three-way merge.
    set +e
    git merge-file -p "${file}" "${baseline}" "${TMP}/${file}" > "${TMP}/${file}.merged"
    rc=$?
    set -e
    if [ "${rc}" -eq 0 ]; then
        if cmp -s "${TMP}/${file}.merged" "${file}"; then
            # No effective change (e.g. baseline and upstream are identical).
            echo "no effective change for ${file}"
            cp "${TMP}/${file}" "${baseline}"   # keep baseline pinned to upstream HEAD
        else
            mv "${TMP}/${file}.merged" "${file}"
            cp "${TMP}/${file}" "${baseline}"
            CHANGED+=("${file}: merged")
            echo "3-way merged ${file} (clean)"
        fi
    elif [ "${rc}" -eq 1 ]; then
        mv "${TMP}/${file}.merged" "${file}"
        CONFLICTED+=("${file}")
        echo "CONFLICT in ${file}: conflict markers written, manual resolution needed"
    else
        echo "ERROR: git merge-file failed for ${file} (rc=${rc})"
        exit 1
    fi
done

mkdir -p "$(dirname "${STAMP_FILE}")"
cat > "${STAMP_FILE}" <<JSON
{
  "repo": "${UPSTREAM_REPO}",
  "branch": "${UPSTREAM_BRANCH}",
  "sha": "${UPSTREAM_SHA}",
  "sync_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
JSON

if [ "${#CHANGED[@]}" -gt 0 ]; then
    CHANGED_FILES="$(printf '%s; ' "${CHANGED[@]}")"
else
    CHANGED_FILES=""
fi
if [ "${#CONFLICTED[@]}" -gt 0 ]; then
    CONFLICT_FILES="$(printf '%s; ' "${CONFLICTED[@]}")"
else
    CONFLICT_FILES=""
fi

cat > "${STATE_FILE}" <<EOF
UPSTREAM_REPO=${UPSTREAM_REPO}
UPSTREAM_BRANCH=${UPSTREAM_BRANCH}
UPSTREAM_SHA=${UPSTREAM_SHA}
UPSTREAM_SHORT=${UPSTREAM_SHA:0:12}
FIRST_RUN=${BASELINE_CREATED}
CHANGED=${#CHANGED[@]}
CONFLICTS=${#CONFLICTED[@]}
CONFLICT_FILES='${CONFLICT_FILES}'
CHANGED_FILES='${CHANGED_FILES}'
EOF

echo
echo "== Summary =="
echo "Changed:       ${#CHANGED[@]}"
echo "Conflicts:     ${#CONFLICTED[@]}"
echo "First run:     ${BASELINE_CREATED}"
echo "State:         ${STATE_FILE}"
for entry in "${CHANGED[@]}"; do
    echo "  + ${entry}"
done
for entry in "${CONFLICTED[@]}"; do
    echo "  ! ${entry} (conflict)"
done