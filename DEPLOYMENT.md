# Production approvals and deployment record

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
| After mining | Each operator's name, independent RPC provider and complete `Deployment verification passed.` summary from README step 5, comparing the successful receipt and mined fields/input hash with the approved pre-signing values |
| Before recognising the deployment | Etherscan and Sourcify verification links, creation/runtime bytecode results, token metadata, immutable Safe, supply and Safe balance, locked transfer state, and the token address entered in the Safe address book |

Complete the record before distribution or announcement. If an immutable value differs, abandon
that deployment and resolve the discrepancy before a replacement.

The verifier prompts for values from the deployment note and needs no variables from the signing
session. Retain the original pre-signing record alongside both operators' verification summaries.
Add every attempted deployment, including failures, to [the attempt history](REHEARSAL_HISTORY.md).
An on-chain reconstruction can recover transaction facts but cannot establish a missing approval
or identify the operator's checked-out commit.

## Distribution and irreversible release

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
