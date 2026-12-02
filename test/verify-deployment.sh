#!/usr/bin/env bash
# Deterministic RPC fixtures for the read-only, post-mining comparisons.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
export NTC_VERIFY_FIXTURES="$work" NTC_REAL_CAST
NTC_REAL_CAST="$(command -v cast)"
tx_hash=0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
deployer=0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
token="$(cast compute-address "$deployer" --nonce 0 | awk '{print $NF}')"
input_hash="$(cast keccak 0x60006000f3)"
block_hash=0xbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
jq -n --arg hash "$tx_hash" --arg from "$deployer" --arg block "$block_hash" '
    {hash:$hash, from:$from, chainId:"0xaa36a7", to:null, nonce:"0x0", value:"0x0",
     gas:"0x1e8480", input:"0x60006000f3", blockNumber:"0x7b", blockHash:$block}
' >"$work/tx.base"
jq -n --arg hash "$tx_hash" --arg from "$deployer" --arg token "$token" --arg block "$block_hash" '
    {transactionHash:$hash, from:$from, contractAddress:$token, status:"0x1",
     blockNumber:"0x7b", blockHash:$block}
' >"$work/receipt.base"
mkdir "$work/bin"
cat >"$work/bin/cast" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    chain-id) printf '%s\n' "${NTC_TEST_CHAIN:-11155111}" ;;
    receipt|tx) cat "$NTC_VERIFY_FIXTURES/$1.json" ;;
    *) exec "$NTC_REAL_CAST" "$@" ;;
esac
MOCK
chmod +x "$work/bin/cast"
export PATH="$work/bin:$PATH"
reset_fixtures() {
    cp "$work/tx.base" "$work/tx.json"
    cp "$work/receipt.base" "$work/receipt.json"
}
check() {
    printf '%s\n' "${NTC_TEST_APPROVED_CHAIN:-11155111}" "$tx_hash" "$deployer" 0 "$token" 2000000 "$input_hash" http://fixture.invalid |
        scripts/verify-deployment.sh
}
reject() {
    local name="$1" target="$2" filter="$3" message="$4"
    reset_fixtures
    jq "$filter" "$work/$target.json" >"$work/changed.json"
    mv "$work/changed.json" "$work/$target.json"
    if check >"$work/$name.log" 2>&1; then
        printf 'Verifier accepted %s\n' "$name" >&2; exit 1
    fi
    grep -q "$message" "$work/$name.log" || { cat "$work/$name.log"; exit 1; }
}

reset_fixtures
check >"$work/flat.log"
grep -q 'Deployment verification passed.' "$work/flat.log"
reset_fixtures
jq '.chainId="0x1"' "$work/tx.base" >"$work/tx.json"
NTC_TEST_APPROVED_CHAIN=1 NTC_TEST_CHAIN=1 check >"$work/mainnet.log"
grep -q 'Chain ID: 1' "$work/mainnet.log"
# Foundry 1.8.4 envelope, decimal fields and case-insensitive addresses/hashes.
jq '.nonce=0 | .gas=2000000 | .chainId=11155111 | .value=0 | .blockNumber=123
    | .from |= ascii_downcase | {schema_version:1, success:true, data:., errors:[]}' \
    "$work/tx.base" >"$work/tx.json"
jq '.status=1 | .blockNumber=123 | .contractAddress |= ascii_downcase
    | {schema_version:1, success:true, data:., errors:[]}' "$work/receipt.base" >"$work/receipt.json"
check >"$work/envelope.log"
grep -q 'Deployment verification passed.' "$work/envelope.log"
reject 'failed receipt' receipt '.status="0x0"' 'status differs'
reject 'wrong contract' receipt '.contractAddress="0x0000000000000000000000000000000000000001"' 'receipt contract address differs'
reject 'wrong receipt sender' receipt '.from="0x0000000000000000000000000000000000000001"' 'receipt sender differs'
reject 'wrong transaction sender' tx '.from="0x0000000000000000000000000000000000000001"' 'transaction sender differs'
reject 'wrong receipt hash' receipt '.transactionHash="0x00"' 'receipt transaction hash differs'
reject 'wrong transaction hash' tx '.hash="0x00"' 'transaction hash differs'
reject 'wrong chain' tx '.chainId="0x1"' 'chainId differs'
reject 'wrong nonce' tx '.nonce="0x1"' 'nonce differs'
reject 'wrong gas' tx '.gas="0x1"' 'gas differs'
reject 'nonzero value' tx '.value="0x1"' 'value differs'
reject 'noncreation transaction' tx '.to=.from' 'not contract creation'
reject 'missing destination' tx 'del(.to)' 'not contract creation'
reject 'missing gas' tx 'del(.gas)' 'missing gas'
reject 'malformed quantity' tx '.nonce="garbage"' 'invalid nonce'
reject 'changed input' tx '.input="0x60016000f3"' 'mined creation input differs'
reject 'empty input' tx '.input="0x"' 'invalid mined creation input'
reject 'pending transaction' tx '.blockNumber=null' 'missing blockNumber'
reject 'different block' tx '.blockHash="0xcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"' 'blocks differ'
reject 'failed envelope' tx '{schema_version:1,success:false,data:.,errors:["RPC error"]}' 'could not read the mined transaction'
reject 'missing envelope data' tx '{schema_version:1,success:true,errors:[]}' 'could not read the mined transaction'
reject 'empty receipt' receipt 'null' 'could not read the mined receipt'
reset_fixtures
for target in tx receipt; do
    jq 'del(.blockHash)' "$work/$target.base" >"$work/$target.json"
done
if check >"$work/missing-blocks.log" 2>&1; then
    printf 'Verifier accepted two missing block hashes\n' >&2; exit 1
fi
grep -q 'missing blockHash' "$work/missing-blocks.log"
reset_fixtures
if NTC_TEST_CHAIN=1 check >"$work/provider.log" 2>&1; then
    printf 'Verifier accepted an RPC on the wrong chain\n' >&2; exit 1
fi
grep -q 'RPC is on a different chain' "$work/provider.log"
# A transcription error in the approved nonce/address pair must fail before reading a receipt.
if printf '%s\n' 11155111 "$tx_hash" "$deployer" 1 "$token" 2000000 "$input_hash" http://fixture.invalid |
    scripts/verify-deployment.sh >"$work/approved-address.log" 2>&1; then
    printf 'Verifier accepted an inconsistent approved nonce/address pair\n' >&2; exit 1
fi
grep -q 'approved token address does not match' "$work/approved-address.log"
printf 'Deployment verification checks passed (flat and wrapped JSON, mismatches and missing fields).\n'
