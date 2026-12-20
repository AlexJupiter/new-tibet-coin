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
    chain-id)
        if [[ -e "$work/signed" && "$CHANGE" == chain_after_sign ]]; then echo 1; else echo 11155111; fi ;;
    base-fee)
        [[ "$2" == latest && "$3" == --rpc-url && "$4" == "$RPC_URL" ]]
        case "$CHANGE" in
            base_fee_error) exit 1 ;;
            base_fee_invalid) echo '2 gwei' ;;
            base_fee_high) echo 2200000001 ;;
            base_fee_after_sign) if [[ -e "$work/signed" ]]; then echo 2200000001; else echo 2200000000; fi ;;
            base_fee_error_after_sign) if [[ -e "$work/signed" ]]; then exit 1; else echo 2200000000; fi ;;
            *) echo 2200000000 ;; # Equality with the fee cap is valid.
        esac ;;
    balance)
        if [[ -n "${TEST_BALANCE:-}" ]]; then echo "$TEST_BALANCE"
        elif [[ "$CHANGE" == balance ]]; then echo 329999999999999
        elif [[ -e "$work/signed" && "$CHANGE" == balance_after_sign ]]; then echo 329999999999999
        elif [[ "$CHANGE" == balance_invalid ]]; then echo '1.5'
        else echo 330000000000000; fi ;;
    nonce)
        if [[ -e "$work/signed" && "$CHANGE" == pending && "$*" == *pending* ]]; then echo 4; else echo 3; fi ;;
    estimate)
        # With a limit of 150000, the rounded 15% minimum fits at 130434 and fails at 130435.
        if [[ -e "$work/signed" && "$CHANGE" == estimate_error ]]; then echo 'RPC timeout' >&2; exit 1
        elif [[ -e "$work/signed" && "$CHANGE" == estimate_invalid ]]; then echo 'invalid'
        elif [[ -e "$work/signed" && "$CHANGE" == estimate ]]; then echo 130435
        else echo 130434; fi ;;
    wallet)
        [[ "$2" == address && "$3" == "--$DEPLOYER_WALLET" ]]
        if [[ -n "${DEPLOYER_HD_PATH:-}" ]]; then
            [[ "$4" == --mnemonic-derivation-path && "$5" == "$DEPLOYER_HD_PATH" ]]
        else
            [[ $# == 3 ]]
        fi
        if [[ "$CHANGE" == account ]]; then echo "$FOUNDATION_SAFE_ADDRESS"; else echo "$DEPLOYER"; fi ;;
    mktx)
        touch "$work/prompted"
        [[ "$2" == --rpc-url && "$3" == "$RPC_URL" && "$4" == "--$DEPLOYER_WALLET" ]]
        shift 4
        if [[ -n "${DEPLOYER_HD_PATH:-}" ]]; then
            [[ "$1" == --mnemonic-derivation-path && "$2" == "$DEPLOYER_HD_PATH" ]]
            shift 2
        fi
        [[ "$1" == --from && "$2" == "$DEPLOYER" ]]
        shift 2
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
            access_list) args=(--access-list "[{\"address\":\"$FOUNDATION_SAFE_ADDRESS\",\"storageKeys\":[]}]" "${args[@]}") ;;
            refused) exit 1 ;;
        esac
        "$REAL_CAST" mktx --private-key "$(printf '%064d' "$key")" "${args[@]}" >"$work/signed"
        if [[ "$CHANGE" == trailing_bytes ]]; then printf '%s00\n' "$(cat "$work/signed")" >"$work/signed"; fi
        cat "$work/signed" ;;
    publish)
        [[ "$2" == --rpc-url && "$3" == "$RPC_URL" && "$4" == --async && "$5" == "$(cat "$work/signed")" ]]
        [[ ! -e "$work/published" ]]
        touch "$work/published"
        if [[ "$CHANGE" == publish_hash ]]; then
            echo 0x0000000000000000000000000000000000000000000000000000000000000000
        else
            "$REAL_CAST" keccak "$5"
        fi ;;
    *) exec "$REAL_CAST" "$@" ;;
