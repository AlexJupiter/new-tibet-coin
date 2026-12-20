#!/usr/bin/env bash
# Preflight first, then mine the exact creation input and proposed gas limit on loopback only.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export RPC_URL=http://127.0.0.1:18545
export EXPECTED_CHAIN_ID=11155111 EXPECTED_NONCE=0
# Public test key 1. Only the disposable loopback node receives this signed creation.
export DEPLOYER=0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf
bash test/deploy-signing.sh
export FOUNDATION_SAFE_ADDRESS=0x0000000000000000000000000000000000001234
export EXPECTED_TOKEN_ADDRESS
EXPECTED_TOKEN_ADDRESS="$(cast compute-address "$DEPLOYER" --nonce 0 | awk '{print $NF}')"
work="$(mktemp -d)"
start_node() {
    # Anvil 1.8.4's optional EIP-7825 cap applies to total gas. It only models Osaka.
    # For Amsterdam we independently validate the signed transaction under Geth below.
    local fork=$1
    shift
    anvil --host 127.0.0.1 --port 18545 --chain-id "$EXPECTED_CHAIN_ID" --hardfork "$fork" "$@" --silent >"$work/anvil.log" 2>&1 &
    node_pid=$!
    for attempt in {1..50}; do
        kill -0 "$node_pid" 2>/dev/null || { cat "$work/anvil.log"; exit 1; }
        if cast block-number --rpc-url "$RPC_URL" >/dev/null 2>&1; then
            cast rpc anvil_setBalance "$DEPLOYER" 0x21e19e0c9bab2400000 --rpc-url "$RPC_URL" >/dev/null
            cast rpc anvil_setCode "$FOUNDATION_SAFE_ADDRESS" 0x00 --rpc-url "$RPC_URL" >/dev/null
            return
        fi
        sleep 0.1
    done
    cat "$work/anvil.log"; exit 1
}
# Replace only the device. Use the production script to sign, decode, validate and submit to Anvil.
mine_creation() {
    local report=$1 fork=$2 limit input hash code tx
    limit=$(awk '/^Forge gas limit to sign:/ {print $NF}' "$report")
    input="$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)"
    input+="$(cast abi-encode 'args(address)' "$FOUNDATION_SAFE_ADDRESS" | cut -c3-)"
    [[ "$(cast keccak "$input")" == "$(awk '/^Creation input hash:/ {print $NF}' "$report")" ]]
    [[ "$RPC_URL" == http://127.0.0.1:18545 ]]
    kill -0 "$node_pid"
    local input_hash
    input_hash="$(cast keccak "$input")"
    DEPLOYER_WALLET=ledger MAX_FEE_WEI=2200000000 PRIORITY_FEE_WEI=11000000 \
        APPROVED_GAS_LIMIT="$limit" APPROVED_INPUT_HASH="$input_hash" \
        scripts/deploy.sh >"$work/submission.log" || { cat "$work/submission.log"; exit 1; }
    hash=$(awk '/^Submitted transaction hash:/ {print $NF}' "$work/submission.log")
    [[ "$hash" =~ ^0x[[:xdigit:]]{64}$ ]]
    cast receipt --rpc-url "$RPC_URL" --json "$hash" | jq -e --arg addr "$EXPECTED_TOKEN_ADDRESS" '
        .status == "0x1" and (.contractAddress | ascii_downcase) == ($addr | ascii_downcase)' >/dev/null
    code=$(cast code "$EXPECTED_TOKEN_ADDRESS" --rpc-url "$RPC_URL")
    [[ "$code" != 0x && "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 1 ]]
    [[ "$(cast call "$EXPECTED_TOKEN_ADDRESS" 'transfersEnabled()(bool)' --rpc-url "$RPC_URL")" == false ]]
    tx=$(cast rpc eth_getTransactionByHash "$hash" --rpc-url "$RPC_URL")
    [[ "$(cast to-dec "$(jq -r .gas <<< "$tx")")" == "$limit" ]]
    [[ "$(jq -r .input <<< "$tx")" == "$input" ]]
    printf 'Anvil mined CREATE on test chain %s at %s, gas limit %s\n' "$EXPECTED_CHAIN_ID" "$EXPECTED_TOKEN_ADDRESS" "$limit"
    if [[ "$fork" == amsterdam ]]; then
        check_amsterdam "$tx" "$code" "$limit"
    fi
}

# Anvil's estimate alone does not establish EIP-8037 pricing. Replay the mined, signed
# transaction in Geth's offline state transition tool with the same sender and Safe stub.
check_amsterdam() {
    local tx=$1 code=$2 limit=$3 used minimum
    # Geth calls the withdrawal, consolidation, builder deposit and builder exit queues
    # after the transaction. STOP returns empty lists for this request-free block.
    jq -n --argjson tx "$tx" --arg safe "$FOUNDATION_SAFE_ADDRESS" --arg sender "$DEPLOYER" '{
        alloc: {($sender): {balance:"0x21e19e0c9bab2400000"}, ($safe): {balance:"0x0",code:"0x00"},
            "0x00000961ef480eb55e80d19ad83579a64c007002": {balance:"0x0",code:"0x00"},
            "0x0000bbddc7ce488642fb579f8b00f3a590007251": {balance:"0x0",code:"0x00"},
            "0x0000bff46984e3725691fa540a8c7589300d8282": {balance:"0x0",code:"0x00"},
            "0x000064d678505ad48f8ccb093bc65613800e8282": {balance:"0x0",code:"0x00"}},
        env: {currentCoinbase:"0x0000000000000000000000000000000000000000",
            currentGasLimit:"0x3938700",currentNumber:"0x1",currentTimestamp:"0x69a00000",
            currentRandom:"0x1",currentBaseFee:"0x1",currentExcessBlobGas:"0x0",
            slotNumber:"0x1",withdrawals:[],parentBeaconBlockRoot:("0x" + ("0" * 64))},
        txs:[$tx]}' |
        docker run --rm -i --network none --entrypoint evm \
            ethereum/client-go:alltools-v1.17.8@sha256:17440ca5ca99471286df20c351b8e62c8a478a6ecd32eebcb07c43df1697148c \
            t8n --state.fork Amsterdam --state.chainid "$EXPECTED_CHAIN_ID" --state.reward -1 \
            --input.alloc stdin --input.env stdin --input.txs stdin \
            --output.alloc stdout --output.result stdout >"$work/geth.json"
    jq -e --arg addr "$EXPECTED_TOKEN_ADDRESS" --arg code "$code" '
        (.result.rejected // []) == [] and (.result.receipts | length) == 1 and
        .result.receipts[0].status == "0x1" and
        any(.alloc | to_entries[]; (.key | ascii_downcase | ltrimstr("0x")) ==
            ($addr | ascii_downcase | ltrimstr("0x")) and .value.code == $code)
    ' "$work/geth.json" >/dev/null || { jq '.result.rejected, .result.receipts' "$work/geth.json"; return 1; }
    used=$(cast to-dec "$(jq -r '.result.receipts[0].gasUsed' "$work/geth.json")")
    minimum=$(( (used * 115 + 99) / 100 ))
    printf 'Geth Amsterdam gas used: %s, minimum with 15%% headroom: %s, proposed: %s\n' "$used" "$minimum" "$limit"
    # Deployed code alone costs 1,530 state gas per byte under EIP-8037.
    (( used >= (${#code} - 2) / 2 * 1530 && limit >= minimum ))
}

trap 'kill "$node_pid" 2>/dev/null || true; rm -rf -- "$work"' EXIT
start_node amsterdam
scripts/deploy.sh --check-only | tee "$work/success.log"
grep -q 'Traces:' "$work/success.log"
grep -q 'new NewTibetCoin' "$work/success.log"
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
if [[ "$1" == wallet || "$1" == mktx ]]; then
    [[ "$RPC_URL" == http://127.0.0.1:18545 ]] || exit 1
    if [[ "$1" == wallet ]]; then
        [[ "$2" == address && "$3" == --ledger ]] || exit 1
        echo "$DEPLOYER"
    else
        [[ "$2" == --rpc-url && "$3" == "$RPC_URL" && "$4" == --ledger ]] || exit 1
        shift 4
        exec "$NTC_REAL_CAST" mktx --rpc-url "$RPC_URL" --private-key "$(printf '%064d' 1)" "$@"
    fi
    exit 0
fi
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
export PATH="$work/bin:$PATH"
expect_rejection() {
    local reason=$1
    shift
    if env "$@" scripts/deploy.sh --check-only >"$work/rejection.log" 2>&1; then
        printf 'Preflight unexpectedly accepted %s\n' "$*" >&2; exit 1
    fi
    grep -Eq "$reason" "$work/rejection.log" || { cat "$work/rejection.log" >&2; exit 1; }
}

expect_rejection 'invalid SLOTNUM response' TEST_PROBE=malformed
expect_rejection 'could not determine the target gas rules' TEST_PROBE=unavailable
max_estimate=$((proposed_gas * 100 / 115))
TEST_ESTIMATE="$max_estimate" scripts/deploy.sh --check-only >"$work/state-cost.log"
grep -q "^Minimum gas limit (15%): $(( (max_estimate * 115 + 99) / 100 ))$" "$work/state-cost.log"
TEST_GAS_LIMIT=26000000 scripts/deploy.sh --check-only >"$work/ceiling.log"
grep -q '^Forge gas limit to sign: 26000000$' "$work/ceiling.log"
expect_rejection 'Forge gas limit exceeds 26000000' TEST_GAS_LIMIT=26000001
expect_rejection 'less than 15% network headroom' TEST_ESTIMATE="$((max_estimate + 1))"
expect_rejection 'could not hash creation input' FAIL_HASH=1
expect_rejection 'deployer address must be checksummed' DEPLOYER=0x7e5f4552091a69125d5dfcb7b8c2659029395bdf
expect_rejection 'expected token address' EXPECTED_TOKEN_ADDRESS="$FOUNDATION_SAFE_ADDRESS"
expect_rejection 'expected token address' EXPECTED_NONCE=1
next_address=$(cast compute-address "$DEPLOYER" --nonce 1 | awk '{print $NF}')
expect_rejection 'UnexpectedTokenAddress|latest and pending nonces' EXPECTED_NONCE=1 EXPECTED_TOKEN_ADDRESS="$next_address"
expect_rejection 'InvalidFoundationSafe' FOUNDATION_SAFE_ADDRESS=0x0000000000000000000000000000000000000000
expect_rejection 'UnexpectedChain' EXPECTED_CHAIN_ID=1
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
mine_creation "$work/success.log" amsterdam
kill "$node_pid"
wait "$node_pid" || true
export EXPECTED_CHAIN_ID=1
start_node osaka --enable-tx-gas-limit
scripts/deploy.sh --check-only >"$work/osaka.log"
grep -q '^Gas ceiling: 16777216 ' "$work/osaka.log"
osaka_gas=$(awk '/^Forge gas limit to sign:/ {print $NF}' "$work/osaka.log")
(( osaka_gas <= 16777216 ))
NTC_REHEARSAL_GAS_HEX=$(cast to-hex "$osaka_gas")
expect_rejection 'Forge gas limit exceeds 16777216' TEST_GAS_LIMIT=16777217
[[ "$(cast nonce "$DEPLOYER" --rpc-url "$RPC_URL")" == 0 ]]
mine_creation "$work/osaka.log" osaka
printf 'Local creation and preflight checks passed.\n'
