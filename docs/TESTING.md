# Sepolia-only token exercises

[← README](../README.md) · [Deployment steps 1–6](DEPLOYMENT.md) · [Test sequence](#test-sequence) · [Grant and receipt shortcuts](#grant-and-receipt-shortcuts) · [Balances and units](GRANTS.md#reading-amounts-and-percentages)

> **Sepolia only · chain ID `11155111`.** Run steps 7–12 only on the verified Sepolia deployment of the approved revision with the five-input move form. Replace `<DEPLOYED TOKEN CONTRACT ADDRESS>` with the Sepolia token approved in step 3 and verified in steps 5–6. Confirm Sepolia in MetaMask and the Safe interface before every transaction. These exercises burn test tokens and permanently enable transfers on the test token.

> **Foundation Multisig** means the receiving Safe from [step 2b](DEPLOYMENT.md#step-2b). Check that `foundationSafe()` on the test token returns that exact address. For solo practice, use `0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`. Propose with one owner account, confirm with a second and execute when instructed. Keep the holder and spender roles separate.

## Test sequence

Work down the table on a fresh deployment. For a test already in progress, use the links to resume at the last confirmed step. A successful `enableTransfers()` permanently ends the locked phase on that token.

| Step | Open the test | What to confirm |
| --- | --- | --- |
| 7 | [Prepare the test wallets](#7-prepare-the-test-accounts-while-transfers-are-disabled) | The holder has 10 TIBET and an ordinary transfer fails. |
| 8 | [Test burning](#8-test-burning-while-transfers-are-disabled) | The holder’s burn fails. The Foundation Multisig burns one token. |
| 9 | [Test a permit](#9-test-eip-2612-permit-while-transfers-are-disabled) | The allowance exists and [spending it fails](#permit-spender-transfer). |
| 10 | [Test voting](#10-test-voting-while-transfers-are-disabled) | Delegating the balance gives the holder 10 votes. |
| 10a | [Rehearse a locked grant](#10a-rehearse-a-locked-grant-before-listing) | Issue 1,000 TIBET, cancel a request, move the grant, return it and record the new ID after reissue. |
| 11 | [Open transfers](#open-transfers) · [Release 25%](#release-25-at-the-first-address) · [Repeat the holder tests](#repeat-the-ordinary-holder-tests) | Opening transfers leaves the grant locked. The separate release frees 250 TIBET. |
| 12 | [Move 750](#move-the-remaining-750-tibet) · [Release 50% cumulatively](#raise-the-release-to-50-at-the-second-address) · [Return 500](#return-the-remaining-500-tibet) · [Test the Safe queue](#test-the-safe-queue) | The move preserves the ID, the return ends the grant and the queue can advance. |

### Grant and receipt shortcuts

| I need to… | Open |
| --- | --- |
| Fill in a Safe form | [Which address goes where?](#which-address-goes-where) · [Issue the grant](#issue-the-grant) |
| Check the distribution | [Read the grant ID](#find-the-grant-id-on-etherscan) · [Find an event in the receipt](#find-an-event-on-sepolia-etherscan) |
| Move a grant | [Request](#request-a-move) · [Find GrantMoveRequested](#find-grantmoverequested-on-etherscan) · [Cancel and request again](#cancel-and-request-again) · [Execute](#execute-the-move) |
| Replace a returned grant | [Return and reissue](#return-and-reissue) · [Read the new ID](#find-the-grant-id-on-etherscan) |

For token calls in Safe, paste the Token Contract in the top **To Address** field. The **to (address)** argument inside a move takes the Grant Receiver’s Second Address.

## 7. Prepare the test accounts while transfers are disabled

**Who signs** · Foundation Multisig in Safe, then Token Holder in MetaMask.

**Expected result** · The transfer from the Token Holder fails and their balance stays at 10 TIBET.

Complete steps 7–10a before calling `enableTransfers()`. Opening transfers is irreversible.

Use five distinct test wallets in addition to the **Foundation Multisig**. Fund the signing wallets with Sepolia ETH for gas. Keep the ordinary transfer tests separate from the grant tests.

| Test wallet | Purpose |
| --- | --- |
| **Token Holder** | Receives 10 TIBET from the Foundation Multisig and signs the permit and delegation. |
| **Permit Spender** | Uses the permit to try `transferFrom`. |
| **Transfer Recipient** | Receives ordinary transfers after listing. |
| **Grant Receiver’s First Address** | Receives 1,000 locked TIBET, requests the move and can cancel it. |
| **Grant Receiver’s Second Address** | Receives the locked tokens when the Foundation Multisig executes the move. Signs the return. |

Use a regular wallet for the Token Holder. The permit test requires an EIP-2612 signature from that wallet.

From the **Foundation Multisig** on Sepolia, send exactly 10 TIBET to the Token Holder. Enter `10` if Safe asks for whole tokens or `10000000000000000000` for a raw contract call. Check the balance with the following command.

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
  "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

The call must revert while transfers are disabled. MetaMask may stop it before submission.
Run the `balanceOf` command above with each address. Expect 10 TIBET for the holder and zero for the transfer recipient.

## 8. Test burning while transfers are disabled

**Who signs** · Token Holder in MetaMask, then Foundation Multisig in Safe.

**Expected result** · Only the second burn succeeds. Burning even one token permanently reduces supply.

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

Next, test the Foundation Multisig’s ability to burn its own tokens while transfers are disabled.

1. Open the **Foundation Multisig** on Sepolia and choose **New transaction → Transaction Builder**.
2. In **To Address**, paste the **Token Contract** address.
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


## 9. Test EIP-2612 permit while transfers are disabled

**Who signs** · The Token Holder signs the permit in MetaMask. The Permit Spender submits it and attempts to spend one token.

**Expected result** · The allowance increases to one token. The attempted transfer fails and leaves the allowance in place.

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


<a id="permit-spender-transfer"></a>

From the permit spender, attempt to use that allowance while transfers are still disabled:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'transferFrom(address,address,uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

This must revert. Confirm that the holder still has 10 tokens, the transfer recipient has zero, and the
one-token allowance remains available. This proves that permit cannot bypass the transfer lock.

## 10. Test voting while transfers are disabled

**Who signs** · Token Holder in MetaMask.

**Expected result** · The holder delegates 10 votes to their own address while the balance stays locked.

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


## 10a. Rehearse a locked grant before listing

**Who signs** · The Foundation Multisig issues and moves the grant. The Grant Receiver requests, cancels and returns it from the wallet holding it.

**Expected result** · The first address ends this step with a fresh grant ID and 1,000 locked TIBET. The second address ends empty.

### Which address goes where?

Save these four addresses before starting. The grant receiver needs two empty wallets they can sign from, separate from the ordinary test accounts in [step 7](#7-prepare-the-test-accounts-while-transfers-are-disabled).

| Address | Where to use it |
| --- | --- |
| **Foundation Multisig** | Open this Safe to issue the grant, execute a move or release tokens. Check that the token’s `foundationSafe()` returns this address. |
| **Token Contract** | Open this address on Sepolia Etherscan. In Safe Transaction Builder, paste it in the top **To Address** field for every token call. |
| **Grant Receiver’s First Address** | Enter this as `holder` when issuing the grant. Sign the request or cancellation from this wallet. Enter it as `from` when executing the move. |
| **Grant Receiver’s Second Address** | Enter this as `to (address)` in both move forms. After the move, use it as `holder` for releases and connect this wallet to return the lock. |

> **Use your own addresses.** The screenshots show example addresses from different deployments. Never copy addresses from them. Avoid exchange deposit addresses and pooled wallets. For another tester’s wallet, [confirm the address and who controls it](FOUNDATION.md#verify-the-destination).

**On Sepolia Etherscan**, open the **Token Contract** and select **Contract → Read Contract**. Expand `balanceOf`, paste the Grant Receiver’s First Address and click **Query**. Repeat with the second address. Expect `0` for both. Repeat the check using `grants`. Both should return three zeros.

**In Safe**, use these steps for each transaction until the [queue test](#test-the-safe-queue).

1. Open the Safe specified for the action. Choose **New transaction → Transaction Builder**. Enter the **Token Contract** in **To Address**. If Safe asks for the ABI, paste the output of `jq '.abi' out/NewTibetCoin.sol/NewTibetCoin.json` from the matching build.
2. Choose the function under **Contract Method Selector**, fill in the fields shown below and select **Add new transaction**.
3. Check the token address against your deployment record. Check the method, inputs, **Sepolia** (chain ID `11155111`) and **0 ETH**. [Simulate the transaction](FOUNDATION.md#verify-safe-transactions). Stop if it fails or any value differs. Otherwise collect signatures, execute and wait for confirmation.

<details>
<summary>Check either grant receiver address in Terminal</summary>

Replace both placeholders. Run the checks with the Grant Receiver’s First Address, then repeat with the second address. The three values from `grants` are the original amount in base units, cumulative release in basis points and grant ID, in that order.

```sh
TOKEN_ADDRESS="<DEPLOYED TOKEN CONTRACT ADDRESS>"
GRANT_WALLET="<GRANT RECEIVER ADDRESS TO CHECK>"
SEPOLIA_RPC="https://ethereum-sepolia-rpc.publicnode.com"
cast chain-id --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'grants(address)(uint128,uint16,uint64)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'balanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'lockedBalanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'spendableBalanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'pendingGrantMove(address)(address,uint64)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'transfersEnabled()(bool)' --rpc-url "$SEPOLIA_RPC"
```

Expect chain ID `11155111`. Stop if the network, token, recipient, ID or amounts differ from the approved test record.

</details>

### Issue the grant

On Etherscan, open **Read Contract → transfersEnabled**. Continue only if it shows `false`.

In the **Foundation Multisig**, select `distributeLocked`. An ordinary transfer would leave the tokens unrestricted at listing. **The token assigns the grant ID automatically when the distribution succeeds.** The form asks for two inputs.

| Field | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s First Address**. Compare the full address with the one shown in that wallet. |
| `amount` | `1000000000000000000000` (1,000 TIBET in base units) |

![Foundation Multisig issuing 1,000 locked TIBET to the grant receiver’s first address](images/manual-grant.jpg)

### Find the grant ID on Etherscan

1. Wait for the **Foundation Multisig** to execute the distribution successfully. A queued proposal has no grant ID yet.
2. Open the **Token Contract** on Sepolia Etherscan and select **Contract → Read Contract → grants**.
3. Paste the **Grant Receiver’s First Address**, the same address you entered in `holder`. Click **Query**. This read requires no signature or gas.
4. Record the **third result**, `grantId`. Enter it as a plain integer when the Foundation Multisig calls `moveLockedGrant` or `setReleasedBps`.

![Etherscan grants query for a test wallet showing 1,000 TIBET, 0 basis points released and grantId 1 as the third result](images/manual-grant-id.webp)

Here, `amount` is 1,000 TIBET, `releasedBps` is `0` and **`grantId` is `1`**. IDs increase across all holders, so yours may differ. An ID of `0` means no grant. If you see it, stop and compare the token and holder addresses with the executed Safe transaction.

**Check the balances.** In **Read Contract**, query `lockedBalanceOf` and `spendableBalanceOf` with the Grant Receiver’s First Address. Expect `1000000000000000000000` locked and `0` spendable.

### Find an event on Sepolia Etherscan

An event is a record the token writes when a transaction succeeds. You can read it without connecting a wallet or signing anything.

Open the executed transaction using either route.

- **Safe** — Open **Transactions → History** in the Safe that executed the call. Expand the transaction and follow the explorer link beside its on-chain transaction hash. A queued proposal has no receipt yet.
- **MetaMask** — Open **Activity**, choose the confirmed transaction and select **View on block explorer**.

On the **Transaction Details** page, check that **Status** is **Success**. Click **Logs** next to **Overview**. If you see **Read Contract** and **Write Contract**, you’re on the contract page. Open the transaction hash first.

Press **⌘F** on Mac or **Ctrl+F** on Windows and search for the event name. Check that the log’s **Address** is the **Token Contract**. A Safe transaction can also contain logs from the multisig.

For the distribution you just executed, search for `GrantDistributed`. Match `holder` to the **Grant Receiver’s First Address**, `grantId` to the third result from `grants`, and `amount` to `1000000000000000000000`.

### Request a move

**The Grant Receiver’s First Address signs the request. Paste the Grant Receiver’s Second Address into `to (address)`.** Entering the Foundation Multisig or the Token Contract here will cause the request to fail.

First, copy the second address from its wallet. On the token’s **Read Contract** tab, paste it into `lockedBalanceOf` and click **Query**. Continue only if the result is `0`. Choose the instructions below for the wallet that currently holds the grant.

**Regular wallet · Etherscan**

1. Open the **Token Contract** on Sepolia Etherscan. Select **Contract → Write Contract → Connect to Web3**.
2. Connect the **Grant Receiver’s First Address**. Check the connected address before signing.
3. Expand `requestGrantMove`. Paste the **Grant Receiver’s Second Address** in **to (address)**. Do not select **Self**.
4. Choose **Write** and confirm in the first wallet. The form needs no amount or grant ID. Then [find the request on Etherscan](#find-grantmoverequested-on-etherscan).

![Etherscan requestGrantMove with the grant receiver’s second address in the only input, to (address)](images/manual-request.svg)

**If the first address is itself a Safe · Transaction Builder**

Open the **grant receiver’s own Safe** at the first address. Use these fields, then sign and execute the request.

| Field | What to enter |
| --- | --- |
| **To Address** at the top | **Token Contract** |
| **Contract Method Selector** | `requestGrantMove` |
| **to (address)** below the method | **Grant Receiver’s Second Address** |

![Grant receiver’s Safe calling the token contract with the second address in the requestGrantMove to field](images/manual-request-safe.svg)

### Find GrantMoveRequested on Etherscan

1. Open the confirmed `requestGrantMove` transaction. In MetaMask, open **Activity**, select the request and choose **View on block explorer**. If the first address is a Safe, open its **Transactions → History** and click the explorer link for the executed request.
2. On Sepolia Etherscan, select **Logs** on the **Transaction Details** page. Search for `GrantMoveRequested` with **⌘F** or **Ctrl+F**. This event appears automatically. There’s no `GrantMoveRequested` button under **Read Contract** or **Write Contract**.
3. Find the log whose **Address** matches the **Token Contract**. Compare its four fields with your request.

| Event field | Expected value |
| --- | --- |
| `holder` | **Grant Receiver’s First Address** (the wallet that requested the move) |
| `to` | **Grant Receiver’s Second Address** (the requested destination) |
| `amount` | `1000000000000000000000` before listing, or `750000000000000000000` for the 750-token request in step 12 |
| `requestId` | Fresh number for this request. Copy it as a plain decimal integer. |

The request event has no `grantId` field. [Look up the ID with `grants`](#find-the-grant-id-on-etherscan) using the first address. The tokens stay there until the Foundation Multisig executes the move.

**Is the request still active?** Open the **Token Contract** and select **Contract → Read Contract → pendingGrantMove**. Paste the **Grant Receiver’s First Address** and click **Query**. Expect the **Grant Receiver’s Second Address** followed by the same nonzero **request ID** as the event. Stop if either differs. The log records a past request, but there is no active request now.

### Cancel and request again

1. From the **Grant Receiver’s First Address**, select `cancelGrantMove` in the same interface. It takes no inputs. Sign and wait for confirmation.
2. Query `pendingGrantMove` with the first address. Expect `0x0000000000000000000000000000000000000000` and request ID `0`. The first address still holds the grant. Neither balance changes.
3. [Request the move again](#request-a-move). Leave it active. Confirm that querying `pendingGrantMove` with the first address returns the same second address and a new request ID. Record both. In Safe, simulate the five-field move below with the first request ID and the original amount. Expect a revert. Discard the simulation without signing and check that the new request is still active.

### Execute the move

Switch to the **Foundation Multisig**. In **Transaction Builder**, paste the **Token Contract** in **To Address** and select `moveLockedGrant`.

| Input | What to enter | Where to check it |
| --- | --- | --- |
| `from` | **Grant Receiver’s First Address** | The `holder` in the executed distribution |
| `to` | **Grant Receiver’s Second Address** | Query `pendingGrantMove` with the first address. Compare the first result with the second wallet’s full address. |
| `grantId` | The current grant ID | Query `grants` with the first address. Use the third result. |
| `expectedLockedAmount` | `1000000000000000000000` before listing or `750000000000000000000` in step 12 | Query `lockedBalanceOf` for the first address. Copy the full number in base units. |
| `requestId` | Current request ID | Query `pendingGrantMove` with the first address. Match the second result to the latest request log. |

Query `lockedBalanceOf` with the **Grant Receiver’s Second Address** once more. If the result is `0` and all five inputs match, [execute the move](FOUNDATION.md#move-a-locked-grant) as a separate transaction. Otherwise stop.

![Foundation Multisig calling moveLockedGrant from the grant receiver’s first address to the second address with example grant ID 1, 1,000 locked tokens and request ID 2](images/manual-move.svg)

**After the pre-listing move**, query `grants` with both addresses. The first should return three zeros. The second should show the original amount, `0` released and the same grant ID. Query `pendingGrantMove` with the first address and expect the zero address and ID `0`. [Open the move transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantMoved`. Its `from` and `to` fields should match the first and second addresses, `grantId` should match the original ID and `amount` should be `1000000000000000000000`. Confirm `transfersEnabled()` is still `false`.

### Return and reissue

1. In **Read Contract**, query `grants` and `lockedBalanceOf` with the **Grant Receiver’s Second Address**. Connect that wallet to **Write Contract** or open its own Safe. Select `returnLockedGrant`. Enter the third result from `grants` in **grantId** and the full locked balance (`1000000000000000000000`) in **expectedAmount**. Send **0 ETH**. Check both fields and execute. The token sends the lock directly to the Foundation Multisig.

   ![Example holder Safe form for returning grant ID 1 with 1,000 TIBET locked. Use the live token address and grant ID.](images/manual-return.svg)

2. [Open the return transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantReturned` with the same ID and a `Transfer` of 1,000 TIBET to the Foundation Multisig. Query `grants` with each receiver address. Both should return three zeros.
3. In the **Foundation Multisig**, [issue 1,000 locked TIBET to the Grant Receiver’s First Address again](#issue-the-grant). Expect 1,000 locked at the first address, zero at the second and `transfersEnabled()` still `false`.

> **Record the new grant ID for steps 11 and 12.** [Query `grants` again](#find-the-grant-id-on-etherscan) with the **Grant Receiver’s First Address**. If the original ID was `1` and the reissue gives `2`, enter `2` wherever the illustrations show `1`. A move keeps the ID. A return ends the grant.

## 11. Release transfers and repeat the restricted operations

**Who signs** · Foundation Multisig in Safe, Grant Receiver’s First Address for a test request, then the Permit Spender and Token Holder in MetaMask.

**Expected result** · The grant receiver can spend 250 TIBET. The ordinary holder finishes with seven tokens and seven votes.

### Open transfers

**Finish steps 7–10a first.** Opening transfers is irreversible. In the **Foundation Multisig**, select `enableTransfers` with no inputs. The proposal must contain only one `CALL` to the token, with 0 ETH and exactly `0xaf35c6c7` in the data field. Keep the grant release separate.

![Safe Transaction Builder showing enableTransfers selected with no arguments](images/manual-listing.svg)

Execute once. Wait for Safe to show success. [Open the transaction’s logs](#find-an-event-on-sepolia-etherscan) and search for `TransfersEnabled`. On Etherscan, open **Read Contract → transfersEnabled** or run this command.

<details>
<summary>Read transfersEnabled in Terminal</summary>

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

</details>

**Expect `true`.** Query `lockedBalanceOf` and `spendableBalanceOf` with the **Grant Receiver’s First Address**. It should still have 1,000 locked and zero spendable.

### Release 25% at the first address

**Sepolia check for a stale move.** Before releasing, have the Grant Receiver’s First Address [request a move](#request-a-move) to the second address. Save its request ID and the 1,000-token lock. Do not sign a Safe move. This rehearsal deliberately releases first to check that a discarded approval cannot be reused. In production, follow the [move-first procedure](FOUNDATION.md#move-a-locked-grant).

In a separate **Foundation Multisig** transaction, select `setReleasedBps`.

| Input | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s First Address** |
| `grantId` | The [new ID after reissue](#return-and-reissue) |
| `releasedBps` | `2500` (25%) |

![Release at the grant receiver’s first address with 2500 basis points. Replace example ID 1 with the reissued ID.](images/manual-release.svg)

After execution, query `grants` with the **Grant Receiver’s First Address**. The second result should be `2500` and the third should be the reissued ID. [Open the release transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `ReleaseUpdated`. Compare `holder`, `grantId` and `releasedBps` with the three inputs above. The first address holds **250 spendable and 750 locked**. Query `pendingGrantMove` and confirm a zero address and request ID `0`. Leave both grant receiver wallets untouched until step 12.

### Repeat the ordinary holder tests

Switch back to the permit spender, token holder and transfer recipient from step 7.

Repeat the [permit spender’s `transferFrom` command from step 9](#permit-spender-transfer). It must now succeed, reducing the
holder's balance and votes from 10 tokens to 9 and consuming the one-token allowance.

Send one additional token directly from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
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

## 12. Move a partially released grant and exercise the Safe queue

**Who signs** · Grant Receiver’s First Address for the move request, Foundation Multisig for the move and release, then Grant Receiver’s Second Address for the return. The queue test uses two fresh grants.

**Expected result** · Each receiver address has 250 spendable TIBET after the return. After the queue test only the second address has an outstanding lock of 75 TIBET.

Use the same two grant receiver addresses and the [reissued grant ID](#return-and-reissue). Follow the [Safe transaction checks](FOUNDATION.md#verify-safe-transactions) for each proposal. On Sepolia you can simulate the month-three release immediately.

### Move the remaining 750 TIBET

1. Connect the **Grant Receiver’s First Address**. [Request a move](#request-a-move) with the **Grant Receiver’s Second Address** in `to (address)`. Leave the request active. Query `pendingGrantMove` with the first address and check that it returns the second address and a new request ID.
2. Before approving, use **Simulate** in the Foundation Safe’s Transaction Builder with the same addresses and reissued grant ID. Try the old request ID and original amount, then the old ID with the current amount, then the current ID with the old amount. Each simulation must revert. Discard each draft without signing. Confirm the live request is unchanged. Stop if any invalid combination succeeds.
3. In the **Foundation Multisig**, [execute the move](#execute-the-move) with the **Grant Receiver’s First Address** in `from`, the **Grant Receiver’s Second Address** in `to` and the ID from the 25% release in `grantId`. Set `expectedLockedAmount` to `750000000000000000000` and enter the new `requestId`. Move first because a release clears the pending request.
4. [Open the move transaction’s logs](#find-an-event-on-sepolia-etherscan). Find `LockedGrantMoved` and check `grantId` against the reissued ID and `amount` against `750000000000000000000` (750 TIBET). The first address keeps 250 spendable tokens.

![Example move of 750 locked TIBET. Use the actual reissued grant ID and current request ID.](images/manual-move-partial.svg)

On Etherscan, use the **Grant Receiver’s Second Address** for both queries.

| Read Contract | Expected result |
| --- | --- |
| `grants` | `1000000000000000000000`, `2500`, same ID. The original amount and release percentage carry over. |
| `lockedBalanceOf` | `750000000000000000000` (the remaining 750 TIBET) |

### Raise the release to 50% at the second address

In the **Foundation Multisig**, select `setReleasedBps` again. The second address now holds the grant.

| Input | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s Second Address** |
| `grantId` | The same ID used for the move |
| `releasedBps` | `5000` (50% of the original 1,000 TIBET) |

![Release at the grant receiver’s second address with 5000 basis points. Replace example ID 1 with the ID from the move.](images/manual-custody-release.svg)

[Open the release transaction’s logs](#find-an-event-on-sepolia-etherscan). Find `ReleaseUpdated` and check `holder` against the second address, `grantId` against the ID from the move and `releasedBps` against `5000`. Query `spendableBalanceOf` and `lockedBalanceOf` with the **Grant Receiver’s Second Address**. Expect **250 spendable and 500 locked**. The first address keeps its 250 spendable tokens.

### Return the remaining 500 TIBET

1. Connect the **Grant Receiver’s Second Address**. [Open the return form](#return-and-reissue). Enter the third result from `grants` for this address in **grantId**. It must match the reissued grant from step 10a. In **expectedAmount**, enter the full `lockedBalanceOf` result (`500000000000000000000`). Send **0 ETH** and execute.
2. [Open the return transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantReturned` with the same ID and a `Transfer` of 500 TIBET to the Foundation Multisig.
3. Query `grants` with each grant receiver address. Both should return three zeros. `totalSupply()` should still match step 11.

| Checkpoint | Grant Receiver’s First Address | Grant Receiver’s Second Address |
| --- | --- | --- |
| After the 25% release and request | 250 spendable, 750 locked | Empty |
| After the move | 250 spendable | 750 locked |
| After the 50% release | 250 spendable | 250 spendable, 500 locked |
| After the return | 250 spendable | 250 spendable |

### Test the Safe queue

<details>
<summary>How this exercise tests queue recovery</summary>

**Sepolia drill.** After enabling transfers on the test token, queue releases for two different test holders at consecutive Safe nonces. Have the first holder return the grant before execution. Cancel the first proposal on-chain, verify the returned grant stayed cleared, then execute the second release and confirm its grant ID, percentage and balances. Record both Safe nonces and the transaction hashes.

</details>

This test shows how to [cancel a stale release](FOUNDATION.md#resolve-a-stale-safe-transaction) so the next one can go ahead. Each address starts with 250 spendable TIBET.

1. In the **Foundation Multisig**, call `distributeLocked` twice. Enter the **Grant Receiver’s First Address** in `holder` for the first grant and the **Grant Receiver’s Second Address** for the second. Enter `100000000000000000000` (100 TIBET) in `amount` for each. [Look up and record each new ID](#find-the-grant-id-on-etherscan) using its own holder address.
2. Queue two separate `setReleasedBps` proposals in the **Foundation Multisig**. Use the first address and its new ID, then the second address and its new ID. Set `releasedBps` to `2500` for both. Check that the second proposal’s Safe nonce is one higher than the first. Leave both unexecuted.
3. From the **Grant Receiver’s First Address**, select `returnLockedGrant`. Enter this address’s new ID from step 1 in **grantId** and `100000000000000000000` in **expectedAmount**. Execute with **0 ETH**. Query `grants` with that address and expect three zeros. The first proposal now refers to a grant that has ended.
4. In the **Foundation Multisig**, open the first proposal, select **Reject** and choose on-chain cancellation. Sign and execute the cancellation at the first proposal’s nonce. Wait until the Safe’s next nonce equals the second proposal’s nonce.
5. Check that `grants` still returns three zeros for the first address. Query `grants` with the **Grant Receiver’s Second Address**. Execute the second proposal only if its `holder` matches that address and its `grantId` matches the third result.

**Check the final balances.** The Grant Receiver’s First Address has 250 spendable and no grant. The Grant Receiver’s Second Address has 275 spendable and 75 locked. Record the transaction hashes, Safe nonces, grant IDs and balances before adding the run to the rehearsal record.

---

[↑ Back to top](#sepolia-only-token-exercises) · [Test sequence](#test-sequence) · [Deployment record](DEPLOYMENT.md#deployment-record) · [Past rehearsals](HISTORY.md) · [All guides](../README.md)
