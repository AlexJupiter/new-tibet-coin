# Production approvals and deployment record

Use the [shared deployment walkthrough](README.md#deploy-on-sepolia-or-ethereum-mainnet) for
both networks. Keep a separate record for each deployment attempt and each network. The Sepolia
record gives Cure53 the rehearsed commit, transaction and verification evidence. The Foundation
uses the mainnet record to approve and recognise the production deployment.

## Quarterly candidate rehearsal

Compare the revision with `audit-candidate-v19` at `50c2b34a046ec795c1fe87d454d816c23b3527d9`. Record the full candidate SHA, pinned dependencies, compiler settings, CI and exact creation input. The existing v19 addresses and creation hash identify earlier bytecode. The new schedules require a fresh deployment.

### Deployment status of the single-contract candidate

The quarterly candidate permits a maximum of **26,000,000 total gas** for the single token creation. The helper uses an 850% Forge multiplier and checks the proposed limit against a fresh estimate from the target RPC. It requires at least 15% headroom, rounded up. Run `scripts/deploy.sh --check-only` for the intended chain, Safe and nonce before signing.

The [earlier rehearsal](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/48341130359/job/148435570985) proposed 23,845,856 gas with the v19 multiplier of 800%. A local Amsterdam trace used 20,867,982 gas inside creation alone, which requires at least 23,998,180 gas with headroom before transaction overhead. The branch raises the proposed limit as well as the ceiling for this reason. The [updated Anvil preflight](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/48342201420/job/148439440820) proposed 25,336,222 gas. Its RPC estimated 2,980,832 gas. CI also models a 21,500,000 estimate to exercise the required margin at a higher state-creation cost. The public Sepolia rehearsal is pending.

### Rehearsal steps

1. Check out the candidate SHA with its pinned submodules. Run `forge fmt --check`, `forge build --sizes`, `forge test -vvv`, `slither . --config-file slither.config.json` and the custody-page tests. Run `forge test --match-contract LockSchedulesTest --hardfork amsterdam -vv` for the release examples on the Amsterdam execution model.
2. Follow the network, Safe, signer, nonce, expected-address and fee checks in the v19 walkthrough with the candidate build. Obtain a fresh estimate for the actual creation input. Record the preflight results for the revised build and compare both operators' independently computed creation hashes before signing.
3. After a successful Sepolia deployment, verify the token source, immutable Safe, initial supply and balance, zero activation timestamp and the two `ScheduleAdded` events. Read back `schedules(1)` as `(0,4)` and `schedules(2)` as `(12,8)`.
4. Distribute 1,000 test TIBET with each schedule to separate wallets and send an additional 100 by ordinary transfer to the investor. Verify holder balances, pre-activation restrictions and delegation. Exercise a separate holder's custody request before activation. Test cancellation, Safe decline, destination and request-number matching, and approval.
5. Activate on Sepolia, record the exact block timestamp and verify investor locked/spendable amounts of 750/350 and team amounts of 1,000/0. Exercise ordinary transfers, allowance spends and burns up to the floor. Verify each operation rejects one base unit above the available amount. Approval immediately after activation should transfer 750 and preserve the original principal of 1,000.
6. On a local fork or in the time-controlled Foundry suite, submit before an anniversary and approve at or after it. Check the original UTC time, month ends, leap years, the final rounding remainder, retained unlocked balances and the destination's next release. Real Sepolia block time advances naturally. Record the network or simulation used for each result.

Publish the holder page with the verified candidate address after the rehearsal. Obtain fresh contract review and Foundation approval before production. The Foundation adviser confirms the tax treatment of direct distribution.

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

During [README steps 1–6](README.md#deploy-on-sepolia-or-ethereum-mainnet), keep the following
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

## V19 distribution and irreversible release

Begin production distribution only after the Foundation approves the allocations. Use the
verified token address in the Safe address book. During distribution:

- Only the Safe may transfer or burn tokens.
- Reconcile every recipient and amount against the approved allocation records.
- Test a recipient's attempted transfer and confirm it reverts with `TransfersDisabled()`.
- Treat allowances and permits as live commitments: they become usable immediately upon release.

To release, the Safe must call the token's `enableTransfers()` function with zero ETH. The calldata
is `0xaf35c6c7`. Every signer must verify the token address, zero value, `CALL` operation and calldata.

The release is global and irreversible. Execute it only after allocations are reconciled, exchange
and communications teams are ready, and the Foundation has completed its approval process.

After execution, record the transaction hash, confirm `transfersEnabled()` returns `true`, and test
ordinary holder transfers. Publish the final contract address, verified source, audit report,
deployment transaction, release transaction and operational contacts.
