#!/usr/bin/env bats

setup() {
	source "${BATS_TEST_DIRNAME}/../templates/porteus"
	mirror=https://linux.rz.rub.de/porteus/x86_64
	sha=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
	md5=0123456789abcdef0123456789abcdef
}

web_pipe() {
	case "$1" in
		"${mirror}/")
			printf '%s\n' '<a href="Porteus-v5.9/">5.9</a><a href="current/">current</a>' \
				'<a href="Porteus-v5.01/">5.01</a><a href="Porteus-v5.1/">5.1</a>' \
				'<a href="Porteus-v5.12/">5.12</a><a href="Porteus-v4.0/">4.0</a><a href="Porteus-v3.2/">3.2</a>'
			;;
		"${mirror}/Porteus-v5.01/")
			printf '%s\n' '<a href="Porteus-XFCE-v5.01-x86_64.iso">xfce</a><a href="sha256sums.txt">SHA-256</a>'
			;;
		"${mirror}/Porteus-v5.1/")
			printf '%s\n' '<a href="Porteus-XFCE-v5.1-alpha4-x86_64.iso">xfce</a><a href="sha256sums.txt">SHA-256</a>'
			;;
		"${mirror}/Porteus-v5.12/")
			printf '%s\n' '<a href="Porteus-XFCE-v5.12-alpha9-x86_64.iso">old</a>' \
				'<a href="Porteus-XFCE-v5.12-alpha12-x86_64.iso">new</a><a href="Porteus-GNOME-v5.12-alpha12-x86_64.iso">gnome</a>' \
				'<a href="Porteus-KDE-v5.12-x86_64.iso.asc">signature</a><a href="Porteus-MATE-v5.12-i586.iso">32-bit</a>' \
				'<a href="sha256sums.txt">SHA-256</a>'
			;;
		"${mirror}/Porteus-v5.12/sha256sums.txt")
			printf '%s  %s\n' "$sha" '*Porteus-XFCE-v5.12-alpha12-x86_64.iso'
			printf '%s  %s\r\n' "$sha" 'Porteus-GNOME-v5.12-alpha12-x86_64.iso'
			;;
		"${mirror}/Porteus-v5.9/")
			printf '%s\n' '<a href="Porteus-KDE-v5.9-x86_64.iso">kde</a>' \
				'<a href="sha256sums.txt">SHA-256</a><a href="md5sums.txt">MD5</a>'
			;;
		"${mirror}/Porteus-v5.9/sha256sums.txt")
			printf '%s  %s\n' 'invalid' 'Porteus-KDE-v5.9-x86_64.iso' "$sha" 'Porteus-KDE-v5.9-x86_64.iso.asc'
			;;
		"${mirror}/Porteus-v5.9/md5sums.txt")
			printf '%s  %s\n' "$md5" 'Porteus-KDE-v5.9-x86_64.iso'
			;;
		"${mirror}/Porteus-v4.0/")
			printf '%s\n' '<a href="Porteus-MATE-v4.0-x86_64.iso">mate</a><a href="md5sums.txt">MD5</a>'
			;;
		"${mirror}/Porteus-v4.0/md5sums.txt")
			printf '%s  %s\n' 'ffffffffffffffffffffffffffffffff' './Porteus-MATE-v4.0-x86_64.iso backup' \
				"$md5" './Porteus-MATE-v4.0-x86_64.iso'
			;;
		"${mirror}/Porteus-v3.2/")
			printf '%s\n' '<a href="Porteus-XFCE-v3.2.2-x86_64.iso">actually 3.2.2</a>'
			;;
		*) return 1 ;;
	esac
}

@test "Porteus lists versioned directories with a matching ISO in version order" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '5.12 5.9 5.1 5.01 4.0' ]
}

@test "Porteus lists only the selected release's x86_64 ISO editions" {
	RELEASE=5.12 run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'gnome xfce' ]
}

@test "Porteus lists the union of editions without a release" {
	RELEASE= run editions_
	[ "$status" -eq 0 ]
	[ "$output" = 'gnome kde mate xfce' ]
}

@test "Porteus resolves the latest prerelease filename and its SHA-256" {
	RELEASE=5.12 EDITION=xfce run get_
	[ "$status" -eq 0 ]
	[ "$output" = "${mirror}/Porteus-v5.12/Porteus-XFCE-v5.12-alpha12-x86_64.iso $sha" ]
}

@test "Porteus accepts SHA-256 manifests with CRLF line endings" {
	RELEASE=5.12 EDITION=gnome run get_
	[ "$status" -eq 0 ]
	[ "$output" = "${mirror}/Porteus-v5.12/Porteus-GNOME-v5.12-alpha12-x86_64.iso $sha" ]
}

@test "Porteus uses the exact ISO's MD5 for a legacy release" {
	RELEASE=4.0 EDITION=mate run get_
	[ "$status" -eq 0 ]
	[ "$output" = "${mirror}/Porteus-v4.0/Porteus-MATE-v4.0-x86_64.iso $md5" ]
}

@test "Porteus rejects malformed SHA-256 without falling back to MD5" {
	RELEASE=5.9 EDITION=kde run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Porteus does not invent an ISO URL for an edition absent from its release" {
	RELEASE=5.12 EDITION=kde run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
