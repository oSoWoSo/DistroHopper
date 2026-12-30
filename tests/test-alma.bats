#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../lib.sh"
	source "${BATS_TEST_DIRNAME}/../templates/alma"
	web_pipe() {
		case "$1" in
			https://vault.almalinux.org/10.1/isos/ppc64le/CHECKSUM)
				printf '# AlmaLinux-10.1-ppc64le-boot.iso: 971849728 bytes\nSHA256 (AlmaLinux-10.1-ppc64le-boot.iso) = %064d\n' 1;;
			https://repo.almalinux.org/almalinux/10/isos/aarch64/CHECKSUM)
				printf 'SHA256 (AlmaLinux-10-latest-aarch64-boot.iso) = %064d\n' 2;;
			https://repo.almalinux.org/almalinux/9/isos/x86_64/CHECKSUM)
				printf 'SHA256 (AlmaLinux-9-latest-x86_64-boot.iso.extra) = %064d\n' 3;;
			*) return 22;;
		esac
	}
}

@test "AlmaLinux resolves an archived 10.1 image from the official vault" {
	ARCH=ppc64el RELEASE=10.1 EDITION=boot
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://vault.almalinux.org/10.1/isos/ppc64le/AlmaLinux-10.1-ppc64le-boot.iso $(printf '%064d' 1)" ]
}

@test "AlmaLinux still resolves a rolling major release on the active mirror" {
	ARCH=arm64 RELEASE=10 EDITION=boot
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://repo.almalinux.org/almalinux/10/isos/aarch64/AlmaLinux-10-latest-aarch64-boot.iso $(printf '%064d' 2)" ]
}

@test "AlmaLinux scopes releases to the selected architecture" {
	ARCH=arm64
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '10' ]
}

@test "AlmaLinux rejects a checksum for a different filename" {
	ARCH=amd64 RELEASE=9 EDITION=boot
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
