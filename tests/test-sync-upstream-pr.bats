#!/usr/bin/env bats

setup() {
	local workflow="$BATS_TEST_DIRNAME/../.github/workflows/sync-upstream.yml"
	awk '
		/^      - name: Open a pull request \(or commit directly\)$/ { step = 1 }
		step && /^        run: \|$/ { script = 1; next }
		script && NF && !/^          / { exit }
		script { print substr($0, 11) }
	' "$workflow" > "$BATS_TEST_TMPDIR/publish.sh"

	cd "$BATS_TEST_TMPDIR"
	git init -q --bare origin.git
	git init -q -b all work
	cd work
	git config user.name Test
	git config user.email test@example.com
	git remote add origin ../origin.git
	git remote add upstream https://github.com/quickemu-project/quickemu.git
	mkdir upstream
	printf '{}\n' > upstream/stamp.json
	printf 'old\n' > quickemu
	git add upstream quickemu
	git commit -qm base

	# Require an explicit target at the GitHub CLI boundary; the sync leaves an
	# upstream remote that gh otherwise prefers to origin.
	gh() {
		if [[ "$1" != pr || "$3" != --repo || "$4" != example/distrohopper ]]; then
			printf 'Unscoped GitHub PR command: %s\n' "$*" >&2
			return 1
		fi
		printf '%s PR in %s\n' "$2" "$4"
	}
	export -f gh
	export GITHUB_REPOSITORY=example/distrohopper DEFAULT_BRANCH=all DIRECT_COMMIT=false
	export STATE_FILE="$BATS_TEST_TMPDIR/state"
	printf '%s\n' CHANGED=1 UPSTREAM_SHORT=abcdef UPSTREAM_REPO=quickemu-project/quickemu \
		UPSTREAM_BRANCH=master > "$STATE_FILE"
}

@test "sync opens its PR in the workflow repository despite the upstream remote" {
	printf 'updated\n' > quickemu
	run env FOUND_PR=0 bash "$BATS_TEST_TMPDIR/publish.sh"
	[[ "$output" == *'create PR in example/distrohopper'* ]]
	[ "$status" -eq 0 ]
}

@test "sync edits its existing PR in the workflow repository despite the upstream remote" {
	git switch -qc ci/sync-upstream
	git push -q origin ci/sync-upstream
	printf 'updated\n' > quickemu
	run env FOUND_PR=1 PR_NUMBER=42 bash "$BATS_TEST_TMPDIR/publish.sh"
	[[ "$output" == *'edit PR in example/distrohopper'* ]]
	[ "$status" -eq 0 ]
}
