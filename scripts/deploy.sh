#!/usr/bin/env bash
# Simulate once and pass the checked creation to MetaMask for review and submission.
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
# The Safe is the only constructor argument. Pin each approved creation to its network.
case "$EXPECTED_CHAIN_ID/$FOUNDATION_SAFE_ADDRESS" in
    11155111/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e)
        reference_hash=0x6ddf4f82ded4e3ee4d2b2184f965e03071907c7fbc80db1f6e77a148335ebca5 ;;
    11155111/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1|1/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1)
        reference_hash=0x2b2126fa0c1479379ee4f4f9effe42e0a3086a4b071ae2c60d6ebe6eb6000889 ;;
    *) stop 'unexpected network or Safe address' ;;
esac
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
if [[ ${1:-} == --check-only ]]; then forge_args+=(-vvvv); fi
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
creation="$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)"
args="$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS")"
[[ "$initcode" == "${creation}${args#0x}" ]] || stop 'creation differs from the build and Safe'
input_hash="$(cast keccak "$initcode")" || stop 'could not hash creation input'
[[ "$input_hash" == "$reference_hash" ]] || stop 'creation input hash differs from the approved Safe reference'
gas_limit="$(cast to-dec "$(field gas)")"
[[ "$gas_limit" =~ ^[1-9][0-9]{0,8}$ ]] || stop 'invalid Forge gas limit'
(( gas_limit <= ceiling )) || stop "Forge gas limit exceeds $ceiling"
estimate="$(cast estimate "${rpc[@]}" --from "$DEPLOYER" --nonce "$EXPECTED_NONCE" --gas-limit "$gas_limit" --create "$initcode")"
[[ "$estimate" =~ ^[1-9][0-9]{0,11}$ ]] || stop 'invalid target-network gas estimate'
minimum=$(( (estimate * 115 + 99) / 100 ))
(( gas_limit >= minimum )) || stop 'Forge gas limit has less than 15% network headroom'
[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_CHAIN_ID" ]] || stop 'wrong RPC chain'
latest="$(cast nonce "$DEPLOYER" --block latest "${rpc[@]}")"
pending="$(cast nonce "$DEPLOYER" --block pending "${rpc[@]}")"
[[ "$latest" == "$EXPECTED_NONCE" && "$pending" == "$EXPECTED_NONCE" ]] ||
    stop 'latest and pending nonces must both equal the approved nonce'
printf 'Network gas estimate: %s\nMinimum gas limit (15%%): %s\n' "$estimate" "$minimum"
printf 'Forge gas limit to sign: %s\nApproved nonce: %s\nCreation input hash: %s\n' "$gas_limit" "$EXPECTED_NONCE" "$input_hash"
[[ $# == 0 ]] || exit 0

[[ "${APPROVED_GAS_LIMIT:-}" == "$gas_limit" ]] || stop 'gas limit differs from the approved limit'
# MetaMask selects the account and broadcasts. It can change the nonce or gas.
printf 'Verify in MetaMask: chain %s, from %s, contract creation, 0 ETH, nonce %s, gas limit %s.\n' \
    "$EXPECTED_CHAIN_ID" "$DEPLOYER" "$EXPECTED_NONCE" "$gas_limit"
printf 'Reject missing or mismatched fields. Check fees before confirming on Trezor.\n'
hash="$(cast send --browser --async "${rpc[@]}" --from "$DEPLOYER" --chain "$EXPECTED_CHAIN_ID" \
    --nonce "$EXPECTED_NONCE" --gas-limit "$gas_limit" --value 0 --create "$initcode")" ||
    stop 'check MetaMask activity and the deployer nonce before any retry'
[[ "$hash" =~ ^0x[[:xdigit:]]{64}$ ]] || stop 'unexpected wallet response, check activity before any retry'
printf 'Submitted transaction hash: %s\nWait for the receipt and verify success independently.\n' "$hash"
