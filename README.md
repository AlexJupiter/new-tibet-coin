# New Tibet Coin (`TIBET`)

Minimal fixed-supply ERC-20 with a [New Tibet Foundation](https://newtibet.com/)-controlled, one-way transfer release.

## Contract summary

| Property | Value |
| --- | --- |
| Name | New Tibet Coin |
| Symbol | `TIBET` (release candidate) |
| Decimals | 18 |
| Initial supply | 13,000,000,000 TIBET |
| Initial holder | Constructor-supplied Foundation Safe |
| Future minting | None |
| Upgradeability | None |
| Extensions | Burnable, EIP-2612 Permit, ERC20Votes |

The project-specific implementation is [`src/NewTibetCoin.sol`](src/NewTibetCoin.sol).
OpenZeppelin Contracts v5.6.0 supplies the standard token behavior.

## Transfer restriction

- Before release, the Foundation Safe can distribute tokens but no other holder can transfer or
  burn them.
- The Foundation Safe can call `enableTransfers()` once.
- Release is global and irreversible.
- There is no owner framework, pause, blacklist, tax, rebase, confiscation, distributor registry,
  individual lock, administrator migration or external mint function.

See [`TRANSFER_RESTRICTIONS.md`](TRANSFER_RESTRICTIONS.md) for the operating sequence and
[`AUDIT_SCOPE.md`](AUDIT_SCOPE.md) for the audit boundary.

<a id="sepolia-tibet-test-deployment"></a>
<a id="production-deployment"></a>

## Deploy on Sepolia or Ethereum mainnet

Select the chain ID once. Both operators then follow the same steps 1–6, from checkout to verification. The deployment ends with all 13 billion TIBET in the Foundation Safe and transfers locked.

| Deployment settings | Sepolia rehearsal | Ethereum mainnet |
| --- | --- | --- |
| Chain ID | `11155111` | `1` |
| Receiving Safe | [`0x407A…443e`](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) | [`0xf8F7…11b1`](https://etherscan.io/address/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1) |
| Signatures required | 2 of 3 approved test owners | 3 of 5 approved production owners |
| Deployer and RPC | Funded test hardware-wallet account and Sepolia endpoint | Funded production hardware-wallet account and the Foundation’s authenticated endpoint |
| Source revision | Cure53 fix-review candidate (`audit-candidate-v11` for this rehearsal) | Foundation-approved release tag on the exact commit successfully rehearsed on Sepolia |

### Prepare the deployment record

Two operators open a [deployment record](DEPLOYMENT.md#deployment-record) for the network. Record the full source commit from its [passing CI run](https://github.com/AlexJupiter/new-tibet-coin/actions/workflows/ci.yml?query=branch%3Amain) and the revision of this README used for the ceremony. On mainnet, complete the [Foundation approvals and Cure53 fix review](DEPLOYMENT.md#before-mainnet) first. Supply later runbook changes to Cure53 as a separate diff.

Create the configuration directory with `mkdir -p ~/.config/new-tibet`. Use the approved record to prepare a local JSON file at `~/.config/new-tibet/11155111.json` or `~/.config/new-tibet/1.json`. The two operators compare it with the original approvals. Take the owner addresses from those approvals independently of the RPC you will check. The Sepolia example below contains placeholders for the approved addresses.

```json
{
  "chain_id": 11155111,
  "tag": "audit-candidate-v11",
  "commit": "d014b4cdf7f1eb517adf4b896d4b67ccd818c61c",
  "deployer": "<approved test deployer>",
  "owners": ["<test owner 1>", "<test owner 2>", "<test owner 3>"]
}
```

For the mainnet file, use chain ID `1`, the approved release tag and full commit, the production deployer and all five approved owners. Add a `sepolia_rehearsed_commit` field copied from the **completed Sepolia deployment record**. Supply the authenticated RPC and explorer key separately at the hidden prompts. Keep credentials and wallet secrets out of the files, repository, record and shell history.

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

### 1. Select the chain, pin the checkout and build

Open a fresh Bash session in an empty parent directory. Install Git, `jq`, Foundry and Slither `0.11.6`. Run each block in order in the same shell through step 6, except for the independent reads in step 5. A failed check exits this deployment shell.

```bash
set -euo pipefail
stop() { printf 'Stop: %s\n' "$*" >&2; exit 1; }

read -r -p 'Chain ID (11155111 = Sepolia, 1 = Ethereum mainnet): ' EXPECTED_CHAIN_ID
case "$EXPECTED_CHAIN_ID" in
  11155111)
    FOUNDATION_SAFE_ADDRESS=0x407A99ABbd7Ada3456944200d697aF7b0cf5443e
    owner_count=3
    threshold=2
    RPC_URL="${SEPOLIA_RPC_URL:-https://ethereum-sepolia-rpc.publicnode.com}"
    ;;
  1)
    FOUNDATION_SAFE_ADDRESS=0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1
    owner_count=5
    threshold=3
    read -rs -p 'Foundation mainnet RPC URL: ' RPC_URL
    printf '\n'
    [[ -n "$RPC_URL" ]] || stop 'Missing mainnet RPC URL'
    ;;
  *) stop 'Unsupported chain ID' ;;
esac
export EXPECTED_CHAIN_ID FOUNDATION_SAFE_ADDRESS RPC_URL

profile="$HOME/.config/new-tibet/$EXPECTED_CHAIN_ID.json"
jq -e --argjson chain "$EXPECTED_CHAIN_ID" '.chain_id == $chain' "$profile" >/dev/null ||
  stop 'Missing profile or wrong chain in the approved profile'
tag="$(jq -er '.tag | strings | select(length > 0)' "$profile")"
commit="$(jq -er '.commit | strings | select(test("^[0-9a-f]{40}$"))' "$profile")"
DEPLOYER="$(jq -er '.deployer | strings | select(test("^0x[0-9a-fA-F]{40}$"))' "$profile")"
export DEPLOYER
approved_owners="$(jq -ce --argjson n "$owner_count" '
  .owners | arrays | select(length == $n and all(.[]; test("^0x[0-9a-fA-F]{40}$")))
  | map(ascii_downcase) | sort | select(unique | length == $n)
' "$profile")" || stop 'Expected the complete, unique approved owner list'
readonly EXPECTED_CHAIN_ID FOUNDATION_SAFE_ADDRESS DEPLOYER RPC_URL owner_count threshold approved_owners

git clone --no-checkout https://github.com/AlexJupiter/new-tibet-coin.git "tibet-$EXPECTED_CHAIN_ID"
cd "tibet-$EXPECTED_CHAIN_ID"
git checkout --detach "refs/tags/$tag"
[[ "$(git rev-parse HEAD)" == "$commit" ]] || stop 'Tag differs from the approved commit'
if [[ "$EXPECTED_CHAIN_ID" == 1 ]]; then
  [[ "$(git cat-file -t "refs/tags/$tag")" == tag ]] || stop 'Expected an annotated release tag'
  jq -e --arg sha "$commit" '.sepolia_rehearsed_commit == $sha' "$profile" >/dev/null ||
    stop 'Rehearse this exact release commit on Sepolia first'
fi
git submodule update --init --recursive
git status --short
git submodule status --recursive
```

Require a clean checkout. Each of the five submodule lines must begin with a space and match these commits.

<details>
<summary>Expected submodule paths and commits</summary>

| Path | Commit |
| --- | --- |
| `lib/forge-std` | `8e40513d678f392f398620b3ef2b418648b33e89` |
| `lib/openzeppelin-contracts` | `56a3de2cea907c9a500d32e70c275f68393b7ba6` |
| `lib/openzeppelin-contracts/lib/erc4626-tests` | `232ff9ba8194e406967f52ecc5cb52ed764209e9` |
| `lib/openzeppelin-contracts/lib/forge-std` | `3b20d60d14b343ee4f908cb8079495c07f5e8981` |
| `lib/openzeppelin-contracts/lib/halmos-cheatcodes` | `7328abe100445fc53885c21d0e713b95293cf14c` |

</details>

```bash
git -C lib/openzeppelin-contracts tag --points-at HEAD
git -C lib/forge-std tag --points-at HEAD
grep -n '"TIBET"' src/NewTibetCoin.sol test/NewTibetCoin.t.sol
foundryup --install v1.8.4
forge --version
cast --version
forge fmt --check
forge build --sizes
forge test -vvv
bash test/deploy-preflight.sh
slither . --config-file slither.config.json
```

Save the output. Expect OpenZeppelin `v5.6.0`, forge-std `v1.11.0`, two `TIBET` matches and Forge/Cast `1.8.4`. Solidity `0.8.37` should report 7,929 runtime and 10,946 creation-code bytes. Require clean formatting, no compiler errors or unexpected token warnings, and 17 tests passed with none failed or skipped. Each fuzz test runs 1,000 times and all four grouped invariants must pass (256 runs, 16,384 calls). Require the Anvil preflight to pass without sending and Slither to report zero findings.

### 2. Verify the network and receiving Safe

The constructor permanently binds the receiving Safe and mints the full supply to it. Run the following check now and again immediately before opening the signing wallet. It compares the complete owner set independent of order.

```bash
check_safe() {
  local code owners_raw live_owners live_threshold
  [[ "$(cast chain-id --rpc-url "$RPC_URL")" == "$EXPECTED_CHAIN_ID" ]] || stop 'Wrong RPC chain'
  code="$(cast code "$FOUNDATION_SAFE_ADDRESS" --rpc-url "$RPC_URL")"
  [[ "$code" =~ ^0x([[:xdigit:]]{2})+$ ]] || stop 'No contract at the expected Safe'
  owners_raw="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getOwners()' --rpc-url "$RPC_URL")"
  live_owners="$(cast abi-decode --json 'getOwners()(address[])' "$owners_raw" |
    jq -ce '.data[0] | arrays | map(ascii_downcase) | sort')"
  [[ "$live_owners" == "$approved_owners" ]] || stop 'Safe owners differ from the approved set'
  live_threshold="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getThreshold()(uint256)' --rpc-url "$RPC_URL")"
  [[ "$live_threshold" == "$threshold" ]] || stop 'Wrong Safe threshold'
  printf 'Chain %s, Safe %s, threshold %s, owners %s\n' \
    "$EXPECTED_CHAIN_ID" "$FOUNDATION_SAFE_ADDRESS" "$live_threshold" "$live_owners"
}
check_safe
```

Both operators cross-check the address, owners and threshold with the approved record, Safe interface and network explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and pending queue. Resolve any discrepancy before continuing.

### 3. Approve the predicted token address and simulate

```bash
EXPECTED_NONCE="$(cast nonce "$DEPLOYER" --block latest --rpc-url "$RPC_URL")"
pending="$(cast nonce "$DEPLOYER" --block pending --rpc-url "$RPC_URL")"
[[ "$pending" == "$EXPECTED_NONCE" ]] || stop 'Resolve pending deployer transactions first'
EXPECTED_TOKEN_ADDRESS="$(cast compute-address "$DEPLOYER" --nonce "$EXPECTED_NONCE")"
export EXPECTED_NONCE EXPECTED_TOKEN_ADDRESS
printf 'Chain %s, deployer %s, nonce %s, token %s\n' \
  "$EXPECTED_CHAIN_ID" "$DEPLOYER" "$EXPECTED_NONCE" "$EXPECTED_TOKEN_ADDRESS"
```

Both operators record and approve those four values and reserve the deployer account until mining. Simulate without signing.

```bash
forge script script/DeployNewTibetCoin.s.sol:DeployNewTibetCoin \
  --sender "$DEPLOYER" --sender-nonce "$EXPECTED_NONCE" --rpc-url "$RPC_URL" -vvvv
```

Inspect the trace together. Require one token creation, the approved Safe constructor argument, correct metadata, full supply in that Safe, locked transfers and no unexpected calls.

### 4. Check gas, then sign and broadcast once

Select the recorded chain and funded Trezor or Ledger deployer account in MetaMask. Close other apps using the device. Never enter a recovery phrase or private key into MetaMask or the shell. Record the active fork with `cast rpc eth_config --rpc-url "$RPC_URL"` if supported, or record that the method is unavailable.

```bash
scripts/deploy.sh --check-only
```

The helper rehearses the creation, checks the latest and pending nonces against the approved nonce, and estimates the exact creation input on the target RPC. It retains Forge’s 800% local multiplier, requires at least 15% above the network gas estimate (rounded up), and caps the gas limit at 16,777,216.

When both operators are ready to sign, run this block **once**. It repeats the Safe checks and the helper repeats its preflight. Forge constructs the final wallet request in a second invocation using `--browser --broadcast --slow`.

```bash
check_safe
scripts/deploy.sh
```

Record the fresh estimate, minimum and proposed gas limits, approved nonce and creation-input hash. Both operators check the wallet’s chain, approved sender, contract creation, zero ETH value and maximum fee. **Cancel if the nonce or gas limit differs from the helper’s output or if a required field is hidden.** Approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Step 5 checks its mined input.

Rerun the preflight if inputs, tools, source or network conditions change, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log failed and superseded attempts and repeat step 3 to approve the nonce and address again.

### 5. Verify the mined transaction independently

Each operator opens their own Bash session and uses a different RPC provider for the selected network. Use the same transaction hash and compare the results with the signed-off record from steps 3–4.

```bash
set -euo pipefail
read -r -p 'Deployment transaction hash: ' TX_HASH
read -rs -p 'Independent verification RPC URL: ' CHECK_RPC_URL
printf '\n'
cast chain-id --rpc-url "$CHECK_RPC_URL"
cast receipt "$TX_HASH" --rpc-url "$CHECK_RPC_URL"
MINED_TX="$(cast rpc --rpc-url "$CHECK_RPC_URL" eth_getTransactionByHash "$TX_HASH")"
jq -e '{chainId, from, to, nonce, value, gas}' <<< "$MINED_TX"
MINED_INPUT="$(jq -er '.input' <<< "$MINED_TX")"
cast keccak "$MINED_INPUT"
```

Require the selected chain ID, a successful receipt (status `1`) and `contractAddress` equal to the preapproved token address. Compare the transaction chain, sender, null `to`, nonce, zero value, transaction gas limit (`gas`) and creation-input hash with the record. Use `cast to-dec` for hex quantities. Record both independent checks and stop on any missing or mismatched field.

### 6. Verify source, bytecode and locked state

Return to the original deployment shell. Use the token address confirmed by both receipts. Encode the **Foundation Safe address** as the constructor argument.

```bash
TOKEN_ADDRESS="${EXPECTED_TOKEN_ADDRESS:?}"
token_contract=src/NewTibetCoin.sol:NewTibetCoin
CONSTRUCTOR_ARGS="$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS")"
read -rs -p 'Etherscan API key: ' ETHERSCAN_API_KEY
printf '\n'
export ETHERSCAN_API_KEY

forge verify-contract --verifier etherscan --chain "$EXPECTED_CHAIN_ID" --watch \
  --constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" "$token_contract"
```

Confirm Etherscan verified this exact token address on the selected chain, including when it reports that source was already verified.

```bash
forge verify-contract --verifier sourcify --chain "$EXPECTED_CHAIN_ID" --watch \
  --constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" "$token_contract"
```

Require Sourcify `exact_match` before checking the bytecode.

```bash
forge verify-bytecode --verifier etherscan --chain "$EXPECTED_CHAIN_ID" --rpc-url "$RPC_URL" \
  --encoded-constructor-args "$CONSTRUCTOR_ARGS" "$TOKEN_ADDRESS" "$token_contract"
```

Require matching creation and runtime bytecode. If Foundry reports `Contract source code not verified`, return to the Etherscan check.

```bash
cast call "$TOKEN_ADDRESS" 'name()(string)' --rpc-url "$RPC_URL"
cast call "$TOKEN_ADDRESS" 'symbol()(string)' --rpc-url "$RPC_URL"
cast call "$TOKEN_ADDRESS" 'totalSupply()(uint256)' --rpc-url "$RPC_URL"
cast call "$TOKEN_ADDRESS" 'foundationSafe()(address)' --rpc-url "$RPC_URL"
cast call "$TOKEN_ADDRESS" 'balanceOf(address)(uint256)' "$FOUNDATION_SAFE_ADDRESS" --rpc-url "$RPC_URL"
cast call "$TOKEN_ADDRESS" 'transfersEnabled()(bool)' --rpc-url "$RPC_URL"
```

Both operators confirm `New Tibet Coin`, `TIBET`, the verified Safe, and `false` for transfers. Total supply and Safe balance must each equal `13000000000000000000000000000` base units (13 billion TIBET). Record the verified token address in the deployment record and Safe address book.

**Mainnet deployment ends here with transfers locked.** The Foundation separately approves [production distribution and irreversible release](DEPLOYMENT.md#distribution-and-irreversible-release). On Sepolia, continue with the [test-token exercises](#sepolia-only-token-exercises).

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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The balance must be `10000000000000000000` and the transfer state must still be `false`.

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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The total supply must now be `12999999999000000000000000000`, exactly one token below the
initial supply, while `transfersEnabled()` must remain `false`. Burning is irreversible.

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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The allowance must be `1000000000000000000`, and the nonce must have increased by exactly one.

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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'numCheckpoints(address)(uint32)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

`delegates()` must return the holder address, `getVotes()` must return
`10000000000000000000`, and `numCheckpoints()` must be at least `1`. Voting delegation must not
change token balances or enable transfers.

### 11. Release transfers and repeat the restricted operations

Only after every locked-state test above has passed:

1. In the Safe Transaction Builder, enter the deployed token address and select
   `enableTransfers()` with no arguments.
2. Obtain the required Safe approvals and execute the transaction.
3. Confirm that `transfersEnabled()` now returns `true`.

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

This must succeed. The expected final values are:

- Holder balance: `7000000000000000000`
- Holder current votes: `7000000000000000000`
- Permit allowance: `0`
- Total supply: `12999999998000000000000000000`
- Transfers enabled: `true`

Check those values using the `balanceOf`, `getVotes`, `allowance`, `totalSupply` and
`transfersEnabled` read commands shown above.

`enableTransfers()` and both burns are irreversible, even on Sepolia. Record the deployment
transaction, contract address, commit SHA, deployer, Safe, source-verification links, failed
locked transfer and burn attempts, successful permit transaction, failed locked `transferFrom`,
delegation transaction, release transaction and successful post-release transfer and burn.
Add the completed deployment to the historical Sepolia table later in this README.

## Previous Sepolia test deployment

The previous `TIBETLOCKED2` implementation was deployed and exercised on Sepolia on 28 September
2026.

| Property | Value |
| --- | --- |
| Network | Ethereum Sepolia (`11155111`) |
| Token contract | [`0x285f8792392b4D90c10C235BDaF6525eDcB17364`](https://sepolia.etherscan.io/address/0x285f8792392b4D90c10C235BDaF6525eDcB17364#code) |
| Foundation Safe | [`0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) |
| Deployment transaction | [`0x49695321...2436998`](https://sepolia.etherscan.io/tx/0x49695321d1a022d6235d481b1ffca66754c834af40ed781a7aa429bfb2436998) |
| Transfer-release transaction | [`0x48728d1b...f232215`](https://sepolia.etherscan.io/tx/0x48728d1bffd374cd74d09e3f373a682463c6e2600f2d8ffe6b4d4c2bcf232215) |
| Source verification | Etherscan verified; Sourcify exact match |
| Current transfer state | Permanently enabled |

The test sequence confirmed that the Foundation Safe could distribute tokens while transfers were
locked, recipient accounts could not transfer or burn, the Safe could release transfers through
its multisig process, and recipient accounts could transfer after release. Because release is
one-way, this particular test deployment cannot be returned to its locked state.

Superseded immutable test contracts:

- `TIBETLOCKED`: [`0x2c669404b2fdbdde12709283BB6170689F2b66e2`](https://sepolia.etherscan.io/address/0x2c669404b2fdbdde12709283BB6170689F2b66e2#code)
- Restricted `TIBET`: [`0x121EDEfc0e2E582D7222CC7e18037b9c8475EF85`](https://sepolia.etherscan.io/address/0x121EDEfc0e2E582D7222CC7e18037b9c8475EF85#code)
- Unrestricted V1: [`0xD3D65E039fAC0b2924594061BE79E8089A0367d3`](https://sepolia.etherscan.io/address/0xD3D65E039fAC0b2924594061BE79E8089A0367d3#code)

## Reproducible build

- Solidity: `0.8.37+commit.f401782d`
- EVM version: `cancun`
- Optimizer: enabled, 200 runs
- Via IR: disabled
- Metadata bytecode hash: IPFS
- Foundry: `v1.8.4`
- Slither: `0.11.6`

Use the pinned checkout and build checks in [step 1](#1-check-out-the-recorded-revision-and-test-it).
To reproduce the production contract coverage report, run:

```sh
forge coverage --report summary --no-match-coverage "(script|test)/"
```

The current unit, fuzz and invariant suites reach 100% line, statement, branch and function
coverage for `src/NewTibetCoin.sol`.

## Security warning

Never commit private keys, keystores, RPC credentials or API keys. Cure53 audited
[`audit-candidate-v10`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v10).
[`audit-candidate-v11`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v11) is the candidate for fix review and the Sepolia rehearsal. [Compare the two candidates](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v10...audit-candidate-v11).
Mainnet deployment requires Cure53’s review of the fixes and Foundation approval of the final release.

## License

MIT
