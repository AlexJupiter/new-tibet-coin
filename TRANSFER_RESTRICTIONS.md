# Manual releases per holder

> [!WARNING]
> This guide covers RC20. For the experimental branch use the [multi-grant comparison and local tests](MULTIPLE_GRANTS.md).

The Foundation Safe sends the full grant to the holder’s wallet. It stays frozen until the Safe explicitly releases a percentage for that address. Percentages are cumulative shares of the original grant. Enter 2500 basis points for 25% or 1250 for 12.5%. After listing, other TIBET in the same wallet is spendable. Delegation uses the full balance.

## Verify the destination

Apply these checks **before both an initial distribution and a move**. The contract enforces a minimum balance at one address. It cannot tell whose tokens fund that minimum or whether the recipient consents. Someone else’s deposits could cover a withdrawal, leaving those depositors unable to withdraw. A contract that sweeps its full balance can also stop working.

- Use a verified personal wallet or a segregated custody address for one beneficiary. Reject exchange deposit addresses, omnibus wallets, generic staking pools and other shared balances, even when `lockedBalanceOf(to)` is zero.
- Confirm the full address through an established channel. For a personal wallet, verify a fresh signed message from the receiving wallet naming the network, token, address, intended action, amount and a one-time challenge. For custody, obtain independent confirmation from the provider of control and segregation for that beneficiary. Never ask for private keys. Record the evidence privately with the approved allocation.
- For a contract, review the deployed implementation and withdrawal rules before approval. Require a dedicated destination, correct beneficiary accounting for a direct token credit, protection of unrelated balances, and a way to withdraw only what has become spendable. A grant never calls `stake()` or `deposit()`. If any check fails, leave the lock in the holder’s own wallet.

These are Foundation signing rules. There is no on-chain recipient opt-in. Once a grant moves, the new address controls any future request or return.

### If a grant goes to the wrong address

**The Foundation cannot take back or redirect a grant on its own, even before listing.** Once the distribution executes, a correction requires the current holder’s cooperation.

