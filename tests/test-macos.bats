#!/usr/bin/env bats

setup() {
	repo="${BATS_TEST_DIRNAME}/.."
	cd "$BATS_TEST_TMPDIR"
	. "$repo/lib.sh"
	. "$repo/templates/macos"
	export PUBLIC_DIR="$BATS_TEST_TMPDIR/public"
	SCRIPT_DIR="$BATS_TEST_TMPDIR/bin"
	mkdir -p "$PUBLIC_DIR" "$SCRIPT_DIR"
	printf '#!/usr/bin/env bash\n[[ -s $1/RecoveryImage.dmg && -s $1/RecoveryImage.chunklist ]]\n' > "$SCRIPT_DIR/chunkcheck"
	chmod +x "$SCRIPT_DIR/chunkcheck"
	OS=macos RELEASE=sonoma ARCH=amd64 OPERATION= VM_PATH=macos-sonoma
	unset QEMU_IMG
	firmware=https://github.com/kholia/OSX-KVM/raw/da4b23b5e92c5b939568700034367e8b7649fe90
	bootloader=https://github.com/quickemu-project/quickemu-opencore/releases/download/v0.2.0/OpenCore.qcow2
	boot_hash=df9c05b70e617866050f0f698040613eaaa82a7b79951eafd89f44d1757abfc7
	image=http://oscdn.apple.com/test/RecoveryImage.dmg
	chunklist=http://oscdn.apple.com/test/RecoveryImage.chunklist
	stub_network
}

stub_network() {
curl() {
	local destination='' head=no cookie
	case "${*: -1}" in
		https://osrecovery.apple.com/) echo 'Set-Cookie: session=fixture1;' ;;
		https://osrecovery.apple.com/InstallationPayload/RecoveryImage)
			[[ $* == *'--header @-'* ]] || return 1
			IFS= read -r cookie
			[[ $cookie == 'Cookie: session=fixture1' ]] || return 1
			if [[ $RELEASE == tahoe ]]; then
				[[ $* == *'bid=Mac-CFF7D910A743CAAF'* && $* == *'os=latest'* ]] || return 1
			fi
			printf 'AU: %s\nAT: expires=fixture-dmg\nCU: %s\nCT: expires=fixture-chunklist\n' "$image" "$chunklist" ;;
		"$image"|"$chunklist")
			[[ $* != *--location* && $* == *'--header @-'* ]] || return 1
			IFS= read -r cookie
			if [[ "${asset_redirect:-no}" == yes ]]; then
				printf '302'
				return 0
			fi
			if [[ ${*: -1} == "$image" ]]; then
				[[ $cookie == 'Cookie: AssetToken=expires=fixture-dmg' ]] || return 1
			else
				[[ $cookie == 'Cookie: AssetToken=expires=fixture-chunklist' ]] || return 1
			fi
			while (($#)); do
				case "$1" in
					--head) head=yes ;;
					--output) destination=$2; shift ;;
				esac
				shift
			done
			if [[ $head == no ]]; then
				[[ $(realpath -m -- "$destination") == "$BATS_TEST_TMPDIR/"* ]] || return 1
				printf 'raw recovery fixture' > "$destination"
			fi
			printf '200' ;;
		*) return 1 ;;
	esac
}

web_get() {
	local dir
	dir=$(realpath -m -- "$2")
	[[ $dir == "$BATS_TEST_TMPDIR" || $dir == "$BATS_TEST_TMPDIR/"* ]] || return 1
	case "$1" in
		"$firmware/OVMF_CODE.fd"|"$firmware/OVMF_VARS-1920x1080.fd")
			printf 'firmware fixture' > "$2/${1##*/}" ;;
		"$bootloader") printf 'OpenCore fixture' > "$2/${1##*/}" ;;
		*) return 1 ;;
	esac
}

qemu-img() {
	[[ "${convert_fails:-no}" != yes ]] || return 1
	[ "$1" = convert ] || return 1
	cp -- "$2" "${@: -1}"
}

