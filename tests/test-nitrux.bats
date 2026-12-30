#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/nitrux"
	fixture_iso=nitrux-contemporary-cachy-nvopen-9cb83e77-amd64.iso
	expected_hash=$(printf '%0128d' 7)
	unset ISONAME
}

web_pipe() {
	case "$1" in
		'https://sourceforge.net/projects/nitruxos/rss?path=/Release/ISO')
			printf '%s\n' '<description>not-an-asset.iso</description>'
			[ "${empty_feed:-no}" != yes ] || return 0
			printf '<link>https://sourceforge.net/projects/nitruxos/files/Release/ISO/%s/download</link>' "$fixture_iso" 'nitrux-older-amd64.iso'
			printf '\n' ;;
		'https://downloads.sourceforge.net/project/nitruxos/Release/SHA512/nitrux-contemporary-cachy-nvopen-9cb83e77-amd64.sha512')
			printf '%0128d  %s backup\n' 1 "$fixture_iso"
			[ "${wrong_hash:-no}" != yes ] || return 0
			printf '%s  %s\n' "$expected_hash" "$fixture_iso" ;;
		*) return 1 ;;
	esac
}

@test "Nitrux resolves the RSS ISO and verifies it against the exact SHA-512 entry" {
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/nitruxos/Release/ISO/$fixture_iso $expected_hash" ]
}

@test "Nitrux emits no download when the checksum belongs to a different file" {
	wrong_hash=yes run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Nitrux emits no download when the RSS feed has no ISO link" {
	empty_feed=yes run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