1. If the distribution is still pending, stop signing and [resolve the Safe proposal](DEPLOYMENT.md#resolve-a-stale-safe-transaction). Check whether it executed before preparing another distribution.
2. If it executed, record the transaction hash, recipient, grant ID and locked amount. Pause releases for that grant and resolve any outstanding proposals. Contact the actual recipient through a verified channel.
3. To undo the allocation, the recipient must [return the entire locked remainder](#return-a-grant-to-the-foundation-safe). Verify the return event, cleared grant and Safe balance before approving a fresh distribution. If the allocation terms should continue, the recipient can instead [request a move](#move-a-locked-grant) to the verified correct address. The Safe must approve that move.
4. If the recipient cannot or will not cooperate, record the unresolved allocation and escalate to the Foundation. Do not issue a duplicate or release tokens as a workaround. A return or move cannot recover amounts already released.

## Foundation signing timetable

| Holders | Months from listing | Cumulative targets for `setReleasedBps`, in order |
| --- | --- | --- |
| Early investors | 0, 3, 6, 9 | 2500, 5000, 7500, 10000 |
| Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000 |

1. **Distribute.** Call `distributeLocked(holder, amount)` with the signed recipient and amount in base units. Record the ID from `GrantDistributed(holder, grantId, amount)`. Compare `grants(holder)` in output order **amount, releasedBps, grantId** with the approved record and wallet balance. Each grant starts at 0%, including grants delivered after listing. Ordinary `transfer` sends unrestricted tokens.
2. **Open transfers separately.** The Safe calls `enableTransfers()` once, with 0 ETH, as a [standalone call](DEPLOYMENT.md#verify-safe-transactions) to the verified token with calldata `0xaf35c6c7`. Confirm `TransfersEnabled` and `transfersEnabled() == true`. This opens unrestricted balances immediately. Grants remain frozen. Keep the first releases ready and coordinate the gap with the exchange and liquidity teams.
3. **Release the first 25%.** Immediately after confirmation, recheck each early investor against the current roster. In Safe **Apps → Transaction Builder**, target the verified token, select `setReleasedBps`, enter **holder**, the live **grantId** and **2500** for **releasedBps**, and send **0 ETH**. Use a separate transaction per investor at listing. Simulate, sign and execute. Confirm each `ReleaseUpdated(holder, grantId, 2500)`, `lockedBalanceOf` and `spendableBalanceOf` before opening any trading or liquidity the Foundation controls. The team gets no release at listing.
4. **Continue the schedule.** At investor month three use **5000** for 50% cumulative. Check the current grant, due date and target immediately before signing and again before execution. A move or return can invalidate a queued release. If a call is stale, [resolve its Safe nonce](DEPLOYMENT.md#resolve-a-stale-safe-transaction) and reconcile the roster before signing a replacement. For later releases, [verify each call in any small batch](DEPLOYMENT.md#verify-safe-transactions). One stale call can revert the whole batch.

**Which grant ID?** Read the third field of `grants(holder)` and match it to the distribution receipt and roster. Use the unscaled integer, even for very large token amounts. Never guess the next ID. The call order is `setReleasedBps(holder, grantId, releasedBps)`. An old release for a returned 100 TIBET grant will revert against a replacement of 5,000 TIBET, even at the same starting percentage. Investigate mismatches before preparing new instructions.

The Foundation keeps the dates off-chain. Count months from the listing block’s UTC date and time, clamping to the last day of shorter months. Future rounds use the same release call on the agreed dates. Targets have 0.01% precision and release whole token base units, including the last unit at 100%.

Only the Safe can increase a grant’s percentage. An omitted address stays at its previous target. A duplicate target reverts and can revert the entire batch. An early or excessive release is irreversible. Each wallet supports one outstanding grant. Before reusing an address after 100%, retire pending instructions for the old grant.

## Move a locked grant

A move keeps the original release schedule. The holder chooses the destination and the Foundation accepts it on-chain. Only the entire remaining lock can move, before or after listing. Existing ERC-20 allowances are independent. Neither `approve` nor `permit` authorises a grant move.

**When a move and a release are both due, move first.** Reconfirm the holder’s instructions and verify the destination. If a release for the old address is ahead of the move in the Safe queue, [cancel that release on-chain first](DEPLOYMENT.md#resolve-a-stale-safe-transaction). Execute the move separately, wait for confirmation and check that `grants(to)` carries the same ID and release percentage. Update the roster, then release at the **new address with the same ID**.

If the release already executed, it cleared the pending request. Recheck the remaining lock. A positive remainder needs a fresh request from the holder and a fresh Safe review. At 100% there is nothing left to move.

1. **Confirm the recipient.** Repeat the [destination checks](#verify-the-destination). Require no outstanding lock. Exclude the holder, zero address, token contract and Foundation Safe.
2. **Request from the grant wallet.** Check the chain, token, `grants(holder)` and `lockedBalanceOf(holder)`. On the verified token’s **Write Contract** tab, call `requestGrantMove(to)` with the full custody or staking address, sending **0 ETH**. Confirm `GrantMoveRequested` and `pendingGrantMove(holder)`. No tokens move or spending rights change. Send the request hash and destination to the Foundation via a known channel.

   ![Unsigned form example showing the destination as the only requestGrantMove input](docs/images/manual-request.svg)

3. **Change or cancel.** The holder can replace the destination by requesting again or call `cancelGrantMove()` before execution. A successful move, return or percentage increase clears the pending request, even if the rounded balance stays the same. A cancellation must be confirmed before the move to prevent it. A later grant needs fresh consent.
4. **Verify and execute from the Foundation Safe.** Confirm the live grant details, request hash, chain and full destination with the holder. Check `pendingGrantMove(from) == to`, the positive locked amount and `lockedBalanceOf(to) == 0`. If a release cleared the request, ask for a new one. Match the third field of `grants(from)` to the ID on the original `GrantDistributed` receipt and the approved roster. In Transaction Builder target the token and select `moveLockedGrant(from, to, grantId)`. Enter the source wallet, requested destination and that unscaled ID (`1` below). Send **0 ETH**. A zero or stale ID reverts without consuming the current request. Use a standalone transaction for each move. Simulate and check the inputs again before execution.

   ![Illustrated Safe form with the source wallet, requested address and grant ID 1](docs/images/manual-move.svg)

5. **Reconcile.** Verify `PendingGrantMoveCleared`, `LockedGrantMoved(from, to, grantId, amount)`, `Transfer`, both balances and grant records. The source grant and request must be empty. Verify that the grant ID at the new address matches the source ID recorded before the move. Update the release roster, retire pending calls for the old address and give the holder the transaction hash. An unrelated allowance stays in force until spent or revoked.

For a 1,000 TIBET grant at 25% released, the destination receives 750 locked TIBET and inherits the original 1,000 grant at 25%. For grant ID 1, `setReleasedBps(destination, 1, 5000)` releases another 250 and leaves 500 locked. Purchases and unspent releases stay in the source wallet.

## Return a grant to the Foundation Safe

**A return ends the grant.** Only the holder can send the entire locked remainder to the existing `foundationSafe()`, before or after listing. The Safe can immediately redistribute those tokens. Use [a move](#move-a-locked-grant) to keep the original release terms.

1. From the grant wallet, verify the token, network and Safe. Read `lockedBalanceOf(holder)` in base units. For 750 TIBET the exact value is `750000000000000000000`.
2. Call `returnLockedGrant(expectedAmount)` with that positive value and **0 ETH**. A mismatch reverts. Recheck the grant if anything has changed. No approval or Safe countersignature is required.
3. Match the indexed ID in `LockedGrantReturned(holder, grantId, amount)` to the grant before return. Verify `Transfer` and the cleared grant and move request. Unspent releases, independent purchases and ERC-20 allowances stay in place. Remove the grant from the roster and retire pending release calls before reusing the address.

A fresh `distributeLocked` gets a new ID and starts at 0% with a new original amount. Reissuing 750 from a 1,000 grant after its first 25% release means **5000 now releases 375**, exceeding the old 250 instalment by 125. Exactly one third cannot be expressed in whole basis points. Agree a fresh schedule for a new grant.

## Safe Transaction Builder examples

The distribution screenshot and illustrated release form use local test addresses. Use the approved network and verified deployment. These are separate steps with **0 ETH**. Between them, [enable transfers on its own](DEPLOYMENT.md#verify-safe-transactions).

| Send a fully frozen 1,000 TIBET grant | Release 25% of that same grant |
| --- | --- |
| `distributeLocked` takes the holder and `1000000000000000000000` base units (18 decimals). | After listing, `setReleasedBps` takes the holder, grant ID `1` in this example and `2500` basis points. The grant remains in their wallet. |
| ![Safe grant form showing distributeLocked and 1,000 TIBET in base units](docs/images/manual-grant.jpg) | ![Safe release form showing setReleasedBps, grant ID 1 and 2500 basis points](docs/images/manual-release.svg) |

After the move, compare the [two release forms](README.md#one-grant-two-wallets). The holder and target change. The grant ID does not.

## Local Anvil example

Use a fresh local node to rehearse with test accounts. The commands below impersonate a contract address as the Foundation Safe and exercise the real candidate token. The production multisig requires its usual signatures. In one terminal run `anvil --port 18547 --chain-id 31337 --silent`. In another run these commands from the repository root.

```bash
export ETH_RPC_URL=http://127.0.0.1:18547
test "$(cast chain-id)" = 31337 || exit 1
deployer=$(cast rpc eth_accounts | jq -r '.[0]')
holder=$(cast rpc eth_accounts | jq -r '.[1]')
safe=0x0000000000000000000000000000000000001234
cast rpc anvil_setCode "$safe" 0x00
cast rpc anvil_setBalance "$safe" 0x8AC7230489E80000
cast rpc anvil_impersonateAccount "$safe"
creation=$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)
args=$(cast abi-encode 'args(address)' "$safe")
token=$(cast send --unlocked --from "$deployer" --json --create "${creation}${args#0x}" | jq -er .contractAddress)
safe_call() { cast send --unlocked --from "$safe" --json "$token" "$@"; }
read_token() { cast call "$token" "$@"; }
safe_call 'distributeLocked(address,uint128)' "$holder" "$(cast to-wei 1000)"
grant_id=$(read_token 'grants(address)(uint128,uint16,uint64)' "$holder" | awk 'NR == 3 {print $1}')
test "$grant_id" = 1 || exit 1  # First grant on this fresh deployment only
safe_call 'enableTransfers()'
read_token 'lockedBalanceOf(address)(uint256)' "$holder"     # 1000 TIBET in base units
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 0
safe_call 'setReleasedBps(address,uint64,uint16)' "$holder" "$grant_id" 2500
read_token 'lockedBalanceOf(address)(uint256)' "$holder"     # 750 TIBET
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 250 TIBET

# Request, cancel, then request the same dedicated test destination again.
destination=$(cast rpc eth_accounts | jq -r '.[2]')
holder_call() { cast send --unlocked --from "$holder" --json "$token" "$@"; }
holder_call 'requestGrantMove(address)' "$destination"
read_token 'pendingGrantMove(address)(address)' "$holder"   # destination
holder_call 'cancelGrantMove()'
read_token 'pendingGrantMove(address)(address)' "$holder"   # zero
holder_call 'requestGrantMove(address)' "$destination"
safe_call 'moveLockedGrant(address,address,uint64)' "$holder" "$destination" "$grant_id"
read_token 'balanceOf(address)(uint256)' "$holder"               # 250 TIBET
read_token 'lockedBalanceOf(address)(uint256)' "$destination"   # 750 TIBET
read_token 'grants(address)(uint128,uint16,uint64)' "$destination" # 1000 × 10^18, 2500, 1

# Simulate the month-three instruction. The grant ID stays the same.
safe_call 'setReleasedBps(address,uint64,uint16)' "$destination" "$grant_id" 5000
read_token 'lockedBalanceOf(address)(uint256)' "$destination"    # 500 TIBET
read_token 'spendableBalanceOf(address)(uint256)' "$destination" # 250 TIBET
cast send --unlocked --from "$destination" --json "$token" \
  'returnLockedGrant(uint256)' "$(cast to-wei 500)"
read_token 'lockedBalanceOf(address)(uint256)' "$destination"    # zero
read_token 'balanceOf(address)(uint256)' "$destination"          # 250 TIBET
```

The move leaves the first 250 TIBET at the original wallet. The next release makes another 250 spendable at the destination. The destination then returns only the remaining 500 to the Safe, ending the grant.
