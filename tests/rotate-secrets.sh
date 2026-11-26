#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT
cd -- "$work_dir"

# Run a copy of the recipe with a disposable working directory and age identity.
cp -- "$repo_root/justfile" ./justfile
run_isolated() {
	env -i PATH="$PATH" HOME="$work_dir" SOPS_AGE_KEY_FILE="$work_dir/age.key" "$@"
}

run_isolated age-keygen -o age.key
recipient=$(run_isolated age-keygen -y age.key)
printf 'creation_rules:\n  - age: %s\n' "$recipient" >.sops.yaml
printf 'api_token: fake-token\nnested:\n  password: fake-password\n' >dummy.yaml
run_isolated sops encrypt dummy.yaml >secrets.enc.yaml
cp -- secrets.enc.yaml before.enc.yaml
run_isolated sops decrypt before.enc.yaml >before.yaml

run_isolated just --justfile ./justfile rotate-secrets >rotate.stdout
if cmp -s before.enc.yaml secrets.enc.yaml; then
	echo 'FAIL: rotate-secrets did not change the encrypted file on disk' >&2
	exit 1
fi
if [[ -s rotate.stdout ]]; then
	echo 'FAIL: rotate-secrets unexpectedly wrote to stdout' >&2
	exit 1
fi
run_isolated sops decrypt secrets.enc.yaml >after.yaml
if ! cmp -s before.yaml after.yaml; then
	echo 'FAIL: rotation changed the decrypted values' >&2
	exit 1
fi

echo 'PASS: rotate-secrets saved new ciphertext and preserved the dummy values'
