# Multiple grants per address · RC20 experiment

[Draft PR #44](https://github.com/AlexJupiter/new-tibet-coin/pull/44) starts at [audit-candidate-v20](https://github.com/AlexJupiter/new-tibet-coin/tree/debb3ae09dc0dbcffedd094cfa39c426ad904799). This branch is for local evaluation only. No change to the deployed Sepolia token, migration or RC21 release is included.

**Recommendation for RC21** — Keep RC20 as the default if overlapping allocations are rare. The draft removes a second-wallet requirement without increasing routine transfer gas, but the Foundation's two-round example costs 44% more gas on Amsterdam and signers must distinguish multiple valid IDs for the same person. Advance this design only if the Foundation needs a single receiving address across rounds and can administer releases by ID.

## What a grant receiver can do

An investor who also works on the founding team can use one personal wallet. Each allocation gets a permanent ID, its own original amount, cumulative release percentage and optional move request. The Foundation Multisig still controls the timetable. A new grant always starts fully locked, even if an earlier grant is partially released.

The example assumes no spending or other transfers. Values are in TIBET.

| Action | Investor grant #1 locked | Team grant #2 locked | Total locked here | Spendable here |
| --- | ---: | ---: | ---: | ---: |
| Issue 1,000 before listing | 1,000 | — | 1,000 | 0 |
| Issue another 500 to the same address | 1,000 | 500 | 1,500 | 0 |
| Open transfers, then release 25% of #1 | 750 | 500 | 1,250 | 250 |
| Raise #1 to 50% | 500 | 500 | 1,000 | 500 |
| Move only #1 to a second address | 0 | 500 | 500 | 500 |

Issuing #2 **after** the first 25% release also leaves 1,250 locked and 250 spendable. The second address in the final row receives 500 locked. Increasing #1 to 75% at that address frees another 250 because the original basis is still 1,000. A return to the Foundation followed by redistribution would start a fresh grant with a new basis and ID.

## How to identify the right allocation

1. **Foundation Multisig** calls `distributeLocked(holder, amount)` once per approved allocation. Read `GrantDistributed` from the token's transaction receipt and record the network, token address, grant ID, beneficiary, receiving address, amount and schedule in the private roster. Check for a duplicate allocation before signing. A second distribution is now valid even when the recipient already holds a grant.
2. **Grant receiver or signer** finds incoming IDs in `GrantDistributed` and `LockedGrantMoved` events for the receiving address. Verify the emitting contract. Read `grants(grantId)` to confirm the original amount, current basis points and holder. Read `lockedGrantAmount(grantId)` for one remaining lock. A returned or fully released ID reads as zero, like an unknown ID. Use events to distinguish those cases. There is no on-chain list of grants by address.
3. **Grant receiver** calls `requestGrantMove(grantId, to)` from the current holding address. Enter the new receiving address in `to`. In the receipt's **Logs**, find the token's `GrantMoveRequested` and compare holder, destination, ID and amount with the request. Read `pendingGrantMove(grantId)` for the live destination. To withdraw consent use `cancelGrantMove(grantId)`.
4. **Foundation Multisig** confirms beneficiary control and segregation, rechecks the live grant and destination, then calls `moveLockedGrant(from, to, grantId)`. Reconcile `LockedGrantMoved`, the new holder and both addresses' totals. A release clears the request for that ID even if rounding frees zero units. Move first and release at the new address, or obtain a new request after a release.
5. **Foundation Multisig** calls `setReleasedBps(holder, grantId, releasedBps)` after listing. Check the ID against the signed allocation and the cumulative target against the schedule. Verify `ReleaseUpdated` and both the individual and combined balances. Continue to execute `enableTransfers()` separately.
6. **Grant receiver** can also send one remaining grant back to the Foundation with `returnLockedGrant(grantId, expectedAmount)`. Use the exact result of `lockedGrantAmount(grantId)` in base units. Using the wallet total can select the wrong amount. A completed return is irreversible.

The Foundation's write signatures are unchanged. The three holder writes, `grants`, `pendingGrantMove`, `GrantMoveRequested` and `PendingGrantMoveCleared` change their ABI. Both events now index the grant ID. `lockedGrantAmount(uint64)` is new. `lockedBalanceOf(address)` remains the total locked across that address and `spendableBalanceOf(address)` still respects the listing gate.

## Measured cost

[CI run 49404593987](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/49404593987) on [1166aebb](https://github.com/AlexJupiter/new-tibet-coin/commit/1166aebb7f4dd07f0e65ba1974b6184dd8a81440) passed 49 tests under each ruleset, including six invariants. Production token coverage was 82/82 lines, 95/95 statements, 28/28 branches and 15/15 functions. Slither 0.11.6 reported zero findings across 102 detectors. This is automated evidence only.

| Size | RC20 | Draft | Change |
| --- | ---: | ---: | ---: |
| Creation code before constructor arguments | 14,205 B | 14,635 B | +430 B (+3.03%) |
| Deployed runtime | 10,903 B | 11,477 B | +574 B (+5.26%) |
| Runtime space remaining under the 24,576-byte limit | 13,673 B | 13,099 B | −574 B |

### One beneficiary in two rounds

The Foundation issues 1,000 investor TIBET and 500 team TIBET to fresh wallets before listing. RC20 uses two addresses. The draft uses one. Both runs start this exercise after an unrelated first grant has initialized the grant counter. The investor release targets are 25%, 50%, 75% and 100%. Team targets advance by 12.5 percentage points through 100%. The totals cover all 14 token calls, excluding deployment, the shared listing transaction and wallet setup.

| Operation | RC20 Osaka | Draft Osaka | Change | RC20 Amsterdam | Draft Amsterdam | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Issue both grants | 178,442 | 232,240 | +53,798 | 547,322 | 791,560 | +244,238 |
| Four investor releases | 136,556 | 164,180 | +27,624 | 141,356 | 201,860 | +60,504 |
| Eight team releases | 273,112 | 334,180 | +61,068 | 282,712 | 405,460 | +122,748 |
| **Total gas** | 588,110 | 730,600 | +142,490 | 971,390 | 1,398,880 | +427,490 |

The draft costs **24.23% more on Osaka and 44.01% more on Amsterdam** in this example. Each live grant needs its own holder field, and the combined lock adds writes to issuance and releases. A full release clears storage, so multiplying one partial release by twelve would overstate the cost.

### Gas per transaction

| Operation | RC20 Osaka | Draft Osaka | Change | RC20 Amsterdam | Draft Amsterdam | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Deploy | 2,607,534 | 2,729,282 | +121,748 | 17,793,690 | 18,678,966 | +885,276 |
| First grant on a fresh token | 106,321 | 150,320 | +43,999 | 371,581 | 591,620 | +220,039 |
| Open transfers | 27,275 | 27,231 | -44 | 28,475 | 28,431 | -44 |
| First 25% release | 34,139 | 42,500 | +8,361 | 35,339 | 50,900 | +15,561 |
| Raise to 50% after move | 34,139 | 42,500 | +8,361 | 35,339 | 50,900 | +15,561 |
| Ordinary transfer to existing balance | 43,464 | 43,328 | -136 | 51,864 | 51,728 | -136 |
| Ordinary transfer to fresh address | 60,564 | 60,428 | -136 | 149,784 | 149,648 | -136 |
| Transfer with one grant | 44,047 | 43,546 | -501 | 52,447 | 51,946 | -501 |
| Request a move | 51,100 | 51,631 | +531 | 133,120 | 133,651 | +531 |
| Cancel a request | 23,571 | 26,554 | +2,983 | 23,657 | 26,044 | +2,387 |
| Move 750 to an empty wallet | 85,915 | 92,455 | +6,540 | 263,923 | 277,663 | +13,740 |
| Return remaining 500 | 43,895 | 47,280 | +3,385 | 52,679 | 71,280 | +18,601 |

| Additional cases only supported in the draft | Osaka gas | Amsterdam gas |
| --- | ---: | ---: |
| Add overlapping grant | 98,919 | 297,759 |
| Transfer with two grants | 43,546 | 51,946 |
| Transfer with 64 grants | 43,546 | 51,946 |
| Release one of 64 | 42,500 | 50,900 |
| Move to existing grant holder | 63,055 | 93,439 |

For the transfer comparison the same sender pays one TIBET to the same existing recipient, with no delegation. The balance floor is one storage read even with 64 grants. The three transfer measurements match exactly on each fork. Each scenario is a specific state transition. Balances, calldata, delegation, storage refunds and batching can all change real costs.

### Measurement conditions

Solidity 0.8.37 targets Cancun with the optimizer enabled for 200 runs. Geth alltools v1.17.8 is pinned by image digest. Its offline `evm t8n` replays signed transactions on synthetic chain 31337 under Osaka and Amsterdam rules. Each call is a separate transaction in the same synthetic block. Release dates are off-chain. Gas comes from successful receipts including intrinsic costs and refunds. A disposable delegated signer with code represents the Foundation and calls the token directly. Actual Safe execution, signature verification, network fees and any staking logic are excluded.

The separate deployment preflight measured **18,678,750** Amsterdam gas against a proposed limit of **23,197,061** (24.19% headroom), above the 15% minimum of 21,480,563 and within the script's 26,000,000 ceiling. Its placeholder Foundation address has more zero bytes than the comparison fixture, accounting for the 216-gas difference. Recheck against the deployment network before signing.

## Security comparison

| Area | RC20 | Experiment and review priority |
| --- | --- | --- |
| Balance floor | One packed record per address. Computes the remaining lock on demand. | Two slots per live grant plus one combined amount per active holder and a separate slot per pending request. A low total could free tokens too early. A high total could block valid spending. Reconcile every write against the sum of individual locks. |
| Rounding | One original basis per wallet. | Compute `amount − floor(amount × releasedBps / 10,000)` separately per ID. Two grants of one base unit at 50% each still lock two units. A move preserves basis and progress. |
| Transactions | A second active grant or a move into a wallet with a grant reverts. | Both now succeed. Duplicate Safe distributions and a valid but wrong ID for the same wallet are real operator errors. Require a unique allocation reference off-chain and independent ID and amount checks. A stale ID cannot target a replacement grant. |
| Holder consent | One request per address. | Requests bind the ID and destination. Replacing, cancelling, moving, returning or releasing one grant leaves all other requests intact. Requests have no timeout. Confirm each one again immediately before execution. |
| Read access and history | Read one record by address. | Reconstruct IDs from indexed events, reconcile against current state and retain the original schedule off-chain. Closed grants are deleted. No on-chain loop over a wallet's history enters a transfer, burn or grant operation. |
| Custody | A minimum balance at an address cannot identify the beneficial owner. | Several grants can now land in one pool. Other depositors' funds could cover a withdrawal. Retain the per-beneficiary destination checks and reject shared pools. No recipient opt-in, staking credit, deposit hook or recovery mechanism is added. |
| Trust and votes | Safe quorum opens transfers and controls manual releases. Delegated votes use full balances. | Same privileges and quorum-loss risk. Moves shift votes with the remaining lock. No fallback schedule or new minting power. |

The accounting rule is `balanceOf(holder) ≥ lockedBalanceOf(holder) = sum of that holder's individually rounded locks`. Distribution adds the full amount to balance and floor. A release decreases the floor by the old lock minus the new lock. Moves shift the same amount of balance and floor between addresses. Returns subtract the selected lock from both. Ordinary transfers and burns check the sender's combined floor after the balance update and revert atomically on a shortfall.

**Staking migration requires cooperation from the current holder.** The example in [MultipleGrants.t.sol](test/MultipleGrants.t.sol) moves one grant from a wallet to a dedicated contract and then to a second contract while leaving another grant behind. The first contract must be able to request the second move itself. Its beneficiary cannot call the token directly on its behalf. This fixture tests control of the grant only. A real vault would also need to credit the beneficiary and allow withdrawals of released funds.

## Reproduce the comparison

Use a full checkout of this branch with Git history, Foundry v1.8.4, Python 3.10+, Docker and Slither 0.11.6. The first build installs the pinned Solidity compiler if needed. The benchmark reads the exact RC20 token source with `git show`, then compiles both variants offline in temporary directories using the same project settings and dependencies.

```sh
git submodule update --init --recursive
forge fmt --check
forge build --sizes
forge test
forge test --hardfork amsterdam
forge coverage --report summary --no-match-coverage "(script|test)/"
slither . --config-file slither.config.json
bash test/deploy-preflight.sh
python3 test/compare-grants.py
```

- [Multi-grant tests](test/MultipleGrants.t.sol) cover two fully locked or partially released rounds, rounding dust, concurrent requests, identical reissues, vault migration and both addresses already holding other grants. [Manual grant tests](test/ManualGrants.t.sol) check all four debit paths at the combined floor.
- [Stateful tests](test/NewTibetCoin.invariant.t.sol) maintain an independent record for each ID. They recompute each floor with ceiling division and check spendability, ownership, live requests, allowances, supply and delegated votes. Expected debit denials are handled explicitly. An unexpected handler revert fails the run.
- [Gas comparison](test/compare-grants.py) verifies transaction inclusion, success, deployed length and equal transfer gas with 1, 2 and 64 active grants. [Deployment preflight](test/deploy-preflight.sh) separately checks the signed creation transaction and byte-for-byte runtime match.

These checks cover the experimental implementation under local and CI conditions. Independent review, receiver-facing ID discovery, revised Safe and Etherscan instructions, and a public rehearsal of overlapping grants are outstanding before any release decision.
