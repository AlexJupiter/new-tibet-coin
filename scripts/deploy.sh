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
forge_args=(script/DeployNewTibetCoin.s.sol:DeployNewTibetCoin "${rpc[@]}"
    --sender "$DEPLOYER" --sender-nonce "$EXPECTED_NONCE" --gas-estimate-multiplier 800)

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
(( gas_limit <= 16777216 )) || stop 'Forge gas limit exceeds the project safety ceiling of 16,777,216'
estimate="$(cast estimate "${rpc[@]}" --from "$DEPLOYER" --nonce "$EXPECTED_NONCE" --create "$initcode")"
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
