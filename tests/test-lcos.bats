#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/lcos"
}

lcos_release_json() {
	local tag="$1"
	case "${tag}" in
		1.1-Beta-1)
			printf '%s\n' '{"tag_name":"1.1-Beta-1","draft":false,"prerelease":true,"assets":[{"name":"lcos-11-beta-1.iso","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/1.1-Beta-1/lcos-11-beta-1.iso","digest":"sha256:1111111111111111111111111111111111111111111111111111111111111111"},{"name":"SHA256SUM.txt","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/1.1-Beta-1/SHA256SUM.txt","digest":"sha256:eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"}]}' ;;
		1.0.2)
			printf '%s\n' '{"tag_name":"1.0.2","draft":false,"prerelease":false,"assets":[{"name":"lcos-102.iso","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/1.0.2/lcos-102.iso","digest":"sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"},{"name":"SHA256SUM.txt","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/1.0.2/SHA256SUM.txt","digest":"sha256:dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"}]}' ;;
		0.1)
			printf '%s\n' '{"tag_name":"0.1","draft":false,"prerelease":false,"assets":[{"name":"lcos-0.1.iso","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/0.1/lcos-0.1.iso","digest":"sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}]}' ;;
		1.0.0)
			printf '%s\n' '{"tag_name":"1.0.0","draft":false,"prerelease":false,"assets":[{"name":"lcos-100.iso","browser_download_url":"https://github.com/BryanLunduke/LCOS/releases/download/1.0.0/lcos-100.iso","digest":"sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"}]}' ;;
		*) return 1 ;;
	esac
}

@test "LCOS lists every published version, including beta and older releases" {
	web_pipe() {
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '[%s,%s,%s]\n' "$(lcos_release_json 1.1-Beta-1)" "$(lcos_release_json 1.0.2)" "$(lcos_release_json 0.1)" ;;
			*) return 1 ;;
		esac
	}
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "1.1-Beta-1 1.0.2 0.1" ]
}

@test "LCOS follows every page and skips drafts and releases without an ISO" {
	local calls="${BATS_TEST_TMPDIR}/calls"
	web_pipe() {
		echo "$1" >>"${calls}"
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '['
				for _ in {1..98}; do printf '{"tag_name":"skip","draft":false,"assets":[]},'; done
				printf '%s,%s]\n' "$(lcos_release_json 1.0.2)" '{"tag_name":"2.0","draft":true,"assets":[{"name":"lcos-200.iso","browser_download_url":"https://example.test/lcos-200.iso","digest":"sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"}]}' ;;
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=2')
				printf '[%s]\n' "$(lcos_release_json 1.0.0)" ;;
			*) return 1 ;;
		esac
	}
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "1.0.2 1.0.0" ]
	[ "$(wc -l <"${calls}")" -eq 2 ]
}

@test "LCOS preserves the exact tag and ISO asset for a historical release" {
	web_pipe() {
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '[%s,%s]\n' "$(lcos_release_json 0.1)" "$(lcos_release_json 1.1-Beta-1)" ;;
			*) return 1 ;;
		esac
	}
	RELEASE=1.1-Beta-1 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://github.com/BryanLunduke/LCOS/releases/download/1.1-Beta-1/lcos-11-beta-1.iso 1111111111111111111111111111111111111111111111111111111111111111" ]
}

@test "LCOS finds a historical release on a later page" {
	web_pipe() {
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '['
				for i in {1..99}; do printf '{"tag_name":"skip","draft":false,"assets":[]},'; done
				printf '{"tag_name":"skip","draft":false,"assets":[]}]\n' ;;
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=2')
				printf '[%s]\n' "$(lcos_release_json 1.0.0)" ;;
			*) return 1 ;;
		esac
	}
	RELEASE=1.0.0 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://github.com/BryanLunduke/LCOS/releases/download/1.0.0/lcos-100.iso cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc" ]
}

@test "LCOS fails closed when the asset digest is missing or malformed" {
	web_pipe() {
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '[%s,%s]\n' \
					'{"tag_name":"1.0.1","draft":false,"assets":[{"name":"lcos-101.iso","browser_download_url":"https://example.test/lcos-101.iso"}]}' \
					'{"tag_name":"1.0.0","draft":false,"assets":[{"name":"lcos-100.iso","browser_download_url":"https://example.test/lcos-100.iso","digest":"sha256:not-a-sha256"}]}' ;;
			*) return 1 ;;
		esac
	}
	RELEASE=1.0.1 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	RELEASE=1.0.0 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "LCOS fails closed when a release is missing, unparsable, or has no ISO" {
	web_pipe() {
		case "$1" in
			'https://api.github.com/repos/BryanLunduke/LCOS/releases?per_page=100&page=1')
				printf '[%s,{"tag_name":"9.9.9","draft":false,"assets":[{"name":"notes.txt","browser_download_url":"https://example.test/notes.txt"}]}]\n' "$(lcos_release_json 1.0.2)" ;;
			*) return 1 ;;
		esac
	}
	RELEASE=8.8.8 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	RELEASE=9.9.9 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]

	web_pipe() { printf 'not-json\n'; }
	RELEASE=1.0.2 run get_
	[ "$status" -ne 0 ]
	[[ "$output" != *"https://"* ]]
}