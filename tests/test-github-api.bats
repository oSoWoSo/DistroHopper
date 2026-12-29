#!/usr/bin/env bats

setup() {
	REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
	TEST_DIR="$(mktemp -d)"
	mkdir -p "${TEST_DIR}/bin"
	export GH_LOG="${TEST_DIR}/gh.log"
	: >"${GH_LOG}"
}

teardown() {
	rm -rf "${TEST_DIR}"
}

make_fake_gh() {
	local auth_ok="${1:-1}"
	cat >"${TEST_DIR}/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${GH_LOG:?}"
if [ "$1" = auth ]; then
	if [ "${FAKE_GH_AUTH_OK:-0}" = 1 ]; then
		printf 'token\n'
		exit 0
	fi
	exit 1
fi
if [ "$1" = api ]; then
	printf '{"source":"gh"}\n'
	exit 0
fi
exit 2
EOF
	chmod +x "${TEST_DIR}/bin/gh"
	export FAKE_GH_AUTH_OK="${auth_ok}"
}

@test "generate uses authenticated gh api for GitHub API requests" {
	make_fake_gh 1
	run env PATH="${TEST_DIR}/bin:${PATH}" GH_LOG="${GH_LOG}" GH_TOKEN=test-token bash -c '
		_DH_SKIP_MAIN=yes
		source "$1/generate"
		_WEB_CACHE_DIR=$(mktemp -d)
		trap '\''rm -rf "${_WEB_CACHE_DIR}"'\'' EXIT
		curl() { echo curl-called; return 99; }
		first=$(web_pipe "https://api.github.com/repos/acme/project/releases?per_page=1")
		second=$(web_pipe_json "https://api.github.com/repos/acme/project/releases/tags/v1")
		printf "%s|%s\n" "${first}" "${second}"
	' _ "${REPO_ROOT}"
	[ "${status}" -eq 0 ]
	[ "${output}" = '{"source":"gh"}|{"source":"gh"}' ]
	[ "$(wc -l <"${GH_LOG}")" -eq 2 ]
	grep -Fxq 'api --method GET repos/acme/project/releases?per_page=1' "${GH_LOG}"
	grep -Fxq 'api --method GET repos/acme/project/releases/tags/v1' "${GH_LOG}"
}

@test "qget web helpers use authenticated gh api for GitHub API requests" {
	make_fake_gh 1
	run env PATH="${TEST_DIR}/bin:${PATH}" GH_LOG="${GH_LOG}" GITHUB_TOKEN=test-token bash -c '
		source "$1/lib.sh"
		curl() { echo curl-called; return 99; }
		first=$(web_pipe "https://api.github.com/repos/acme/project/releases?per_page=1")
		second=$(web_pipe_json "https://api.github.com/repos/acme/project/releases/tags/v1")
		printf "%s|%s\n" "${first}" "${second}"
	' _ "${REPO_ROOT}"
	[ "${status}" -eq 0 ]
	[ "${output}" = '{"source":"gh"}|{"source":"gh"}' ]
	[ "$(wc -l <"${GH_LOG}")" -eq 2 ]
}

@test "GitHub API requests fall back to curl when gh is unauthenticated" {
	make_fake_gh 0
	run env -u GH_TOKEN -u GITHUB_TOKEN PATH="${TEST_DIR}/bin:${PATH}" GH_LOG="${GH_LOG}" bash -c '
		source "$1/lib.sh"
		curl() { echo "fallback:${@: -1}"; }
		web_pipe "https://api.github.com/repos/acme/project/releases?per_page=1" --fail
	' _ "${REPO_ROOT}"
	[ "${status}" -eq 0 ]
	[ "${output}" = 'fallback:https://api.github.com/repos/acme/project/releases?per_page=1' ]
	! grep -Fq 'api --method' "${GH_LOG}"
}
