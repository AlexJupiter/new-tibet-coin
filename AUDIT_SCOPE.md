# Audit scope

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

## Remediation follow-up for audit-candidate-v18

The sections above preserve the original audit submission. Cure53's 4 November 2026 report
identifies commit `85f1f5a56c5907a76e54cfb810743439e0f3bb82` as the reviewed revision. For the
fix review, record the full commit behind `audit-candidate-v18` and review the
[complete remediation diff](https://github.com/AlexJupiter/new-tibet-coin/compare/85f1f5a56c5907a76e54cfb810743439e0f3bb82...audit-candidate-v18).
The candidate is awaiting both the final-build rehearsal and Cure53's follow-up. It does not
establish production approval.

### Current build and review surface

| Component | Current pin or scope |
| --- | --- |
| Forge, Cast and Anvil | Foundry `v1.8.4` |
| Slither | `0.11.6`, Python `3.12` in CI |
| Solidity | `0.8.37+commit.f401782d` |
| Compiler settings and dependency pins | Unchanged from the report's reviewed commit |
| Token source and Solidity unit/invariant tests | Unchanged from the report's reviewed commit |
| Deployment identity guard | `script/DeployNewTibetCoin.s.sol` |
| Fresh gas estimate and nonce checks | `scripts/deploy.sh`, `test/deploy-preflight.sh` |
| Mined receipt and transaction comparisons | `scripts/verify-deployment.sh`, `test/verify-deployment.sh` |
| Operator procedure and evidence | `README.md`, `DEPLOYMENT.md`, `REHEARSAL_HISTORY.md`, `.env.example`, CI |

### Questions for the focused follow-up

- **NTF-01-001** — Review the exact creation input estimated on the target RPC before each
  broadcast, the minimum 15% headroom, and the final gas limit actually approved by the wallet.
  The helper retains the 800% Forge multiplier and a conservative project ceiling of
  16,777,216 total gas. It does not implement fork-specific protocol limits. Review this policy
  against the recorded active fork and the target provider's estimate, including forks whose
  state-gas rules permit a higher total transaction limit.
- **NTF-01-002** — Review the approved chain/deployer/nonce/address binding, latest and pending
  nonce checks, idle-deployer rule, retry procedure and post-mining comparisons. Each operator
  supplies independently approved pre-signing values and uses a separate RPC provider. The
  verifier requires a successful receipt and matching sender, address, chain, nonce, zero ETH
  value, gas limit and creation-input hash. Later verification uses the approved token address.
- **Final signing path** — Review Foundry `v1.8.4` with `--browser --broadcast --slow`, MetaMask
  and the approved hardware wallet, including wallet changes to gas, nonce, fees or creation
  input. Foundry describes browser-wallet signing as early development in its
  [browser-wallet guide](https://www.getfoundry.sh/guides/browser-wallet). CI exercises the
  preflight without broadcasting and the read-only verifier. It does not exercise the final
  wallet request or hardware approval. Cover those in the final-candidate Sepolia rehearsal.
- **Evidence and closure** — Reconcile the historical attempts with the operator records, then
  attach the final candidate's full SHA, passing CI, complete Sepolia run and both independent
  verification summaries. Record Cure53's disposition of the findings and revised procedure
  before Foundation mainnet approval. Send subsequent changes as a separate diff.
