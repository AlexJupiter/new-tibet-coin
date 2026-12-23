# Sepolia rehearsal of New Tibet Coin RC25

**21 December 2026 · Ethereum Sepolia (11155111) · [Test contract](https://sepolia.etherscan.io/address/0xEAda571CA31A5e73397da6a678A6eCdc51c69d66#code)**

The team exercised the same [RC25 source](https://github.com/AlexJupiter/new-tibet-coin/tree/6f7087ca759bc3851c664293161caed4901a6b85) deployed to Ethereum mainnet the following day. The [Sepolia contract](../deployments/sepolia.json) and [mainnet contract](../deployments/mainnet.json) have separate balances, grant IDs and transfer settings. All values below refer to Sepolia.

| Evidence | Result |
| --- | --- |
| [Token event history](https://eth-sepolia.blockscout.com/address/0xEAda571CA31A5e73397da6a678A6eCdc51c69d66?tab=logs) | 118 events in 39 successful transactions, including deployment. One additional transfer ran out of gas and succeeded on retry. |
| [Initial grants](#initial-grants-and-transfers) | Five grants, listing, independent releases, a move and a return of the full remaining lock. |
| [Wallet tests](#wallet-tests) | Delegation and checkpoints, approvals, permit, allowance spending, burns and a cancelled move. |
| [Safe batches](#safe-batches) | 43 calls across 12 wallets, including 28 release updates, rounding tests and a replacement grant. |
| [Read-only checks and local tests](#read-only-checks-and-local-tests) | These exercises did not send transactions. They are excluded from the receipt counts. |

**Supply reconciliation.** Starting from 13 billion, the Safe burned 2 billion. The wallet tests burned 1 and then 1.5 more. The resulting supply was **10,999,999,997.5 test TIBET**. Grant moves, returns and releases did not change supply.

All timestamps below are UTC and link to the transaction. Holder numbers refer to the original grant IDs. [Wallet A](https://sepolia.etherscan.io/address/0xAf82C9408b70c5840C39108474405A58318Cc756) and [wallet B](https://sepolia.etherscan.io/address/0x6DE97760929D8C44FD46e703B7C46C857b0c3F28) later received grants 6 and 7.

## Initial grants and transfers

| UTC · receipt | Test and observed outcome |
| --- | --- |
| [10:09:36](https://sepolia.etherscan.io/tx/0xaa7a3fea037631394e711aafb885d78777110b6f62e285243376e4b3c88f4564) | Deploy RC25. Mint 13 billion TIBET to the Foundation Safe. |
| [15:47:24](https://sepolia.etherscan.io/tx/0x5e5e7e5918868594f0d30d6371635cc26d87f208f3a6bfe1ac12564e1f1c932a) | Issue locked grants 1–5 for 2,500, 3,000, 1,500, 400,000 and 7,000 TIBET. |
| [16:04:12](https://sepolia.etherscan.io/tx/0xa1af8faede642c75043f864481dee9d009fc4b309fe8b162126c5d940bb29598) | Send ordinary allocations of 50, 80, 2,000, 5,000 and 13,000 while general transfers remain disabled. |
| [16:11:48](https://sepolia.etherscan.io/tx/0x1c414434e6db09b565645afcd974cb449fc4be92639cddd18d5bec37f0aae890) | Open general transfers. Existing grant locks remain in place. |
| [16:13:24](https://sepolia.etherscan.io/tx/0xb1e9a2a12fa7d2b97101fa380d45198249e18ba7cd11bf587d3965f0ce094770) | Holder 5 sends 99 to holder 2. |
| [16:13:36](https://sepolia.etherscan.io/tx/0x0522e4495f866459db4155c8fdd908ad08e666a2b94e62a067bd5ab431e315cf) | Holder 2 sends 1 to another address. |
| [16:14:36](https://sepolia.etherscan.io/tx/0x18d58d9a5e0fd0f8411170bec14751052e8476f226e21ce893f78772d0cd4ab5) | Holder 3 sends 1 to holder 5. |
| [16:14:36](https://sepolia.etherscan.io/tx/0xb6691bcc1795593b06a086f93df4272581616bca81466f4ba2532dbdfafc8373) | Holder 4 sends 1 to another address. |
| [16:15:36](https://sepolia.etherscan.io/tx/0x051541036ed5e7511b50eeee7f3177ec592a916a4f554bdbe1b97fa448e97132) | Holder 1 sends 49 back to the Safe from the free balance. |
| [16:17:12](https://sepolia.etherscan.io/tx/0x174f92758c7ebb8a22b0196d84a9a5677df67db8c0fbd274d94476f5f5ac6d9c) | Holder 1 sends another 0.5 to the Safe. |
| [16:27:12](https://sepolia.etherscan.io/tx/0x9b295bb44fc1bc8e55ca9d47c4c14f952a76e10ba877cb3bd65f79fc391c4417) | Release 25% of grant 2 and 50% of grant 5. Their remaining locks are 2,250 and 3,500. |
| [16:30:48](https://sepolia.etherscan.io/tx/0x96bcfddd1c36ba3ce541587e1fe90631214f75265a31df1e1e9252d47cb7882a) | Safe burns 2 billion test tokens. Supply falls to 11 billion. |
| [16:31:48](https://sepolia.etherscan.io/tx/0x47386eb97928732877184610607cc2ab0739aec96a0e9b6a5c2b72b357f8c585) | Holder 5 sends 15,000 to holder 2, using part of the newly released amount. |
| [16:32:12](https://sepolia.etherscan.io/tx/0x043ccf5d8dd7778a12777cd340af69d558871205ae0dc69063c76704a66d96c7) | Holder 1 sends another 0.1 to the Safe. |
| [16:38:12](https://sepolia.etherscan.io/tx/0xfd343f585cc3f30818c726f997d8e32005f01307942e2329de962a254c07175c) | Release 25% of grant 1. A further 625 becomes spendable. |
| [16:39:36](https://sepolia.etherscan.io/tx/0x7ed8580a7e8f1a191956eb95eabbaf3477bf502974789417b5cb01ae4e558ec3) | Holder 1 sends 620 to the Safe, retaining the 1,875 lock. |
| [16:47:12](https://sepolia.etherscan.io/tx/0xe0912828d89d4674958109bae8121def0ea0f22b378f02807c1d1eb6a71e99fe) | Holder 2 requests a move of the remaining 2,250 to a new wallet (request 1). |
| [16:57:48](https://sepolia.etherscan.io/tx/0xe37b40a7f080fba83c6f463a0abaf9bdcd195fcb5c7644d74e7c717d594b247e) | Safe executes the move. Request 1 clears, grant ID 2 is preserved and 2,250 moves. |
| [17:08:36](https://sepolia.etherscan.io/tx/0x0c2a7986681e6d71ab0b56abba7a1bd46ad529611cbaf7471e1454384b2afbcb) | The new holder returns all 2,250 locked tokens to the Safe. Grant 2 ends. |
| [17:12:24](https://sepolia.etherscan.io/tx/0x94747a98f0ea4b980fd6607c99672b66dba6a81add42937e57578c7a3f70cb88) | Safe sends 100,000 ordinary tokens to holder 4 alongside the existing 400,000 lock. |

The grant 2 sequence shows how a partial release affects a move. The first release unlocked 750 of 3,000. Only the remaining 2,250 moved to the requested wallet. Returning the lock left the released portion with the original holder, subject to any spending.

## Wallet tests

| UTC · receipt | Test and observed outcome |
| --- | --- |
| [20:44:36](https://sepolia.etherscan.io/tx/0xedcac9ef1e0a72d759f95d2bc841f405567f26f27563d84eeb9cba81801cb04f) | Holder 4 funds wallet A with 10. |
| [20:50:48](https://sepolia.etherscan.io/tx/0xa56f0bfed8203a90908a6b8cdfd6350575675d00134a945e14b260da6f34d95a) | A delegates to B. B receives 10 votes. |
| [20:51:00](https://sepolia.etherscan.io/tx/0xcd65b88e11c32305f33d10574da494770be7ab4c0792a365d5a5355d5657db5f) | **Failed.** The transfer ran out of gas at block 12,385,287. No tokens moved. |
| [21:03:36](https://sepolia.etherscan.io/tx/0xe37126c60cacf1e518c08faf3965fa2b26c22ae2684dec43d840d1fde6463cee) | **Retry succeeded.** A sends 2 to B at block 12,385,344. B’s delegated votes fall to 8. |
| [21:07:00](https://sepolia.etherscan.io/tx/0x6469c20cba2ceafe3cc548cff5f150da2c60fcb76b947ee21580b3c43fde5308) | A approves B to spend 1. |
| [21:07:24](https://sepolia.etherscan.io/tx/0x57f06e315ff71b344089bbb4c660bf2e3b9623d976647aabc8270b25e5fcf517) | B uses `transferFrom` to take 1 from A. B’s votes fall to 7. |
| [21:07:48](https://sepolia.etherscan.io/tx/0x6d5c6175668fc346814c34d8dadb0ad22ca4610f0b6ab98a290b6199684fad76) | B sends 3 back to A. B’s votes return to 10. |
| [21:08:12](https://sepolia.etherscan.io/tx/0xaec78868e04cbaaaf547bc36e338c60b906ec561773ec4814f1140003c971bac) | A’s signed permit gives B a 0.5 allowance. A simulated replay fails. |
| [21:08:36](https://sepolia.etherscan.io/tx/0xa710b714c74d4366dd3b031ed652e9ec1c998c861be0d14fb20b0d80d4bae661) | B uses `burnFrom` to burn 0.5 from A. B has 9.5 votes. |
| [21:09:12](https://sepolia.etherscan.io/tx/0xe2aea446e2812694404fe527904f046889a90216919ffca235bec72baab2c0ee) | A burns another 0.5 directly. B has 9 votes. |
| [21:09:36](https://sepolia.etherscan.io/tx/0x5940969ee7d3da6c32578767e3a870dc5eb21b9815819e99bb7064b90e794da3) | A clears delegation. A holds 9, B holds 0, B has 0 votes and the allowance is exhausted. |
| [21:12:12](https://sepolia.etherscan.io/tx/0x8b553321930e1f736370699226fcc8512f9809bf45b7303d258f7c9ec7224cd7) | Holder 4 approves its own address to spend 2. |
| [21:13:12](https://sepolia.etherscan.io/tx/0x8807c43ca3b990fab2938b5b469e606cde79f2bc40b7213649911013b03f3d6e) | Holder 4 uses `transferFrom` to send 1 to A. |
| [21:14:00](https://sepolia.etherscan.io/tx/0x31251d361a9bffcb75b84fed6a4e53d1c620b84bd61cdcd855bc5c0a89fc782c) | Holder 4 spends the remaining allowance with `burnFrom` for 1. |
| [21:15:24](https://sepolia.etherscan.io/tx/0x93d6e2ab1072c809c8f94e78413f75b3d3a649dc2759bbef70d8beab5c666173) | Holder 4 burns 0.5 directly. Its 400,000 lock is unchanged. |
| [21:28:24](https://sepolia.etherscan.io/tx/0x8df0ada539c9d486f253da5f13883da53a122c809a9bf836d38daa6ddbd91846) | Holder 4 self-delegates 500,066.5 votes, including locked tokens. |
| [21:29:12](https://sepolia.etherscan.io/tx/0xb8bb2fb360dc29da47d751a429930f5476d0ee76b2aa742877a7e1101ac1d9e3) | Holder 4 requests a move of all 400,000 locked tokens to A (request 2). |
| [21:30:12](https://sepolia.etherscan.io/tx/0x64fb5334eb9a3570d9bde92ce8dbb1ecb8b706b19b8f324dde29354d0cb9ef08) | Holder 4 cancels request 2. The request clears without a transfer. |

**Retry and voting check.** The first transfer failed after delegation. The retry used 277,946 of its 800,000 gas limit. The initial follow-up read still showed 10 votes, so the runner stopped. The receipt event, block-specific read and historical checkpoint confirmed 8 votes. The team resumed at approval without sending the transfer a second time. The resumed run recorded 24 successful checks including its seven remaining transactions.

## Safe batches

| UTC · receipt | Test and observed outcome |
| --- | --- |
| [21:41:00](https://sepolia.etherscan.io/tx/0x27c0f9208209806715b22b8a4557acccb369027710d5a7fe3a78076533def0cc) | Safe makes 14 calls, issuing grants 6–17 and two ordinary transfers. |
| [22:04:00](https://sepolia.etherscan.io/tx/0x0131aedfa479f3174d8020f4cb427e60d73dc7de1943703a4f21c1804c1d9ca6) | Safe makes 29 calls, raising 28 cumulative targets and issuing grant 18 after grant 16 reaches 100%. |

The issue batch at Safe nonce 18 included a free transfer of 1 to the recipient of grant 16 and 2 to the recipient of grant 17. The release batch at nonce 19 exercised several targets within a single transaction. These demonstrate the arithmetic of staged releases. Elapsed calendar time is an off-chain signing decision.

Each target is cumulative in basis points (10,000 = 100%). Released units equal the original amount multiplied by the target and divided by 10,000, rounded down to whole base units. One TIBET equals 10¹⁸ base units. The table shows the resulting lock for each grant after both batches.

| Grant | Original amount | Targets in order | Remaining lock |
| --- | ---: | --- | ---: |
| 6 | 1,000 TIBET | 2500 | 750 TIBET |
| 7 | 800 TIBET | 1250 | 700 TIBET |
| 8 | 1,000 TIBET | 2500 → 5000 → 7500 → 10000 | 0 TIBET |
| 9 | 800 TIBET | 1250 → 2500 → 3750 → 5000 → 6250 → 7500 → 8750 → 10000 | 0 TIBET |
| 10 | 1 base unit | 1250 → 9999 | 1 base unit |
| 11 | 3 base units | 3333 → 3334 → 6667 | 1 base unit |
| 12 | 1.000000000000000001 TIBET | 2500 → 5000 → 7500 | 0.250000000000000001 TIBET |
| 13 | 10,001 base units | 1 | 10,000 base units |
| 14 | 10,000 TIBET | 1 → 9999 | 1 TIBET |
| 15 | 123.456789012345678901 TIBET | 3333 → 6666 | 41.160493456716049346 TIBET |
| 16 | 42 TIBET | 10000 | 0 TIBET |
| 17 | 15 TIBET | No release | 15 TIBET |
| 18 | 42 TIBET | No release | 42 TIBET |

- **Investor and team examples.** Grant 6 left 750 locked and 260 spendable including A’s prior 10. Grant 7 left 700 locked and 100 spendable. Grants 8 and 9 reached full release in four and eight steps.
- **Rounding.** Grant 10 still held its single base unit at 99.99%. Grant 11 released zero, one and then two of its three units. Grant 13 released exactly one base unit at 0.01%.
- **Wallet reuse.** Grant 16 reached 100% before the same wallet received grant 18. The wallet retained 43 spendable and 42 newly locked. Grant 17 was the control with 15 locked and 2 independently spendable.

## Read-only checks and local tests

**Sepolia simulations.** The holder runner used read-only RPC calls to test rejection paths. These calls leave no public receipts. The results below come from the rehearsal logs and session notes.

| Scenario | Observed result |
| --- | --- |
| Holder tries to open transfers, issue a grant, raise a release or execute a move | Rejected as unauthorised. The Safe also could not open transfers twice. |
| Transfer or burn above balance, or use another wallet’s tokens without allowance | Insufficient balance or allowance. |
| Request or return without a grant, cancel without a request, or repeat a cancellation | Invalid grant or move request. |
| Replay the signed permit | Invalid signer after the permit nonce advanced. |
| Spend through the lock, return a partial or incorrect amount, or reuse spent allowance | Rejected. The successful holder calls appear separately in the receipt tables. |

**Local simulations on 21 December.** The RPC route was unavailable for the expanded batch rejection checks. The team checked the live batch events and balances through Blockscout and exercised the rejection paths locally against RC25. The rehearsal recorded 140 expected rejections, ten successful simulated returns of a full remaining lock and 44 offline wallet checks. Cases included duplicate locks, wrong or retired grant IDs, unchanged or decreasing targets, targets above 100%, a debit one base unit over the spendable balance and partial returns.

**Local Safe recovery.** The team also exercised a stale queued release, cancellation, resumption and signer replacement with disposable Safe and SafeL2 1.5.0 accounts. With zero Safe transaction gas the stale call reverted and left the nonce available. With a nonzero gas limit the failed inner call consumed the nonce. Check both the execution event and nonce before retrying. These were local exercises, with no changes to the Foundation Safe.

## Evidence boundaries

The receipt tables cover the RC25 token transactions identified on 21 December through the final batch at 22:04 UTC. The [earlier Sepolia history](HISTORY.md#recent-sepolia-deployment-attempts) covers previous builds. The [automated test report](../audits/New-Tibet-Coin-RC25-Tests.pdf) covers a separate rerun on 23 December.

The live move and return happened after transfers opened. The receipt history does not establish a pre-listing move or return, a public signer-replacement drill, or a live stale-queue cancellation. Private approvals, wallet backups and operator records remain outside this public report.