sha256sum() {
	case "${*: -1}" in
		*/OpenCore.qcow2)
			if [[ "${corrupt_bootloader:-no}" != yes ]]; then
				printf '%s  %s\n' "$boot_hash" "${*: -1}"
				return
			fi ;;
		*/OVMF_CODE.fd)
			if [[ "${corrupt_firmware:-no}" != yes ]]; then
				printf '%s  %s\n' '52a625db5a45329bf8005232db33e94781787d92ae8d088f2f73332dd4ded3a9' "${*: -1}"
				return
			fi ;;
		*/OVMF_VARS-1920x1080.fd)
			printf '%s  %s\n' '6ed987af3a3c155be71665f510eae3e007eda9b8b94afd59d45e91c4a11565cc' "${*: -1}"
			return ;;
	esac
	command sha256sum "$@"
}

test_result() { printf '%s %s %s\n' "$2" "$4" "$5"; }
web_check() { [[ $1 != "$bootloader" || ${missing_bootloader:-no} != yes ]]; }
}

@test "macOS installs pinned boot files without replacing existing NVRAM" {
	mkdir "$VM_PATH"
	printf 'saved NVRAM' > "$VM_PATH/OVMF_VARS-1920x1080.fd"
	run get_
	[ "$status" -eq 0 ]
	[ "$(cat "$VM_PATH/RecoveryImage.img")" = 'raw recovery fixture' ]
	[ ! -e "$VM_PATH/RecoveryImage.dmg" ]
	[ -s "$VM_PATH/OpenCore.qcow2" ]
	[ -s "$VM_PATH/OVMF_CODE.fd" ]
	[ "$(cat "$VM_PATH/OVMF_VARS-1920x1080.fd")" = 'saved NVRAM' ]
	grep -Fx 'macos_release="sonoma"' "$VM_PATH.conf"
}

@test "macOS rejects a corrupt OpenCore before publishing the VM" {
	mkdir "$VM_PATH"
	printf 'recovery' > "$VM_PATH/RecoveryImage.img"
	: > "$VM_PATH/RecoveryImage.chunklist"
	corrupt_bootloader=yes run get_
	[ "$status" -ne 0 ]
	[[ "$output" == *'OpenCore.qcow2 SHA-256 mismatch'* ]]
	[ ! -e "$VM_PATH/OpenCore.qcow2" ]
	[ ! -e "$VM_PATH.conf" ]
}

@test "macOS does not install firmware that fails its pinned checksum" {
	mkdir "$VM_PATH"
	printf 'recovery' > "$VM_PATH/RecoveryImage.img"
	printf 'existing bootloader' > "$VM_PATH/OpenCore.qcow2"
	corrupt_firmware=yes run get_
	[ "$status" -ne 0 ]
	[ ! -e "$VM_PATH/OVMF_CODE.fd" ]
	[ ! -e "$VM_PATH.conf" ]
}

@test "macOS retains recovery inputs and writes no config if qemu-img conversion fails" {
	convert_fails=yes run get_
	[ "$status" -ne 0 ]
	[ -s "$VM_PATH/RecoveryImage.dmg" ]
	[ -s "$VM_PATH/RecoveryImage.chunklist" ]
	[ ! -e "$VM_PATH/RecoveryImage.img" ]
	[ ! -e "$VM_PATH.conf" ]
}

@test "macOS exposes Sequoia and resolves Tahoe with its own recovery selector" {
	[[ " $(releases_) " == *' sequoia '* ]]
	[[ " $(releases_) " == *' tahoe '* ]]
	RELEASE=tahoe OPERATION=show run get_
	[ "$status" -eq 0 ]
	[ "$output" = "tahoe $image " ]
}

@test "macOS check fails if the bootloader is missing even when recovery is reachable" {
	OPERATION=test missing_bootloader=yes run get_
	[[ "$output" == *' FAIL' ]]
}

@test "macOS does not follow a redirect with the Apple asset token" {
	OPERATION=test asset_redirect=yes run get_
	[[ "$output" == *' FAIL' ]]
}

@test "macOS rejects a directory in place of a recovery image" {
	mkdir -p "$VM_PATH/RecoveryImage.img"
	printf 'keep' > "$VM_PATH/RecoveryImage.img/keep"
	run get_
	[ "$status" -ne 0 ]
	[ "$(cat "$VM_PATH/RecoveryImage.img/keep")" = 'keep' ]
	[ ! -e "$VM_PATH.conf" ]
}
