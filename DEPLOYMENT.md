# Production approvals and deployment record

> [!WARNING]
> This guide covers RC20. For the experimental branch use the [multi-grant comparison and local tests](MULTIPLE_GRANTS.md).

The manual candidate's [operator guide](TRANSFER_RESTRICTIONS.md) covers the Safe fields and local rehearsal. Its preflight uses a 16,777,216 gas ceiling before Amsterdam and 26,000,000 on Amsterdam, with a fresh target estimate and at least 15% headroom. The v19 audit and earlier public rehearsals do not cover this candidate.

Use the [v20 walkthrough](README.md#deploy-on-sepolia-or-ethereum-mainnet) for the pinned build, network checks and signing instructions. Record the commit behind `audit-candidate-v20` and the passing CI run for that exact SHA. Keep separate Sepolia and mainnet records.

### What CI verifies

Run `test/deploy-preflight.sh` with Foundry, jq and Docker. CI checks that the preflight leaves the nonce and predicted address untouched, then mines a contract creation on each disposable Anvil chain. It verifies the preflight input hash and gas limit, receipt, expected address, deployed code, nonce and closed transfer gate. Only the built-in local account signs. The network IDs model Sepolia and mainnet on loopback.

Anvil 1.8.4 can underestimate Amsterdam state gas. Its optional total transaction cap is enabled only for Osaka. CI independently replays the signed Amsterdam creation offline with pinned Geth, compares runtime code and checks both the code deposit cost and 15% headroom over receipt gas. The Safe and empty system queues are test stubs. This checks the creation transaction only.

On **public Sepolia**, follow the [token and grant exercises](README.md#sepolia-only-token-exercises) with the intended provider and signing device. Rehearse the exact candidate, verify the signed fields and receipt against the live estimate and approved input hash, and check the actual Safe and token state. Rehearse distribution, standalone listing, release, move, cancellation and return before mainnet. Include the [stale transaction drill](#resolve-a-stale-safe-transaction) with a test Safe.

## Before mainnet

- Obtain independent review of the manual grant candidate and resolve outstanding findings. Send subsequent changes to the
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
| After the build | Clean checkout, submodule SHAs, compiler and Foundry versions, EVM target, optimizer settings, build sizes, tests, Anvil creation receipts, Geth replay gas and Slither output |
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
- Apply the [destination checks](TRANSFER_RESTRICTIONS.md#verify-the-destination) to every allocation and move. Confirm proof of control, beneficiary and segregation independently. Reject exchange deposits, shared wallets and ordinary pools. The Safe cannot [recover a mistaken distribution](TRANSFER_RESTRICTIONS.md#if-a-grant-goes-to-the-wrong-address) on its own.
- Reconcile each amount and recipient with the approved allocation. Record the grant ID from `GrantDistributed` and compare all three fields of `grants(holder)`. A replacement always gets a new ID.
- Test a recipient's attempted transfer and confirm it reverts with `TransfersDisabled()`.
- Reconcile pending destination requests with holders. If a move and release are both ready, [move first and release at the new address](TRANSFER_RESTRICTIONS.md#move-a-locked-grant) using the same grant ID. ERC-20 allowances and permits are independent of grant moves. Ordinary spends remain subject to the listing gate and locked balance.

Call `enableTransfers()` in a standalone Safe transaction with zero ETH. The calldata
is `0xaf35c6c7`. Every signer must verify the token address, zero value, `CALL` operation and calldata.

Opening transfers is global and irreversible. Grant locks are unchanged. Execute it only after allocations are reconciled, exchange
and communications teams are ready, and the Foundation has completed its approval process.

After execution, record the transaction hash, confirm `transfersEnabled()` returns `true`, and test
ordinary holder transfers. Immediately execute the [first investor releases](TRANSFER_RESTRICTIONS.md#foundation-signing-timetable) separately. Unrestricted balances can already move during this interval. Reconcile the roster and confirm all due releases before opening Foundation-controlled liquidity or trading. Publish the final contract address, verified source, audit report,
deployment transaction, release transaction and operational contacts.

### Verify Safe transactions

1. **Direct calls.** Verify chain, Safe address, nonce, token target, `CALL`, 0 ETH and decoded calldata against the approved roster. The standalone listing transaction must contain only `0xaf35c6c7`. A separate release uses `setReleasedBps(address,uint64,uint16)` (`0x3f63fc96`). Confirm current holder, grant ID, current and target cumulative basis points, and due date. A standalone move uses `moveLockedGrant(address,address,uint64)` (`0x0bf69ac6`). Verify the source, live requested destination and original grant ID against the signed roster. Discard old two-input move proposals.
2. **Batches.** For distributions or small later release batches, verify the outer 0 ETH `DELEGATECALL` to the independently verified Safe MultiSend or MultiSendCallOnly deployment for this chain and Safe version. Decode `multiSend(bytes)` and check the count and order. Every inner operation must be a 0 ETH `CALL` to the verified token. Check each selector and all arguments. Reject unexpected calls, nesting, delegates and trailing data. Keep moves separate because holders can cancel or replace requests.
3. **Before execution.** Compare the decoded transaction and Safe transaction hash independently, simulate, then recheck the live records. A stale entry reverts the whole batch. Follow the [stale transaction procedure](#resolve-a-stale-safe-transaction). Never swap in a new grant ID without reconciling the allocation.
4. **After execution.** Confirm Safe execution success, token events and resulting readbacks. Reconcile the indexed `grantId` in `LockedGrantMoved` or `LockedGrantReturned` against the pre-execution record. A mined outer transaction alone does not establish that the inner calls succeeded.

### Resolve a stale Safe transaction

A holder can return a grant while its release awaits signatures. If that release is next in the Safe queue, later transactions may have to wait. **Keep a signing quorum available on listing day.** Rehearse this procedure on Sepolia. Avoid pre-signing blanket cancellations.

1. **Pause and check.** Tell signers to stop signing or executing the stale proposal. Record the chain, Safe address, Safe transaction hash and proposed Safe nonce. Check the current on-chain `nonce()` of the Safe, any receipt and Safe execution events, and the live grant. A failed token call alone does not tell you whether the Safe used that nonce.
2. **Compare nonces.** If the Safe nonce has passed the proposal, check which transaction executed and reconcile the token events and balances. Do not retry a completed release. If one is still due, prepare it afresh against the current roster at an available nonce. If the proposal is ahead of the current nonce, flag it and resolve earlier entries in order. If the nonces match and the proposal is stale, proceed to step 3.
3. **Cancel or replace at the same Safe nonce.** If the call is no longer needed, open the stale transaction in Safe, select **Reject** and choose on-chain cancellation. For a corrected instruction, verify the approved roster and live state, then propose the corrected call at that same nonce. [Deleting a queue entry](https://help.safe.global/articles/3608612277-reject-and-delete-transactions) leaves existing signatures valid.
4. **Execute and verify.** Independently check the new proposal, simulate it, collect the required Safe signatures and execute. Until the nonce is consumed, the original may still execute. Confirm which Safe transaction hash succeeded, check that the nonce advanced and verify the expected token state. If the result is unclear, stop and reconcile before proceeding.
5. **Resume in order.** Record the outcome, update the roster and recheck each remaining proposal before execution. Keep Foundation-controlled trading and liquidity on hold until all due releases are confirmed.

**Sepolia drill.** After enabling transfers on the test token, queue releases for two different test holders at consecutive Safe nonces. Have the first holder return the grant before execution. Cancel the first proposal on-chain, verify the returned grant stayed cleared, then execute the second release and confirm its grant ID, percentage and balances. Record both Safe nonces and the transaction hashes.
