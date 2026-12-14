# Manual releases per holder

The Foundation Safe sends the full grant to the holder’s wallet. It stays frozen until the Safe explicitly releases a percentage for that address. Percentages are cumulative shares of the original grant. Enter 2500 basis points for 25% or 1250 for 12.5%. After listing, other TIBET in the same wallet is spendable. Delegation uses the full balance.

## Foundation signing timetable

| Holders | Months from listing | Cumulative targets for `setReleasedBps`, in order |
| --- | --- | --- |
| Early investors | 0, 3, 6, 9 | 2500, 5000, 7500, 10000 |
| Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000 |

1. **Distribute.** Call `distributeLocked(holder, amount)` with the signed recipient and amount in base units. Reconcile `GrantDistributed`, `grants(holder)` and the wallet balance. Each grant starts at 0%, including grants delivered after listing. Ordinary `transfer` sends unrestricted tokens.
2. **Open transfers separately.** The Safe calls `enableTransfers()` once, with 0 ETH, in a standalone transaction. Confirm `TransfersEnabled` and `transfersEnabled() == true`. This opens unrestricted balances immediately. Grants remain frozen. Keep the first releases ready and coordinate the gap with the exchange and liquidity teams.
3. **Release the first 25%.** Immediately after confirmation, recheck each early investor against the current roster. In Safe **Apps → Transaction Builder**, target the verified token, select `setReleasedBps`, enter the holder’s address and **2500**, and send **0 ETH**. Use a separate transaction per investor at listing. Simulate, sign and execute. Confirm each `ReleaseUpdated`, `lockedBalanceOf` and `spendableBalanceOf` before opening any trading or liquidity the Foundation controls. The team gets no release at listing.
4. **Continue the schedule.** At investor month three use **5000** for 50% cumulative. Check the current grant, due date and target immediately before signing and again before execution. A move or return can invalidate a queued release. If a call is stale, retire it and reconcile the roster before signing its replacement. Later releases may use small batches if signers accept that one stale call can revert the whole batch.

The Foundation keeps the dates off-chain. Count months from the listing block’s UTC date and time, clamping to the last day of shorter months. Future rounds use the same release call on the agreed dates. Targets have 0.01% precision and release whole token base units, including the last unit at 100%.

Only the Safe can increase a grant’s percentage. An omitted address stays at its previous target. A duplicate target reverts and can revert the entire batch. An early or excessive release is irreversible. Each wallet supports one outstanding grant. Before reusing an address after 100%, retire pending instructions for the old grant.

## Move a locked grant

A move keeps the original release schedule. The holder chooses the destination and the Foundation accepts it on-chain. Only the entire remaining lock can move, before or after listing. Existing ERC-20 allowances are independent. Neither `approve` nor `permit` authorises a grant move.

1. **Confirm the recipient.** Use a dedicated address with no outstanding lock. Exclude the holder, zero address, token contract and Foundation Safe. A shared address can hold only one active grant. Confirm the provider can credit the incoming tokens and let the holder withdraw as they unlock. A move never calls `stake()` or `deposit()`.
2. **Request from the grant wallet.** Check the chain, token, `grants(holder)` and `lockedBalanceOf(holder)`. On the verified token’s **Write Contract** tab, call `requestGrantMove(to)` with the full custody or staking address, sending **0 ETH**. Confirm `GrantMoveRequested` and `pendingGrantMove(holder)`. No tokens move or spending rights change. Send the request hash and destination to the Foundation via a known channel.

   ![Unsigned form example showing the destination as the only requestGrantMove input](docs/images/manual-request.svg)

3. **Change or cancel.** The holder can replace the destination by requesting again or call `cancelGrantMove()` before execution. A successful move, return or percentage increase clears the pending request, even if the rounded balance stays the same. A cancellation must be confirmed before the move to prevent it. A later grant needs fresh consent.
4. **Verify and execute from the Foundation Safe.** Confirm the live grant details, request hash, chain and full destination with the holder. Check `pendingGrantMove(from) == to`, the positive locked amount and `lockedBalanceOf(to) == 0`. If a release cleared the request, ask for a new one. In Transaction Builder target the token, select `moveLockedGrant(from, to)`, enter the grant wallet and the requested destination, and send **0 ETH**. Simulate and check the inputs again before execution.

   ![Unsigned Foundation Safe example with the source wallet and requested address](docs/images/manual-move.jpg)

