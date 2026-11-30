#!/usr/bin/env bash
# Exercise the real Forge rehearsal and RPC estimate without signing or broadcasting.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export RPC_URL=http://127.0.0.1:18545
export EXPECTED_CHAIN_ID=11155111 EXPECTED_NONCE=0
export DEPLOYER=0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
export FOUNDATION_SAFE_ADDRESS=0x0000000000000000000000000000000000001234
export EXPECTED_TOKEN_ADDRESS
EXPECTED_TOKEN_ADDRESS="$(cast compute-address "$DEPLOYER" --nonce 0 | awk '{print $NF}')"
work="$(mktemp -d)"
anvil --port 18545 --chain-id "$EXPECTED_CHAIN_ID" --hardfork cancun --silent >"$work/anvil.log" 2>&1 &
node_pid=$!
trap 'kill "$node_pid" 2>/dev/null || true; rm -rf -- "$work"' EXIT
ready=false
for attempt in {1..50}; do
    if cast block-number --rpc-url "$RPC_URL" >/dev/null 2>&1; then ready=true; break; fi
    sleep 0.1
done
[[ "$ready" == true ]] || { cat "$work/anvil.log"; exit 1; }
cast rpc anvil_setCode "$FOUNDATION_SAFE_ADDRESS" 0x00 --rpc-url "$RPC_URL" >/dev/null
scripts/deploy.sh --check-only | tee "$work/success.log"
grep -q 'Forge gas limit to sign:' "$work/success.log"
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
[[ "$(cast code "$EXPECTED_TOKEN_ADDRESS" --rpc-url "$RPC_URL")" == 0x ]]

# Inflate only the RPC estimate to reproduce the audited local/network cost mismatch.
export NTC_REAL_CAST
NTC_REAL_CAST="$(command -v cast)"
mkdir "$work/bin"
cat >"$work/bin/cast" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == keccak && ${FAIL_HASH:-0} == 1 ]]; then exit 1; fi
if [[ "$1" == estimate ]]; then printf '16000000\n'; else exec "$NTC_REAL_CAST" "$@"; fi
MOCK
chmod +x "$work/bin/cast"
if PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/insufficient.log" 2>&1; then
    printf 'Preflight accepted insufficient network headroom\n' >&2; exit 1
fi
grep -q 'less than 15% network headroom' "$work/insufficient.log"
if FAIL_HASH=1 PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/hash.log" 2>&1; then
    printf 'Preflight accepted a failed creation-input hash\n' >&2; exit 1
fi
grep -q 'could not hash creation input' "$work/hash.log"
if EXPECTED_NONCE=1 scripts/deploy.sh --check-only >"$work/nonce.log" 2>&1; then
    printf 'Preflight accepted a nonce ahead of the network\n' >&2; exit 1
fi
if FOUNDATION_SAFE_ADDRESS=0x0000000000000000000000000000000000000000 \
    scripts/deploy.sh --check-only >"$work/safe.log" 2>&1; then
    printf 'Preflight bypassed the deployment script assertions\n' >&2; exit 1
fi
if EXPECTED_CHAIN_ID=1 scripts/deploy.sh --check-only >"$work/chain.log" 2>&1; then
    printf 'Preflight accepted the wrong chain\n' >&2; exit 1
fi
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
printf 'Deployment preflight integration checks passed; no transaction was sent.\n'
