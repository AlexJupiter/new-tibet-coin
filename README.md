# New Tibet Coin (`TIBET`)

**Ethereum mainnet · [`NewTibetCoin`](src/NewTibetCoin.sol) · Deployed 22 December 2026**

[**`0x632aB1c29DBc91fec76AC87854f3B3F59da13e21`**](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code)

[Verified source on Etherscan](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) · [Token tracker](https://etherscan.io/token/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21) · [Deployment records](docs/HISTORY.md#rc25-deployments)

[Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf) · [Automated tests (PDF)](audits/New-Tibet-Coin-RC25-Tests.pdf) · [Sepolia test report](docs/SEPOLIA-RC25.md) · [Audit history](#audit-status)

The [New Tibet Foundation](https://newtibet.com/) received all **13,000,000,000 TIBET** at deployment in its [3-of-5 Safe](https://etherscan.io/address/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1). The Foundation can distribute grants directly to holders and release them in stages. The contract cannot mint additional tokens.

**Deployed source** · [`audit-candidate-v25`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v25) · [`6f7087ca`](https://github.com/AlexJupiter/new-tibet-coin/commit/6f7087ca759bc3851c664293161caed4901a6b85)

[Mainnet verification](docs/HISTORY.md#mainnet-verification) · [Release notes](docs/MAINNET-RELEASE.md) · [Foundation powers](#foundation-powers) · [Report a security issue](SECURITY.md)

## Choose a guide

| I want to… | Start here |
| --- | --- |
| Install the tools and run the automated tests | [Setup and build](docs/SETUP.md) · [Local grant rehearsal](docs/SETUP.md#local-anvil-example) |
| Practise on Sepolia without Foundation signers | [Steps 1–6, Sepolia column](docs/DEPLOYMENT.md) · [2-of-3 test Safe](docs/DEPLOYMENT.md#step-2b) · [Check the creation-input hash](docs/DEPLOYMENT.md#step-4) |
| Review the deployment procedure | [Steps 1–6](docs/DEPLOYMENT.md) · [Deployment note](docs/DEPLOYMENT.md#keep-a-deployment-note) · [Mainnet approvals](docs/DEPLOYMENT.md#before-mainnet) |
| Test a verified deployment on Sepolia | [Steps 7–12 with screenshots](docs/TESTING.md) · [Grant walkthrough](docs/TESTING.md#10a-rehearse-a-locked-grant-before-listing) |
| Understand a locked balance or change wallets | [Grants and releases](docs/GRANTS.md) · [Move or return a grant](docs/GRANTS.md#move-or-return-a-grant) |
| Sign a Foundation transaction | [Foundation Multisig guide](docs/FOUNDATION.md) · [Release timetable](docs/FOUNDATION.md#foundation-signing-timetable) · [Resolve a queued transaction](docs/FOUNDATION.md#resolve-a-stale-safe-transaction) |
| Review the security work | [Audit scope](AUDIT_SCOPE.md) · [Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf) |
| Check a deployment | [Deployment records](docs/HISTORY.md#rc25-deployments) · [Earlier Sepolia receipts](docs/HISTORY.md#recent-sepolia-deployment-attempts) |

**Practising on Sepolia?** Start with [setup](docs/SETUP.md) and follow [steps 1–6](docs/DEPLOYMENT.md) in one Terminal tab. For solo practice, enter your test Safe in step 2b. Only Sepolia continues to [steps 7–12](docs/TESTING.md).

**Already testing a grant?** [Identify the four addresses](docs/TESTING.md#which-address-goes-where), [find a grant ID](docs/TESTING.md#find-the-grant-id-on-etherscan) or [read a move request on Etherscan](docs/TESTING.md#find-grantmoverequested-on-etherscan).

## Contract summary

| Property | Value |
| --- | --- |
| Name | New Tibet Coin |
| Symbol | `TIBET` |
| Decimals | 18 |
| Initial supply | 13,000,000,000 TIBET |
| Initial holder | Foundation Multisig (the Safe passed to the constructor) |
| Future minting | None |
| Upgradeability | None |
| Extensions | Burnable, EIP-2612 Permit, ERC20Votes |

The project-specific implementation is [`src/NewTibetCoin.sol`](src/NewTibetCoin.sol).
OpenZeppelin Contracts v5.6.0 supplies the standard token behavior.

## Foundation powers

The token permanently recognises one Foundation Safe. Its signing threshold and owners can change through Safe governance. The [verification record](docs/HISTORY.md#mainnet-verification) shows the configuration checked after deployment.

| Action | What the Foundation Safe can do | Contract limit |
| --- | --- | --- |
| Mint or upgrade | Receive the initial supply at deployment | No further minting, upgrade function or replacement Safe address |
| Open transfers | Enable general transfers once. Before then, the Safe can send or burn its own tokens. | Cannot pause transfers again, blacklist addresses or freeze an existing free balance |
| Issue grants | Send a new locked allocation from its own balance without recipient opt-in | Only one active lock per wallet. Previously held tokens stay outside the new lock. |
| Release grants | After opening transfers, increase a grant’s cumulative release up to 100% | Cannot lower the percentage. Dates are agreed off-chain, so a quorum can release early or delay indefinitely. |
| Move or recover a lock | Approve the holder’s current move request for the exact remaining lock | Cannot choose another destination or forcibly reclaim a grant. Only the holder can return it. |
| Spend or burn | Spend or burn its own tokens, or use a holder’s allowance under the normal rules | No special right to debit another wallet or bypass its lock |
| Vote | Delegate votes attached to its own balance | Cannot direct votes attached to a recipient’s grant |

For the full rules, see [grants and releases](docs/GRANTS.md) and the [contract source](src/NewTibetCoin.sol).

<a id="manual-release-candidate"></a>

## How grant releases work

A holder receives the entire allocation in their own wallet and can delegate votes on the full balance. They never need to claim. The Foundation Multisig signs each release on the agreed date. Opening transfers leaves every grant locked at its current level.

For an early investor with **1,000 TIBET** and no other activity, the percentage always applies to the original 1,000.

| Action | Spendable | Locked |
| --- | ---: | ---: |
| The Foundation Multisig issues the grant | 0 | 1,000 |
| The Foundation Multisig opens transfers | 0 | 1,000 |
| The first release sets the target to 25% | 250 | 750 |
| The next release raises the target to 50% | 500 | 500 |
| The next quarterly release takes it to 75% | 750 | 250 |
| The final release takes the total to 100% | 1,000 | 0 |

Each address can hold one active lock. A move keeps the grant ID. Each request gets its own request ID. The Foundation approves both IDs and the exact remaining lock. To return a lock, the holder provides the grant ID and exact remaining amount. A return ends the grant. A new distribution gets a fresh ID.

> **Before signing a release**, [check the current wallet and grant ID](docs/FOUNDATION.md#verify-safe-transactions) against the approved record, including any move. The percentage is cumulative. Opening transfers and increasing a release are both irreversible.

## Jump to a task

Steps 7–12 are for Sepolia only. For a live release, follow the [Foundation signing procedure](docs/FOUNDATION.md#foundation-signing-timetable).

| Section | Direct links |
| --- | --- |
| <a id="one-grant-two-wallets"></a><a id="what-signers-and-holders-control"></a>Grant rules | [Follow one grant across two wallets](docs/GRANTS.md#one-grant-two-wallets) · [What signers and holders control](docs/GRANTS.md#what-signers-and-holders-control) |
| <a id="before-you-begin"></a><a id="reproducible-build"></a><a id="1-check-out-the-recorded-revision-and-test-it"></a>Setup | [Install and check the tools](docs/SETUP.md) · [Check out and test the exact release](docs/DEPLOYMENT.md#1-check-out-the-recorded-revision-and-test-it) · [Reproduce the build](docs/SETUP.md#reproducible-build) |
| <a id="sepolia-tibet-test-deployment"></a><a id="production-deployment"></a><a id="deploy-on-sepolia-or-ethereum-mainnet"></a><a id="keep-a-deployment-note"></a><a id="deployment-steps"></a>Deployment | [Start deployment](docs/DEPLOYMENT.md) · [Copy the note template](docs/DEPLOYMENT.md#keep-a-deployment-note) · [Resume at a deployment step](docs/DEPLOYMENT.md#deployment-steps) |
| <a id="sepolia-only-token-exercises"></a><a id="7-prepare-the-test-accounts-while-transfers-are-disabled"></a><a id="8-test-burning-while-transfers-are-disabled"></a><a id="9-test-eip-2612-permit-while-transfers-are-disabled"></a><a id="permit-spender-transfer"></a><a id="10-test-voting-while-transfers-are-disabled"></a>7–10 · Wallets | [Prepare accounts](docs/TESTING.md#7-prepare-the-test-accounts-while-transfers-are-disabled) · [Burn](docs/TESTING.md#8-test-burning-while-transfers-are-disabled) · [Permit](docs/TESTING.md#9-test-eip-2612-permit-while-transfers-are-disabled) · [Spend the allowance](docs/TESTING.md#permit-spender-transfer) · [Vote](docs/TESTING.md#10-test-voting-while-transfers-are-disabled) |
| <a id="10a-rehearse-a-locked-grant-before-listing"></a><a id="which-address-goes-where"></a><a id="issue-the-grant"></a><a id="find-the-grant-id-on-etherscan"></a><a id="find-an-event-on-sepolia-etherscan"></a>10a · Distribution | [Check the addresses](docs/TESTING.md#which-address-goes-where) · [Issue a grant](docs/TESTING.md#issue-the-grant) · [Find its ID](docs/TESTING.md#find-the-grant-id-on-etherscan) · [Read transaction logs](docs/TESTING.md#find-an-event-on-sepolia-etherscan) |
| <a id="request-a-move"></a><a id="find-grantmoverequested-on-etherscan"></a><a id="cancel-and-request-again"></a><a id="execute-the-move"></a><a id="return-and-reissue"></a>10a · Moves | [Request a move](docs/TESTING.md#request-a-move) · [Check the request](docs/TESTING.md#find-grantmoverequested-on-etherscan) · [Cancel](docs/TESTING.md#cancel-and-request-again) · [Execute](docs/TESTING.md#execute-the-move) · [Return and reissue](docs/TESTING.md#return-and-reissue) |
| <a id="11-release-transfers-and-repeat-the-restricted-operations"></a><a id="open-transfers"></a><a id="release-25-at-a"></a><a id="release-25-at-the-first-address"></a><a id="repeat-the-ordinary-holder-tests"></a>11 · Listing | [Open transfers on Sepolia](docs/TESTING.md#open-transfers) · [Release 25%](docs/TESTING.md#release-25-at-the-first-address) · [Repeat the holder tests](docs/TESTING.md#repeat-the-ordinary-holder-tests) |
| <a id="12-move-a-partially-released-grant-and-exercise-the-safe-queue"></a><a id="move-the-remaining-750-tibet"></a><a id="raise-the-release-to-50-at-b"></a><a id="raise-the-release-to-50-at-the-second-address"></a><a id="return-the-remaining-500-tibet"></a><a id="test-the-safe-queue"></a>12 · Releases | [Move the remaining lock](docs/TESTING.md#move-the-remaining-750-tibet) · [Raise the target to 50%](docs/TESTING.md#raise-the-release-to-50-at-the-second-address) · [Return the remainder](docs/TESTING.md#return-the-remaining-500-tibet) · [Test the queue](docs/TESTING.md#test-the-safe-queue) |
| <a id="recent-sepolia-deployment-attempts"></a><a id="previous-sepolia-test-deployment"></a>Past deployments | [Review the October and December attempts](docs/HISTORY.md#recent-sepolia-deployment-attempts) · [September test deployment](docs/HISTORY.md#previous-sepolia-test-deployment) |

<a id="audit-status-of-the-v19-baseline"></a>

## Audit status

**Cure53 confirmed all four findings were addressed.** The [Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf) includes the 17 December review of the RC20 grant changes and the 21 December fix notes for RC25. The [earlier report](audits/NTF-01-report.v2.pdf) covers the first two findings.

| Finding | What changed | Verified by Cure53 |
| --- | --- | --- |
| NTF-01-001 · Deployment gas | The deployment script checks a fresh network estimate and requires at least 15% headroom. | [RC19](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v19) · 2 Dec 2026 |
| NTF-01-002 · Deployment address | The script checks the deployer nonce and expected contract address. | RC19 · 2 Dec 2026 |
| NTF-01-003 · Queued grant moves | A [move](docs/FOUNDATION.md#move-a-locked-grant) requires the current request ID and exact locked amount. | [RC25](AUDIT_SCOPE.md#focused-fix-review) · 21 Dec 2026 |
| NTF-01-004 · Deployment signing | The script sends the checked creation data, nonce and gas limit to the [browser wallet](docs/DEPLOYMENT.md#step-4b) after one simulation. | RC25 · 21 Dec 2026 |

The RC25 review focused on fixes to the RC20 findings. See the [audit scope](AUDIT_SCOPE.md), [changes by release candidate](docs/HISTORY.md#audit-candidates-by-pull-request) and [RC25 CI run](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/50596327370).

## Security warning

[Report a suspected vulnerability privately](SECURITY.md).

Check the network and full contract address before signing. Never commit private keys, keystores, RPC credentials or API keys. The [deployment guide](docs/DEPLOYMENT.md#before-mainnet) records the approval requirements for any new deployment.

## License

[MIT](LICENSE)
