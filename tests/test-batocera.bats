#!/usr/bin/env bats

setup() {
	. "${BATS_TEST_DIRNAME}/../templates/batocera"
	mirror=https://mirrors.o2switch.fr/batocera/x86_64/stable
	VM_PATH="$BATS_TEST_TMPDIR"
}

web_pipe() {
	case "$1" in
		"$mirror/")
			printf '%s\n' '<a href="../">Parent Directory</a>' '<a href="20161211/">archive</a>' \
				'  <a href="99/">99</a>' '  <a href="100/">100</a>' ;;
		"$mirror/100/")
			printf '%s\n' '<a href="batocera-x86_64-100-20261230.img.gz.sha256">checksum</a>' \
				'<a title="Build" href="batocera-x86_64-100-20261230.img.gz">image</a>' ;;
		*) return 1 ;;
	esac
}

@test "Batocera discovers newest numbered releases without dropping the first" {
	run releases_
	[ "$status" -eq 0 ]
	[ "$output" = '100 99' ]
}

@test "Batocera reports unavailable release index" {
	web_pipe() { return 1; }
	run releases_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Batocera reports a listing with no numbered releases" {
	web_pipe() { echo '<a href="../">parent</a> <a href="20161211/">archive</a>'; }
	run releases_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Batocera chooses the listed x86_64 image, not its checksum sidecar" {
	RELEASE=100 run get_
	[ "$status" -eq 0 ]
	[ "$output" = "$mirror/100/batocera-x86_64-100-20261230.img.gz" ]
}

@test "Batocera does not return a directory when no image is found" {
	RELEASE=99 run get_
	[ "$status" -ne 0 ]
	[ -z "$output" ]
}

@test "Batocera keeps the compressed archive on extraction failure" {
	ISO=test.img.gz
	printf 'not a gzip stream' > "$VM_PATH/$ISO"
	run extract_
	[ "$status" -ne 0 ]
	[ -s "$VM_PATH/test.img.gz" ]
	[ ! -e "$VM_PATH/test.img" ]
}

@test "Batocera publishes an expanded raw boot disk after successful extraction" {
	command -v qemu-img >/dev/null || skip 'qemu-img required'
	ISO=test.img.gz
	printf 'sample' | gzip > "$VM_PATH/$ISO"
	extract_
	[ "$ISO" = test.img ]
	[ ! -e "$VM_PATH/test.img.gz" ]
	[ "$(stat -c %s "$VM_PATH/test.img")" -eq 137438953472 ]
	[ "$(dd if="$VM_PATH/test.img" bs=6 count=1 status=none)" = 'sample' ]
}

@test "Batocera retains both the archive and existing disk on extraction collision" {
	command -v qemu-img >/dev/null || skip 'qemu-img required'
	ISO=test.img.gz
	printf 'sample' | gzip > "$VM_PATH/$ISO"
	printf 'save game' > "$VM_PATH/test.img"
	run extract_
	[ "$status" -ne 0 ]
	[ "$(cat "$VM_PATH/test.img")" = 'save game' ]
	[ -s "$VM_PATH/test.img.gz" ]
}
