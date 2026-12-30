#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../templates/parrotsec"
	HOME_HASH=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
	HTB_HASH=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
	web_check() {
		case "$1" in
			https://download.parrot.sh/parrot/iso/7.5/Parrot-home-7.5_amd64.iso|https://download.parrot.sh/parrot/iso/7.5/Parrot-spin-htb-7.5_amd64.iso|https://download.parrot.sh/parrot/iso/7.4/Parrot-home-7.4_amd64.iso|https://download.parrot.sh/parrot/iso/7.4/Parrot-security-7.4_amd64.iso|https://download.parrot.sh/parrot/iso/7.4/Parrot-spin-htb-7.4_amd64.iso) return 0;;
			*) return 1;;
		esac
	}
	web_pipe() {
		case "$1" in
			https://download.parrot.sh/parrot/iso/)
				echo '<a href="6.4/">6.4/</a><a href="7.3/">7.3/</a><a href="7.4/">7.4/</a><a href="7.5/">7.5/</a><a href="latest/">latest/</a>';;
			https://download.parrot.sh/parrot/iso/7.5/)
				echo '<a href="Parrot-home-7.5_amd64.iso">ISO</a><a href="Parrot-spin-htb-7.5_amd64.iso">ISO</a><a href="signed-hashes.txt">hash</a>';;
			https://download.parrot.sh/parrot/iso/7.4/)
				echo '<a href="Parrot-home-7.4_amd64.iso">ISO</a><a href="Parrot-security-7.4_amd64.iso">ISO</a><a href="Parrot-spin-htb-7.4_amd64.iso">ISO</a><a href="signed-hashes.txt">hash</a>';;
			https://download.parrot.sh/parrot/iso/7.3/)
				echo '<a href="signed-hashes.txt">hash</a>';;
			https://download.parrot.sh/parrot/iso/7.5/signed-hashes.txt)
				printf '%s  Parrot-home-7.5_amd64.iso\n' "$HOME_HASH"
				printf '%s  Parrot-spin-htb-7.5_amd64.iso\n' "$HTB_HASH";;
			https://download.parrot.sh/parrot/iso/7.4/signed-hashes.txt)
				printf '%s  Parrot-home-7.4_amd64.iso\nsha256  Parrot-security-7.4_amd64.iso\n%s  Parrot-spin-htb-7.4_amd64.iso\n' "$HOME_HASH" "$HTB_HASH";;
			*) return 22;;
		esac
	}
}

@test "Parrot lists actual releases with ISO images, not empty archive directories" {
	ARCH=amd64
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '7.5 7.4' ]
}

@test "Parrot offers only editions present in the selected release" {
	RELEASE=7.5
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'home htb' ]
}

@test "Parrot resolves the official spin-htb filename and SHA256 for htb" {
	HTB_HASH=43b63c18ad8127e670fd98c421cee47850ce11661709d031930cbc1d711a9a24
	RELEASE=7.5 EDITION=htb
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://download.parrot.sh/parrot/iso/7.5/Parrot-spin-htb-7.5_amd64.iso ${HTB_HASH}" ]
}

@test "Parrot resolves an older listed edition and rejects an invalid hash" {
	HTB_HASH=invalid
	RELEASE=7.4 EDITION=htb
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Parrot rejects security when signed-hashes has only an unverified md5" {
	HOME_HASH=md5
	RELEASE=7.4 EDITION=security
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
