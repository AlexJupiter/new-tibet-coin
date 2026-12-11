# Production approvals and deployment record

Use the [shared deployment walkthrough](WALKTHROUGH.md) for
both networks. Keep a separate record for each deployment attempt and each network. The Sepolia
record gives Cure53 the rehearsed commit, transaction and verification evidence. The Foundation
uses the mainnet record to approve and recognise the production deployment.

## Unlock schedule rehearsal

Compare the revision with `audit-candidate-v19` at `50c2b34a046ec795c1fe87d454d816c23b3527d9`. Record the full candidate SHA, pinned dependencies, compiler settings, CI and exact creation input. This build has 10,534 bytes of runtime and 14,389 bytes of initcode before constructor arguments. The existing v19 addresses and creation hash identify earlier bytecode. The new schedules require a fresh deployment.

### Deployment status of the single-contract candidate

The helper simulates a read-only `SLOTNUM` call at the latest block. On Ethereum mainnet and Sepolia this opcode and state-gas pricing activate together. A recognized pre-activation opcode error selects the Osaka policy. An unrecognized error stops preflight. The helper also checks the approved network, nonce and creation input. [Upgrade specification](https://eips.ethereum.org/EIPS/eip-7773) · [SLOTNUM](https://eips.ethereum.org/EIPS/eip-7843)

| Target rules | Forge multiplier | Maximum proposed gas |
| --- | ---: | ---: |
| Before Amsterdam (Osaka) | 150% | 16,777,216 |
| Amsterdam | 850% | 26,000,000 |

Both require at least 15% above the current target RPC estimate for the exact creation input, rounded up. Run `scripts/deploy.sh --check-only`; record the actual estimate, proposed gas and input hash. The ceiling is an upper bound on a proposal. Record gas used separately from the mined receipt. The fixed-duration candidate awaits a public Sepolia rehearsal with the Foundation signing wallets.

### Holder transfer gas

Isolated Amsterdam traces for a 1 TIBET transfer with no delegation. Figures are gas on the token call, including state gas where applicable. A wallet receipt also includes transaction overhead.

| Sender → recipient | v19 | Candidate | Increase |
| --- | ---: | ---: | ---: |
| Ordinary → existing | 49,580 | 51,964 | 2,384 (4.8%) |
| Ordinary → fresh | 147,500 | 149,884 | 2,384 (1.6%) |
| Investor during vesting → existing | 49,580¹ | 57,460 | 7,880 (15.9%) |
| Matured investor → existing | 49,580¹ | 56,994 | 7,414 (15.0%) |

¹ v19 treats the sender as an ordinary holder. A matured record on the candidate still incurs the schedule lookup and elapsed-time calculation. Run `forge test --hardfork amsterdam --isolate --match-contract HolderGasTest -vvvv` and read the gas beside `NewTibetCoin::transfer`. To reproduce v19, copy only `test/HolderGas.t.sol` into a separate checkout of the tag and add `--match-test testOrdinary`.

### Rehearsal steps

1. Check out the candidate SHA with its pinned submodules. Run `forge fmt --check`, `forge build --sizes`, `forge test -vvv`, and `slither . --config-file slither.config.json`. Run `forge test --match-contract LockSchedulesTest --hardfork amsterdam -vv` for the release examples on the Amsterdam execution model.
2. Follow the network, Safe, signer, nonce, expected-address and fee checks in the shared walkthrough. Obtain a fresh estimate for the actual creation input. Record the preflight results for the revised build and compare both operators' independently computed creation hashes before signing.
3. After a successful Sepolia deployment, verify the token source, immutable Safe, initial supply and balance, zero activation timestamp and the two `ScheduleAdded` events. Read back `schedules(1)` as `(0,7776000,4)` and `schedules(2)` as `(31536000,7776000,8)`.
4. Distribute 1,000 test TIBET with each schedule to separate wallets and send an additional 100 by ordinary transfer to the investor. Verify holder balances, pre-activation restrictions and delegation. Confirm that even a spender approved by the holder cannot transfer or burn tokens before activation.
5. Activate on Sepolia, record the exact block timestamp and verify investor locked/spendable amounts of 750/350 and team amounts of 1,000/0. Exercise ordinary transfers, allowance spends and burns up to the floor. Verify each operation rejects one base unit above the available amount.
6. On a local fork or in the time-controlled Foundry suite, read the locked and spendable balances one second before and at each fixed-duration release. Verify days 0/90/180/270 for investors, days 365 through 995 in 90-day steps for the team, and the final rounding remainder. Real Sepolia block time advances naturally. Also test a future round starting on day 60 with 30-day intervals and a distribution after its first release. Record the network or simulation used for each result.

Obtain fresh contract review and Foundation approval before production. The Foundation adviser confirms the tax treatment of direct distribution.

## Before mainnet

- Obtain Cure53's fix review and resolve outstanding findings. Send subsequent changes to the
  reviewed instructions as a separate diff. Record the report, reviewed commit and any fix review.
- Obtain Foundation approval for the final token name and symbol, Safe, deployer, deployment
  parameters and launch timing. Create a signed or annotated release tag on the approved commit.
  It must resolve to the exact SHA successfully rehearsed on Sepolia. Record the tag, SHA, Sepolia
  transaction and passing CI run.
- Have two representatives verify the canonical mainnet Safe, all five approved owners and the
  3-of-5 threshold. Confirm the official proxy and implementation, modules, guard, fallback
  handler, spending permissions and pending queue. Check hardware-wallet and backup arrangements.
  Save the approvals before broadcasting. The token permanently binds the receiving Safe.

## Deployment record

During [walkthrough steps 1–6](WALKTHROUGH.md), keep the following
values with the Foundation's records. Identify RPC providers by name and omit credentials.

| When | Record |
| --- | --- |
| Before checkout | Network, chain ID, purpose, date, both operators, approved full commit SHA, CI run, and final tag and approvals for mainnet |
| After the build | Clean checkout, submodule SHAs, compiler and Foundry versions, EVM target, optimizer settings, build sizes, tests, Anvil preflight and Slither output |
| Before signing | Verified Safe address, owner list, threshold and settings. Approved chain, deployer, matching latest and pending nonce, precomputed token address, signed-off simulation and agreed maximum fee |
| At the signing prompt | Active network fork or RPC method unavailable, provider, fresh network gas estimate, minimum and proposed gas limits, creation-input hash, and both operators' confirmation of the displayed chain, sender, zero value, nonce, gas limit and fee |
| For every submission | Transaction hash if available, outcome, and resolution of every failed, pending, uncertain or superseded attempt, including the newly approved nonce and address for any retry |
| After mining | Each operator's name, independent RPC provider, chain, successful receipt, sender, contract address and comparison of the mined transaction fields and input hash against the preflight |
| Before recognising the deployment | Etherscan and Sourcify verification links, creation/runtime bytecode results, token metadata, immutable Safe, supply and Safe balance, locked transfer state, and the token address entered in the Safe address book |

Complete the record before distribution or announcement. If an immutable value differs, abandon
that deployment and resolve the discrepancy before a replacement.

## Distribution and irreversible release

1. Each signer compares the approved recipient list with the Safe transaction on the intended chain. Verify the token address, zero ETH, CALL operation, recipient, amount in 18-decimal base units and schedule ID. Decode each inner call in a batch. A plain `transfer` permanently delivers unscheduled tokens. A locked allocation cannot be amended or topped up while active. Use a separate canary address for a trial distribution.
2. Preview each proposed grant against the target RPC. Set `TOKEN_ADDRESS`, `FOUNDATION_SAFE_ADDRESS`, `EXPECTED_CHAIN_ID`, `RECIPIENT`, `AMOUNT` (base units) and `SCHEDULE_ID` in the environment. Compare the simulated calldata and the three printed schedule terms with the approved round. Confirm the amount immediately spendable from the grant, particularly after activation. Repeat at signing if a boundary has passed. The preview uses a local fork and makes no live change.

   ```sh
   forge script script/PreviewAllocation.s.sol --rpc-url "$RPC_URL"
   ```

3. After the receipts confirm, reconcile **every** recipient at the same confirmed block with the approved ledger. Read `allocations(address)(uint32,uint256)` for the ID and principal, `schedules(uint32)(uint32,uint32,uint16)` for the terms, and `balanceOf`, `lockedBalanceOf` and `spendableBalanceOf` for the actual balances. Match the `AllocationDistributed` and `Transfer` events. Before activation, a scheduled holder's locked amount equals the grant and their spendable balance is zero. Include any separate ordinary purchases or transfers in the total balance. Resolve discrepancies before listing.
4. At public listing the Foundation Safe calls `enableTransfers()` on the verified token with zero ETH, CALL, calldata `0xaf35c6c7`. Record the receipt, check `transfersEnabledAt()` against the execution block timestamp, and verify investor and team floors. Existing allowances immediately apply to spendable balances. Publish the verified address, audit and deployment and activation receipts.

## Safe walkthrough for a 365-day release schedule

1. In Safe Wallet, choose **Apps → Transaction Builder** on the deployment network. Paste the approved fixed-duration token address. Load the verified ABI and select `addSchedule`.
2. To release four equal instalments at 365-day intervals, type the following day values and count directly in Safe. The first release is on day 365 from global activation.

   | Safe field | Value |
   | --- | ---: |
   | `daysAfterActivation` | 365 |
   | `daysBetweenReleases` | 365 |
   | `instalments` | 4 |

3. Choose **Add new transaction → Create Batch**. Check the token address, zero ETH and all three decoded values. After execution read the new ID from `ScheduleAdded` and verify the getter. To assign 1,000 TIBET, make a separate `distributeLocked` call with the holder, `1000000000000000000000` base units and that ID. [Distribution checklist](#distribution-and-irreversible-release)

### Sepolia rehearsal with five-minute test months

Use a fresh, unactivated deployment of this revision on Ethereum Sepolia. In **Safe → Apps → Transaction Builder**, open the token and select the same `addSchedule` method used in production. Enter the following **day values** directly, without quotes. One test month represents 30 production days.

| Schedule | `daysAfterActivation` | `daysBetweenReleases` | `instalments` | Expected unlocks from activation |
| --- | ---: | ---: | ---: | --- |
| 30-day round, production | 30 | 30 | 4 | 25% on days 30, 60, 90, 120 |
| Same round, Sepolia | 0.00347222 | 0.00347222 | 4 | 25% at 5, 10, 15, 20 minutes |
| Early investors, production | 0 | 90 | 4 | 25% at listing, then every 90 days |
| Same investor terms, Sepolia | 0 | 0.01041667 | 4 | 25% at listing, then every 15 minutes |
| Founding team, production | 365 | 90 | 8 | 12.5% from day 365, then every 90 days |
| Same team terms, Sepolia | 0.04224537 | 0.01041667 | 8 | 12.5% from 1 h 00 min 50 s, then every 15 minutes |

Read the new ID from `ScheduleAdded`. For the five-minute round, verify `schedules(id)` returns `(300, 300, 4)` in seconds and instalments. Assign the schedule with `distributeLocked` before calling `enableTransfers()`. For a fresh holder with 1,000 TIBET, `spendableBalanceOf` shows zero before five minutes, then 250, 500, 750 and 1,000 TIBET in base units. Read each balance on a block at or after the boundary. All schedules share the time recorded by `transfersEnabledAt()`.

The [earlier Sepolia recording and screenshots](https://github.com/AlexJupiter/new-tibet-coin/blob/a74fe6548404afa4d70f28cf7c4e8a754e676e21/DEPLOYMENT.md#safe-walkthrough-for-a-yearly-release-schedule) document the superseded four-field calendar ABI. Use the three fields above when rehearsing this build.
