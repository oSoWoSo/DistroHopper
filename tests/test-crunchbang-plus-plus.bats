#!/usr/bin/env bats

setup() {
	REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
	source "${REPO_ROOT}/templates/crunchbang-plus-plus"
	web_pipe() {
		cat <<'JSON'
[{"tag_name":"v11.2","draft":false,"assets":[{"name":"cbpp-11.2-amd64-20230514.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v11.2/cbpp-11.2-amd64-20230514.iso"},{"name":"cbpp-11.2-i386-20230514.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v11.2/cbpp-11.2-i386-20230514.iso"}]},{"tag_name":"v12.0","draft":false,"assets":[{"name":"cbpp-12.0-amd64-20230611.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v12.0/cbpp-12.0-amd64-20230611.iso"}]},{"tag_name":"v10","draft":false,"assets":[{"name":"cbpp-10.1-amd64-20190713.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v10/cbpp-10.1-amd64-20190713.iso"}]},{"tag_name":"v9","draft":false,"assets":[{"name":"cbpp-9.0-amd64-20170621.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v9/cbpp-9.0-amd64-20170621.iso"}]},{"tag_name":"v12-beta-1","draft":false,"assets":[{"name":"cbpp-12-beta1-amd64-20230517.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v12-beta-1/cbpp-12-beta1-amd64-20230517.iso"}]},{"tag_name":"v1.0-amd64","draft":false,"assets":[{"name":"cbpp-1.0-amd64-20150428.iso","browser_download_url":"https://github.com/CBPP/cbpp/releases/download/v1.0-amd64/cbpp-1.0-amd64-20150428.iso"}]}]
JSON
	}
}

@test "CrunchBang++ lists stable amd64 release versions from compact JSON" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = $'12.0\n11.2\n10.1\n9.0' ]
}

@test "CrunchBang++ selects the amd64 ISO for a historical release" {
	RELEASE=10.1 run get_
	[ "$status" -eq 0 ]
	[ "${lines[0]}" = 'https://github.com/CBPP/cbpp/releases/download/v10/cbpp-10.1-amd64-20190713.iso ' ]
}

@test "CrunchBang++ rejects a release without a matching amd64 ISO" {
	RELEASE=12-beta-1 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
