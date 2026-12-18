#!/usr/bin/env bash
# Exercise the production signing branch without any hardware, provider or network.
# Simulate only Forge's dry run, RPC replies and the device. Cast encodes, signs
# (public test key 1), decodes and hashes real EIP-1559 envelopes.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
export work
export REAL_CAST
REAL_CAST="$(command -v cast)"
export DEPLOYER=0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf
export FOUNDATION_SAFE_ADDRESS=0x0000000000000000000000000000000000001234
export EXPECTED_CHAIN_ID=11155111 EXPECTED_NONCE=3 RPC_URL=http://127.0.0.1:1
export EXPECTED_TOKEN_ADDRESS APPROVED_INPUT_HASH APPROVED_GAS_LIMIT=150000
EXPECTED_TOKEN_ADDRESS="$(cast compute-address "$DEPLOYER" --nonce 3 | awk '{print $NF}')"
APPROVED_INPUT_HASH="$(cast keccak 0x1234)"
export DEPLOYER_WALLET=ledger MAX_FEE_WEI=2200000000 PRIORITY_FEE_WEI=11000000
cat >"$work/forge" <<'MOCK'
#!/usr/bin/env bash
set -eu
if [[ "$1" == --version ]]; then echo 'forge Version: 1.8.4'; exit; fi
[[ "$1" == script && "$*" != *--broadcast* && "$*" != *--browser* ]]
[[ ! -f "$work/simulated" ]]
touch "$work/simulated"
dir="$FOUNDRY_BROADCAST/DeployNewTibetCoin.s.sol/11155111/dry-run"
mkdir -p "$dir"
cat >"$dir/run-latest.json" <<JSON
{"transactions":[{"transactionType":"CREATE","contractName":"NewTibetCoin","transaction":{"from":"$DEPLOYER","to":null,"chainId":"0xaa36a7","nonce":"0x3","value":"0x0","input":"0x1234","gas":"0x249f0"}}]}
JSON
MOCK
cat >"$work/cast" <<'MOCK'
#!/usr/bin/env bash
set -eu
case "$1" in
    rpc) echo 'invalid opcode' >&2; exit 1 ;;
    chain-id) echo 11155111 ;;
    nonce)
        if [[ -e "$work/signed" && "$CHANGE" == pending && "$*" == *pending* ]]; then echo 4; else echo 3; fi ;;
    estimate)
        if [[ -e "$work/signed" && "$CHANGE" == estimate ]]; then echo 140000; else echo 110000; fi ;;
    wallet)
        [[ "$2" == address && "$3" == "--$DEPLOYER_WALLET" ]]
        if [[ "$CHANGE" == account ]]; then echo "$FOUNDATION_SAFE_ADDRESS"; else echo "$DEPLOYER"; fi ;;
    mktx)
        [[ "$2" == --rpc-url && "$3" == "$RPC_URL" && "$4" == "--$DEPLOYER_WALLET" ]]
        [[ "$5" == --from && "$6" == "$DEPLOYER" ]]
        shift 6
        args=("$@")
        key=1
        case "$CHANGE" in
            signer) key=2 ;;
            chain) args[1]=1 ;;
            nonce) args[3]=4 ;;
            gas) args[5]=149999 ;;
            fee) args[7]=2300000000 ;;
            tip) args[9]=12000000 ;;
            value) args[11]=1 ;;
            data) args[13]=0x5678 ;;
            recipient) args[12]="$FOUNDATION_SAFE_ADDRESS"; unset 'args[13]' ;;
            refused) exit 1 ;;
        esac
        "$REAL_CAST" mktx --private-key "$(printf '%064d' "$key")" "${args[@]}" >"$work/signed"
        cat "$work/signed" ;;
    publish)
        [[ "$2" == --rpc-url && "$3" == "$RPC_URL" && "$4" == --async && "$5" == "$(cat "$work/signed")" ]]
        [[ ! -e "$work/published" ]]
        touch "$work/published"
        "$REAL_CAST" keccak "$5" ;;
    *) exec "$REAL_CAST" "$@" ;;
esac
MOCK
chmod +x "$work/forge" "$work/cast"
export PATH="$work:$PATH"
attempt() {
    rm -f "$work/simulated" "$work/signed" "$work/published"
    CHANGE="$1" scripts/deploy.sh >"$work/log" 2>&1
}
for change in signer chain nonce gas fee tip value data recipient pending estimate account refused; do
    if attempt "$change" || [[ -e "$work/published" ]]; then
        echo "Unexpected broadcast for $change" >&2; exit 1
    fi
    case "$change" in
        pending) grep -q 'latest and pending' "$work/log" ;;
        estimate) grep -q 'no longer has 15%' "$work/log" ;;
        account) grep -q 'hardware account' "$work/log" ;;
        refused) [[ ! -e "$work/signed" ]] ;;
        *) grep -q 'signed transaction does not match' "$work/log" || { cat "$work/log"; exit 1; } ;;
    esac
done
for setting in APPROVED_INPUT_HASH=0x00 APPROVED_GAS_LIMIT=150001 DEPLOYER_WALLET=browser \
    EXPECTED_TOKEN_ADDRESS="$FOUNDATION_SAFE_ADDRESS" PRIORITY_FEE_WEI=3000000000; do
    rm -f "$work/simulated" "$work/signed" "$work/published"
    if env CHANGE=none "$setting" scripts/deploy.sh >"$work/log" 2>&1 || [[ -e "$work/signed" || -e "$work/published" ]]; then
        echo "Unexpected signing for $setting" >&2; exit 1
    fi
done
for wallet in ledger trezor; do
    DEPLOYER_WALLET="$wallet" attempt none || { cat "$work/log"; exit 1; }
    [[ -f "$work/published" ]]
    grep -q 'Submitted transaction hash:' "$work/log"
done
echo 'Signed transaction checks passed with simulated devices and RPC.'
