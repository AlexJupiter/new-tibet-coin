# Grants and releases

[← README](../README.md) · [Worked example](#one-grant-two-wallets) · [Amounts and percentages](#reading-amounts-and-percentages) · [Moves and returns](#move-or-return-a-grant) · [Signer and holder responsibilities](#what-signers-and-holders-control)

The Foundation Safe sends the full grant to the holder’s wallet. It stays frozen until the Safe explicitly releases a percentage for that address. Percentages are cumulative shares of the original grant. Enter 2500 basis points for 25% or 1250 for 12.5%. After listing, other TIBET in the same wallet is spendable. Delegation uses the full balance.

The receiver never needs to claim. Opening transfers leaves each grant locked at its current level.

## One grant, two wallets

The **Foundation Multisig** is the Foundation Safe named in the deployment instructions. In this example, one **Grant Receiver** controls two wallets. The first address receives the initial grant. The second address receives the remaining locked tokens if the receiver asks to move them.

| Action | Grant Receiver’s First Address | Grant Receiver’s Second Address |
| --- | --- | --- |
| The Foundation Multisig [issues 1,000 TIBET](TESTING.md#issue-the-grant). | 1,000 locked | Empty |
| The Foundation Multisig [opens transfers](TESTING.md#open-transfers). | 1,000 locked | Empty |
| The Foundation Multisig [releases 25%](TESTING.md#release-25-at-the-first-address). | 250 spendable, 750 locked | Empty |
| The receiver [requests a move](TESTING.md#request-a-move) from the first address. | 250 spendable, 750 locked | Empty |
| The Foundation Multisig [executes the move](TESTING.md#execute-the-move). | 250 spendable | 750 locked |
| At month 3, the Foundation Multisig [raises the cumulative release to 50%](TESTING.md#raise-the-release-to-50-at-the-second-address). | 250 spendable | 250 spendable, 500 locked |

The token assigns a [grant ID](TESTING.md#find-the-grant-id-on-etherscan) when the distribution succeeds. A [move](FOUNDATION.md#move-a-locked-grant) preserves that ID, the original amount and the release percentage. Reissuing a returned grant creates a new ID. Queued moves, releases and returns for the old ID will fail, even if the new grant has the same amount. [Check the Safe nonce before replacing a stale proposal](FOUNDATION.md#resolve-a-stale-safe-transaction).

| At listing · 25% at the first address | Month 3 · 50% at the second address |
| --- | --- |
| ![Release form with the grant receiver’s first address, grant ID 1 and 2500 basis points](images/manual-release.svg) | ![Release form with the grant receiver’s second address, grant ID 1 and 5000 basis points](images/manual-custody-release.svg) |

*These forms use example ID `1`. After the move, change `holder` to the Grant Receiver’s Second Address and `releasedBps` from `2500` to `5000`. Keep the same grant ID.*

The [Sepolia exercises](TESTING.md#10a-rehearse-a-locked-grant-before-listing) add a return and reissue before listing. Use the new ID for the second grant.

## Reading amounts and percentages

| Field on Etherscan | Example | Meaning |
| --- | --- | --- |
| `amount` | `1000000000000000000000` | Original grant of 1,000 TIBET. Only token amounts use 18 decimals. |
| `releasedBps` | `2500` | A cumulative release of 25%. Use `5000` for 50% and `10000` for 100%. |
| `grantId` | `1` | Identifier assigned automatically on distribution. Use the actual ID, as a plain integer. |

On the verified token’s **Contract → Read Contract** tab, paste the current grant receiver’s address into `grants` and choose **Query**. The three results appear in the order above. If the ID is `0`, that address has no grant. [See the Sepolia example](TESTING.md#find-the-grant-id-on-etherscan).

**Two IDs serve different purposes.** The grant ID follows the allocation. The request ID identifies one instruction to move it. Every new request gets a fresh ID, even when the destination is unchanged. On **Read Contract**, query `pendingGrantMove` with the current holder. Copy the second result as `requestId` without adding zeros. A zero address and ID `0` mean there is no active request.

For a move, copy `lockedBalanceOf` for the current holder into `expectedLockedAmount` exactly. After a 25% release of 1,000 TIBET, this is `750000000000000000000`. Enter both IDs as plain integers. [See the five fields in Safe](FOUNDATION.md#move-a-locked-grant).

The grant amount stays the same after a release. To check what the wallet owns and can use today, query `balanceOf`, `lockedBalanceOf` and `spendableBalanceOf` with the same address. Before listing, an ordinary holder can spend zero, even with an unrestricted balance.

<details>
<summary>Why Etherscan shows uint256, uint128, uint64 and uint16</summary>

`uint` means a non-negative whole number. The suffix is the number of bits available. The ERC-20 `Transfer` event uses `uint256` for its value. The contract stores the grant amount as `uint128`, the ID as `uint64` and the cumulative percentage as `uint16`. The three grant fields fit in one 256-bit storage slot.

A `Transfer` value of `1000000000000000000` records a transfer of one TIBET. A `ReleaseUpdated` value of `2500` records that 25% of the original grant has been released. A release changes how much can be spent without sending tokens.

</details>

## Move or return a grant

| Goal | Who acts | What happens to the grant |
| --- | --- | --- |
| [Move the remaining lock](FOUNDATION.md#move-a-locked-grant) | The receiver requests the destination. The Foundation Multisig executes. | The ID, original amount and release history follow the lock. The first wallet keeps its spendable tokens. |
| [Return the remaining lock](FOUNDATION.md#return-a-grant-to-the-foundation-safe) | The current receiver submits the grant ID and exact locked balance. | The Foundation Multisig receives the remaining tokens. The grant ends. |
| [Cancel a pending move](FOUNDATION.md#move-a-locked-grant) | The current receiver calls `cancelGrantMove()` before execution. | Tokens stay put. Read `pendingGrantMove` with the current address and expect the zero address and request ID `0`. |

The token accepts one outstanding lock per address. A second `distributeLocked` to the same address fails with `InvalidGrant()` while any amount is still locked. The original grant stays intact and the Foundation keeps the proposed second allocation. A fully released, moved or returned grant leaves the original address available for another distribution.

## What signers and holders control

- **Receiving wallet.** Before sending or moving a grant, [confirm who controls the wallet](FOUNDATION.md#verify-the-destination) and that it holds funds for just that person. The lock applies to the whole address. Using an exchange deposit address or a shared pool could freeze someone else’s tokens. The Foundation [cannot recover a mistaken grant on its own](FOUNDATION.md#if-a-grant-goes-to-the-wrong-address), even before listing.
- **Move.** Before or after listing, the holder calls `requestGrantMove(to)`. Only the Foundation Multisig can execute `moveLockedGrant(from, to, grantId, expectedLockedAmount, requestId)` for that destination and the current grant. The holder may replace the request or call `cancelGrantMove()`. A release, move or return clears it. When a move and release are both due, [move first, then release at the new address](FOUNDATION.md#move-a-locked-grant) with the same ID. ERC-20 approvals and permits stay separate.
- **Return.** The holder can [return the entire lock](FOUNDATION.md#return-a-grant-to-the-foundation-safe) to the Foundation Multisig with `returnLockedGrant(grantId, expectedAmount)`. The grant ends. Reissuing 750 starts at 0% on a new basis, so 50% would release 375.
- **Timing.** The Foundation keeps the timetable off-chain. A quorum can release early or omit someone. Permanent loss of quorum can leave grants locked indefinitely.

Track each allocation by its indexed `grantId` in `GrantDistributed`, `ReleaseUpdated`, `LockedGrantMoved` and `LockedGrantReturned`. A move keeps the ID. A return records it one last time before any new allocation.

[Foundation signing guide](FOUNDATION.md) · [Local rehearsal](SETUP.md#local-anvil-example) · [Current audit scope](../AUDIT_SCOPE.md#manual-per-holder-candidate)

<details>
<summary>Earlier design experiments outside this design</summary>

[Automatic release schedules (#40)](https://github.com/AlexJupiter/new-tibet-coin/pull/40) and [multiple active grants per address (#44)](https://github.com/AlexJupiter/new-tibet-coin/pull/44) were explored separately. Either design would need its own review before adoption.

</details>

---

[↑ Back to top](#grants-and-releases) · [Sepolia walkthrough](TESTING.md#which-address-goes-where) · [All guides](../README.md)
