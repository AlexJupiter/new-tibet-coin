#!/usr/bin/env bash
# Simulate once, sign that creation directly and verify the signed bytes before publishing.
set -Eeuo pipefail
umask 077
stop() { printf 'Stop: %s\n' "$*" >&2; exit 1; }
[[ $# == 0 || ( $# == 1 && "$1" == --check-only ) ]] || stop 'usage: scripts/deploy.sh [--check-only]'
: "${RPC_URL:?}" "${DEPLOYER:?}" "${FOUNDATION_SAFE_ADDRESS:?}" "${EXPECTED_CHAIN_ID:?}"
: "${EXPECTED_NONCE:?set the approved deployer nonce}"
[[ "$EXPECTED_CHAIN_ID" =~ ^(1|11155111)$ ]] || stop 'only Ethereum mainnet and Sepolia are supported'
[[ "$EXPECTED_NONCE" =~ ^(0|[1-9][0-9]*)$ ]] || stop 'invalid approved nonce'
[[ "$(forge --version | head -n 1)" == 'forge Version: 1.8.4' ]] || stop 'use Foundry v1.8.4'
[[ "$(cast --version | head -n 1)" == 'cast Version: 1.8.4' ]] || stop 'use Foundry v1.8.4'
: "${EXPECTED_TOKEN_ADDRESS:?set the approved token address}"
[[ "$DEPLOYER" =~ ^0x[[:xdigit:]]{40}$ && "$EXPECTED_TOKEN_ADDRESS" =~ ^0x[[:xdigit:]]{40}$ ]] ||
    stop 'invalid deployer or approved token address'
checksummed_deployer="$(cast to-check-sum-address "$DEPLOYER")" || stop 'invalid deployer address'
[[ "$checksummed_deployer" == "$DEPLOYER" ]] || stop 'deployer address must be checksummed'
computed="$(cast compute-address "$DEPLOYER" --nonce "$EXPECTED_NONCE" | awk '{print $NF}')"
[[ "$computed" =~ ^0x[[:xdigit:]]{40}$ && "$computed" == "$EXPECTED_TOKEN_ADDRESS" ]] ||
    stop 'expected token address must equal the checksummed address computed from deployer and nonce'
cd "$(dirname "${BASH_SOURCE[0]}")/.."
check_dir="$(mktemp -d)"
trap 'rm -rf -- "$check_dir"' EXIT
rpc=(--rpc-url "$RPC_URL")
# On these Ethereum networks SLOTNUM (EIP-7843) and state gas (EIP-8037)
# activate together. Simulate "return SLOTNUM" at the latest block, without signing.
if slot=$(cast rpc eth_call '{"data":"0x4b5f5260205ff3"}' latest "${rpc[@]}" 2>"$check_dir/probe.err"); then
    jq -e 'type == "string" and test("^0x[0-9a-fA-F]{64}$")' <<< "$slot" >/dev/null ||
        stop 'invalid SLOTNUM response'
    multiplier=850 ceiling=26000000
elif grep -Eiq 'NotActivated|invalid opcode|opcode 0x4b not defined|BadInstruction|undefined instruction' "$check_dir/probe.err"; then
    multiplier=150 ceiling=16777216
else
    cat "$check_dir/probe.err" >&2
    stop 'could not determine the target gas rules'
fi
printf 'Gas ceiling: %s (Forge multiplier %s%%)\n' "$ceiling" "$multiplier"
forge_args=(script/DeployNewTibetCoin.s.sol:DeployNewTibetCoin "${rpc[@]}"
    --sender "$DEPLOYER" --sender-nonce "$EXPECTED_NONCE" --gas-estimate-multiplier "$multiplier")

# Keep the full script assertions and ordinary Forge simulation. Never resume old transactions.
FOUNDRY_BROADCAST="$check_dir" forge script "${forge_args[@]}"
record="$check_dir/DeployNewTibetCoin.s.sol/$EXPECTED_CHAIN_ID/dry-run/run-latest.json"
tx="$(jq -ce --arg from "$DEPLOYER" '
    .transactions | select(length == 1) | .[0]
    | select(.transactionType == "CREATE" and .contractName == "NewTibetCoin")
    | .transaction | select(.to == null and (.from | ascii_downcase) == ($from | ascii_downcase))
    ' "$record")" || stop 'expected exactly one NewTibetCoin creation from the approved deployer'
field() { jq -er ".$1" <<< "$tx"; }
[[ "$(cast to-dec "$(field chainId)")" == "$EXPECTED_CHAIN_ID" ]] || stop 'wrong transaction chain'
[[ "$(cast to-dec "$(field nonce)")" == "$EXPECTED_NONCE" ]] || stop 'wrong transaction nonce'
[[ "$(cast to-dec "$(field value)")" == 0 ]] || stop 'transaction must send zero ETH'
initcode="$(field input)"
[[ "$initcode" =~ ^0x([[:xdigit:]]{2})+$ ]] || stop 'invalid creation data'
gas_limit="$(cast to-dec "$(field gas)")"
[[ "$gas_limit" =~ ^[1-9][0-9]{0,8}$ ]] || stop 'invalid Forge gas limit'
(( gas_limit <= ceiling )) || stop "Forge gas limit exceeds $ceiling"
estimate="$(cast estimate "${rpc[@]}" --from "$DEPLOYER" --nonce "$EXPECTED_NONCE" --gas-limit "$gas_limit" --create "$initcode")"
[[ "$estimate" =~ ^[1-9][0-9]{0,11}$ ]] || stop 'invalid target-network gas estimate'
minimum=$(( (estimate * 115 + 99) / 100 ))
printf 'Network gas estimate: %s\nMinimum gas limit (15%%): %s\nForge gas limit to sign: %s\nApproved nonce: %s\n' \
    "$estimate" "$minimum" "$gas_limit" "$EXPECTED_NONCE"
input_hash="$(cast keccak "$initcode")" || stop 'could not hash creation input'
[[ "$input_hash" =~ ^0x[[:xdigit:]]{64}$ ]] || stop 'invalid creation input hash'
printf 'Creation input hash: %s\n' "$input_hash"
(( gas_limit >= minimum )) || stop 'Forge gas limit has less than 15% network headroom'
check_network() {
    local latest pending
    [[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_CHAIN_ID" ]] || stop 'wrong RPC chain'
    latest="$(cast nonce "$DEPLOYER" --block latest "${rpc[@]}")"
    pending="$(cast nonce "$DEPLOYER" --block pending "${rpc[@]}")"
    [[ "$latest" == "$EXPECTED_NONCE" && "$pending" == "$EXPECTED_NONCE" ]] ||
        stop 'latest and pending nonces must both equal the approved nonce'
}
check_network
[[ $# == 0 ]] || exit 0

# No browser, software-key or unlocked-account fallback. Keep the hardware wallet
# disconnected until --check-only and independent approval of these exact inputs.
case "${DEPLOYER_WALLET:-}" in
    ledger|trezor) wallet=("--$DEPLOYER_WALLET") ;;
    *) stop 'set DEPLOYER_WALLET to ledger or trezor' ;;
esac
if [[ -n "${DEPLOYER_HD_PATH:-}" ]]; then
    wallet+=(--mnemonic-derivation-path "$DEPLOYER_HD_PATH")
fi
[[ "${APPROVED_INPUT_HASH:-}" == "$input_hash" ]] || stop 'creation input differs from the approved hash'
[[ "${APPROVED_GAS_LIMIT:-}" == "$gas_limit" ]] || stop 'gas limit differs from the approved limit'
[[ "${MAX_FEE_WEI:-}" =~ ^[1-9][0-9]{0,17}$ && "${PRIORITY_FEE_WEI:-}" =~ ^(0|[1-9][0-9]{0,17})$ ]] ||
    stop 'enter both fees in whole decimal wei per gas'
(( PRIORITY_FEE_WEI <= MAX_FEE_WEI )) || stop 'priority fee exceeds maximum fee'
# The maximum cost can exceed a signed 64-bit integer. Only pass validated decimals to bc.
command -v bc >/dev/null || stop 'install bc for exact transaction cost checks'
max_cost="$(printf '%s * %s\n' "$gas_limit" "$MAX_FEE_WEI" | bc)" || stop 'could not calculate maximum cost'
[[ "$max_cost" =~ ^[1-9][0-9]*$ ]] || stop 'invalid maximum cost'
covers() {
    local result
    result="$(printf '%s >= %s\n' "$1" "$2" | bc)" || stop 'could not compare transaction costs'
    [[ "$result" == 1 ]]
}
check_cost() {
    local base_fee balance
    base_fee="$(cast base-fee latest "${rpc[@]}")" || stop 'could not read latest base fee'
    [[ "$base_fee" =~ ^(0|[1-9][0-9]*)$ ]] || stop 'invalid latest base fee'
    covers "$MAX_FEE_WEI" "$base_fee" || stop "maximum fee is below latest base fee $base_fee wei/gas"
    balance="$(cast balance "$DEPLOYER" --block latest "${rpc[@]}")" || stop 'could not read deployer balance'
    [[ "$balance" =~ ^(0|[1-9][0-9]*)$ ]] || stop 'invalid deployer balance'
    covers "$balance" "$max_cost" ||
        stop "deployer balance $balance wei is below maximum transaction cost $max_cost wei"
}
check_cost
device="$(cast wallet address "${wallet[@]}")"
[[ "$device" == "$DEPLOYER" ]] || stop 'hardware account must equal the checksummed deployer address'
printf 'Sign CREATE on chain %s from %s to deploy %s, value 0 ETH\n' "$EXPECTED_CHAIN_ID" "$DEPLOYER" "$computed"
printf 'Maximum fee: %s wei/gas, priority fee: %s wei/gas\n' "$MAX_FEE_WEI" "$PRIORITY_FEE_WEI"
check_network
raw="$(cast mktx "${rpc[@]}" "${wallet[@]}" --from "$DEPLOYER" \
    --chain "$EXPECTED_CHAIN_ID" --nonce "$EXPECTED_NONCE" --gas-limit "$gas_limit" \
    --gas-price "$MAX_FEE_WEI" --priority-gas-price "$PRIORITY_FEE_WEI" --value 0 --create "$initcode")"
[[ "$raw" =~ ^0x02([[:xdigit:]]{2})+$ ]] || stop 'expected a signed EIP-1559 transaction'
# Compare the recovered sender and every execution field. Match the hash to the entire
# signed payload too, so extra bytes ignored by a decoder cannot reach the provider.
signed_hash="$(cast keccak "$raw")"
[[ "$signed_hash" =~ ^0x[[:xdigit:]]{64}$ ]] || stop 'invalid signed transaction hash'
chain_hex="$(cast to-hex "$EXPECTED_CHAIN_ID")"
nonce_hex="$(cast to-hex "$EXPECTED_NONCE")"
gas_hex="$(cast to-hex "$gas_limit")"
fee_hex="$(cast to-hex "$MAX_FEE_WEI")"
tip_hex="$(cast to-hex "$PRIORITY_FEE_WEI")"
cast decode-transaction --json "$raw" | jq -e \
    --arg signer "$DEPLOYER" --arg chain "$chain_hex" --arg nonce "$nonce_hex" \
    --arg gas "$gas_hex" --arg fee "$fee_hex" --arg tip "$tip_hex" \
    --arg input "$initcode" --arg hash "$signed_hash" '
    if has("schema_version") then select(.success == true) | .data else . end |
    if type == "string" then fromjson else . end |
    .type == "0x2" and .chainId == $chain and .nonce == $nonce and .gas == $gas and
    .maxFeePerGas == $fee and .maxPriorityFeePerGas == $tip and .accessList == [] and
    has("to") and .to == null and .value == "0x0" and .input == $input and
    (.signer | ascii_downcase) == ($signer | ascii_downcase) and .hash == $hash
    ' >/dev/null || stop 'signed transaction does not match the approved deployment'

# A hardware prompt may have remained open for some time. Repeat live checks on the
# same bytes. Never re-simulate in Forge, rebuild, or automatically retry a submission.
fresh="$(cast estimate "${rpc[@]}" --from "$DEPLOYER" --nonce "$EXPECTED_NONCE" --gas-limit "$gas_limit" --create "$initcode")" ||
    stop 'could not recheck network gas estimate; transaction was not published'
[[ "$fresh" =~ ^[1-9][0-9]{0,11}$ ]] && (( gas_limit * 100 >= fresh * 115 )) ||
    stop 'signed transaction no longer has 15% network headroom'
check_cost
check_network
printf 'Verified signed transaction hash: %s\n' "$signed_hash"
published="$(cast publish "${rpc[@]}" --async "$raw")" || stop 'check transaction status before any retry'
[[ "$published" == "$signed_hash" ]] || stop 'unexpected RPC transaction hash, investigate before retrying'
printf 'Submitted transaction hash: %s\nWait for the receipt and verify success independently.\n' "$published"
