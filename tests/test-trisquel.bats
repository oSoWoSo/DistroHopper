#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../templates/trisquel"
	web_pipe() {
		case "$1" in
			https://mirror.fsf.org/trisquel-images/)
				echo '<a href="trisquel_11.0.1_amd64.iso">ISO</a><a href="trisquel_11.0.1_amd64.iso.sha256">hash</a><a href="trisquel_13.0_amd64.iso">stale ISO</a><a href="trisquel_12.0_amd64.iso">ISO</a><a href="trisquel_12.0_amd64.iso.sha256">hash</a><a href="trisquel-mini_12.0_amd64.iso">ISO</a><a href="trisquel-sugar_12.0_amd64.iso">ISO</a><a href="triskel_12.0_amd64.iso">ISO</a><a href="triskel_12.0_amd64.iso.sha256">hash</a><a href="trisquel-netinst_12.0_amd64.iso">netinstall</a><a href="trisquel-base_12.0_arm64.tar.bz2">arm</a>';;
			https://mirror.fsf.org/trisquel-images/trisquel_11.0.1_amd64.iso.sha256)
				printf '%064d  trisquel_11.0.1_amd64.iso\n' 5;;
			https://mirror.fsf.org/trisquel-images/triskel_12.0_amd64.iso.sha256)
				printf '%064d  triskel_12.0_amd64.iso\n' 1;;
			https://mirror.fsf.org/trisquel-images/trisquel_12.0_amd64.iso.sha256)
				printf '%064d  trisquel_12.0_amd64.iso\n' 2;;
			https://mirror.fsf.org/trisquel-images/trisquel-mini_12.0_amd64.iso.sha256)
				printf '%064d  trisquel-mini_12.0_amd64.iso\n' 3;;
			https://mirror.fsf.org/trisquel-images/trisquel-sugar_12.0_amd64.iso.sha256)
				printf '%064d  trisquel-sugar_12.0_amd64.iso\n' 4;;
			*) return 22;;
		esac
	}
}

@test "Trisquel discovers actual ISO releases and ignores source tarballs" {
	ARCH=amd64
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '13.0 12.0 11.0.1' ]
}

@test "Trisquel resolves the actual Triskel ISO and its own SHA256 sidecar" {
	RELEASE=12.0 EDITION=kde
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://mirror.fsf.org/trisquel-images/triskel_12.0_amd64.iso $(printf '%064d' 1)" ]
}

@test "Trisquel maps every edition to its actual listed filename" {
	RELEASE=12.0
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'mate lxde kde sugar' ]
	RELEASE=12.0 EDITION=lxde
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://mirror.fsf.org/trisquel-images/trisquel-mini_12.0_amd64.iso $(printf '%064d' 3)" ]
}

@test "Trisquel omits unavailable editions and fails closed without a matching hash sidecar" {
	RELEASE=13.0
	run editions_
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	RELEASE=13.0 EDITION=mate
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
