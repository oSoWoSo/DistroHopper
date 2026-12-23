#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/nateli-linux"
}

@test "Nateli lists only x86_64 ISOs with matching SHA-256 files, newest first" {
	web_pipe() {
		[[ "$1" == 'https://sourceforge.net/projects/nateli/rss?path=/' ]] || return 1
		local file
		for file in \
			0.2/nateli-0.2-x86_64.iso \
			0.2/nateli-0.2-x86_64.iso.sha256 \
			0.2.3/nateli-0.2.3-x86_64.iso.sha256 \
			0.2.3/nateli-0.2.3-x86_64.iso \
			0.1/nateli-0.1-x86_64.iso \
			0.3/nateli-0.3-aarch64.iso \
			0.3/nateli-0.3-aarch64.iso.sha256 \
			0.4/nateli-0.4-x86_64.iso.sha256 \
			0.5/nateli-0.5-x86_64.iso \
			0.5/nateli-0.6-x86_64.iso.sha256; do
			printf '<item>\n<link>https://sourceforge.net/projects/nateli/files/%s/download</link>\n</item>\n' "$file"
		done
	}

	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '0.2.3 0.2' ]
}

nateli_checksum() {
	[[ "$1" == 'https://sourceforge.net/projects/nateli/files/0.2.3/nateli-0.2.3-x86_64.iso.sha256/download' ]] || return 1
	printf '%s\n' "$fixture_checksum"
}

@test "Nateli returns the selected ISO and its published SHA-256" {
	web_pipe() { nateli_checksum "$@"; }
	RELEASE=0.2.3
	fixture_checksum='0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  nateli-0.2.3-x86_64.iso'
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = 'https://downloads.sourceforge.net/project/nateli/0.2.3/nateli-0.2.3-x86_64.iso 0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef' ]
}

@test "Nateli does not return an ISO when its SHA-256 file cannot be fetched" {
	web_pipe() { return 1; }
	RELEASE=0.2.3
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Nateli rejects a malformed SHA-256 or one for a different ISO" {
	web_pipe() { nateli_checksum "$@"; }
	RELEASE=0.2.3
	for fixture_checksum in \
		'not-a-checksum  nateli-0.2.3-x86_64.iso' \
		'0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  nateli-0.2-x86_64.iso' \
		'0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  nateli-0.2.3-x86_64.iso backup'; do
		run get_
		[ "$status" -ne 0 ]
		[ -z "$output" ]
	done
}
