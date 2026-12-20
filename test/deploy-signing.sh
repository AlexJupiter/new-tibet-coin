#!/usr/bin/env bash
# Offline check of the exact request passed to Cast. No browser, signer or RPC.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
export work
export DEPLOYER=0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf
export FOUNDATION_SAFE_ADDRESS=0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1
export EXPECTED_CHAIN_ID=11155111 EXPECTED_NONCE=3 RPC_URL=http://127.0.0.1:1
export EXPECTED_TOKEN_ADDRESS APPROVED_GAS_LIMIT=150000 REAL_CAST INPUT
REAL_CAST="$(command -v cast)"
EXPECTED_TOKEN_ADDRESS="$(cast compute-address "$DEPLOYER" --nonce 3 | awk '{print $NF}')"
forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode >"$work/creation"
INPUT="$(cat "$work/creation")$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS" | cut -c3-)"

cat >"$work/forge" <<'MOCK'
#!/usr/bin/env bash
set -eu
case "$1" in
    --version) echo 'forge Version: 1.8.4'; exit ;;
    inspect) cat "$work/creation"; exit ;;
esac
[[ "$1" == script && "$*" != *--broadcast* && "$*" != *--browser* && ! -e "$work/simulated" ]]
touch "$work/simulated"
dir="$FOUNDRY_BROADCAST/DeployNewTibetCoin.s.sol/11155111/dry-run"
mkdir -p "$dir"
cat >"$dir/run-latest.json" <<JSON
{"transactions":[{"transactionType":"CREATE","contractName":"NewTibetCoin","transaction":{"from":"$DEPLOYER","to":null,"chainId":"0xaa36a7","nonce":"0x3","value":"0x0","input":"${TEST_DATA:-$INPUT}","gas":"0x249f0"}}]}
JSON
MOCK
cat >"$work/cast" <<'MOCK'
#!/usr/bin/env bash
set -eu
case "$1" in
    rpc) echo 'invalid opcode' >&2; exit 1 ;;
    chain-id) echo "${TEST_CHAIN:-11155111}" ;;
    nonce) if [[ "$4" == pending ]]; then echo "${TEST_PENDING:-3}"; else echo 3; fi ;;
    estimate) echo "${TEST_ESTIMATE:-130434}" ;;
    keccak) if [[ -n "${BAD_HASH:-}" ]]; then printf '0x%064d\n' 0; else exec "$REAL_CAST" "$@"; fi ;;
    send)
        [[ ! -e "$work/sent" ]]
        touch "$work/sent"
        expected=(send --browser --async --rpc-url "$RPC_URL" --from "$DEPLOYER" --chain 11155111
                  --nonce 3 --gas-limit 150000 --value 0 --create "$INPUT")
        [[ $# == ${#expected[@]} ]]
        for arg in "${expected[@]}"; do [[ "$1" == "$arg" ]]; shift; done
        [[ -z "${REJECT:-}" ]] || exit 1
        if [[ -n "${BAD_RESPONSE:-}" ]]; then echo invalid; exit; fi
        printf '0x%064d\n' 42; exit ;;
    publish|wallet|mktx) exit 1 ;;
    *) exec "$REAL_CAST" "$@" ;;
esac
MOCK
chmod +x "$work/forge" "$work/cast"
export PATH="$work:$PATH"
attempt() {
    rm -f "$work/simulated" "$work/sent"
    env "$@" scripts/deploy.sh >"$work/log" 2>&1
}
# 130434 rounds up to a 150000 minimum. One more unit must stop before opening the wallet.
for change in TEST_DATA=0x1234 BAD_HASH=1 TEST_CHAIN=1 TEST_PENDING=4 TEST_ESTIMATE=130435 \
              TEST_ESTIMATE=invalid APPROVED_GAS_LIMIT=150001 APPROVED_GAS_LIMIT=; do
    if attempt "$change" || [[ -e "$work/sent" ]]; then
        echo "Unexpected wallet request for $change" >&2; exit 1
    fi
done
for change in REJECT=1 BAD_RESPONSE=1; do
    if attempt "$change" || [[ ! -e "$work/sent" ]]; then echo "Expected failure for $change" >&2; exit 1; fi
done
attempt || { cat "$work/log"; exit 1; }
grep -qx "Submitted transaction hash: $(printf '0x%064d' 42)" "$work/log"
echo 'Browser handoff checks passed with simulated Cast and RPC.'
