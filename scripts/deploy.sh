#!/usr/bin/env bash
# Check Forge's proposed creation transaction against the target network before broadcasting.
set -Eeuo pipefail
stop() { printf 'Stop: %s\n' "$*" >&2; exit 1; }
[[ $# == 0 || ( $# == 1 && "$1" == --check-only ) ]] || stop 'usage: scripts/deploy.sh [--check-only]'
: "${RPC_URL:?}" "${DEPLOYER:?}" "${FOUNDATION_SAFE_ADDRESS:?}" "${EXPECTED_CHAIN_ID:?}"
: "${EXPECTED_NONCE:?set the approved deployer nonce}"
[[ "$EXPECTED_CHAIN_ID" =~ ^(1|11155111)$ ]] || stop 'only Ethereum mainnet and Sepolia are supported'
[[ "$EXPECTED_NONCE" =~ ^(0|[1-9][0-9]*)$ ]] || stop 'invalid approved nonce'
[[ "$(forge --version | head -n 1)" == 'forge Version: 1.8.4' ]] || stop 'use Foundry v1.8.4'
[[ "$(cast --version | head -n 1)" == 'cast Version: 1.8.4' ]] || stop 'use Foundry v1.8.4'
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
latest="$(cast nonce "$DEPLOYER" --block latest "${rpc[@]}")"
pending="$(cast nonce "$DEPLOYER" --block pending "${rpc[@]}")"
[[ "$latest" == "$EXPECTED_NONCE" && "$pending" == "$EXPECTED_NONCE" ]] ||
    stop 'latest and pending nonces must both equal the approved nonce'
[[ $# == 0 ]] || exit 0
printf 'Reject the wallet request unless its gas limit and nonce match the figures above.\n'
# Same script, sender, nonce and gas multiplier; Forge constructs and broadcasts the transaction.
forge script "${forge_args[@]}" --browser --broadcast --slow -vvvv
