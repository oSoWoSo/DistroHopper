#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/peppermint"
	RELEASE=latest ARCH=amd64
}

web_pipe() {
	case "$1" in
		'https://sourceforge.net/projects/peppermintos/rss?path=/isos')
			[ "${empty_feed:-no}" = yes ] && return 0
			printf '%s\n' \
				'<title><![CDATA[/isos/XFCE/peppermint_debian-amd64.iso.sha512]]></title>' \
				'<title><![CDATA[/isos/XFCE/peppermint_debian-amd64.iso]]></title>' \
				'<title><![CDATA[/isos/XFCE/peppermint_devuan-amd64.iso.sha512]]></title>' \
				'<title><![CDATA[/isos/XFCE/peppermint_devuan-amd64.iso]]></title>' \
				'<title><![CDATA[/isos/XFCE/pepvoid-x86_64-linux-xfce-xlibre-loaded.iso]]></title>' \
				'<title><![CDATA[/isos/BuildDate.txt]]></title>'
			;;
		'https://downloads.sourceforge.net/project/peppermintos/isos/XFCE/peppermint_debian-amd64.iso.sha512')
			if [ "${bad_hash:-no}" = yes ]; then
				printf 'short  peppermint_debian-amd64.iso\n'
			else
				printf '980bd509ae1d0185a64a614048956d1adaac1f4ad5f43894cfc4fdd0c5bae84071d57662540c84abfcacfc573bd584d1585a0d140e71323f1f8a4bae07ddeda1  peppermint_debian-amd64.iso\n'
			fi
			;;
		'https://downloads.sourceforge.net/project/peppermintos/isos/XFCE/peppermint_devuan-amd64.iso.sha512')
			printf '79a0acb217ac341f5dbb08f20be77a18f98dd04d99602d01f50942c947832a9be4a03298569cc70c0fff700ad2c6a98a193536932fd9fda8e66fe09d81ef418c  peppermint_devuan-amd64.iso\n'
			;;
		*) return 1 ;;
	esac
}

@test "Peppermint advertises the Debian and Devuan XFCE images that are actually published" {
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = "debian-xfce devuan-xfce" ]
}

@test "Peppermint debian-xfce resolves the current file and exact .iso.sha512 sidecar" {
	EDITION=debian-xfce
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/peppermintos/isos/XFCE/peppermint_debian-amd64.iso 980bd509ae1d0185a64a614048956d1adaac1f4ad5f43894cfc4fdd0c5bae84071d57662540c84abfcacfc573bd584d1585a0d140e71323f1f8a4bae07ddeda1" ]
}

@test "Peppermint devuan-xfce resolves the Devuan file rather than a retired name" {
	EDITION=devuan-xfce
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/peppermintos/isos/XFCE/peppermint_devuan-amd64.iso 79a0acb217ac341f5dbb08f20be77a18f98dd04d99602d01f50942c947832a9be4a03298569cc70c0fff700ad2c6a98a193536932fd9fda8e66fe09d81ef418c" ]
}

@test "Peppermint retired GNOME Flashback editions fail closed" {
	EDITION=debian-gnome
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Peppermint fails closed on a malformed checksum" {
	bad_hash=yes EDITION=debian-xfce
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Peppermint fails closed when the RSS listing is empty" {
	empty_feed=yes
	run editions_
	[ "$status" -eq 0 ]
	[ -z "$output" ]
	EDITION=debian-xfce
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
