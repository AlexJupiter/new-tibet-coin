# Deploy on Sepolia or Ethereum mainnet

Use Terminal on macOS. Run each command **one line at a time** and check its result before continuing. Use the same tab through signing. Keep a [deployment record](DEPLOYMENT.md#deployment-record) with both operators’ names and the results for this network.

| Sepolia rehearsal | Ethereum mainnet |
| --- | --- |
| **1. Build** the designated candidate tag at its passing CI commit. | **1. Build** the approved release tag at the exact SHA rehearsed on Sepolia. Obtain [Foundation approvals](DEPLOYMENT.md#before-mainnet). |
| **2. Connect** the funded test hardware-wallet account on chain `11155111`. A public Sepolia RPC is available below. | **2. Connect** the funded production hardware-wallet account on chain `1`. Use the Foundation-approved mainnet RPC. |
| **3–4. Simulate and sign** with the approved Sepolia nonce, token address and fee. | **3–4. Simulate and sign** with the approved mainnet nonce, token address and fee. |
| **5–6. Verify** the receipt and bytecode, then run the [token exercises](#sepolia-only-token-exercises). | **5–6. Verify** the receipt and bytecode, then follow the [production distribution checklist](DEPLOYMENT.md#distribution-and-irreversible-release). |

## 1. Check out the recorded revision and test it

On a new Mac, install [Homebrew](https://github.com/Homebrew/brew/releases/latest), run `brew install git jq slither-analyzer`, then install [Foundry](https://getfoundry.sh/introduction/installation/) with `foundryup --install v1.8.4`. Check `slither --version` for 0.11.6 and `anvil --version` for 1.8.4.

Enter the approved annotated tag and full 40-character SHA at the prompts. Expect `Commit verified`, a clean working tree and the pinned submodules. Save the tag and SHA.

```sh
git clone --no-checkout https://github.com/AlexJupiter/new-tibet-coin.git new-tibet-coin
cd new-tibet-coin
printf 'Tag: ' && read -r tag
git checkout --detach "refs/tags/$tag^{tag}"
printf 'Commit SHA: ' && read -r approved_sha
git rev-parse HEAD
test "$(git rev-parse HEAD)" = "$approved_sha" && echo "Commit verified" || { echo "Commit SHA mismatch"; false; }
git submodule update --init --recursive
git status --short
git submodule status --recursive
```

| Dependency | Pinned commit |
| --- | --- |
| `lib/forge-std` | `8e40513d678f392f398620b3ef2b418648b33e89` |
| `lib/openzeppelin-contracts` | `56a3de2cea907c9a500d32e70c275f68393b7ba6` |
| `lib/openzeppelin-contracts/lib/erc4626-tests` | `232ff9ba8194e406967f52ecc5cb52ed764209e9` |
| `lib/openzeppelin-contracts/lib/forge-std` | `3b20d60d14b343ee4f908cb8079495c07f5e8981` |
| `lib/openzeppelin-contracts/lib/halmos-cheatcodes` | `7328abe100445fc53885c21d0e713b95293cf14c` |

Compare the build results before deploying.

| Command | Expected result |
| --- | --- |
| `git -C lib/openzeppelin-contracts tag --points-at HEAD` | OpenZeppelin v5.6.0 |
| `git -C lib/forge-std tag --points-at HEAD` | forge-std v1.11.0 |
| `grep -n '"TIBET"' src/NewTibetCoin.sol test/NewTibetCoin.t.sol` | Both the constructor and the symbol test specify `TIBET`. |
| `forge --version` | Foundry 1.8.4 |
| `cast --version` | Foundry 1.8.4 |
| `forge fmt --check` | Formatting passes. |
| `forge build --sizes` | Solidity 0.8.37, Cancun, optimizer 200 runs, via IR off. Token runtime 10,534 bytes and initcode 14,389 bytes before constructor arguments. |
| `forge test -vvv` | 35 tests pass, including fuzz tests at 1,000 runs and the invariant group at 256 runs / 16,384 calls. |
| `bash test/deploy-preflight.sh` | Both fork preflights pass and the script confirms no transaction was sent. |
| `slither . --config-file slither.config.json` | Review the timestamp findings. Expect zero medium or high findings. |

## 2. Confirm the network, deployer and Safe

Connect the approved Trezor or Ledger deployer to MetaMask. Enter the chain ID and deployer from your record. Enter URLs and API keys at the hidden prompts.

```sh
printf 'Chain ID: ' && read -r EXPECTED_CHAIN_ID
printf 'RPC URL (hidden; press Return for public Sepolia): ' && read -rs RPC_URL
printf '\n'
printf 'Deployer address: ' && read -r DEPLOYER
stop() { printf 'Stop: %s\n' "$*" >&2; return 1; }
[[ "$EXPECTED_CHAIN_ID" == 11155111 || "$EXPECTED_CHAIN_ID" == 1 ]] || stop 'Unsupported chain ID'
[[ -n "$RPC_URL" || "$EXPECTED_CHAIN_ID" == 11155111 ]] || stop 'Missing mainnet RPC URL'
RPC_URL="${RPC_URL:-https://ethereum-sepolia-rpc.publicnode.com}"
[[ "$DEPLOYER" =~ ^0x[[:xdigit:]]{40}$ ]] || stop 'Invalid deployer address'
actual_chain="$(cast chain-id --rpc-url "$RPC_URL")"
[[ "$actual_chain" == "$EXPECTED_CHAIN_ID" ]] || stop 'RPC returned a different chain ID'
printf 'Connected to chain %s\n' "$actual_chain"
readonly EXPECTED_CHAIN_ID RPC_URL DEPLOYER
```

Expect `Connected to chain 11155111` or `Connected to chain 1`. Confirm the Safe address independently and paste the five approved owners separated by spaces.

```sh
FOUNDATION_SAFE_ADDRESS=0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1
owner_count=5
threshold=3
readonly FOUNDATION_SAFE_ADDRESS owner_count threshold
rpc=(--rpc-url "$RPC_URL")
printf 'Owners for %s (%s total, space-separated): ' "$FOUNDATION_SAFE_ADDRESS" "$owner_count" && read -r owner_line
approved_owners="$(jq -Rc '[scan("[^[:space:]]+") | ascii_downcase] | sort' <<< "$owner_line")"
[[ "$(jq length <<< "$approved_owners")" == "$owner_count" ]] || stop "Expected $owner_count owners, got $(jq length <<< "$approved_owners")"
jq -e 'unique == . and all(.[]; test("^0x[0-9a-f]{40}$"))' <<< "$approved_owners" >/dev/null || stop 'Invalid or duplicate approved owner'
readonly approved_owners
```

### Check the live Safe

Run these checks now and immediately before signing. Compare the five owners and threshold of three with the Foundation record, Safe interface and explorer. Both operators also verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and pending queue. Stop on any difference. Record the Safe address, owners and threshold.

```sh
check_safe() {
    local safe_code raw_owners decoded_owners live_owners live_threshold
    [[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_CHAIN_ID" ]] || return 1
    safe_code="$(cast code "$FOUNDATION_SAFE_ADDRESS" "${rpc[@]}")" || return 1
    [[ "$safe_code" =~ ^0x([[:xdigit:]]{2})+$ ]] || return 1
    raw_owners="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")" || return 1
    decoded_owners="$(cast abi-decode --json 'getOwners()(address[])' "$raw_owners")" || return 1
    live_owners="$(jq -ce '.data[0] | arrays | map(ascii_downcase) | sort' <<< "$decoded_owners")" || return 1
    [[ "$live_owners" == "$approved_owners" && "$(jq length <<< "$live_owners")" == "$owner_count" ]] || return 1
    live_threshold="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getThreshold()(uint256)' "${rpc[@]}")" || return 1
    [[ "$live_threshold" == "$threshold" ]] || return 1
    printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_SAFE_ADDRESS" "$live_threshold" "$live_owners"
}
check_safe || stop 'Check the chain, Safe code, owners and threshold against the approved record'
```

## 3. Approve the nonce and address, then simulate

Read the latest and pending deployer nonces. Both must match. Enter that decimal nonce, compute the token address and have both operators independently approve and record it.

```sh
cast nonce "$DEPLOYER" --block latest --rpc-url "$RPC_URL"
cast nonce "$DEPLOYER" --block pending --rpc-url "$RPC_URL"
EXPECTED_NONCE="<MATCHING DECIMAL NONCE>"
cast compute-address "$DEPLOYER" --nonce "$EXPECTED_NONCE"
```

Enter the approved address below and run the simulation. Check the constructor Safe, expected token address and simulated supply. Repeat both nonce reads from above after simulation. If either changed, restart this step.

```sh
EXPECTED_TOKEN_ADDRESS="<APPROVED COMPUTED TOKEN ADDRESS>"
export EXPECTED_CHAIN_ID RPC_URL DEPLOYER FOUNDATION_SAFE_ADDRESS EXPECTED_NONCE EXPECTED_TOKEN_ADDRESS
forge script script/DeployNewTibetCoin.s.sol:DeployNewTibetCoin --sender "$DEPLOYER" --sender-nonce "$EXPECTED_NONCE" --rpc-url "$RPC_URL" -vvvv
```

## 4. Check gas and sign once

Record the current fork if the RPC supports `eth_config`. Run the check-only helper. Both operators compare the proposed transaction with their approved record and independent build.

```sh
cast rpc eth_config --rpc-url "$RPC_URL"
scripts/deploy.sh --check-only
```

For the Safe in step 2 and this exact build, the creation-input hash is `0x0e45f1c154110982dcf65b4d17b645b01e1e434a1579f69ac4642fbb4660d5db`. Stop on any mismatch. The helper also enforces the [fork ceiling and 15% headroom](DEPLOYMENT.md#deployment-status-of-the-single-contract-candidate).

When both operators are ready, run this command **once**. It repeats [the live Safe checks](#check-the-live-safe) before opening the signing flow.

```sh
check_safe && scripts/deploy.sh
```

Save the fresh output from `Network gas estimate:` through `Creation input hash:`. At the wallet prompt verify the network, deployer, contract creation, zero ETH value, approved nonce, exact gas limit and maximum fee. Cancel if a required field is hidden or differs. After approval, save the successful transaction hash and contract address. If the result is uncertain, check the transaction status and pending nonce before retrying. Record the attempt and repeat step 3.

## 5. Verify the mined transaction independently

Each operator checks the same receipt through a different RPC provider in their own Terminal session. Enter the **transaction hash** from the successful receipt. A second Sepolia endpoint is `https://sepolia.gateway.tenderly.co`.

```sh
TX_HASH="<DEPLOYMENT TRANSACTION HASH>"
printf "Verification RPC URL: " && read -rs CHECK_RPC_URL
printf '\n'
cast chain-id --rpc-url "$CHECK_RPC_URL"
cast receipt "$TX_HASH" --rpc-url "$CHECK_RPC_URL"
MINED_TX="$(cast tx "$TX_HASH" --json --rpc-url "$CHECK_RPC_URL" | jq -ce '(.data // .) | select(.input != null)')"
jq '{chainId, from, to, nonce, value, gas}' <<< "$MINED_TX"
MINED_INPUT="$(jq -er '.input' <<< "$MINED_TX")"
cast keccak "$MINED_INPUT"
```

Both operators record the results. Require the correct chain ID, receipt status 1, approved sender and token address. In the transaction check `to: null`, zero value, nonce and signed gas limit. Use `cast to-dec` for hexadecimal quantities. Compare the mined input hash character for character with the saved pre-signing hash. Stop if a value is missing or differs.

## 6. Verify the source, bytecode and initial state

If you opened a new Terminal tab, restore these values from the deployment record.

```sh
EXPECTED_CHAIN_ID="<CHAIN ID FROM NOTES>"
FOUNDATION_SAFE_ADDRESS="<FOUNDATION SAFE ADDRESS FROM NOTES>"
printf 'RPC URL: ' && read -rs RPC_URL
printf '\n'
```

Enter the **approved token address** for verification. The **Foundation Safe address** is the constructor argument. Enter the Etherscan API key at the hidden prompt.

```sh
EXPECTED_TOKEN_ADDRESS="<APPROVED TOKEN ADDRESS FROM NOTES>"
TOKEN_ADDRESS="${EXPECTED_TOKEN_ADDRESS:?}"
CONSTRUCTOR_ARGS="$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS")"
printf "Etherscan API key: " && read -rs ETHERSCAN_API_KEY
printf '\n'
export ETHERSCAN_API_KEY
```

Verify the exact token address on Etherscan.

```sh
forge verify-contract --verifier etherscan --chain "$EXPECTED_CHAIN_ID" --watch --constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" src/NewTibetCoin.sol:NewTibetCoin
```

Require an `exact_match` on Sourcify.

```sh
forge verify-contract --verifier sourcify --chain "$EXPECTED_CHAIN_ID" --watch --constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" src/NewTibetCoin.sol:NewTibetCoin
```

Require matching creation and runtime bytecode. If Foundry reports `Contract source code not verified`, complete Etherscan verification first.

```sh
forge verify-bytecode --verifier etherscan --chain "$EXPECTED_CHAIN_ID" --rpc-url "$RPC_URL" --encoded-constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" src/NewTibetCoin.sol:NewTibetCoin
```

Read the verified token on the selected network. Compare the full base-unit amounts.

| Command | Expected result |
| --- | --- |
| `cast call "$TOKEN_ADDRESS" 'name()(string)' --rpc-url "$RPC_URL"` | New Tibet Coin |
| `cast call "$TOKEN_ADDRESS" 'symbol()(string)' --rpc-url "$RPC_URL"` | TIBET |
| `cast call "$TOKEN_ADDRESS" 'totalSupply()(uint256)' --rpc-url "$RPC_URL"` | 13000000000000000000000000000 (1.3e28 base units, or 13 billion TIBET with 18 decimals) |
| `cast call "$TOKEN_ADDRESS" 'foundationSafe()(address)' --rpc-url "$RPC_URL"` | Approved Foundation Safe |
| `cast call "$TOKEN_ADDRESS" 'balanceOf(address)(uint256)' "$FOUNDATION_SAFE_ADDRESS" --rpc-url "$RPC_URL"` | 13000000000000000000000000000 before distribution |
| `cast call "$TOKEN_ADDRESS" 'transfersEnabled()(bool)' --rpc-url "$RPC_URL"` | false |

Record the token address in the Safe address book. On Sepolia, complete the [schedule rehearsal](DEPLOYMENT.md#rehearsal-steps) alongside steps 7–11 below. Both use the same one-time activation. On mainnet, proceed to [distribution and irreversible release](DEPLOYMENT.md#distribution-and-irreversible-release).

## Sepolia-only token exercises

Run steps 7–11 only on the verified Sepolia deployment. Replace `<DEPLOYED TOKEN CONTRACT ADDRESS>`
with the Sepolia token approved in step 3 and verified in steps 5–6. Confirm Sepolia in MetaMask
and the Safe interface before every transaction. These exercises burn test tokens and permanently
enable transfers on the test token.

### 7. Prepare three test accounts while transfers are disabled

The token starts with transfers disabled and can never be disabled again after release. Complete
Steps 7–10 before calling `enableTransfers()`.

Prepare three ordinary EOA test accounts controlled by the testers:

- **Token holder:** receives tokens from the Safe and signs the permit and delegation.
- **Permit spender:** receives the permit and attempts `transferFrom`.
- **Second recipient:** receives tokens only after release.

Do not use the Safe itself as the permit signer. A Safe contract cannot produce a normal EOA
EIP-2612 signature; it uses ordinary `approve` transactions instead.

From the Sepolia Safe, send exactly 10 `TIBET` to the token holder. Safe displays may accept
`10` tokens, while raw contract calls use `10000000000000000000` base units. Confirm:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'balanceOf(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `10000000000000000000`, meaning 10 TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `false`. Transfers must still be disabled.


Attempt a direct transfer of one token from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

The call must revert while transfers are disabled. MetaMask may refuse to submit it after gas
estimation detects the revert; that is expected. Recheck both balances and confirm that neither
changed.

### 8. Test burning while transfers are disabled

First attempt to burn one token from the ordinary holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'burn(uint256)' \
  1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must revert because an ordinary holder cannot reduce its balance while locked. Confirm that
the holder still owns 10 tokens and that `totalSupply()` has not changed.

Now prove that the Foundation Safe can burn its own tokens during the locked distribution phase:

1. Open the Sepolia Safe and choose **New transaction → Transaction Builder**.
2. Enter the deployed token address.
3. Select `burn(uint256)`.
4. Enter `1000000000000000000`, meaning exactly one token.
5. Obtain the required Safe approvals and execute the transaction.

Then run:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'totalSupply()(uint256)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `12999999999000000000000000000`, exactly one token below the initial supply. Burning is irreversible.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `false`. The burn must leave transfers disabled.


### 9. Test EIP-2612 permit while transfers are disabled

A permit should successfully create an allowance while locked, but that allowance must not let
the spender move the holder's tokens until release.

Read the holder's current permit nonce:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Create a temporary local file named `permit.json` with the following content. Replace every
address placeholder and replace `<NONCE RETURNED ABOVE>` with the exact nonce:

```json
{
  "types": {
    "EIP712Domain": [
      { "name": "name", "type": "string" },
      { "name": "version", "type": "string" },
      { "name": "chainId", "type": "uint256" },
      { "name": "verifyingContract", "type": "address" }
    ],
    "Permit": [
      { "name": "owner", "type": "address" },
      { "name": "spender", "type": "address" },
      { "name": "value", "type": "uint256" },
      { "name": "nonce", "type": "uint256" },
      { "name": "deadline", "type": "uint256" }
    ]
  },
  "primaryType": "Permit",
  "domain": {
    "name": "New Tibet Coin",
    "version": "1",
    "chainId": 11155111,
    "verifyingContract": "<DEPLOYED TOKEN CONTRACT ADDRESS>"
  },
  "message": {
    "owner": "<TOKEN HOLDER ADDRESS>",
    "spender": "<PERMIT SPENDER ADDRESS>",
    "value": "1000000000000000000",
    "nonce": "<NONCE RETURNED ABOVE>",
    "deadline": "2000000000"
  }
}
```

The deadline is a future Unix timestamp used only for this Sepolia test. Sign the typed data with
the token-holder account through MetaMask:

```sh
cast wallet sign --data --from-file permit.json \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

MetaMask must show the `New Tibet Coin` permit, Sepolia chain ID, deployed token address, spender
and one-token value. Reject the request if any field differs. Copy the returned 132-character
signature beginning with `0x`.

Run these commands in the same zsh or bash terminal to split the signature into the values required
by `permit()`:

```sh
PERMIT_SIGNATURE="<PASTE THE 0x SIGNATURE>"
R="0x${PERMIT_SIGNATURE:2:64}"
S="0x${PERMIT_SIGNATURE:66:64}"
V=$(cast to-dec "0x${PERMIT_SIGNATURE:130:2}")
if [ "$V" -lt 27 ]; then V=$((V + 27)); fi
printf 'v=%s\nr=%s\ns=%s\n' "$V" "$R" "$S"
```

`V` must be `27` or `28`; `R` and `S` must each be 66-character hexadecimal values including
`0x`. Submit the permit. The submitting account can be the permit spender because the holder has
already authorized it with the signature:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'permit(address,address,uint256,uint256,uint8,bytes32,bytes32)' \
  "<TOKEN HOLDER ADDRESS>" \
  "<PERMIT SPENDER ADDRESS>" \
  1000000000000000000 \
  2000000000 \
  "$V" "$R" "$S" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

Confirm the allowance and nonce:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'allowance(address,address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<PERMIT SPENDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `1000000000000000000`, meaning an allowance of one token.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect the permit nonce recorded before signing plus exactly one.


From the permit spender, attempt to use that allowance while transfers are still disabled:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'transferFrom(address,address,uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

This must revert. Confirm that the holder still has 10 tokens, the recipient has zero, and the
one-token allowance remains available. This proves that permit cannot bypass the transfer lock.

### 10. Test voting while transfers are disabled

Before delegation, `getVotes()` should normally return zero for the holder even though it owns
tokens. Delegate the holder's voting power to itself:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'delegate(address)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

Confirm the delegate and current votes:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'delegates(address)(address)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect the token-holder address.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `10000000000000000000`, the voting power of 10 TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'numCheckpoints(address)(uint32)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect at least `1`. Delegation must leave balances and the transfer lock unchanged.


### 11. Release transfers and repeat the restricted operations

Only after every locked-state test above has passed:

1. In the Safe Transaction Builder, enter the deployed token address and select
   `enableTransfers()` with no arguments.
2. Obtain the required Safe approvals and execute the transaction.
3. Check the transfer state.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `true`.

Repeat the permit spender's `transferFrom` command from Step 9. It must now succeed, reducing the
holder's balance and votes from 10 tokens to 9 and consuming the one-token allowance.

Send one additional token directly from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must succeed, leaving the holder with eight tokens and eight votes.

Finally, burn one token from the ordinary holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'burn(uint256)' \
  1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must succeed. Confirm the final state with these read commands.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'balanceOf(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `7000000000000000000`, meaning seven TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `7000000000000000000`, the voting power of seven TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'allowance(address,address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<PERMIT SPENDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `0`. The one-token allowance has been consumed.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'totalSupply()(uint256)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `12999999998000000000000000000`, reflecting both one-token burns.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `true`.

`enableTransfers()` and both burns are irreversible, even on Sepolia. Record the deployment
transaction, contract address, commit SHA, deployer, Safe, source-verification links, failed
locked transfer and burn attempts, successful permit transaction, failed locked `transferFrom`,
delegation transaction, release transaction and successful post-release transfer and burn.
Add the completed deployment to the historical Sepolia table later in this README.