5. **Reconcile.** Verify `PendingGrantMoveCleared`, `LockedGrantMoved`, `Transfer`, both balances and grant records. The source grant and request must be empty. Update the release roster, retire pending calls for the old address and give the holder the transaction hash. An unrelated allowance stays in force until spent or revoked.

For a 1,000 TIBET grant at 25% released, the destination receives 750 locked TIBET and inherits the original 1,000 grant at 25%. Raising the destination to 50% releases another 250. Purchases and unspent releases stay in the source wallet.

## Return a grant to the Foundation Safe

**A return ends the grant.** Only the holder can send the entire locked remainder to the existing `foundationSafe()`, before or after listing. The Safe can immediately redistribute those tokens. Use [a move](#move-a-locked-grant) to keep the original release terms.

1. From the grant wallet, verify the token, network and Safe. Read `lockedBalanceOf(holder)` in base units. For 750 TIBET the exact value is `750000000000000000000`.
2. Call `returnLockedGrant(expectedAmount)` with that positive value and **0 ETH**. A mismatch reverts. Recheck the grant if anything has changed. No approval or Safe countersignature is required.
3. Verify `LockedGrantReturned`, `Transfer` and the cleared grant and move request. Unspent releases, independent purchases and ERC-20 allowances stay in place. Remove the grant from the roster and retire pending release calls before reusing the address.

A fresh `distributeLocked` starts at 0% with a new original amount. Reissuing 750 from a 1,000 grant after its first 25% release means **5000 now releases 375**, exceeding the old 250 instalment by 125. Exactly one third cannot be expressed in whole basis points. Agree a fresh schedule for a new grant.

## Safe Transaction Builder examples

These are unsigned previews using the local rehearsal token address and a test holder. Select the approved network and deployed token for an actual distribution. Both calls send **0 ETH**.

| Send a fully frozen 1,000 TIBET grant | Release 25% of that same grant |
| --- | --- |
| `distributeLocked` takes the holder and `1000000000000000000000` base units (18 decimals). | After listing, `setReleasedBps` takes the holder and `2500` basis points. The grant remains in their wallet. |
| ![Safe grant form showing distributeLocked and 1,000 TIBET in base units](docs/images/manual-grant.jpg) | ![Safe release form showing setReleasedBps and 2500 basis points](docs/images/manual-release.jpg) |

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
safe_call 'enableTransfers()'
read_token 'lockedBalanceOf(address)(uint256)' "$holder"     # 1000 TIBET in base units
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 0
safe_call 'setReleasedBps(address,uint16)' "$holder" 2500
cast send --unlocked --from "$holder" "$token" 'transfer(address,uint256)' "$deployer" "$(cast to-wei 250)"
safe_call 'transfer(address,uint256)' "$holder" "$(cast to-wei 100)"
read_token 'spendableBalanceOf(address)(uint256)' "$holder"
safe_call 'setReleasedBps(address,uint16)' "$holder" 5000
read_token 'grants(address)(uint128,uint16)' "$holder"
read_token 'balanceOf(address)(uint256)' "$holder"
read_token 'lockedBalanceOf(address)(uint256)' "$holder"
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 350 TIBET

# Use a second local wallet. The holder requests the exact destination.
destination=$(cast rpc eth_accounts | jq -r '.[2]')
holder_call() { cast send --unlocked --from "$holder" --json "$token" "$@"; }
holder_call 'requestGrantMove(address)' "$destination"
read_token 'pendingGrantMove(address)(address)' "$holder"   # destination
holder_call 'cancelGrantMove()'
read_token 'pendingGrantMove(address)(address)' "$holder"   # zero
holder_call 'requestGrantMove(address)' "$destination"
safe_call 'moveLockedGrant(address,address)' "$holder" "$destination"
read_token 'lockedBalanceOf(address)(uint256)' "$destination"  # 500 TIBET
read_token 'balanceOf(address)(uint256)' "$holder"             # 350 TIBET
cast send --unlocked --from "$destination" --json "$token" \
  'returnLockedGrant(uint256)' "$(cast to-wei 500)"
read_token 'lockedBalanceOf(address)(uint256)' "$destination"  # zero
```

The holder spends 250 TIBET and receives 100 separately. Raising the grant to 50% keeps the wallet balance at 850 TIBET, lowers the locked balance to 500 and raises the spendable balance from 100 to 350.
