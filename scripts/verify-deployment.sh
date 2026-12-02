#!/usr/bin/env bash
# Read-only comparison against the public values approved before wallet signing.
set -Eeuo pipefail
stop() { printf 'Stop: %s\n' "$*" >&2; exit 1; }
[[ $# == 0 ]] || stop 'usage: scripts/verify-deployment.sh'

ask() { printf '%s: ' "$1"; read -r "$2" || stop 'missing answer'; }
ask 'Chain ID from Notes (11155111 or 1)' chain
ask 'Deployment transaction hash from the successful receipt' tx_hash
ask 'Approved deployer address from Notes' deployer
ask 'Approved nonce from Notes' nonce
ask 'Approved token address from Notes (computed before signing)' token
ask 'Forge gas limit to sign from the final preflight in Notes' gas
ask 'Creation input hash from the final preflight in Notes' input_hash
printf 'Independent verification RPC URL (hidden): '
read -rs rpc_url || stop 'missing RPC URL'
printf '\n'

[[ "$chain" =~ ^(1|11155111)$ ]] || stop 'unsupported chain ID'
[[ "$tx_hash" =~ ^0x[[:xdigit:]]{64}$ ]] || stop 'invalid transaction hash'
[[ "$deployer" =~ ^0x[[:xdigit:]]{40}$ ]] || stop 'invalid deployer address'
[[ "$token" =~ ^0x[[:xdigit:]]{40}$ ]] || stop 'invalid approved token address'
[[ "$nonce" =~ ^(0|[1-9][0-9]*)$ ]] || stop 'use the approved decimal nonce'
[[ "$gas" =~ ^[1-9][0-9]*$ ]] || stop 'use the approved decimal gas limit'
[[ "$input_hash" =~ ^0x[[:xdigit:]]{64}$ ]] || stop 'invalid pre-signing creation input hash'
[[ -n "$rpc_url" ]] || stop 'missing RPC URL'
rpc=(--rpc-url "$rpc_url")
lower() { tr '[:upper:]' '[:lower:]' <<< "$1"; }
same() { [[ "$(lower "$1")" == "$(lower "$2")" ]] || stop "$3"; }

# Foundry supports both flat JSON and a versioned result envelope. Fail closed on errors.
unwrap() {
    jq -ce '
        select(type == "object")
        | if has("schema_version") or has("data") or has("success") then
            select(.success == true and ((.errors // []) | length == 0)) | .data
          else . end
        | select(type == "object" and (has("error") | not))
    ' || stop 'missing or unsuccessful Cast JSON result'
}
field() {
    jq -er --arg key "$2" '.[$key] | select(type == "string" or type == "number")' <<< "$1" ||
        stop "missing $2"
}
decimal() {
    [[ "$1" =~ ^(0x[[:xdigit:]]+|0|[1-9][0-9]*)$ ]] || stop "invalid $2"
    cast to-dec "$1" || stop "invalid $2"
}
number_matches() {
    local actual
    actual="$(decimal "$(field "$1" "$2")" "$2")"
    [[ "$actual" == "$3" ]] || stop "$2 differs from the approved value ($3)"
}

actual_chain="$(cast chain-id "${rpc[@]}")" || stop 'could not read RPC chain ID'
[[ "$actual_chain" == "$chain" ]] || stop 'verification RPC is on a different chain'
computed="$(cast compute-address "$deployer" --nonce "$nonce" | awk '{print $NF}')" ||
    stop 'could not compute the approved deployment address'
same "$computed" "$token" 'approved token address does not match the approved deployer and nonce'

receipt="$(cast receipt "$tx_hash" --async --json "${rpc[@]}" | unwrap)" || stop 'could not read the mined receipt'
tx="$(cast tx "$tx_hash" --json "${rpc[@]}" | unwrap)" || stop 'could not read the mined transaction'
same "$(field "$receipt" transactionHash)" "$tx_hash" 'receipt transaction hash differs'
same "$(field "$tx" hash)" "$tx_hash" 'transaction hash differs'
number_matches "$receipt" status 1
same "$(field "$receipt" from)" "$deployer" 'receipt sender differs from the approved deployer'
same "$(field "$tx" from)" "$deployer" 'transaction sender differs from the approved deployer'
same "$(field "$receipt" contractAddress)" "$token" 'receipt contract address differs from the approved token address'
number_matches "$tx" chainId "$chain"
number_matches "$tx" nonce "$nonce"
number_matches "$tx" value 0
number_matches "$tx" gas "$gas"
jq -e 'has("to") and .to == null' <<< "$tx" >/dev/null || stop 'transaction is not contract creation'
receipt_block="$(decimal "$(field "$receipt" blockNumber)" blockNumber)"
[[ "$receipt_block" != 0 ]] || stop 'receipt has no mined block'
number_matches "$tx" blockNumber "$receipt_block"
receipt_block_hash="$(field "$receipt" blockHash)"
tx_block_hash="$(field "$tx" blockHash)"
[[ "$receipt_block_hash" =~ ^0x[[:xdigit:]]{64}$ && "$tx_block_hash" =~ ^0x[[:xdigit:]]{64}$ ]] ||
    stop 'invalid mined block hash'
same "$receipt_block_hash" "$tx_block_hash" 'transaction and receipt blocks differ'
input="$(field "$tx" input)"
[[ "$input" =~ ^0x([[:xdigit:]]{2})+$ ]] || stop 'invalid mined creation input'
mined_hash="$(cast keccak "$input")" || stop 'could not hash mined creation input'
same "$mined_hash" "$input_hash" 'mined creation input differs from the hash saved before signing'

printf '\nDeployment verification passed.\n'
printf 'Chain ID: %s\nTransaction hash: %s\nDeployer: %s\nApproved nonce: %s\n' \
    "$chain" "$tx_hash" "$deployer" "$nonce"
printf 'Approved token address: %s\nSigned gas limit: %s\nReceipt status: 1\nBlock: %s\n' \
    "$token" "$gas" "$receipt_block"
printf 'Mined creation input hash: %s\n' "$mined_hash"
