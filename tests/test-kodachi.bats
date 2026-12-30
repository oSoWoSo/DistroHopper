#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/kodachi"
	RELEASE=latest ARCH=amd64
	VM_PATH="${BATS_TEST_TMPDIR}/vm"
	mkdir -p "${VM_PATH}"
}

web_pipe() {
	case "$1" in
		'https://kodachi.cloud/downloads/')
			if [ "${gated:-no}" = yes ]; then
				printf '<p>Registration required</p>\n'
				return 0
			fi
			cat <<'HTML'
<article class="file-card"><div class="filename">kodachi-os-terminal-10.0.4-amd64.iso</div>
<a href="download.php?f=terminal-iso">Download</a>
<a href="installers/terminal/kodachi-os-terminal-10.0.4-amd64.iso.sha256">sha256</a></article>
<article class="file-card"><div class="filename">kodachi-os-xfce-10.0.4-amd64.iso</div>
<a class="btn-dl" href="download.php?f=xfce-iso">Download</a>
<a href="installers/desktop/kodachi-os-xfce-10.0.4-amd64.iso.sha256">sha256</a></article>
HTML
			;;
		'https://kodachi.cloud/downloads/installers/desktop/kodachi-os-xfce-10.0.4-amd64.iso.sha256')
			if [ "${bad_hash:-no}" = yes ]; then
				printf 'invalid  kodachi-os-xfce-10.0.4-amd64.iso\n'
			else
				printf '83a8299f839e63913bb63de4d645fb3c1961bc01167bba925c966f8745764317  kodachi-os-xfce-10.0.4-amd64.iso\n'
			fi
			;;
		*) return 1 ;;
	esac
}

@test "Kodachi resolves the current official desktop ISO download and SHA-256" {
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://kodachi.cloud/downloads/download.php?f=xfce-iso 83a8299f839e63913bb63de4d645fb3c1961bc01167bba925c966f8745764317" ]
}

@test "Kodachi extract restores the official ISO filename from the download endpoint" {
	printf 'fixture image' > "${VM_PATH}/download.php"
	ISO=download.php
	run extract_
	[ "$status" -eq 0 ]
	[ -f "${VM_PATH}/kodachi-os-xfce-10.0.4-amd64.iso" ]
	[ ! -e "${VM_PATH}/download.php" ]
}

@test "Kodachi fails closed when no XFCE download is published" {
	gated=yes
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Kodachi fails closed on a malformed checksum" {
	bad_hash=yes
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Kodachi never returns the old SourceForge project directory" {
	run get_
	[ "$status" -eq 0 ]
	[[ "$output" != *'sourceforge.net/projects/linuxkodachi/files'* ]]
}
