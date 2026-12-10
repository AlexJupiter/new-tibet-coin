# Manual releases per holder

The Foundation Safe sends TIBET to the holder’s wallet and sets the cumulative percentage of that grant available at listing. One basis point is 0.01%. The percentage applies only to the original grant. After listing, other TIBET in the same wallet is freely spendable. Delegation uses the full balance.

## Foundation signing timetable

| Holders | Initial `releasedBps` | Later months from listing | New cumulative `releasedBps`, in order |
| --- | ---: | --- | --- |
| Early investors | 2500 (25%) | 3, 6, 9 | 5000, 7500, 10000 |
| Founding team | 0 | 12, 15, 18, 21, 24, 27, 30, 33 | 1250, 2500, 3750, 5000, 6250, 7500, 8750, 10000 |

1. **Distribute.** Call `distributeLocked(holder, amount, releasedBps)` once per grant. Check the recipient, amount in base units and initial percentage against the signed agreement. Reconcile the `GrantDistributed` event, `grants(holder)` and `balanceOf(holder)` for every recipient. An ordinary `transfer` sends unrestricted tokens. A later call can lock only tokens it delivers itself.
2. **List.** Call `enableTransfers()` once. Each preset percentage takes effect together. Use the listing block’s UTC timestamp for the signing calendar. Count each offset from that original date and clamp to the last day of shorter months.
3. **Release.** In Safe **Apps → Transaction Builder**, enter the token address on the approved chain, load its verified ABI, select `setReleasedBps(holder, releasedBps)` and leave the value at **0 ETH**. For an investor’s month-three release enter their address and **5000**. For a team member’s first anniversary enter **1250**. Add one call per holder to the batch. Compare the addresses, current `grants(holder)` values and cumulative targets with the dated roster before signing. Simulate, execute, then reconcile every `ReleaseUpdated` event and resulting percentage with the roster.

Only the Safe can increase a percentage. A duplicate target for the same grant reverts and can revert the entire batch. An omitted address stays at its previous percentage. The Safe can approve 100% in one step and an early or excessive release is irreversible. New grants after listing use their specified initial percentage immediately. Each wallet supports one outstanding grant. Before reusing an address after 100%, retire pending release instructions for the old grant. A fresh address avoids confusing the two.

For future rounds, record the dates, addresses and cumulative percentages off-chain. For four annual releases, set 2500, 5000, 7500 and 10000 on the agreed anniversaries. Targets have 0.01% precision. Each release rounds down to token base units. At 100% the full original amount is available.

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
safe_call 'distributeLocked(address,uint128,uint16)' "$holder" "$(cast to-wei 1000)" 2500
safe_call 'enableTransfers()'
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
