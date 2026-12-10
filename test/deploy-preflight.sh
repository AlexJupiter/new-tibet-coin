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
start_node() {
    anvil --port 18545 --chain-id "$EXPECTED_CHAIN_ID" --hardfork "$1" --enable-tx-gas-limit --silent >"$work/anvil.log" 2>&1 &
    node_pid=$!
    for attempt in {1..50}; do
        kill -0 "$node_pid" 2>/dev/null || { cat "$work/anvil.log"; exit 1; }
        if cast block-number --rpc-url "$RPC_URL" >/dev/null 2>&1; then
            cast rpc anvil_setCode "$FOUNDATION_SAFE_ADDRESS" 0x00 --rpc-url "$RPC_URL" >/dev/null
            return
        fi
        sleep 0.1
    done
    cat "$work/anvil.log"; exit 1
}
trap 'kill "$node_pid" 2>/dev/null || true; rm -rf -- "$work"' EXIT
start_node amsterdam
scripts/deploy.sh --check-only | tee "$work/success.log"
grep -q 'Forge gas limit to sign:' "$work/success.log"
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
[[ "$(cast code "$EXPECTED_TOKEN_ADDRESS" --rpc-url "$RPC_URL")" == 0x ]]

# Exercise the exact ceiling and the independent live-estimate margin.
proposed_gas="$(awk '/^Forge gas limit to sign:/ {print $NF}' "$work/success.log")"
export NTC_REHEARSAL_GAS_HEX
NTC_REHEARSAL_GAS_HEX="$(cast to-hex "$proposed_gas")"
export NTC_REAL_CAST
NTC_REAL_CAST="$(command -v cast)"
mkdir "$work/bin"
cat >"$work/bin/cast" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == rpc && "$2" == eth_call ]]; then
    case "${TEST_PROBE:-}" in
        malformed) echo '"0x"'; exit 0 ;;
        unavailable) echo 'RPC unavailable' >&2; exit 1 ;;
    esac
fi
if [[ "$1" == keccak && ${FAIL_HASH:-0} == 1 ]]; then exit 1; fi
if [[ "$1" == to-dec && "$2" == "$NTC_REHEARSAL_GAS_HEX" && -n ${TEST_GAS_LIMIT:-} ]]; then
    printf '%s\n' "$TEST_GAS_LIMIT"
elif [[ "$1" == estimate && -n ${TEST_ESTIMATE:-} ]]; then
    printf '%s\n' "$TEST_ESTIMATE"
else
    exec "$NTC_REAL_CAST" "$@"
fi
MOCK
chmod +x "$work/bin/cast"
# Exercise the higher state-gas estimate independently of Anvil's own estimate.
for result in malformed unavailable; do
    if TEST_PROBE="$result" PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/probe.log" 2>&1; then
        printf 'Preflight accepted an indeterminate fork\n' >&2; exit 1
    fi
    grep -Eq 'invalid SLOTNUM response|could not determine the target gas rules' "$work/probe.log"
done
TEST_ESTIMATE=18500000 PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/state-cost.log"
grep -q '^Minimum gas limit (15%): 21275000$' "$work/state-cost.log"
TEST_GAS_LIMIT=26000000 PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/ceiling.log"
grep -q '^Forge gas limit to sign: 26000000$' "$work/ceiling.log"
if TEST_GAS_LIMIT=26000001 PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/excess.log" 2>&1; then
    printf 'Preflight accepted a proposal above the ceiling\n' >&2; exit 1
fi
grep -q 'Forge gas limit exceeds 26000000' "$work/excess.log"
if TEST_ESTIMATE="$proposed_gas" PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/insufficient.log" 2>&1; then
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
kill "$node_pid"
wait "$node_pid" || true
export EXPECTED_CHAIN_ID=1
start_node osaka
scripts/deploy.sh --check-only >"$work/osaka.log"
grep -q '^Gas ceiling: 16777216 ' "$work/osaka.log"
osaka_gas=$(awk '/^Forge gas limit to sign:/ {print $NF}' "$work/osaka.log")
(( osaka_gas <= 16777216 ))
NTC_REHEARSAL_GAS_HEX=$(cast to-hex "$osaka_gas")
if TEST_GAS_LIMIT=16777217 PATH="$work/bin:$PATH" scripts/deploy.sh --check-only >"$work/fusaka-cap.log" 2>&1; then
    printf 'Preflight accepted a proposal above the Osaka cap\n' >&2; exit 1
fi
grep -q 'Forge gas limit exceeds 16777216' "$work/fusaka-cap.log"
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
printf 'Deployment preflight integration checks passed; no transaction was sent.\n'
