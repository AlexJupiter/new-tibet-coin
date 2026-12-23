# New Tibet Coin (`TIBET`)

**Ethereum mainnet · [`NewTibetCoin`](src/NewTibetCoin.sol) · Deployed 22 December 2026**

[**`0x632aB1c29DBc91fec76AC87854f3B3F59da13e21`**](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code)

[Verified source on Etherscan](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) · [Token tracker](https://etherscan.io/token/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21) · [Deployment records](docs/HISTORY.md#rc25-deployments)

[Cure53 final report (PDF)](audits/NTF-01-report.v4.pdf) · [Automated tests (PDF)](audits/New-Tibet-Coin-RC25-Tests.pdf) · [RC25 Sepolia report](docs/SEPOLIA-RC25.md) · [Sepolia and local test evidence](#sepolia-and-local-test-evidence) · [Audit history](#audit-status)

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

## Sepolia and local test evidence

The Safe moved a locked grant **before transfers opened** on an RC20 test token. On [RC25](docs/SEPOLIA-RC25.md), the version deployed to mainnet, the public move and return both happened **after** transfers opened. Each deployment has its own grant IDs and transfer setting. Dates are in 2026 and times are UTC.

| Scenario | RC20 · 14–15 December | RC25 · 21 December |
| --- | --- | --- |
| Move before opening | [1,000 moved at 21:38:12](https://sepolia.etherscan.io/tx/0x84996e32a5918cb4cfa56155b38ad34d597ef60fc320d8e9bd0ae88853dfb435) on 14 December. [Transfers opened at 21:41:48](https://sepolia.etherscan.io/tx/0x26765585af15a51bcf677593b3c8095d8ce1b963b3f7dba6f7682181ecd70516). | Local test only. |
| Return before opening | No receipt identified. | Local test only, including redistribution. |
| Move after opening | On 15 December, the Safe [moved the remaining 750](https://sepolia.etherscan.io/tx/0x07437539c52ec12e5627837cbc047e0eeb333a224d0476ad486e6798009acace) after a 25% release. | After [transfers opened at 16:11:48](https://sepolia.etherscan.io/tx/0x1c414434e6db09b565645afcd974cb449fc4be92639cddd18d5bec37f0aae890), the Safe [moved 2,250 at 16:57:48](https://sepolia.etherscan.io/tx/0xe37b40a7f080fba83c6f463a0abaf9bdcd195fcb5c7644d74e7c717d594b247e). |
| Return after opening | No receipt identified. | The new holder [returned all 2,250 at 17:08:36](https://sepolia.etherscan.io/tx/0x0c2a7986681e6d71ab0b56abba7a1bd46ad529611cbaf7471e1454384b2afbcb). |
| Cancel a holder’s move request | The holder [cleared the request](https://sepolia.etherscan.io/tx/0x5958191cb672291e2f99826c32a7b60309b131e260f6b6b80b06ac50078313cb) and [requested the move again](https://sepolia.etherscan.io/tx/0x685a261e487f3271adeeef814ef3fabe3e012e216b7247d4d52cf3de11d50e61). | The holder [cancelled request 2](https://sepolia.etherscan.io/tx/0x64fb5334eb9a3570d9bde92ce8dbb1ecb8b706b19b8f324dde29354d0cb9ef08) without moving tokens. |

**Safe queue recovery.** The [2-of-3 test Safe](https://app.safe.global/transactions/history?safe=sep:0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) executed two on-chain rejections, [nonce 13 on 14 December](https://sepolia.etherscan.io/tx/0xd24199f647dcb931f4e14bcc92ad5ac973954fb73d0d79594ace2ce0104002f2) and [nonce 18 on 15 December](https://sepolia.etherscan.io/tx/0x63377220f691f939f9124a1f1e2d957e3099193671553d24324f4cf6c136f41a). Neither receipt establishes that a grant return made a queued release stale or that the next queued release succeeded. A holder’s `cancelGrantMove` only clears the token request.

**Local RC25 tests.** Foundry covered a [move before opening](https://github.com/AlexJupiter/new-tibet-coin/blob/6f7087ca759bc3851c664293161caed4901a6b85/test/ManualGrants.t.sol#L298) and a [return to the Safe followed by redistribution](https://github.com/AlexJupiter/new-tibet-coin/blob/6f7087ca759bc3851c664293161caed4901a6b85/test/ManualGrants.t.sol#L479). The [stale-release drill](docs/TESTING.md#test-the-safe-queue) and signer replacement ran locally with disposable Safe and SafeL2 1.5.0 accounts. The [simulation results](docs/SEPOLIA-RC25.md#read-only-checks-and-local-tests) distinguish read-only Sepolia checks from local rejection and wallet tests. Neither produced on-chain receipts.

The [RC25 report](docs/SEPOLIA-RC25.md) counts only the 21 December rehearsal. It covers 118 token events in 39 successful transactions, plus one failed attempt. See [wallet tests](docs/SEPOLIA-RC25.md#wallet-tests) and [Safe batches](docs/SEPOLIA-RC25.md#safe-batches) for permit, voting, burns, rounding, releases to 100% and reuse of a wallet for a new grant.

<details>
<summary>RC20 grant receipts · 14 and 15 December</summary>

The 14 December variant used the [RC20 grant logic](https://github.com/AlexJupiter/new-tibet-coin/blob/audit-candidate-v20/src/NewTibetCoin.sol) with the symbol `TIBETunlocktest`. The 15 December rehearsal used [the RC20 `TIBET` contract](https://sepolia.etherscan.io/address/0xAe5d31bA06F29E7ae374cFe98cEC29FAaeAF5A26#code) and the Foundation Safe on Sepolia. [RC25 added checks](AUDIT_SCOPE.md#focused-fix-review) for the current request ID and exact locked amount on moves, and the current grant ID on returns. The earlier receipts predate those checks.

| Deployment | Receipt sequence |
| --- | --- |
| 14 December · [Deployment](https://sepolia.etherscan.io/tx/0x57c02ca759796a95c193d7acbd8b14946b45bde0716f44be283fd1341d552451) · [12 events](https://eth-sepolia.blockscout.com/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57?tab=logs) | The Safe [issued 1,000 locked tokens](https://sepolia.etherscan.io/tx/0xfec0111dd7ad30b041e707b1a92e8fc5c974db362f1253e66d77aaf293a30a2e). The holder [requested a move](https://sepolia.etherscan.io/tx/0xfbfbcc13173e1f91488e8fe17fd884c77ae57d3429f8daa320c77c3adb6b0b2e), [cancelled](https://sepolia.etherscan.io/tx/0x5958191cb672291e2f99826c32a7b60309b131e260f6b6b80b06ac50078313cb) and [requested it again](https://sepolia.etherscan.io/tx/0x685a261e487f3271adeeef814ef3fabe3e012e216b7247d4d52cf3de11d50e61). The Safe [moved grant 1 in full](https://sepolia.etherscan.io/tx/0x84996e32a5918cb4cfa56155b38ad34d597ef60fc320d8e9bd0ae88853dfb435), [opened transfers](https://sepolia.etherscan.io/tx/0x26765585af15a51bcf677593b3c8095d8ce1b963b3f7dba6f7682181ecd70516) and [released 25% at the destination](https://sepolia.etherscan.io/tx/0xdb07484393af809ef19a63d3bfb1a91e24b95acf5ea4c23bc76db77330ba749f). The new holder [sent 1 token back](https://sepolia.etherscan.io/tx/0x662e4261370218c0113054f0bfe0850801304f203af74e6611b4be35408aa966) by ordinary transfer. |
| 15 December · [Deployment](https://sepolia.etherscan.io/tx/0xd885ea8af668536d7ad15cc298d4269f89991e094d03767009e4872ce3f9e5e1) · [14 events](https://eth-sepolia.blockscout.com/address/0xAe5d31bA06F29E7ae374cFe98cEC29FAaeAF5A26?tab=logs) | The Safe [issued a 1,000-token grant](https://sepolia.etherscan.io/tx/0xe10be46ed621d37c42ab8921b97bb8b1472b475a84a62d05dba5675f2f2b95b2), [sent 888 unlocked tokens](https://sepolia.etherscan.io/tx/0x92847d049724c08d59cbde1518437a94bab584a22467d48da7d9a25b1ad73a2e) to another wallet and [opened transfers](https://sepolia.etherscan.io/tx/0xe10531bdd6211fc226c990fd9fd540210f289896181ad4a683eeb5cd0750e14a). That wallet [sent 8](https://sepolia.etherscan.io/tx/0x1dd6c2f4184ceb09fd996b2c4c647bafde05572a02b16a6ca5e68ad8c531c8cb). After a [25% release](https://sepolia.etherscan.io/tx/0x3e5b5aac099a2b5bf80a18ec352447163676921f1ee134e3172cfb77887404d8), the grant holder sent [50](https://sepolia.etherscan.io/tx/0x56514b70f28794b71eec5ae4dcbb05e8533aadc9bf173647297e6b0f5fe22a5d) and [200](https://sepolia.etherscan.io/tx/0x6c172086820a41e7170158124d7a2aa1209469659c3497cec539f008be1be743), then [requested a move](https://sepolia.etherscan.io/tx/0x775571b074d8957b8efef1925d333592dab2af28faf69f1377d0051f6d21e7b1). The Safe [moved the locked 750](https://sepolia.etherscan.io/tx/0x07437539c52ec12e5627837cbc047e0eeb333a224d0476ad486e6798009acace) to the wallet that had received 888. The destination wallet’s [subsequent transfer of 200](https://sepolia.etherscan.io/tx/0x0f1bda48b7c65a1927454ae1ea6f9f277ba484484f8a03c624129ada485f62f8) used its unlocked balance. |

</details>

<details>
<summary>Other Sepolia deployments and token exercises · September–December</summary>

| Date | Public evidence |
| --- | --- |
| 28 September | [TIBETLOCKED2 rehearsal](docs/HISTORY.md#previous-sepolia-test-deployment) covering Safe distribution while transfers were closed, holder restrictions and transfers after opening. |
| 5 and 23 October | [5 October](https://eth-sepolia.blockscout.com/address/0x8F7E653Ca0a6Eba7F3da162ea0380d737880DB92?tab=logs) and [23 October](https://eth-sepolia.blockscout.com/address/0x77e518f459F569da205119A16aE7C6d48e67275c?tab=logs) each show a Safe distribution, opening and holder transfer. The second also shows a Safe burn. [Deployment history](docs/HISTORY.md#recent-sepolia-deployment-attempts) includes the two failed deployment attempts. |
| 1–2 December | On the 1 December token the Safe [sent 1 token each to five wallets](https://sepolia.etherscan.io/tx/0xefae6590a80ce1939014f08da0cffec1945ce3f5f7213f8c882e6fe2859a8894). |
| 8–9 December | On the [2 December RC19 token](docs/HISTORY.md#recent-sepolia-deployment-attempts), the Safe [sent 10](https://sepolia.etherscan.io/tx/0xbb47394badc3d321dd90fe42bb346bdc5b30c373da042f2798960ef8c2d2c5b8), [sent 100 each to three wallets](https://sepolia.etherscan.io/tx/0x05e0a4b06765f89bb5e6c4a3455c101175c09dffe9912d997fbd39f68a785387), [burned 50](https://sepolia.etherscan.io/tx/0xac069a295587691c90516d5c2260c71935fcf3205f3f76a7ea755b059d5cee9c) and [opened transfers](https://sepolia.etherscan.io/tx/0xb422ae0b357aebaff26f1fb29b781421698ddb60b7ac46391a73113f5fd14d97). The [event log](https://eth-sepolia.blockscout.com/address/0x8C73470F00dBD32E86560BEbA10b385C955D1ee5?tab=logs) then shows four holder transfers. |
| 10 December | A separate scheduling prototype [added a third schedule](https://sepolia.etherscan.io/tx/0x4b000efcd6eb5ca6d85eb13e5c697175897d2978d68419ac1430cdae14a88e15). RC20 and RC25 use manual releases. |
| 20 December | A separate [deployment](https://sepolia.etherscan.io/tx/0xe21e0242cabe0d583aaeb959f9eee5430dcc47e1c10114c442a4b6ceb40f3309) shows [only the initial mint](https://eth-sepolia.blockscout.com/address/0xEe9916A586c9DE4265FD62A93ffc2Ca76b3D59b4?tab=logs) through 21 December. |

</details>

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
