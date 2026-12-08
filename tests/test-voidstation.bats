#!/usr/bin/env bats

setup() {
	REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
	TEST_DIR="$(mktemp -d)"
	export VS_FEED="${TEST_DIR}/feed.xml"
	{
		printf '<rss><channel>\n'
		for entry in \
			2026.12.1/voidstation-2026.12.1-20261206.iso \
			2026.12.1/voidstation-2026.12.1-20261206.iso.sha256 \
			2026.12/voidstation-2026.12-20261204.iso \
			2026.11/voidstation-2026.11-20261108.iso \
			32-Bit/voidstation-2026.10%2Btesting.20261022-i686-20261022.iso \
			0.15.0/voidstation-0.15.0-20261011.iso; do
			printf '<item>\n<link>https://sourceforge.net/projects/voidstation/files/%s/download</link>\n</item>\n' "$entry"
		done
		printf '</channel></rss>\n'
	} >"$VS_FEED"
}

teardown() {
	rm -rf "$TEST_DIR"
}

@test "VoidStation lists the published amd64 version folders newest first" {
	run bash -c '
		web_pipe() { cat "$VS_FEED"; }
		source "$1/templates/voidstation"
		releases_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "$output" = "2026.12.1 2026.12 2026.11 0.15.0" ]
}

@test "VoidStation offers the experimental i686 image as its own release" {
	run bash -c '
		web_pipe() { cat "$VS_FEED"; }
		source "$1/templates/voidstation"
		arch_
		ARCH=i686 releases_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "${lines[0]}" = "amd64 i686" ]
	[ "${lines[1]}" = "2026.10+testing" ]
}

@test "VoidStation resolves the ISO of the selected release with its SHA256" {
	run bash -c '
		web_pipe() {
			case "$1" in
				*rss*path=/*) cat "$VS_FEED" ;;
				*voidstation-2026.12.1-20261206.iso.sha256/download)
					printf "%064d  voidstation-2026.12.1-20261206.iso\n" 0 ;;
				*) return 1 ;;
			esac
		}
		source "$1/templates/voidstation"
		RELEASE=2026.12.1 get_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "$output" = "https://sourceforge.net/projects/voidstation/files/2026.12.1/voidstation-2026.12.1-20261206.iso/download 0000000000000000000000000000000000000000000000000000000000000000" ]
}

@test "VoidStation resolves the i686 image from the 32-Bit folder" {
	run bash -c '
		web_pipe() {
			case "$1" in
				*rss*path=/*) cat "$VS_FEED" ;;
				*32-Bit/voidstation-2026.10%2Btesting.20261022-i686-20261022.iso.sha256/download)
					printf "b70868b90e04b3e688373f5698982ed004fe1f642ea2148107f35d60fe9e4077  voidstation-2026.10+testing.20261022-i686-20261022.iso\n" ;;
				*) return 1 ;;
			esac
		}
		source "$1/templates/voidstation"
		ARCH=i686 RELEASE=2026.10+testing get_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "$output" = "https://sourceforge.net/projects/voidstation/files/32-Bit/voidstation-2026.10%2Btesting.20261022-i686-20261022.iso/download b70868b90e04b3e688373f5698982ed004fe1f642ea2148107f35d60fe9e4077" ]
}

@test "VoidStation keeps the ISO URL when the checksum is missing or invalid" {
	run bash -c '
		web_pipe() {
			case "$1" in
				*rss*path=/*) cat "$VS_FEED" ;;
				*voidstation-2026.12-20261204.iso.sha256/download) return 1 ;;
				*voidstation-2026.11-20261108.iso.sha256/download) printf "Generando  voidstation-2026.11-20261108.iso\n" ;;
				*) return 1 ;;
			esac
		}
		source "$1/templates/voidstation"
		RELEASE=2026.12 get_
		RELEASE=2026.11 get_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "${lines[0]}" = "https://sourceforge.net/projects/voidstation/files/2026.12/voidstation-2026.12-20261204.iso/download" ]
	[ "${lines[1]}" = "https://sourceforge.net/projects/voidstation/files/2026.11/voidstation-2026.11-20261108.iso/download" ]
}

@test "VoidStation matches the requested release textually, not numerically" {
	export VS_NUM_FEED="${TEST_DIR}/numeric.xml"
	{
		printf '<rss><channel>\n'
		printf '<item><link>https://sourceforge.net/projects/voidstation/files/2026.1/voidstation-2026.1-20260101.iso/download</link></item>\n'
		printf '<item><link>https://sourceforge.net/projects/voidstation/files/2026.10/voidstation-2026.10-20261001.iso/download</link></item>\n'
		printf '</channel></rss>\n'
	} >"${VS_NUM_FEED}"
	run bash -c '
		web_pipe() {
			case "$1" in
				*path=/*) cat "$VS_NUM_FEED" ;;
				*) return 1 ;;
			esac
		}
		source "$1/templates/voidstation"
		RELEASE=2026.10 get_
		RELEASE=2026.1 get_
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
	[ "${lines[0]}" = "https://sourceforge.net/projects/voidstation/files/2026.10/voidstation-2026.10-20261001.iso/download" ]
	[ "${lines[1]}" = "https://sourceforge.net/projects/voidstation/files/2026.1/voidstation-2026.1-20260101.iso/download" ]
}

@test "VoidStation keeps releases and the 32-Bit image on their own architecture" {
	run bash -c '
		web_pipe() { cat "$VS_FEED"; }
		source "$1/templates/voidstation"
		releases_ | grep -q "32-Bit" && exit 1
		releases_ | grep -q "testing" && exit 1
		if ARCH=amd64 RELEASE=2026.10+testing get_; then exit 1; fi
		if ARCH=i686 RELEASE=2026.12.1 get_; then exit 1; fi
		if ARCH=i686 RELEASE=latest get_; then exit 1; fi
		if RELEASE=latest get_; then exit 1; fi
	' _ "${REPO_ROOT}"
	[ "$status" -eq 0 ]
}
