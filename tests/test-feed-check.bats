#!/usr/bin/env bats
# feed-check: when a feed release is downloadable but not offered by
# DistroHopper, it must open a (deduplicated) GitHub issue.

setup() {
        REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
        # Load only open_feed_issue() from feed-check, not the whole script.
        source <(awk '/^open_feed_issue\(\)/ {copy=1} /^PASS=0/ {copy=0} copy' \
                "${REPO_ROOT}/feed-check")
}

# curl stub: records its invocation, answers the open-issues listing from
# GET_LISTING, and answers POST requests with a fake created-issue payload.
stub_curl() {
        curl() {
                printf '%s\n' "$*" >>"${CURL_LOG}"
                if printf '%s\n' "$*" | grep -q -- "--request POST"; then
                        echo '{"html_url": "https://github.com/oSoWoSo/DistroHopper/issues/123"}'
                else
                        printf '%s\n' "${GET_LISTING}"
                fi
        }
}

@test "feed-check skips issue creation without credentials" {
        unset GITHUB_TOKEN GH_TOKEN GITHUB_REPOSITORY
        run open_feed_issue "grml" "https://example.org/grml-full-2026.12-amd64.iso" "grml-full-2026.12-amd64.iso"
        [ "${status}" -eq 0 ]
        [ -z "${output}" ]
}

@test "feed-check opens an issue when the ISO is not offered" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        GET_LISTING='[]'
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/grml-full-2026.12-amd64.iso" "grml-full-2026.12-amd64.iso"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *"ISSUE: opened https://github.com/oSoWoSo/DistroHopper/issues/123"* ]]
        # Exactly one POST (creation), no duplicate creation.
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 1 ]
}

@test "feed-check does not re-open an issue that already tracks the ISO" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        GET_LISTING='[
          {"title": "something else", "body": "no mention"},
          {"title": "grml-full-2026.12-amd64.iso not offered", "body": "ISO grml-full-2026.12-amd64.iso", "html_url": "https://github.com/oSoWoSo/DistroHopper/issues/99"}
        ]'
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/grml-full-2026.12-amd64.iso" "grml-full-2026.12-amd64.iso"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *"already tracked at https://github.com/oSoWoSo/DistroHopper/issues/99"* ]]
        # No POST at all — the issue already exists.
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 0 ]
}