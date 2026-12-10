# Manual round releases

The Safe delivers actual TIBET to each holder using `distributeLocked(recipient, amount, roundId)`. The holder can delegate the full balance immediately. Each wallet has at most one outstanding grant. A participant in two active rounds needs two addresses. Ordinary Safe transfers deliver free tokens and cannot be converted into a grant afterwards.

## Foundation signing timetable

Offsets use the original UTC date and time of the listing transaction. For a shorter target month, use its last day. The Foundation maintains these dates off-chain.

| Round | Months from listing | Target instalment | Cumulative share of the original grant |
| --- | --- | --- | --- |
| 1 · Early investors | 0, 3, 6, 9 | 1 through 4 | 25%, 50%, 75%, 100% |
| 2 · Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 1 through 8 | 12.5%, 25%, 37.5%, 50%, 62.5%, 75%, 87.5%, 100% |

1. **Distribute.** Check the token, recipient, base-unit amount, round and current progress. Reconcile `allocations(holder)`, `balanceOf(holder)` and the allocation event against the grant ledger. Late grants inherit current round progress immediately. A fully released round delivers a fully spendable grant.
2. **List.** Execute `enableTransfers()` once. The same transaction records `transfersEnabledAt`, opens general transfers and advances investor round 1 to 1/4. The team stays at 0/8. An active grant limits transfers, allowance spends and burns. Separate purchases remain spendable above the floor.
3. **Release.** Check the due date and read `rounds(roundId)` again immediately before signing. Open Safe **Apps → Transaction Builder** and enter the candidate token address on the approved chain. Load its verified ABI, select `releaseInstalment`, leave the value at **0 ETH**, and check the inner operation is **CALL**. Use **Add new transaction → Create Batch → Send Batch**, confirm with the required Safe owners, then execute. Compare the mined event and getter with the approved target.

| Safe field | Month 3 · Investor | Month 12 · Team |
| --- | --- | --- |
| Destination | Candidate token | Candidate token |
| Method | `releaseInstalment(uint32,uint16)` | Same |
| `roundId` | `1` | `2` |
| `targetInstalment` | `2` | `1` |
| Expected progress before → after | 1/4 → 2/4 | 0/8 → 1/8 |
| Receipt | `InstalmentReleased(1,1,2)` | `InstalmentReleased(2,0,1)` |

Release updates everyone in the round with one write. It moves no tokens and changes neither supply nor votes. The token enforces the next number. It does **not** check the due date. A missing quorum delays everyone. An early quorum can release the team during its first year or approve all remaining instalments as sequential calls in a batch. Replaying a mined target reverts. A later signature cannot reverse a release.

For a new round, use `addRound(totalInstalments)` and record the ID from `RoundAdded`. Twelve monthly releases and twelve annual releases use the same denominator of 12. Record the approved cadence and dates in the signing timetable. The holder makes no claim. Moving outstanding principal into custody or staking is a separate product decision for either candidate.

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
safe_call 'distributeLocked(address,uint256,uint32)' "$holder" "$(cast to-wei 1000)" 1
safe_call 'enableTransfers()'
cast send --unlocked --from "$holder" "$token" 'transfer(address,uint256)' "$deployer" "$(cast to-wei 250)"
safe_call 'transfer(address,uint256)' "$holder" "$(cast to-wei 100)"
read_token 'rounds(uint32)(uint16,uint16)' 1
safe_call 'releaseInstalment(uint32,uint16)' 1 2
read_token 'rounds(uint32)(uint16,uint16)' 1
read_token 'balanceOf(address)(uint256)' "$holder"
read_token 'lockedBalanceOf(address)(uint256)' "$holder"
read_token 'spendableBalanceOf(address)(uint256)' "$holder"
```

For the 1,000 TIBET grant, the holder has spent 250 and received 100 independently. Their balance stays at 850 throughout the release. The lock falls from 750 to 500 and the spendable amount increases from 100 to 350. The release selector is `0xc919bebd`. Running the exact release command twice reverts the second transaction.
