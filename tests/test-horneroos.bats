#!/usr/bin/env bats

@test "HorneroOS uses the published ISO URL and SHA-256 from the release manifest" {
	web_pipe() {
		[ "$1" = 'https://raw.githubusercontent.com/HorneroOS/website/main/src/data/download.json' ] || return 1
		printf '{"iso":{"url":"https://downloads.example/horneroos-0.3.0-x86_64.iso","sha256":"%064d"}}\n' 3
	}
	. "${BATS_TEST_DIRNAME}/../templates/horneroos"
	[ "$(releases_)" = latest ]
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.example/horneroos-0.3.0-x86_64.iso $(printf '%064d' 3)" ]
}

@test "HorneroOS does not offer a download when its SHA-256 is missing" {
	web_pipe() { printf '%s\n' '{"iso":{"url":"https://downloads.example/horneroos-0.3.0-x86_64.iso"}}'; }
	. "${BATS_TEST_DIRNAME}/../templates/horneroos"
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
