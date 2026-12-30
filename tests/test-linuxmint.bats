#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/linuxmint"
}

web_pipe() {
	case "$1" in
		https://community.linuxmint.com/iso)
			printf '%s\n' 'mint-22.3' 'mint-22.2' 'mint-22.3' ;;
		https://pub.linuxmint.io/stable/22.3/sha256sum.txt)
			printf '%s *linuxmint-22.3-cinnamon-64bit.iso\n' "$hash" ;;
		*) return 1 ;;
	esac
}

@test "Linux Mint returns a selectable one-line release list" {
	hash=$(printf '%064d' 4)
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '22.3 22.2' ]
	RELEASE=22.3 EDITION=cinnamon run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://pub.linuxmint.io/stable/22.3/linuxmint-22.3-cinnamon-64bit.iso $hash" ]
}
