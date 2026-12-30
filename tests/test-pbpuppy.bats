#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/pbpuppy"
	RELEASE=261202 EDITION=VoidPup64 ARCH=amd64
}

fixture_dirs='BookwormPup64-ghtest_resolved
BookwormPup64-ghtest_release
ResolutePup64_release
S15Pup64_release
TrixiePup64Retro_release
TrixiePup64Wayland_release
VoidPup64_release
VoidPup32_release'

web_pipe() {
	local url="$1" feed_dir
	case "$url" in
		'https://sourceforge.net/projects/pb-gh-releases/rss?path=/')
			for feed_dir in ${fixture_dirs}; do echo "<title><![CDATA[/$feed_dir/SHA512checksums.txt]]></title>"; done
			;;
		'https://sourceforge.net/projects/pb-gh-releases/rss?path='*)
			feed_dir="${url#*path=/}"
			case "$feed_dir" in
				BookwormPup64-ghtest_release)
					printf '%s\n' '<title><![CDATA[/BookwormPup64-ghtest_release/BookwormPup64-ghtest-10.0.12-261203.iso]]></title>' '<title><![CDATA[/BookwormPup64-ghtest_release/BookwormPup64-ghtest-10.0.12-261101.iso]]></title>' '<title><![CDATA[/BookwormPup64-ghtest_release/BookwormPup64-ghtest-10.0.12-261003.iso]]></title>' ;;
				ResolutePup64_release)
					printf '%s\n' '<title><![CDATA[/ResolutePup64_release/ResolutePup64-26.04-261202.iso]]></title>' '<title><![CDATA[/ResolutePup64_release/ResolutePup64-26.04-261101.iso]]></title>' '<title><![CDATA[/ResolutePup64_release/ResolutePup64-26.04-261003.iso]]></title>' ;;
				S15Pup64_release)
					printf '%s\n' '<title><![CDATA[/S15Pup64_release/S15Pup64-22.12-261202.iso]]></title>' '<title><![CDATA[/S15Pup64_release/S15Pup64-22.12-261101.iso]]></title>' '<title><![CDATA[/S15Pup64_release/S15Pup64-22.12-261003.iso]]></title>' ;;
				TrixiePup64Retro_release)
					printf '%s\n' '<title><![CDATA[/TrixiePup64Retro_release/TrixiePup64-Retro-2509-261203.iso]]></title>' '<title><![CDATA[/TrixiePup64Retro_release/TrixiePup64-Retro-2509-261101.iso]]></title>' '<title><![CDATA[/TrixiePup64Retro_release/TrixiePup64-Retro-2509-261003.iso]]></title>' ;;
				TrixiePup64Wayland_release)
					printf '%s\n' '<title><![CDATA[/TrixiePup64Wayland_release/TrixiePup64-Wayland-2606-261203.iso]]></title>' '<title><![CDATA[/TrixiePup64Wayland_release/TrixiePup64-Wayland-2606-261101.iso]]></title>' '<title><![CDATA[/TrixiePup64Wayland_release/TrixiePup64-Wayland-2606-261003.iso]]></title>' ;;
				VoidPup64_release)
					printf '%s\n' '<title><![CDATA[/VoidPup64_release/VoidPup64-22.02-261202.iso]]></title>' '<item>' '<title><![CDATA[/VoidPup64_release/VoidPup64-22.02-261101.iso]]></title>' '<media:hash algo="md5">8a70e5846be2e7d110d15043f74d6c7d</media:hash>' '</item>' '<title><![CDATA[/VoidPup64_release/VoidPup64-22.02-261003.iso]]></title>' ;;
				*) return 1 ;;
			esac
			;;
		'https://downloads.sourceforge.net/project/pb-gh-releases/'*'/SHA512checksums.txt')
			case "$url" in
				*/BookwormPup64-ghtest_release/*)
					printf 'other  x\nca06feebe3d1b48b567047edc3fed76bdb4fe7648b8d4c7e982fb4540c50e85c2d7a0dc7e94fdf9e2cbe37f341b49d5bc6d31a83b42827694496d926062862d9  ./BookwormPup64-ghtest-10.0.12-261203.iso\n' ;;
				*/VoidPup64_release/*)
					if [ "${missing_hash:-no}" = yes ]; then
						printf 'other  ./different.iso\n'
					elif [ "${bad_hash:-no}" = yes ]; then
						printf 'malformed  ./VoidPup64-22.02-261202.iso\n'
					else
						printf 'ab8033c2288c7f75c39adc088d76a4ce178be5cee89c6a06f15bd12edb8cb9d47638ff5e6042dafc3963c626e7eff5ee182426c5979785b097f1a155c1441a79  ./VoidPup64-22.02-261202.iso\n'
					fi ;;
				*) return 1 ;;
			esac
			;;
		*) return 1 ;;
	esac
}

@test "PbPuppy releases are the union of dates with actual 64-bit ISO entries" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = "261203 261202 261101 261003" ]
}

@test "PbPuppy editions are scoped to releases that contain that edition's ISO" {
	RELEASE=261202
	run editions_
	[ "$status" -eq 0 ]
	[ "$output" = "ResolutePup64 S15Pup64 VoidPup64" ]
}

@test "PbPuppy BookwormPup64 resolves its own release and SHA-512, not VoidPup64" {
	RELEASE=261203 EDITION=BookwormPup64-ghtest
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/pb-gh-releases/BookwormPup64-ghtest_release/BookwormPup64-ghtest-10.0.12-261203.iso ca06feebe3d1b48b567047edc3fed76bdb4fe7648b8d4c7e982fb4540c50e85c2d7a0dc7e94fdf9e2cbe37f341b49d5bc6d31a83b42827694496d926062862d9" ]
}

@test "PbPuppy VoidPup64 resolves the exact date and sidecar" {
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/pb-gh-releases/VoidPup64_release/VoidPup64-22.02-261202.iso ab8033c2288c7f75c39adc088d76a4ce178be5cee89c6a06f15bd12edb8cb9d47638ff5e6042dafc3963c626e7eff5ee182426c5979785b097f1a155c1441a79" ]
}

@test "PbPuppy VoidPup64 uses the RSS MD5 when a historical ISO has no retained sidecar entry" {
	RELEASE=261101 EDITION=VoidPup64
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = "https://downloads.sourceforge.net/project/pb-gh-releases/VoidPup64_release/VoidPup64-22.02-261101.iso 8a70e5846be2e7d110d15043f74d6c7d" ]
}

@test "PbPuppy rejects a release that BookwormPup64 never published" {
	RELEASE=261202 EDITION=BookwormPup64-ghtest
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "PbPuppy fails closed on a malformed checksum even when the sidecar names the image" {
	bad_hash=yes
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "PbPuppy fails closed when the sidecar lacks the selected image" {
	missing_hash=yes
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}
