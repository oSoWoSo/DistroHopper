#!/usr/bin/env bats

setup() {
	cd "${BATS_TEST_DIRNAME}/.."
	source templates/freebsd
	web_pipe() {
		case "$1" in
			*/amd64/amd64/) echo '<a href="15.2-RELEASE/">15.2-RELEASE/</a><a href="15.2-RC2/">15.2-RC2/</a><a href="15.2-RC1/">15.2-RC1/</a>' ;;
			*/ISO-IMAGES/15.2/) echo '<a href="FreeBSD-15.2-RELEASE-amd64-disc1.iso">x</a><a href="FreeBSD-15.2-RC2-amd64-disc1.iso">x</a>' ;;
			*) echo '<html>empty directory</html>' ;;
		esac
	}
}

@test "FreeBSD omits release directories whose images were removed" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = $'15.2-RELEASE\n15.2-RC2' ]
}
