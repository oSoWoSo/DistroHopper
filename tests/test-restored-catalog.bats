#!/usr/bin/env bats

setup() {
	repo="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
	cd "$BATS_TEST_TMPDIR"
	export HOME="$BATS_TEST_TMPDIR/home" XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
	export VMS_DIR="$BATS_TEST_TMPDIR/vms" ISO_DIR="$BATS_TEST_TMPDIR/isos"
	export RAMDISK=no RAMDISK_DIR="$BATS_TEST_TMPDIR/ram"
	export PUBLIC_DIR="$repo/public" TEMPLATES_DIR="$repo/templates"
	mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$VMS_DIR" "$ISO_DIR"
}

@test "qget exposes one canonical entry each for Devuan and KDE Neon" {
	for mode in --public --templates; do
		run "$repo/qget" "$mode" --list-os
		[ "$status" -eq 0 ]
		grep -Fxq 'devuan-gnu-linux' <<< "$output"
		grep -Fxq 'kde-neon' <<< "$output"
		! grep -Exq 'devuan|kdeneon' <<< "$output"
	done
}
