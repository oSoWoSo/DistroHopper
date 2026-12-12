#!/usr/bin/env bats
# feed-check: when a feed release is downloadable but not offered by
# DistroHopper, it must open a (deduplicated) GitHub issue.

setup() {
        REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
        # Load only open_feed_issue() from feed-check, not the whole script.
        source <(awk '/^open_feed_issue\(\)/ {copy=1} /^PASS=0/ {copy=0} copy' \
                "${REPO_ROOT}/feed-check")
}

# curl stub: records its invocation, answers the open-issues listing pages from
# GET_PAGE_<n>, and answers POST requests with a fake created-issue payload.
# LOOKUP_FAIL / POST_FAIL make the corresponding call fail.
stub_curl() {
        curl() {
                printf '%s\n' "$*" >>"${CURL_LOG}"
                if printf '%s\n' "$*" | grep -q -- "--request POST"; then
                        if [ "${POST_FAIL:-0}" = "1" ]; then
                                return 1
                        fi
                        printf '%s' "$(printf '%s\n' "$*" | sed -n 's/.*--data //p')" >"${POST_LOG}"
                        echo '{"html_url": "https://github.com/oSoWoSo/DistroHopper/issues/123"}'
                else
                        if [ "${LOOKUP_FAIL:-0}" = "1" ]; then
                                return 1
                        fi
                        local page
                        page="$(printf '%s\n' "$*" | sed -n 's/.*page=\([0-9]*\).*/\1/p')"
                        [ -n "${page}" ] || page=1
                        local var="GET_PAGE_${page}"
                        if [ -n "${!var:-}" ]; then
                                printf '%s\n' "${!var}"
                        else
                                echo '[]'
                        fi
                fi
        }
}

issue_on_page() {  # issue_on_page TITLE BODY URL → a one-issue page (JSON array)
        python3 -c 'import json,sys; print(json.dumps([{"title": sys.argv[1], "body": sys.argv[2], "html_url": sys.argv[3]}]))' "$1" "$2" "$3"
}

full_page_of_unrelated() {  # python-generated 100 unrelated issues
        python3 -c 'import json; print(json.dumps([{"title": "other-%d" % i, "body": "", "html_url": "https://x/%d" % i} for i in range(100)]))'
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
        POST_LOG="${BATS_TEST_TMPDIR}/post.json"
        export CURL_LOG POST_LOG
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/grml-full-2026.12-amd64.iso" "grml-full-2026.12-amd64.iso"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *"ISSUE: opened https://github.com/oSoWoSo/DistroHopper/issues/123"* ]]
        # Exactly one POST (creation), no duplicate creation.
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 1 ]
        # The issue body points at the real metadata refresh command.
        grep -q "dh-refresh grml" "${POST_LOG}"
}

@test "feed-check does not re-open an issue that already tracks the ISO" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        GET_PAGE_1='[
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

@test "feed-check finds a matching issue beyond the first page" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        # GitHub caps per_page at 100 and PRs consume page slots, so the match
        # can live on page 2. A full first page must not stop the scan.
        GET_PAGE_1="$(full_page_of_unrelated)"
        GET_PAGE_2="$(issue_on_page "grml-full-2026.12-amd64.iso not offered" "" "https://github.com/oSoWoSo/DistroHopper/issues/7")"
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/grml-full-2026.12-amd64.iso" "grml-full-2026.12-amd64.iso"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *"already tracked at https://github.com/oSoWoSo/DistroHopper/issues/7"* ]]
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 0 ]
        # Both pages were actually fetched ("page=1$" avoids matching per_page=100).
        [ "$(grep -c "page=1\$" "${CURL_LOG}")" -eq 1 ]
        [ "$(grep -c "page=2\$" "${CURL_LOG}")" -eq 1 ]
}

@test "feed-check ignores suffix and prefix lookalikes of the ISO name" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        # "foo.iso.sha256" and "barfoo.iso" must not suppress the issue for "foo.iso".
        GET_PAGE_1='[
          {"title": "checksum", "body": "SHA256: foo.iso.sha256", "html_url": "https://github.com/oSoWoSo/DistroHopper/issues/1"},
          {"title": "other", "body": "related to barfoo.iso", "html_url": "https://github.com/oSoWoSo/DistroHopper/issues/2"}
        ]'
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/foo.iso" "foo.iso"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *"ISSUE: opened"* ]]
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 1 ]
}

@test "feed-check fails closed when the dedup lookup errors" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        LOOKUP_FAIL=1
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/foo.iso" "foo.iso"
        [ "${status}" -eq 1 ]
        [[ "${output}" == *"dedup lookup failed"* ]]
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 0 ]
}

@test "feed-check fails closed when the dedup lookup returns malformed data" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        GET_PAGE_1='this is not json'
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/foo.iso" "foo.iso"
        [ "${status}" -eq 1 ]
        [[ "${output}" == *"malformed data"* ]]
        [ "$(grep -c -- "--request POST" "${CURL_LOG}")" -eq 0 ]
}

@test "feed-check reports (non-zero) when issue creation fails" {
        export GITHUB_TOKEN="fake-token"
        export GITHUB_REPOSITORY="oSoWoSo/DistroHopper"
        CURL_LOG="${BATS_TEST_TMPDIR}/curl.log"
        export CURL_LOG
        POST_FAIL=1
        stub_curl
        run open_feed_issue "grml" "https://download.grml.org/foo.iso" "foo.iso"
        [ "${status}" -eq 1 ]
        [[ "${output}" == *"failed to open issue"* ]]
}