# Foundation Multisig operations

[← README](../README.md) · [Approvals](DEPLOYMENT.md#before-mainnet) · [Prepare a transaction](#prepare-the-safe-transaction) · [Signing timetable](#foundation-signing-timetable) · [Queue recovery](#resolve-a-stale-safe-transaction)

Use this guide for approved Foundation operations. The **Foundation Multisig** is the existing 3-of-5 Safe returned by `foundationSafe()`. Verify the [address, five owners and threshold](DEPLOYMENT.md#step-2b) on the selected network. The **Token Contract** is the verified token address in the [deployment record](DEPLOYMENT.md#deployment-record). Use the signed allocation list for every recipient, amount, grant ID and due date.

> **Opening transfers and increasing a release are irreversible.** Before launch, complete the [mainnet approvals](DEPLOYMENT.md#before-mainnet) and [deployment verification](DEPLOYMENT.md#step-6). Only use approved production values. The screenshots use example addresses.

| Task | Procedure |
| --- | --- |
| Prepare a distribution | [Confirm the recipient](#verify-the-destination) · [See the form](#safe-transaction-builder-examples) · [Check the transaction](#verify-safe-transactions) |
| Launch and release grants | [Open transfers separately](#distribution-and-irreversible-release) · [Find the target percentage](#foundation-signing-timetable) |
| Change the receiving address | [Move the remaining lock](#move-a-locked-grant) · [Handle a mistaken allocation](#if-a-grant-goes-to-the-wrong-address) |
| Record a voluntary return | [Return the grant](#return-a-grant-to-the-foundation-safe) |
| Clear a blocked queue | [Resolve a stale Safe transaction](#resolve-a-stale-safe-transaction) |

## Prepare the Safe transaction

Open **New transaction → Transaction Builder** in the Foundation Multisig. Paste the **Token Contract** into **To Address**. Select the method and compare each field with the approved allocation and the live grant.

| Method | Inputs in order | Before signing |
| --- | --- | --- |
| `distributeLocked` | `holder`, `amount` in base units | Check the full recipient address and confirm `lockedBalanceOf(holder)` is zero. The contract assigns the new ID. |
| `enableTransfers` | None | Confirm launch approval. Submit this call separately with zero ETH. |
| `setReleasedBps` | `holder`, `grantId`, `releasedBps` | Match the current address, third result of `grants(holder)`, due date and cumulative target. |
| `moveLockedGrant` | `from`, `to`, `grantId`, `expectedLockedAmount`, `requestId` | Check both results of `pendingGrantMove(from)`, the original grant ID and the exact remaining lock. |

The grant receiver signs move requests, cancellations of those requests and returns from the wallet holding the grant. Signers must never request a receiver’s private key.

**Read a grant before signing.** On the verified Token Contract in Etherscan, select **Contract → Read Contract → grants**. Paste the current receiver’s address and choose **Query**. Compare the original amount, cumulative release and grant ID with the approved record. If the ID is zero or any field differs, stop and resolve the discrepancy.

**Check a move request.** In the holder’s transaction, open **Logs → GrantMoveRequested**. Check the emitting token, holder, destination, amount and request ID. In the verified token’s **Contract → Read Contract**, query `pendingGrantMove` with the source address. Both the destination and request ID must match. Check the source lock against the event amount and confirm the destination has no lock. A historical log alone cannot establish current consent.

## Verify the destination

Apply these checks **before both an initial distribution and a move**. The contract enforces a minimum balance at one address. It cannot tell whose tokens fund that minimum or whether the recipient consents. Someone else’s deposits could cover a withdrawal, leaving those depositors unable to withdraw. A contract that sweeps its full balance can also stop working.

- Use a verified personal wallet or a segregated custody address for one beneficiary. Reject exchange deposit addresses, omnibus wallets, generic staking pools and other shared balances, even when `lockedBalanceOf(to)` is zero.
- Confirm the full address through an established channel. For a personal wallet, verify a fresh signed message from the receiving wallet naming the network, token, address, intended action, amount and a one-time challenge. For custody, obtain independent confirmation from the provider of control and segregation for that beneficiary. Never ask for private keys. Record the evidence privately with the approved allocation.
- For a contract, review the deployed implementation and withdrawal rules before approval. Require a dedicated destination, correct beneficiary accounting for a direct token credit, protection of unrelated balances, and a way to withdraw only what has become spendable. A grant never calls `stake()` or `deposit()`. If any check fails, leave the lock in the holder’s own wallet.

These are Foundation signing rules. There is no on-chain recipient opt-in. Once a grant moves, the new address controls any future request or return.

### If a grant goes to the wrong address

**The Foundation cannot take back or redirect a grant on its own, even before listing.** Once the distribution executes, a correction requires the current holder’s cooperation.

1. If the distribution is still pending, stop signing and [resolve the Safe proposal](#resolve-a-stale-safe-transaction). Check whether it executed before preparing another distribution.
2. If it executed, record the transaction hash, recipient, grant ID and locked amount. Pause releases for that grant and resolve any outstanding proposals. Contact the actual recipient through a verified channel.
3. To undo the allocation, the recipient must [return the entire locked remainder](#return-a-grant-to-the-foundation-safe). Verify the return event, cleared grant and Safe balance before approving a fresh distribution. If the allocation terms should continue, the recipient can instead [request a move](#move-a-locked-grant) to the verified correct address. The Safe must approve that move.
4. If the recipient cannot or will not cooperate, record the unresolved allocation and escalate to the Foundation. Do not issue a duplicate or release tokens as a workaround. A return or move cannot recover amounts already released.

## Verify Safe transactions

1. **Direct calls.** Verify chain, Safe address, nonce, token target, `CALL`, 0 ETH and decoded calldata against the approved roster. The standalone listing transaction must contain only `0xaf35c6c7`. A separate release uses `setReleasedBps(address,uint64,uint16)` (`0x3f63fc96`). Confirm current holder, grant ID, current and target cumulative basis points, and due date. A standalone move uses `moveLockedGrant(address,address,uint64,uint256,uint64)` (`0x8c7e48b7`). Verify the source, destination, original grant ID, exact locked base units and live request ID. Discard older move forms and proposals.
2. **Batches.** For distributions or small later release batches, verify the outer 0 ETH `DELEGATECALL` to the independently verified Safe `MultiSendCallOnly` deployment for this chain and Safe version. Reject the general-purpose `MultiSend` contract. If the wallet cannot use the verified call-only contract, make separate transactions. Decode `multiSend(bytes)` and check the count and order. Every inner operation must be a 0 ETH `CALL` to the verified token. Check each selector and all arguments. Reject unexpected calls, nesting, delegates and trailing data. Keep moves separate because holders can cancel or replace requests.
3. **Before execution.** Compare the decoded transaction and Safe transaction hash independently, simulate, then recheck the live records. A stale entry reverts the whole batch. Follow the [stale transaction procedure](#resolve-a-stale-safe-transaction). Never swap in a new grant ID without reconciling the allocation.
4. **After execution.** Confirm Safe execution success, token events and resulting readbacks. Reconcile the indexed `grantId` in `LockedGrantMoved` or `LockedGrantReturned` against the pre-execution record. A mined outer transaction alone does not establish that the inner calls succeeded.

## Distribution and irreversible release

Begin production distribution only after the Foundation approves the allocations. Use the
verified token address in the Safe address book. During distribution:

- Only the Safe may transfer or burn its own tokens before listing. The manual candidate also permits [holder-approved grant moves](#move-a-locked-grant) by the Safe and [voluntary returns](#return-a-grant-to-the-foundation-safe) by holders to that same Safe.
- Apply the [destination checks](#verify-the-destination) to every allocation and move. Confirm proof of control, beneficiary and segregation independently. Reject exchange deposits, shared wallets and ordinary pools. The Safe cannot [recover a mistaken distribution](#if-a-grant-goes-to-the-wrong-address) on its own.
- Reconcile each amount and recipient with the approved allocation. Record the grant ID from `GrantDistributed` and compare all three fields of `grants(holder)`. A replacement always gets a new ID.
- Test a recipient's attempted transfer and confirm it reverts with `TransfersDisabled()`.
- Reconcile pending destination requests with holders. If a move and release are both ready, [move first and release at the new address](#move-a-locked-grant) using the same grant ID. ERC-20 allowances and permits are independent of grant moves. Ordinary spends remain subject to the listing gate and locked balance.

Call `enableTransfers()` in a standalone Safe transaction with zero ETH. The calldata
is `0xaf35c6c7`. Every signer must verify the token address, zero value, `CALL` operation and calldata.

Opening transfers is global and irreversible. Grant locks are unchanged. Execute it only after allocations are reconciled, exchange
and communications teams are ready, and the Foundation has completed its approval process.

After execution, record the transaction hash, confirm `transfersEnabled()` returns `true`, and test
ordinary holder transfers. Immediately execute the [first investor releases](#foundation-signing-timetable) separately. Unrestricted balances can already move during this interval. Reconcile the roster and confirm all due releases before opening Foundation-controlled liquidity or trading. Publish the final contract address, verified source, audit report,
deployment transaction, release transaction and operational contacts.

## Foundation signing timetable

| Holders | Months from listing | Cumulative targets for `setReleasedBps`, in order |
| --- | --- | --- |
| Early investors | 0, 3, 6, 9 | 2500, 5000, 7500, 10000 |
| Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000 |

1. **Distribute.** Call `distributeLocked(holder, amount)` with the signed recipient and amount in base units. Record the ID from `GrantDistributed(holder, grantId, amount)`. Compare `grants(holder)` in output order **amount, releasedBps, grantId** with the approved record and wallet balance. Each grant starts at 0%, including grants delivered after listing. Ordinary `transfer` sends unrestricted tokens.
2. **Open transfers separately.** The Safe calls `enableTransfers()` once, with 0 ETH, as a [standalone call](#verify-safe-transactions) to the verified token with calldata `0xaf35c6c7`. Confirm `TransfersEnabled` and `transfersEnabled() == true`. This opens unrestricted balances immediately. Grants remain frozen. Keep the first releases ready and coordinate the gap with the exchange and liquidity teams.
3. **Release the first 25%.** Immediately after confirmation, recheck each early investor against the current roster. In Safe **Apps → Transaction Builder**, target the verified token, select `setReleasedBps`, enter **holder**, the live **grantId** and **2500** for **releasedBps**, and send **0 ETH**. Use a separate transaction per investor at listing. Simulate, sign and execute. Confirm each `ReleaseUpdated(holder, grantId, 2500)`, `lockedBalanceOf` and `spendableBalanceOf` before opening any trading or liquidity the Foundation controls. The team gets no release at listing.
4. **Continue the schedule.** At investor month three use **5000** for 50% cumulative. Check the current grant, due date and target immediately before signing and again before execution. A move or return can invalidate a queued release. If a call is stale, [resolve its Safe nonce](#resolve-a-stale-safe-transaction) and reconcile the roster before signing a replacement. For later releases, [verify each call in any small batch](#verify-safe-transactions). One stale call can revert the whole batch.

**Which grant ID?** Read the third field of `grants(holder)` and match it to the distribution receipt and roster. Use the unscaled integer, even for very large token amounts. Never guess the next ID. The call order is `setReleasedBps(holder, grantId, releasedBps)`. An old release for a returned 100 TIBET grant will revert against a replacement of 5,000 TIBET, even at the same starting percentage. Investigate mismatches before preparing new instructions.

The Foundation keeps the dates off-chain. Count months from the listing block’s UTC date and time, clamping to the last day of shorter months. Future rounds use the same release call on the agreed dates. Targets have 0.01% precision and release whole token base units, including the last unit at 100%.

Only the Safe can increase a grant’s percentage. An omitted address stays at its previous target. A duplicate target reverts and can revert the entire batch. An early or excessive release is irreversible. Each wallet supports one outstanding grant. Before reusing an address after 100%, retire pending instructions for the old grant.

## Safe Transaction Builder examples

The distribution screenshot and illustrated release form use local test addresses. Use the approved network and verified deployment. These are separate steps with **0 ETH**. Between them, [enable transfers on its own](#verify-safe-transactions).

| Send a fully frozen 1,000 TIBET grant | Release 25% of that same grant |
| --- | --- |
| `distributeLocked` takes the holder and `1000000000000000000000` base units (18 decimals). | After listing, `setReleasedBps` takes the holder, grant ID `1` in this example and `2500` basis points. The grant remains in their wallet. |
| ![Safe grant form showing distributeLocked and 1,000 TIBET in base units](images/manual-grant.jpg) | ![Safe release form showing setReleasedBps, grant ID 1 and 2500 basis points](images/manual-release.svg) |

After the move, compare the [two release forms](GRANTS.md#one-grant-two-wallets). The holder and target change. The grant ID does not.

## Move a locked grant

A move keeps the original release schedule. The holder chooses the destination and the Foundation accepts it on-chain. Only the entire remaining lock can move, before or after listing. Existing ERC-20 allowances are independent. Neither `approve` nor `permit` authorises a grant move.

**When a move and a release are both due, move first.** Reconfirm the holder’s instructions and verify the destination. If a release for the old address is ahead of the move in the Safe queue, [cancel that release on-chain first](#resolve-a-stale-safe-transaction). Execute the move separately, wait for confirmation and check that `grants(to)` carries the same ID and release percentage. Update the roster, then release at the **new address with the same ID**.

If the release already executed, it cleared the pending request. Recheck the remaining lock. A positive remainder needs a fresh request from the holder and a fresh Safe review. At 100% there is nothing left to move.

1. **Confirm the recipient.** Repeat the [destination checks](#verify-the-destination). Require no outstanding lock. Exclude the holder, zero address, token contract and Foundation Safe.
2. **Request from the grant wallet.** Check the chain, token, `grants(holder)` and `lockedBalanceOf(holder)`. On the verified token’s **Write Contract** tab, call `requestGrantMove(to)` with the full custody or staking address, sending **0 ETH**. Confirm `GrantMoveRequested` and `pendingGrantMove(holder)`. No tokens move or spending rights change. Send the request hash and destination to the Foundation via a known channel.

   ![Unsigned form example showing the destination as the only requestGrantMove input](images/manual-request.svg)

3. **Change or cancel.** The holder can replace the destination by requesting again or call `cancelGrantMove()` before execution. A successful move, return or percentage increase clears the pending request, even if the rounded balance stays the same. A cancellation must be confirmed before the move to prevent it. A replacement emits `PendingGrantMoveCleared` before `GrantMoveRequested`. Even a repeated request for the same address and amount requires a fresh Safe proposal and signatures. A later grant needs fresh consent.
4. **Verify and execute from the Foundation Safe.** Open the verified token on Etherscan and choose **Contract → Read Contract**. In Safe, choose **Apps → Transaction Builder**, paste the token contract into **To Address** and choose `moveLockedGrant`. Enter the following five fields.

   | Safe input | Where to get it |
   | --- | --- |
   | `from` | The current holder on the Foundation’s grant record. Confirm it with the holder. |
   | `to` | First result of `pendingGrantMove(from)`. Match it to the verified destination and latest request. |
   | `grantId` | Third result of `grants(from)`. Match it to the original distribution. |
   | `expectedLockedAmount` | Entire `lockedBalanceOf(from)` result. Copy all digits exactly. For 750 TIBET enter `750000000000000000000`. |
   | `requestId` | Second result of `pendingGrantMove(from)`. Match it to the latest `GrantMoveRequested` event. Enter the unscaled number. |

   Check `lockedBalanceOf(to)` is zero. Both IDs and the source lock must be positive. Compare the request hash with the holder, simulate the single call with **0 ETH** and recheck the five fields before execution. Stop on any difference and [resolve the old Safe proposal](#resolve-a-stale-safe-transaction). Never reuse signatures or guess a new ID. A failed move leaves the live request intact.

   ![Illustrated Safe move of 750 TIBET with example grant ID 1 and request ID 2](images/manual-move-partial.svg)

   *Example after a 25% release. Copy the live values for your own grant.*

5. **Reconcile.** Verify `PendingGrantMoveCleared`, `LockedGrantMoved(from, to, grantId, amount)`, `Transfer`, both balances and grant records. The source grant and request must be empty. Verify that the grant ID at the new address matches the source ID recorded before the move. Update the release roster, retire pending calls for the old address and give the holder the transaction hash. An unrelated allowance stays in force until spent or revoked.

For a 1,000 TIBET grant at 25% released, the destination receives 750 locked TIBET and inherits the original 1,000 grant at 25%. For grant ID 1, `setReleasedBps(destination, 1, 5000)` releases another 250 and leaves 500 locked. Purchases and unspent releases stay in the source wallet.

## Return a grant to the Foundation Safe

**A return ends the grant.** Only the holder can send the entire locked remainder to the existing `foundationSafe()`, before or after listing. The Safe can immediately redistribute those tokens. Use [a move](#move-a-locked-grant) to keep the original release terms.

1. Verify the token, network and Foundation Safe. On Etherscan, open **Contract → Read Contract**. Enter the current holder address in `grants` and copy the third result, **grantId**. Query `lockedBalanceOf` with the same address and copy the full number as **expectedAmount**.
2. Connect the grant wallet to **Write Contract** or use that wallet’s Safe Transaction Builder. Select `returnLockedGrant(grantId, expectedAmount)` and enter both results in order with **0 ETH**. For ID 1 with 750 TIBET locked, enter `1` and `750000000000000000000`. [See the example form](TESTING.md#return-and-reissue). The Foundation does not countersign. A mismatched ID or amount reverts, even if another grant of the same size has replaced the original.
3. Match the indexed ID in `LockedGrantReturned(holder, grantId, amount)` to the grant before return. Verify `Transfer` and the cleared grant and move request. Unspent releases, independent purchases and ERC-20 allowances stay in place. Remove the grant from the roster and retire pending release calls before reusing the address.

A fresh `distributeLocked` gets a new ID and starts at 0% with a new original amount. Reissuing 750 from a 1,000 grant after its first 25% release means **5000 now releases 375**, exceeding the old 250 instalment by 125. Exactly one third cannot be expressed in whole basis points. Agree a fresh schedule for a new grant.

## Resolve a stale Safe transaction

A holder can return a grant while its release awaits signatures. If that release is next in the Safe queue, later transactions may have to wait. **Keep a signing quorum available on listing day.** Rehearse this procedure on Sepolia. Avoid pre-signing blanket cancellations.

1. **Pause and check.** Tell signers to stop signing or executing the stale proposal. Record the chain, Safe address, Safe transaction hash and proposed Safe nonce. Check the current on-chain `nonce()` of the Safe, any receipt and Safe execution events, and the live grant. A failed token call alone does not tell you whether the Safe used that nonce.
2. **Compare nonces.** If the Safe nonce has passed the proposal, check which transaction executed and reconcile the token events and balances. Do not retry a completed release. If one is still due, prepare it afresh against the current roster at an available nonce. If the proposal is ahead of the current nonce, flag it and resolve earlier entries in order. If the nonces match and the proposal is stale, proceed to step 3.
3. **Cancel or replace at the same Safe nonce.** If the call is no longer needed, open the stale transaction in Safe, select **Reject** and choose on-chain cancellation. For a corrected instruction, verify the approved roster and live state, then propose the corrected call at that same nonce. [Deleting a queue entry](https://help.safe.global/articles/3608612277-reject-and-delete-transactions) leaves existing signatures valid.
4. **Execute and verify.** Independently check the new proposal, simulate it, collect the required Safe signatures and execute. Until the nonce is consumed, the original may still execute. Confirm which Safe transaction hash succeeded, check that the nonce advanced and verify the expected token state. If the result is unclear, stop and reconcile before proceeding.
5. **Resume in order.** Record the outcome, update the roster and recheck each remaining proposal before execution. Keep Foundation-controlled trading and liquidity on hold until all due releases are confirmed.

---

[↑ Back to top](#foundation-multisig-operations) · [Holder guide](GRANTS.md) · [Practise queue recovery on Sepolia](TESTING.md#test-the-safe-queue) · [All guides](../README.md)
