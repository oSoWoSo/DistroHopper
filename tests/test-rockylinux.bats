#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../lib.sh"
	source "${BATS_TEST_DIRNAME}/../templates/rockylinux"
	web_pipe() {
		case "$1" in
			https://download.rockylinux.org/pub/rocky/)
				echo '<a href="8/">8/</a><a href="8.10/">8.10/</a><a href="10/">10/</a><a href="10.2/">10.2/</a><a href="10.3/">10.3/</a>';;
			https://download.rockylinux.org/pub/rocky/8/isos/x86_64/|https://download.rockylinux.org/pub/rocky/8.10/isos/x86_64/)
				echo '<a href="Rocky-8.10-x86_64-dvd1.iso">ISO</a>';;
			https://download.rockylinux.org/pub/rocky/8/isos/x86_64/CHECKSUM|https://download.rockylinux.org/pub/rocky/8.10/isos/x86_64/CHECKSUM)
				printf 'SHA256 (Rocky-8.10-x86_64-dvd1.iso) = %064d\n' 1;;
			https://download.rockylinux.org/pub/rocky/10/isos/x86_64/|https://download.rockylinux.org/pub/rocky/10.3/isos/x86_64/)
				echo '<a href="Rocky-10.3-x86_64-dvd1.iso">ISO</a><a href="Rocky-10.3-x86_64-minimal.iso">ISO</a><a href="Rocky-10.3-20261118.0-x86_64-boot.iso">ISO</a>';;
			https://download.rockylinux.org/pub/rocky/10/isos/x86_64/CHECKSUM|https://download.rockylinux.org/pub/rocky/10.3/isos/x86_64/CHECKSUM)
				printf 'SHA256 (Rocky-10.3-x86_64-dvd1.iso) = %064d\n' 2
				printf 'SHA256 (Rocky-10.3-20261118.0-x86_64-boot.iso) = %064d\n' 3;;
			https://download.rockylinux.org/pub/rocky/10/isos/riscv64/|https://download.rockylinux.org/pub/rocky/10.3/isos/riscv64/)
				echo '<a href="Rocky-10.3-riscv64-dvd.iso">ISO</a>';;
			https://download.rockylinux.org/pub/rocky/10/isos/riscv64/CHECKSUM|https://download.rockylinux.org/pub/rocky/10.3/isos/riscv64/CHECKSUM)
				printf 'SHA256 (Rocky-10.3-riscv64-dvd.iso) = %064d\n' 4;;
			*) return 22;;
		esac
	}
}

@test "Rocky discovers two-digit majors without advertising empty old releases" {
	ARCH=amd64
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '10.3 8.10' ]
}

@test "Rocky offers only releases that contain ISOs for the selected architecture" {
	ARCH=riscv64
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '10.3' ]
}

@test "Rocky offers only editions with a listed ISO and valid SHA256" {
	ARCH=amd64 RELEASE=10.3
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'boot dvd' ]
}

@test "Rocky selects the published dvd1 filename on Rocky 10" {
	ARCH=amd64 RELEASE=10.3 EDITION=dvd
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://download.rockylinux.org/pub/rocky/10.3/isos/x86_64/Rocky-10.3-x86_64-dvd1.iso $(printf '%064d' 2)" ]
}

@test "Rocky resolves a rebuilt ISO when there is no plain filename" {
	ARCH=amd64 RELEASE=10.3 EDITION=boot
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://download.rockylinux.org/pub/rocky/10.3/isos/x86_64/Rocky-10.3-20261118.0-x86_64-boot.iso $(printf '%064d' 3)" ]
}

@test "Rocky emits no unchecked URL for an ISO missing a checksum" {
	ARCH=amd64 RELEASE=10.3 EDITION=minimal
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
