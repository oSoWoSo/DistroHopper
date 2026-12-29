#!/usr/bin/env bats

setup() {
	cd "${BATS_TEST_DIRNAME}/.."
	web_check() { return 0; }
	web_get() { printf '%s\n' "$1"; }
	zsync_get() { printf '%s\n' "$1"; }
	check_hash() { :; }
	make_vm_config() { :; }
	web_pipe() {
		case "$1" in
			*/series) echo '{"entries":[{"name":"nextcodename","status":"Active Development"}]}';;
			*/SHA256SUMS)
				printf '%064d *ubuntu-24.04.3-desktop-amd64.iso\n' 1
				printf '%064d *ubuntu-24.04.5.1-desktop-amd64.iso\n' 2
				printf '%064d *ubuntu-24.04.3-live-server-amd64.iso\n' 3
				printf '%064d *ubuntu-24.04.5-live-server-amd64.iso\n' 4
				printf '%064d *ubuntu-24.04.6-live-server-arm64.iso\n' 5
				printf '%064d *ubuntu-24.04.6-live-server-amd64.iso.zsync\n' 6
				printf '%064d *ubuntu-24.04.5-desktop-arm64.iso\n' 7;;
		esac
	}
}

@test "Ubuntu desktop picks the newest point ISO and matching checksum" {
	OS=ubuntu ARCH=amd64 RELEASE=24.04
	source templates/ubuntu
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = 'https://releases.ubuntu.com/24.04/ubuntu-24.04.5.1-desktop-amd64.iso' ]
}

@test "Ubuntu Server selects one newest point ISO rather than concatenating records" {
	OS=ubuntu-server RELEASE=24.04
	source templates/ubuntu-server
	run get_
	[ "$status" -eq 0 ]
	[ "$output" = 'https://releases.ubuntu.com/24.04/ubuntu-24.04.5-live-server-amd64.iso' ]
}

@test "Ubuntu Server daily uses the active development codename directory" {
	OS=ubuntu-server RELEASE=daily-live
	source templates/ubuntu-server
	run get_
	[ "$status" -eq 0 ]
	[[ "$output" == https://cdimage.ubuntu.com/ubuntu-server/nextcodename/daily-live/current/*.iso ]]
}

@test "Ubuntu Server refuses an empty manifest instead of emitting a directory URL" {
	OS=ubuntu-server RELEASE=24.04
	source templates/ubuntu-server
	web_pipe() { echo '<html>unavailable</html>'; }
	run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Ubuntu arm64 desktop resolves from cdimage while flavors stay amd64" {
	run bash -c '
		cd "$1" || exit
		web_check() { return 0; }
		web_pipe() {
			case "$1" in
				*/SHA256SUMS)
					printf "%064d *ubuntu-24.04.5-desktop-amd64.iso\n" 1
					printf "%064d *ubuntu-24.04.5-desktop-arm64.iso\n" 2;;
				*) return 1;;
			esac
		}
		web_get() { printf "%s\n" "$1"; }
		check_hash() { :; }
		make_vm_config() { :; }
		zsync_get() { printf "%s\n" "$1"; }
		OS=ubuntu ARCH=arm64 RELEASE=24.04
		. templates/ubuntu
		get_
	' _ "${BATS_TEST_DIRNAME}/.."
	[ "$status" -eq 0 ]
	[ "$output" = 'https://cdimage.ubuntu.com/ubuntu/releases/24.04/release/ubuntu-24.04.5-desktop-arm64.iso' ]
}

@test "Ubuntu family advertises arm64 only where Ubuntu publishes desktop arm64" {
	run bash -c '
		cd "$1" || exit
		for spec in ubuntu:24.04 ubuntu:26.04 ubuntu:26.10 ubuntu:25.10 ubuntu:22.04 ubuntu:daily-live; do
			os=${spec%%:*} release=${spec#*:}
			out=$(OS="$os" RELEASE="$release" bash -c ". templates/ubuntu; arch_") || exit
			printf "%s=%s\n" "$spec" "$out"
		done
		for os in edubuntu kubuntu lubuntu xubuntu ubuntu-budgie ubuntu-cinnamon ubuntu-kylin ubuntu-mate ubuntu-studio ubuntu-unity; do
			out=$(OS="$os" RELEASE=26.04 bash -c ". templates/ubuntu; arch_") || exit
			printf "%s=%s\n" "$os" "$out"
		done
	' _ "${BATS_TEST_DIRNAME}/.."
	[ "$status" -eq 0 ]
	[ "$output" = "$(printf '%s\n' \
		'ubuntu:24.04=amd64 arm64' \
		'ubuntu:26.04=amd64 arm64' \
		'ubuntu:26.10=amd64 arm64' \
		'ubuntu:25.10=amd64 arm64' \
		'ubuntu:22.04=amd64' \
		'ubuntu:daily-live=amd64' \
		'edubuntu=amd64' \
		'kubuntu=amd64' \
		'lubuntu=amd64' \
		'xubuntu=amd64' \
		'ubuntu-budgie=amd64' \
		'ubuntu-cinnamon=amd64' \
		'ubuntu-kylin=amd64' \
		'ubuntu-mate=amd64' \
		'ubuntu-studio=amd64' \
		'ubuntu-unity=amd64')" ]
}
