# Production approvals and deployment record

The manual candidate's [operator guide](TRANSFER_RESTRICTIONS.md) covers the Safe fields and local rehearsal. Its preflight uses a 16,777,216 gas ceiling before Amsterdam and 26,000,000 on Amsterdam, with a fresh target estimate and at least 15% headroom. The v19 walkthrough and recorded hashes are historical. Rehearse the reviewed manual build separately.

Use the [shared deployment walkthrough](README.md#deploy-on-sepolia-or-ethereum-mainnet) for
both networks. Keep a separate record for each deployment attempt and each network. The Sepolia
record gives Cure53 the rehearsed commit, transaction and verification evidence. The Foundation
uses the mainnet record to approve and recognise the production deployment.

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
- Rehearse signer replacement while quorum remains and test the agreed recovery procedure on a test Safe. Record how the Foundation will maintain signing access throughout the schedule. If quorum becomes unrecoverable, outstanding grants can remain locked indefinitely. Signers can also release early or omit a holder.
- Run `scripts/deploy.sh --check-only` with the intended provider and approved deployment inputs before signing. If the gas probe cannot identify the network rules, stop and verify the provider response. Never guess a gas ceiling.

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

## Distribution and irreversible release

Begin production distribution only after the Foundation approves the allocations. Use the
verified token address in the Safe address book. During distribution:

- Only the Safe may transfer or burn its own tokens before listing. The manual candidate also permits [holder-approved grant moves](TRANSFER_RESTRICTIONS.md#move-a-locked-grant) by the Safe and [voluntary returns](TRANSFER_RESTRICTIONS.md#return-a-grant-to-the-foundation-safe) by holders to that same Safe.
- Reconcile every recipient and amount against the approved allocation records.
- Test a recipient's attempted transfer and confirm it reverts with `TransfersDisabled()`.
- Reconcile pending destination requests with holders. ERC-20 allowances and permits are independent of grant moves. Ordinary spends remain subject to the listing gate and locked balance.

Call `enableTransfers()` in a standalone Safe transaction with zero ETH. The calldata
is `0xaf35c6c7`. Every signer must verify the token address, zero value, `CALL` operation and calldata.

The release is global and irreversible. Execute it only after allocations are reconciled, exchange
and communications teams are ready, and the Foundation has completed its approval process.

After execution, record the transaction hash, confirm `transfersEnabled()` returns `true`, and test
ordinary holder transfers. Immediately execute the [first investor releases](TRANSFER_RESTRICTIONS.md#foundation-signing-timetable) separately. Unrestricted balances can already move during this interval. Reconcile the roster and confirm all due releases before opening Foundation-controlled liquidity or trading. Publish the final contract address, verified source, audit report,
deployment transaction, release transaction and operational contacts.
