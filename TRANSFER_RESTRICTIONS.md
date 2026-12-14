# Manual releases per holder

The Foundation Safe sends the full grant to the holder’s wallet. It stays frozen until the Safe explicitly releases a percentage for that address. Percentages are cumulative shares of the original grant. Enter 2500 basis points for 25% or 1250 for 12.5%. After listing, other TIBET in the same wallet is spendable. Delegation uses the full balance.

## Foundation signing timetable

| Holders | Months from listing | Cumulative targets for `setReleasedBps`, in order |
| --- | --- | --- |
| Early investors | 0, 3, 6, 9 | 2500, 5000, 7500, 10000 |
| Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000 |

1. **Distribute.** Call `distributeLocked(holder, amount)` with the signed recipient and amount in base units. Reconcile `GrantDistributed`, `grants(holder)` and the wallet balance. Each grant starts at 0%, including grants delivered after listing. Ordinary `transfer` sends unrestricted tokens.
2. **List.** Call `enableTransfers()` once to open general transfers. Every grant remains fully frozen. For the investors’ first 25% at listing, put `enableTransfers()` first in a Safe batch, followed by a separate `setReleasedBps(holder, 2500)` call for each early investor. The team requires no release call at listing.
3. **Release.** In Safe **Apps → Transaction Builder**, enter the token address on the approved chain, load its verified ABI, select `setReleasedBps` and leave the value at **0 ETH**. At investor month three enter the holder’s address and **5000**, bringing them to 50%. Add one call per holder. Compare addresses, current grant percentages and targets against the dated roster before signing. Simulate, execute and reconcile the `ReleaseUpdated` events.

The Foundation keeps the dates off-chain. Count months from the listing block’s UTC date and time, clamping to the last day of shorter months. Future rounds use the same release call on the agreed dates. Targets have 0.01% precision and release whole token base units, including the last unit at 100%.

Only the Safe can increase a grant’s percentage. An omitted address stays at its previous target. A duplicate target reverts and can revert the entire batch. An early or excessive release is irreversible. Each wallet supports one outstanding grant. Before reusing an address after 100%, retire pending instructions for the old grant.

## Move a locked grant

Before or after listing, the Foundation Safe can move the full remaining lock directly between wallets. The destination must have no outstanding lock and cannot be the zero address, the token or the Foundation Safe. A contract recipient needs a way to manage the tokens. A transfer alone does not register a stake.

1. The holder and signers confirm the destination separately. Read `lockedBalanceOf(from)`. The holder calls `approve(foundationSafe, lockedAmount)` for exactly that many base units. Clear an existing allowance before replacing it. This is a normal ERC-20 allowance. The Safe chooses the destination and can also spend unlocked funds after listing. The holder can revoke an unused allowance with `approve(foundationSafe, 0)`.
2. In Safe Transaction Builder, call `moveLockedGrant(from, to)` with **0 ETH**. Check the addresses, grant and current allowance before signing. A mismatch reverts, including if a release changed the remaining amount. The move clears the allowance, transfers only the locked balance and moves the grant in one transaction. No unlock or transfer through the treasury is needed.
3. Reconcile `LockedGrantMoved`, `Transfer`, both balances and both grant records. Update the release roster to use the new address. Retire pending calls for the old address before reusing it.

For a 1,000 TIBET grant at 25% released, approve 750 TIBET. The new address receives 750 locked TIBET and inherits the original 1,000 grant at 25%. Raising the new address to 50% releases another 250. Any independently acquired or already released tokens stay at the source.

## Return a grant to the Foundation Safe

Before or after listing, the holder can call `returnLockedGrant()` on the token from the wallet holding the grant. It takes no arguments, allowance or Foundation countersignature. The only destination is the existing `foundationSafe()`. A return ends the grant and gives the Safe immediate control of the returned tokens. Use [a grant move](#move-a-locked-grant) if the original lock should continue at another address.

For a 1,000 TIBET grant at 25% released, the holder returns 750 TIBET. The wallet keeps any unspent released tokens and independent purchases. The return leaves existing ERC-20 allowances unchanged. Revoke any outstanding approvals you no longer want.

Reconcile `LockedGrantReturned` and `Transfer`, remove the old grant from the release roster and retire pending release calls. The Safe can immediately issue a fresh grant with `distributeLocked`. Its release percentage starts at zero.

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
read_token 'spendableBalanceOf(address)(uint256)' "$holder"
```

The holder spends 250 TIBET and receives 100 separately. Raising the grant to 50% keeps the wallet balance at 850 TIBET, lowers the locked balance to 500 and raises the spendable balance from 100 to 350.
