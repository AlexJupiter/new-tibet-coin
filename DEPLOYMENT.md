# Production approvals and deployment record

Use the [shared deployment walkthrough](WALKTHROUGH.md) for
both networks. Keep a separate record for each deployment attempt and each network. The Sepolia
record gives Cure53 the rehearsed commit, transaction and verification evidence. The Foundation
uses the mainnet record to approve and recognise the production deployment.

## Unlock schedule rehearsal

Compare the revision with `audit-candidate-v19` at `50c2b34a046ec795c1fe87d454d816c23b3527d9`. Record the full candidate SHA, pinned dependencies, compiler settings, CI and exact creation input. This build has 10,603 bytes of runtime and 15,065 bytes of initcode before constructor arguments. The existing v19 addresses and creation hash identify earlier bytecode. The new schedules require a fresh deployment.

### Deployment status of the single-contract candidate

The helper simulates a read-only `SLOTNUM` call at the latest block. On Ethereum mainnet and Sepolia this opcode and state-gas pricing activate together. A recognized pre-activation opcode error selects the Osaka policy. An unrecognized error stops preflight. The helper also checks the approved network, nonce and creation input. [Upgrade specification](https://eips.ethereum.org/EIPS/eip-7773) · [SLOTNUM](https://eips.ethereum.org/EIPS/eip-7843)

| Target rules | Forge multiplier | Maximum proposed gas |
| --- | ---: | ---: |
| Before Amsterdam (Osaka) | 150% | 16,777,216 |
| Amsterdam | 850% | 26,000,000 |

Both require at least 15% above the current target RPC estimate for the exact creation input, rounded up. Run `scripts/deploy.sh --check-only`; record the actual estimate, proposed gas and input hash. The ceiling is an upper bound on a proposal. Record gas used separately from the mined receipt. The public Sepolia rehearsal for this candidate is pending.

### Holder transfer gas

Isolated Amsterdam traces for a 1 TIBET transfer with no delegation. Figures are gas on the token call, including state gas where applicable. A wallet receipt also includes transaction overhead.

| Sender → recipient | v19 | Candidate | Increase |
| --- | ---: | ---: | ---: |
| Ordinary → existing | 49,580 | 51,964 | 2,384 (4.8%) |
| Ordinary → fresh | 147,500 | 149,884 | 2,384 (1.6%) |
| Investor during vesting → existing | 49,580¹ | 62,132 | 12,552 (25.3%) |
| Matured investor → existing | 49,580¹ | 61,666 | 12,086 (24.4%) |

¹ v19 treats the sender as an ordinary holder. A matured record on the candidate still incurs the schedule lookup and calendar calculation. Run `forge test --hardfork amsterdam --isolate --match-contract HolderGasTest -vvvv` and read the gas beside `NewTibetCoin::transfer`. To reproduce v19, copy only `test/HolderGas.t.sol` into a separate checkout of the tag and add `--match-test testOrdinary`.

### Rehearsal steps

1. Check out the candidate SHA with its pinned submodules. Run `forge fmt --check`, `forge build --sizes`, `forge test -vvv`, and `slither . --config-file slither.config.json`. Run `forge test --match-contract LockSchedulesTest --hardfork amsterdam -vv` for the release examples on the Amsterdam execution model.
2. Follow the network, Safe, signer, nonce, expected-address and fee checks in the shared walkthrough. Obtain a fresh estimate for the actual creation input. Record the preflight results for the revised build and compare both operators' independently computed creation hashes before signing.
3. After a successful Sepolia deployment, verify the token source, immutable Safe, initial supply and balance, zero activation timestamp and the two `ScheduleAdded` events. Read back `schedules(1)` as `(0,4,0,3)` and `schedules(2)` as `(12,8,0,3)`.
4. Distribute 1,000 test TIBET with each schedule to separate wallets and send an additional 100 by ordinary transfer to the investor. Verify holder balances, pre-activation restrictions and delegation. Confirm that even a spender approved by the holder cannot transfer or burn tokens before activation.
5. Activate on Sepolia, record the exact block timestamp and verify investor locked/spendable amounts of 750/350 and team amounts of 1,000/0. Exercise ordinary transfers, allowance spends and burns up to the floor. Verify each operation rejects one base unit above the available amount.
6. On a local fork or in the time-controlled Foundry suite, read the locked and spendable balances one second before and at each quarterly anniversary. Verify the original UTC time, month ends, leap years and release of the final rounding remainder. Real Sepolia block time advances naturally. Also test a future monthly round with a 60-day shift and a distribution after its first release. Record the network or simulation used for each result.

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
2. Preview each proposed grant against the target RPC. Set `TOKEN_ADDRESS`, `FOUNDATION_SAFE_ADDRESS`, `EXPECTED_CHAIN_ID`, `RECIPIENT`, `AMOUNT` (base units) and `SCHEDULE_ID` in the environment. Compare the simulated calldata and all four printed schedule terms with the approved round. Confirm the amount immediately spendable from the grant, particularly after activation. Repeat at signing if a boundary has passed. The preview uses a local fork and makes no live change.

   ```sh
   forge script script/PreviewAllocation.s.sol --rpc-url "$RPC_URL"
   ```

3. After the receipts confirm, reconcile **every** recipient at the same confirmed block with the approved ledger. Read `allocations(address)(uint32,uint256)` for the ID and principal, `schedules(uint32)(uint16,uint16,uint16,uint16)` for the terms, and `balanceOf`, `lockedBalanceOf` and `spendableBalanceOf` for the actual balances. Match the `AllocationDistributed` and `Transfer` events. Before activation, a scheduled holder's locked amount equals the grant and their spendable balance is zero. Include any separate ordinary purchases or transfers in the total balance. Resolve discrepancies before listing.
4. At public listing the Foundation Safe calls `enableTransfers()` on the verified token with zero ETH, CALL, calldata `0xaf35c6c7`. Record the receipt, check `transfersEnabledAt()` against the execution block timestamp, and verify investor and team floors. Existing allowances immediately apply to spendable balances. Publish the verified address, audit and deployment and activation receipts.

## Safe walkthrough for a yearly release schedule

This example publishes four yearly releases and assigns 1,000 TIBET to one wallet. With activation on 31 January 2027, 250 TIBET becomes spendable on 31 January in each of 2028, 2029, 2030 and 2031, at the activation time in UTC.

**1. Open Transaction Builder.** In [Safe Wallet](https://app.safe.global/), select the Foundation Safe and the network where the revised TIBET contract was deployed. Choose **Home → Build transaction** in the workspace, or open **Apps → Transaction Builder** from the Safe account. The screenshots show Safe’s demo account. [Safe’s illustrated guide](https://help.safe.global/articles/4180673514-transaction-builder)

![Safe Workspace home with the Build transaction button beside Swap](docs/images/safe-build-transaction.png)

**2. Enter the annual terms.** Paste the verified **TIBET token contract address** into **Enter Address or ENS Name**. Leave **Custom data** off. If the functions do not load, paste the contract ABI from its verified explorer page into **Enter ABI**. Select the `addSchedule` method that shows **four fields**. The two-field version creates quarterly releases.

![Safe Transaction Builder showing the contract address and ABI fields](docs/images/safe-transaction-builder.png)

| Field, in Safe’s display order | Enter | Meaning |
| --- | ---: | --- |
| `firstUnlockMonths` | `12` | Wait 12 calendar months for the first release. |
| `instalments` | `4` | Release the grant in four equal shares. |
| `startOffsetDays` | `0` | Count from the activation timestamp with zero extra days. |
| `intervalMonths` | `12` | Wait 12 calendar months between releases. |

**3. Publish and record the ID.** Choose **Add new transaction → Create Batch**. Review the single call to the verified token with **0 ETH** and the arguments **12, 4, 0, 12**. The token call’s data begins with `0x1a93e431`. Choose **Send Batch**, collect the required owner confirmations in **Transactions → Queue**, and execute. In the successful transaction receipt, read `scheduleId` from the token’s `ScheduleAdded` event. Publishing the terms moves no tokens.

**4. Assign the grant.** Build a separate **0 ETH** call to the same token. Choose `distributeLocked`, enter the holder’s wallet as `recipient`, enter `1000000000000000000000` as `amount` (1,000 TIBET in base units), and use the emitted ID as `scheduleId`. Preview the grant, review and execute through the Safe, then check `allocations(recipient)` for that ID and amount. [Distribution checklist](#distribution-and-irreversible-release)

At public listing, the Foundation executes `enableTransfers()` once for all rounds. Publishing a round later still uses that original activation time. Each anniversary releases automatically.
