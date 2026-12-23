# Audit scope

[← README](README.md) · [Grant review](#manual-per-holder-candidate) · [Frozen audit baseline](#frozen-version) · [Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf)

## Manual per-holder candidate

**Reviewed baseline [`audit-candidate-v20`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v20) at [`debb3ae0`](https://github.com/AlexJupiter/new-tibet-coin/commit/debb3ae09dc0dbcffedd094cfa39c426ad904799).** RC20 uses manual releases and allows one active lock per address. The experiments with [automatic schedules (#40)](https://github.com/AlexJupiter/new-tibet-coin/pull/40) and [multiple active grants per address (#44)](https://github.com/AlexJupiter/new-tibet-coin/pull/44) are outside this review.

### Focused fix review

Cure53 reviewed RC20 on **17 December 2026**. The [Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf) confirms that RC25 addressed NTF-01-003 and NTF-01-004 on **21 December 2026**. The [2 December report](audits/NTF-01-report.v2.pdf) covers the RC19 fixes for NTF-01-001 and NTF-01-002.

**Deployed revision** · [`audit-candidate-v25`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v25) · [`6f7087ca`](https://github.com/AlexJupiter/new-tibet-coin/commit/6f7087ca759bc3851c664293161caed4901a6b85) · [Deployment records](docs/HISTORY.md#rc25-deployments) · [RC25 test results (PDF)](audits/New-Tibet-Coin-RC25-Tests.pdf)

**Production changes since RC20** are confined to [NewTibetCoin.sol](src/NewTibetCoin.sol) and [deploy.sh](scripts/deploy.sh). The Solidity deployment script, compiler settings and dependency pins are unchanged.

```sh
git diff audit-candidate-v20 audit-candidate-v25 -- src script scripts
```

| Scope | What to verify |
| --- | --- |
| NTF-01-003 · Grant moves | Check the locked amount and request ID independently. Repeating a request after release, cancellation or replacement must never revive an old approval, even when rounding leaves the same amount. |
| NTF-01-004 · Deployment | Review the browser alternative in the final report under NTF-01-004. One simulation per invocation. The signing run passes its checked creation input, chain, approved gas limit and nonce to `cast send --browser --create`. |
| Other Cure53 recommendations | Check the clearing event precedes a replacement request, both shell and simulation validate `EXPECTED_TOKEN_ADDRESS` and [Safe batches](docs/FOUNDATION.md#verify-safe-transactions) use only `MultiSendCallOnly`. |
| Additional safeguards | A return targets one grant ID and amount. Both preflights validate the compiled token and encoded Safe against the simulation and the pinned hash. The solo Safe is restricted to Sepolia. |
| RC25 · Wallet review | [PR #50](https://github.com/AlexJupiter/new-tibet-coin/pull/50) replaces direct device signing. MetaMask controls the final account, fees, nonce, gas and submission. The script cannot inspect signed bytes or recheck the network between signature and broadcast. Verify the RPC, wallet prompt and two independent receipt checks in [steps 4–5](docs/DEPLOYMENT.md#step-4). |

[PR #46](https://github.com/AlexJupiter/new-tibet-coin/pull/46) introduced the fixes in RC21. [RC22 and RC23](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v21...audit-candidate-v23) changed documentation only. [RC24](https://github.com/AlexJupiter/new-tibet-coin/pull/49) combined trace review and preflight. The token contract is unchanged since RC21.

### Reproduce the checks

In a fresh clone, compare the RC25 tag with the deployed commit. The annotated tag has a separate object ID.

```sh
REVIEW_SHA=6f7087ca759bc3851c664293161caed4901a6b85
git checkout --detach 'refs/tags/audit-candidate-v25^{tag}' || exit 1
test "$(git rev-parse HEAD)" = "$REVIEW_SHA" || exit 1
git submodule update --init --recursive || exit 1
git submodule status --recursive
git diff audit-candidate-v20 HEAD -- test
git diff audit-candidate-v20 HEAD -- '*.md' .env.example
```

1. **Dependencies.** Check all five revisions against [step 1a](docs/DEPLOYMENT.md#1-check-out-the-recorded-revision-and-test-it). Stop on any difference. Missing submodules prevented Cure53 from running Foundry and Slither during the RC20 review.
2. **Regression tests.** Run [both Foundry suites and Slither](docs/SETUP.md#build-and-test). Check [stale requests and returns](test/ManualGrants.t.sol), [grant invariants](test/NewTibetCoin.invariant.t.sol), [browser request checks](test/deploy-signing.sh) and [Anvil and Geth](test/deploy-preflight.sh). Check mismatched creation data, stale nonces, the 15% gas boundary and rejection without retry.
3. **Operator instructions.** Review [steps 3 and 4](docs/DEPLOYMENT.md#step-3) separately. Rehearse the exact commit on public Sepolia with the intended MetaMask version, Trezor and provider. Verify [the Safe and all owners](docs/DEPLOYMENT.md#step-2b). Solo practice uses the 2-of-3 test Safe. Formal Sepolia and mainnet use the existing 3-of-5 Foundation Safe. Record the commit, rehearsal evidence and independent review before mainnet approval.

### Grant model and wider checks

For context beyond the RC20 fix review, see the [per-holder grant model](docs/GRANTS.md) and [v19 contract](https://github.com/AlexJupiter/new-tibet-coin/blob/audit-candidate-v19/src/NewTibetCoin.sol). Verify that the one-way listing switch preserves all grant locks. Check fully frozen Safe-funded grants, separate per-grant increases up to 10,000 basis points, cumulative rounding and the floor on transfers, allowance spends and burns. Check independent balances, reuse after full release, and fork-specific deployment margins. Dates and participant lists are off-chain. A Safe quorum can advance any holder to 100% early or omit a holder entirely.

Review the movement and return paths against `test/ManualGrants.t.sol`, `test/NewTibetCoin.t.sol` and `test/NewTibetCoin.invariant.t.sol`.

- Check `setReleasedBps(holder, grantId, releasedBps)` against the current nonzero ID. Verify fresh IDs on every distribution, including after return or full release, and continuity on a move. A queued release for an old allocation must revert even if the new amount and percentage match. Check the indexed IDs on `GrantDistributed`, `ReleaseUpdated`, `LockedGrantMoved` and `LockedGrantReturned` against the original allocation.
- A holder with a positive lock can request a specific eligible destination, replace it or cancel. Only the Safe can accept the current destination with `moveLockedGrant(from, to, grantId, expectedLockedAmount, requestId)`. A zero or stale ID must revert without consuming a fresh request, even for identical wallets and amounts after reissue. Recheck eligibility at execution. No ERC-20 allowance or permit can authorise a move. Requests, moves and returns leave ordinary allowances untouched.
- A move, return or increase in cumulative basis points clears any pending request. Include rounding cases where the locked balance stays the same, a full release, address reuse and intervening transactions. Check the request and clearing events against state.
- Only `moveLockedGrant` and `returnLockedGrant(grantId, expectedAmount)` permit pre-listing holder debits. Both call the inherited `_update` directly. Verify unchanged supply, delegated votes, checkpoints and unrelated balances. A move carries the ID, original amount and release history to the new address, leaving no source grant.
- Only the holder can return the full current positive lock to the immutable Foundation Safe. Check both the nonzero ID and the exact amount. Reject zero, partial, stale and repeated returns. The Safe receives an unrestricted balance. A reissue starts a new grant with its own release basis. Control follows the current grant address. A recipient authorised by the original holder can subsequently return the lock.
- The floor is per address. The contract cannot establish beneficial ownership, require recipient acceptance or protect pooled deposits. Review [destination verification](docs/FOUNDATION.md#verify-the-destination) for distributions and moves. Assess third-party withdrawal accounting and full-balance sweep behaviour separately.
- Check the [deployment tests](test/deploy-preflight.sh) against the exact creation input and proposed limit. Review the Anvil receipts, independent Amsterdam Geth replay, runtime equality and gas headroom. Test stubs do not validate hardware signing, live RPC rules or the production Safe.
- Check the standalone listing transaction and subsequent releases against the live roster. A returned grant can invalidate a queued release. Review Safe quorum, signer replacement and recovery arrangements over the whole schedule.

Cure53 verified the WP1 fixes on v19. The WP2 findings on v20 still need a fix review. The remaining sections record the historical audit scope and assumptions.

## Frozen version

The frozen code and build baseline is the annotated Git tag `audit-candidate-v10`,
resolved to commit `16a9d2ad5356351acf1ccbf2ad35c9ece15c9679`.

For the audit starting 26 October 2026, review `README.md` and `DEPLOYMENT.md` from
commit `f9d6f54c7b8fcb5bbac0cd1a29cccd7d91638ad4` as the deployment and verification
instructions accompanying that code baseline. These pinned documentation versions supersede
the corresponding files in the frozen tag for this audit. All other in-scope files remain at
the frozen code commit.

The documentation commit is 11 commits ahead of the code baseline. The complete comparison
changes only `README.md` and `DEPLOYMENT.md`: no Solidity source, deployment script, tests,
compiler configuration or dependency pins changed. The auditor and Foundation should record
both exact commits before work begins; a moving branch name is not a sufficient scope identifier.

### Documentation changes requiring review

- Deployment commands add `--gas-estimate-multiplier 800` (800% of the local estimate)
  to accommodate newer network state-creation gas costs while retaining the Cancun build target.
  Review the gas assumptions, documented rehearsal figures and 16,777,216 transaction gas-limit
  stop condition for the intended networks; these are documentation claims to assess, not an
  assertion of auditor approval.
- The runbooks remove deployer-nonce recording, contract-address precomputation and the
  corresponding expected-address comparison. Review this operational change alongside the
  retained network, Safe, deployer, fee, bytecode and deployed-state checks.
- Verification instructions explicitly distinguish the Foundation Safe constructor argument
  from the deployed token address. They sequence Etherscan verification, Sourcify
  `exact_match`, and creation/runtime bytecode verification, with stop conditions and
  guidance for `Contract source code not verified`.
- The README records the existing tag and its resolved commit. Its description of that tag as
  an "approved immutable release tag" identifies the candidate only; it does not establish
  audit approval or production readiness. Production release remains conditional on the audit,
  any required fix review, and approval of the final release.

Use the frozen tag to build and review the code, and the pinned documentation revision above
to assess the operational instructions. Do not silently substitute later `main` documentation.
Any subsequent changes to these instructions should be supplied to the auditor as a separate diff.

No Solidity, dependency, compiler or deployment change should be treated as covered unless the
auditor reviews the resulting diff. Audit fixes should be committed separately and submitted for
fix review before a final release tag is created.

| Build property | Audit candidate |
| --- | --- |
| Solidity | `0.8.37` |
| EVM version | `cancun` |
| Optimizer | Enabled, 200 runs |
| Via IR | Disabled |
| OpenZeppelin Contracts | `v5.6.0` (`56a3de2cea907c9a500d32e70c275f68393b7ba6`) |
| forge-std | `v1.11.0` (`8e40513d678f392f398620b3ef2b418648b33e89`) |
| Foundry | `v1.5.1` |

The release-candidate symbol is `TIBET`. The Sepolia rehearsal and production deployment must use
the exact same approved release tag, source code, compiler settings, dependencies and deployment
script. There is no separate Sepolia contract variant. Only network-specific deployment inputs may
differ: RPC URL, expected chain ID, Foundation Safe address and deployer address. Record those
inputs and the resulting deployment addresses for both networks.

## In scope

### Deployed and deployment-critical code

- `src/NewTibetCoin.sol`
- `script/DeployNewTibetCoin.s.sol`
- `foundry.toml`, `remappings.txt` and the pinned Git submodules
- The inherited OpenZeppelin v5.6.0 behavior used by `ERC20`, `ERC20Burnable`, `ERC20Permit`,
  `ERC20Votes` and `Nonces`
- Constructor parameters and the production process in `DEPLOYMENT.md`

### Supporting assurance material

- `test/NewTibetCoin.t.sol`
- `test/NewTibetCoin.invariant.t.sol`
- `.github/workflows/ci.yml`
- `slither.config.json`
- `README.md` and `TRANSFER_RESTRICTIONS.md`

## Intended behavior and security properties

1. Exactly 13,000,000,000 tokens are minted once to the constructor-supplied Foundation Safe.
2. The Foundation Safe parameter must contain deployed contract code. Operational checks must
   separately confirm that it is the intended official Safe with the approved configuration.
3. No external mint function, proxy or post-deployment supply expansion exists.
4. Before release, only the Foundation Safe can be the source of a balance reduction. The Safe
   can transfer or burn its own tokens during this phase.
5. Before release, every other holder is blocked from `transfer`, `transferFrom`, `burn` and
   `burnFrom`, including zero-value transfers.
6. Approvals, EIP-2612 permits and vote delegation are allowed while transfers are disabled, but
   neither approvals nor permits can bypass the balance-reduction restriction. Existing allowances
   become usable immediately after release.
7. Only the Foundation Safe can call `enableTransfers()`.
8. Release is global, irreversible and cannot be repeated or paused.
9. After release, standard ERC-20 transfer and burn behavior applies to every holder.
10. The Safe cannot mint, confiscate, rebase, tax, blacklist, pause or reverse release.
11. ERC20Votes voting units and checkpoints must track distributions, transfers and burns.
12. `totalSupply()` can only remain constant or decrease through burning; it can never exceed
    `INITIAL_SUPPLY`.

## Priority review questions

- Can any allowance, permit, voting, burn or inherited OpenZeppelin path bypass the pre-release
  restriction?
- Does the `_update` override compose correctly with both `ERC20` and `ERC20Votes`?
- Can any caller other than the exact immutable Foundation Safe release transfers?
- Can the released state ever return to the locked state?
- Are the constructor validation and deployment checks sufficient to prevent an incorrect treasury
  or non-Safe contract from receiving the complete supply?
- Do the compiler settings, dependency pins and deployment procedure reproduce the reviewed
  bytecode?

## Trust assumptions

- The Foundation Safe's implementation, threshold, owners, modules, guards, fallback handler and
  operational security are reviewed separately.
- The Foundation accepts that its address cannot be replaced in this immutable token.
- The Foundation chooses recipients, amounts and the release time through its Safe process.
- Signers verify the destination, calldata and chain before approving the irreversible release.

## Out of scope

- Individual vesting schedules or recipient-specific locks
- Additional distributor addresses or administrator migration
- The Safe implementation and signer/key security, except for validating the token integration and
  documented deployment assumptions
- Allocation calculations and off-chain recipient data
- Sale, ICO, vesting-provider, staking, rewards, UBI, payment, bridge and wrapped-token contracts
- Front ends, exchange integrations, market design and legal or compliance analysis
- Superseded Sepolia test deployments

Any future contract that holds, sells, vests, stakes, bridges or wraps this token requires its own
security review; this audit scope does not extend automatically to those systems.

## Remediation follow-up

**Historical RC19 instructions.** For RC25 use the [focused fix review](#focused-fix-review) above.

Cure53's 4 November 2026 report identifies reviewed commit
`85f1f5a56c5907a76e54cfb810743439e0f3bb82`. Submit the full SHA behind `audit-candidate-v19`
and [the remediation diff](https://github.com/AlexJupiter/new-tibet-coin/compare/85f1f5a56c5907a76e54cfb810743439e0f3bb82...audit-candidate-v19)
for the focused fix review. The original submission above remains historical.

Token source, compiler settings, dependency pins and Solidity tests are unchanged. The current
Foundry pin is **v1.8.4** and Slither is **0.11.6**. Review the gas/nonce/address fixes and the
`--browser --broadcast --slow` hardware-wallet path in the existing deployment helper and README.
The 16,777,216 total-gas ceiling is a conservative project policy. CI covers the preflight, while
the final wallet approval requires a Sepolia rehearsal of this exact candidate. Record that
rehearsal and Cure53's follow-up before Foundation mainnet approval.