esac
MOCK
chmod +x "$work/forge" "$work/cast"
export PATH="$work:$PATH"
attempt() {
    rm -f "$work/simulated" "$work/prompted" "$work/signed" "$work/published"
    CHANGE="$1" scripts/deploy.sh >"$work/log" 2>&1
}
for change in signer chain nonce gas fee tip value data recipient access_list trailing_bytes \
    pending chain_after_sign estimate estimate_error estimate_invalid account refused balance balance_invalid balance_after_sign \
    base_fee_error base_fee_invalid base_fee_high base_fee_after_sign base_fee_error_after_sign; do
    if attempt "$change" || [[ -e "$work/published" ]]; then
        echo "Unexpected broadcast for $change" >&2; exit 1
    fi
    case "$change" in
        *_after_sign|pending|estimate*)
            [[ -e "$work/signed" ]] || { echo "Did not reach signing for $change" >&2; exit 1; } ;;
        balance*|base_fee*|account)
            [[ ! -e "$work/prompted" && ! -e "$work/signed" ]] || { echo "Unexpected signing for $change" >&2; exit 1; } ;;
    esac
    case "$change" in
        pending) grep -q 'latest and pending' "$work/log" ;;
        chain_after_sign) grep -q 'wrong RPC chain' "$work/log" ;;
        estimate) grep -q 'less than 15% network headroom' "$work/log" ;;
        estimate_invalid) grep -q 'invalid target-network gas estimate' "$work/log" ;;
        estimate_error) grep -q 'transaction was not published' "$work/log" ;;
        balance|balance_after_sign) grep -q 'below maximum transaction cost' "$work/log" ;;
        balance_invalid) grep -q 'invalid deployer balance' "$work/log" ;;
        base_fee_error|base_fee_error_after_sign) grep -q 'could not read latest base fee' "$work/log" ;;
        base_fee_invalid) grep -q 'invalid latest base fee' "$work/log" ;;
        base_fee_high|base_fee_after_sign) grep -q 'below latest base fee' "$work/log" ;;
        account) grep -q 'hardware account' "$work/log" ;;
        refused) [[ -e "$work/prompted" && ! -e "$work/signed" ]] ;;
        *) grep -q 'signed transaction does not match' "$work/log" || { cat "$work/log"; exit 1; } ;;
    esac
done
if attempt publish_hash || ! grep -q 'unexpected RPC transaction hash' "$work/log"; then
    echo 'Unexpected acceptance of mismatched publish hash' >&2; exit 1
fi
for setting in APPROVED_INPUT_HASH=0x00 APPROVED_GAS_LIMIT=150001 DEPLOYER_WALLET=browser \
    EXPECTED_TOKEN_ADDRESS="$FOUNDATION_SAFE_ADDRESS" PRIORITY_FEE_WEI=3000000000; do
    rm -f "$work/simulated" "$work/prompted" "$work/signed" "$work/published"
    if env CHANGE=none "$setting" scripts/deploy.sh >"$work/log" 2>&1 || [[ -e "$work/prompted" || -e "$work/signed" || -e "$work/published" ]]; then
        echo "Unexpected signing for $setting" >&2; exit 1
    fi
done
rm -f "$work/simulated" "$work/prompted" "$work/signed" "$work/published"
if env CHANGE=none DEPLOYER=0x7e5f4552091a69125d5dfcb7b8c2659029395bdf scripts/deploy.sh >"$work/log" 2>&1 ||
    [[ -e "$work/simulated" || -e "$work/signed" || -e "$work/published" ]] ||
    ! grep -q 'deployer address must be checksummed' "$work/log"; then
    echo 'Unexpected acceptance of non-checksummed DEPLOYER' >&2; exit 1
fi
# Exercise 18-digit MAX_FEE_WEI (>64-bit product) with PRIORITY_FEE_WEI=0.
if MAX_FEE_WEI=999999999999999999 PRIORITY_FEE_WEI=0 TEST_BALANCE=149999999999999999849999 \
    attempt none || [[ -e "$work/prompted" || -e "$work/signed" || -e "$work/published" ]]; then
    echo 'Unexpected signing for 1-wei short big-int balance' >&2; exit 1
fi
MAX_FEE_WEI=999999999999999999 PRIORITY_FEE_WEI=0 TEST_BALANCE=149999999999999999850000 \
    attempt none || { cat "$work/log"; exit 1; }
[[ -f "$work/published" ]]
DEPLOYER_HD_PATH="m/44'/60'/0'/0/0" attempt none || { cat "$work/log"; exit 1; }
[[ -f "$work/published" ]]
for wallet in ledger trezor; do
    DEPLOYER_WALLET="$wallet" attempt none || { cat "$work/log"; exit 1; }
    [[ -f "$work/published" ]]
    grep -q 'Submitted transaction hash:' "$work/log"
done
echo 'Signed transaction checks passed with simulated devices and RPC.'
