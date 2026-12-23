# Deployment history

[← README](../README.md) · [RC25 receipts](#rc25-deployments) · [Earlier Sepolia deployments](#recent-sepolia-deployment-attempts) · [Audit candidates by PR](#audit-candidates-by-pull-request)

## RC25 deployments

**New Tibet Coin (`TIBET`)** · [`audit-candidate-v25`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v25) · [`6f7087ca`](https://github.com/AlexJupiter/new-tibet-coin/commit/6f7087ca759bc3851c664293161caed4901a6b85)

| Record | Ethereum mainnet | Sepolia rehearsal |
| --- | --- | --- |
| Chain ID | 1 | 11155111 |
| Record | [Mainnet JSON](../deployments/mainnet.json) | [Sepolia JSON](../deployments/sepolia.json) · [Rehearsal report](SEPOLIA-RC25.md) |
| Deployed (UTC) | 22 Dec 2026, 15:16:23 | 21 Dec 2026, 10:09:36 |
| Contract | [`0x632a…3e21`](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) | [`0xEAda…9d66`](https://sepolia.etherscan.io/address/0xEAda571CA31A5e73397da6a678A6eCdc51c69d66#code) |
| Creation receipt | [Success · block 26,686,779](https://etherscan.io/tx/0x7e5a9c8dcc49d9f173ba1487222dd32e366bc3ce3bb91d60a9d3dd9d3c9ef153) | [Success · block 12,382,290](https://sepolia.etherscan.io/tx/0xaa7a3fea037631394e711aafb885d78777110b6f62e285243376e4b3c88f4564) |
| Deployer nonce | 2 | 20 |
| Gas limit | 4,041,334 | 22,900,895 |
| Gas used | 2,694,223 | 18,413,787 |
| Source | [Etherscan](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) · [Sourcify](https://sourcify.dev/server/v2/contract/1/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21) | [Sepolia Etherscan](https://sepolia.etherscan.io/address/0xEAda571CA31A5e73397da6a678A6eCdc51c69d66#code) |

**Ethereum mainnet** · [`0x632aB1c29DBc91fec76AC87854f3B3F59da13e21`](https://etherscan.io/token/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21)

**Sepolia only** · [`0xEAda571CA31A5e73397da6a678A6eCdc51c69d66`](https://sepolia.etherscan.io/token/0xEAda571CA31A5e73397da6a678A6eCdc51c69d66)

Both receipts show the same deployer, `0xC5BE05D121e01cE6dF75aBE5ed859796f27a9fCa`, and an initial mint of **13,000,000,000 TIBET** to the Foundation Safe, `0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1`, on each network. The Sepolia tokens are for testing only.

### Mainnet verification

At deployment, the Safe received all **13,000,000,000 TIBET** and general transfers were disabled. In the [first distribution](https://etherscan.io/tx/0x2057dbf4bcb9501d66262e7676e4cade97f2658dc5f868dd0c480bf06bb3b7ea) at 15:38:47 UTC on 22 December, each of the five Safe owners received 1 TIBET. That left **12,999,999,995 TIBET** in the Safe. The supply remained unchanged. The Safe can distribute before general transfers open.

On 23 December, the [Foundation Safe](https://app.safe.global/home?safe=eth:0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1) showed version 1.5.0, three required confirmations from five owners, no enabled modules, no transaction guard and the 1.5.0 compatibility fallback handler. This is a dated observation. For current transfer status, read `transfersEnabled()` on [Etherscan](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#readContract).

### Runtime verification

The RC25 build reproduced the 11,304 bytes of runtime code on each chain after accounting for constructor-set immutables. The only differences between networks were the contract address, chain ID and cached EIP-712 domain separator. Etherscan labelled mainnet **Exact Match** and Sepolia **Similar Match**. We compared the deployed bytes independently for each address.

| Chain | Runtime Keccak-256 |
| --- | --- |
| Mainnet | `0x7954afd77737e5f586238c8f55a51a02a56141353e1b067bd286594f4e153c55` |
| Sepolia | `0x8ea230c32112139640a8a66cc9d92bf45343c7232c77a9760989cc0b21b25782` |

To check either hash, set `RPC_URL` for that network and `TOKEN_ADDRESS` to the corresponding contract above. Match the chain ID before comparing the result.

```sh
cast chain-id --rpc-url "$RPC_URL"
code="$(cast code "$TOKEN_ADDRESS" --rpc-url "$RPC_URL")" || exit 1
cast keccak "$code"
```

### Reproduce the creation input

Both transactions used the same 14,638 bytes of creation code and ABI-encoded Safe address. The Keccak-256 hash is `0x2b2126fa0c1479379ee4f4f9effe42e0a3086a4b071ae2c60d6ebe6eb6000889`. This hash covers the creation input, which differs from the transaction hash and the runtime code hash.

Use the [pinned toolchain](SETUP.md) in a fresh clone with all five submodules. The following commands are local and do not send a transaction.

```sh
git checkout --detach 6f7087ca759bc3851c664293161caed4901a6b85 || exit 1
git submodule update --init --recursive || exit 1
code="$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)" || exit 1
args="$(cast abi-encode 'constructor(address)' 0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1)" || exit 1
cast keccak "$code${args#0x}"
```

[RC25 tests](../audits/New-Tibet-Coin-RC25-Tests.pdf) · [Cure53 final report](../audits/NTF-01-report.v4.pdf) · [Deployment checklist](DEPLOYMENT.md#deployment-record)

## Recent Sepolia deployment attempts

**Historical records only.** No public Sepolia deployment of v20 is recorded here.

These transaction facts were checked against RPC receipts on 2 December 2026. October attempts
used deployer [0xc61F…5c83](https://sepolia.etherscan.io/address/0xc61Fd873d872b610Bc1b83Be36892Cbf3c445c83)
and Safe [0x407A…443e](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e).
The December attempts used deployer [0xC5BE…9fCa](https://sepolia.etherscan.io/address/0xC5BE05D121e01cE6dF75aBE5ed859796f27a9fCa)
and Safe [0xf8F7…11b1](https://sepolia.etherscan.io/address/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1).

| Attempt (2026, UTC) | Receipt and signed gas limit / gas used |
| --- | --- |
| 5 October, 13:44:36 · nonce 0 | [e705f9a0…](https://sepolia.etherscan.io/tx/0xe705f9a0ddf12474ba2d95854293489f7b9250b405a14b2ee946b7d98190c6ca) · success · 2,548,092 / 1,960,071 |
| 23 October, 14:25:48 · nonce 1 | [da8fce46…](https://sepolia.etherscan.io/tx/0xda8fce4674d77737ae9527b2fe74d5242add48eeab7a1a785dd1cde8bcbf9747) · failed, out of gas · 2,547,962 / 2,547,962 |
| 23 October, 14:32:36 · nonce 2 | [51930460…](https://sepolia.etherscan.io/tx/0x51930460f3af530d66f1144b660628438a795785242b2bb3df34b72d084d8046) · failed, out of gas · 3,919,942 / 3,919,942 |
| 23 October, 14:37:48 · nonce 3 | [5920006f…](https://sepolia.etherscan.io/tx/0x5920006f86cda867a8769fcf98042e91552a5819297daaaca69d348fcccf448d) · success · 15,679,768 / 13,190,149 |
| 1 December, 21:53:24 · nonce 9 | [4da30835…](https://sepolia.etherscan.io/tx/0x4da30835f049ff304905f82b0762c988bdc85b9ea986d9fadc91ec58e7888efb) · success · 15,679,864 / 13,190,161 |
| 2 December, 11:08:12 · nonce 10 | [c32d9e3f…](https://sepolia.etherscan.io/tx/0xc32d9e3f609c6ea81af6261a1a6d853eec1c5d9544b6f3aebfa4828d692b378c) · success · 15,679,864 / 13,190,161 |

The 1 December token is [0x26E5…9fC2](https://sepolia.etherscan.io/address/0x26E5Fa858C4231A85beE8B67D07Ac2850d959fC2).
The 2 December token is [<code>0x8C73470F<wbr>00dBD32E<wbr>86560BEb<wbr>A10b385C<wbr>955D1ee5</code>](https://sepolia.etherscan.io/address/0x8C73470F00dBD32E86560BEbA10b385C955D1ee5).
Both mined creation-input hashes matched the earlier reference <code>0x771d4a4c<wbr>71bdf086<wbr>753eceff<wbr>38d2e266<wbr>92317f16<wbr>f683e1f9<wbr>f101ddf8<wbr>189510f1</code>. For v25, use [step 4a to check the hash for the selected Safe](DEPLOYMENT.md#step-4). Earlier checkout SHAs and
pre-signing approval records remain to be reconciled.

**Historical v19 rehearsal.** The operator confirmed completion of deployment steps 1–6 on
2 December using `audit-candidate-v19`, commit
<code>50c2b34a<wbr>046ec795<wbr>c1fe87d4<wbr>54d816c2<wbr>3b3527d9</code>.
The receipt succeeded, and RPC checks confirmed the approved Safe, full initial supply and
locked transfers. [Sourcify reports exact creation and runtime matches](https://sourcify.dev/server/v2/contract/11155111/0x8C73470F00dBD32E86560BEbA10b385C955D1ee5).
The separate token exercises in steps 7–11 are not included in this completed run.
Retain the token address, deployment transaction, tag/SHA and completed deployment note with
pre-signing gas figures, both operators’ independent receipt checks and source/bytecode results
alongside the [2 December Cure53 report for v19](../audits/NTF-01-report.v2.pdf).

## Previous Sepolia test deployment

The previous `TIBETLOCKED2` implementation was deployed and exercised on Sepolia on 28 September
2026.

| Property | Value |
| --- | --- |
| Network | Ethereum Sepolia (`11155111`) |
| Token contract | [`0x285f8792392b4D90c10C235BDaF6525eDcB17364`](https://sepolia.etherscan.io/address/0x285f8792392b4D90c10C235BDaF6525eDcB17364#code) |
| Foundation Safe | [`0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) |
| Deployment transaction | [`0x49695321...2436998`](https://sepolia.etherscan.io/tx/0x49695321d1a022d6235d481b1ffca66754c834af40ed781a7aa429bfb2436998) |
| Transfer-release transaction | [`0x48728d1b...f232215`](https://sepolia.etherscan.io/tx/0x48728d1bffd374cd74d09e3f373a682463c6e2600f2d8ffe6b4d4c2bcf232215) |
| Source verification | Etherscan verified; Sourcify exact match |
| Current transfer state | Permanently enabled |

The test sequence confirmed that the Foundation Safe could distribute tokens while transfers were
locked, recipient accounts could not transfer or burn, the Safe could release transfers through
its multisig process, and recipient accounts could transfer after release. Because release is
one-way, this particular test deployment cannot be returned to its locked state.

Superseded immutable test contracts:

- `TIBETLOCKED`: [`0x2c669404b2fdbdde12709283BB6170689F2b66e2`](https://sepolia.etherscan.io/address/0x2c669404b2fdbdde12709283BB6170689F2b66e2#code)
- Restricted `TIBET`: [`0x121EDEfc0e2E582D7222CC7e18037b9c8475EF85`](https://sepolia.etherscan.io/address/0x121EDEfc0e2E582D7222CC7e18037b9c8475EF85#code)
- Unrestricted V1: [`0xD3D65E039fAC0b2924594061BE79E8089A0367d3`](https://sepolia.etherscan.io/address/0xD3D65E039fAC0b2924594061BE79E8089A0367d3#code)

## Audit candidates by pull request

The table shows the first tag containing each change. The notes identify guides written for an earlier candidate. PR #34 has two tagged revisions. A tag identifies a snapshot. See [audit status](../README.md#audit-status-of-the-v19-baseline) for Cure53’s findings.

| Candidate | Pull requests | Scope |
| --- | --- | --- |
| [v25](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v25) | [#50](https://github.com/AlexJupiter/new-tibet-coin/pull/50) | Check the selected Safe’s creation hash automatically and use MetaMask with Trezor for deployment. |
| [v24](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v24) | [#49](https://github.com/AlexJupiter/new-tibet-coin/pull/49) | Show the trace during preflight and use one gas rule before signing and submission. Solidity unchanged from v21. |
| [v23](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v23) | [#48](https://github.com/AlexJupiter/new-tibet-coin/pull/48) | Check Docker before local preflight and simplify RPC setup. |
| [v22](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v22) | [#47](https://github.com/AlexJupiter/new-tibet-coin/pull/47) | Shared deployment guide for both Sepolia rehearsals and mainnet. |
| [v21](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v21) | [#42](https://github.com/AlexJupiter/new-tibet-coin/pull/42), [#43](https://github.com/AlexJupiter/new-tibet-coin/pull/43), [#45](https://github.com/AlexJupiter/new-tibet-coin/pull/45), [#46](https://github.com/AlexJupiter/new-tibet-coin/pull/46) | PRs #42, #43 and #45 documented v20. PR #46 addressed the grant and signing findings. |
| [v20](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v20) | [#35](https://github.com/AlexJupiter/new-tibet-coin/pull/35), [#36](https://github.com/AlexJupiter/new-tibet-coin/pull/36), [#37](https://github.com/AlexJupiter/new-tibet-coin/pull/37), [#41](https://github.com/AlexJupiter/new-tibet-coin/pull/41) | PRs #35–37 documented v19. PR #41 added manual grants. |
| [v19](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v19) | [#34](https://github.com/AlexJupiter/new-tibet-coin/pull/34) | Final revision of PR #34 for the Cure53 follow-up. |
| [v18](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v18) | [#34](https://github.com/AlexJupiter/new-tibet-coin/pull/34) | Earlier draft of PR #34, superseded by v19. |
| [v17](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v17) | [#33](https://github.com/AlexJupiter/new-tibet-coin/pull/33) | Receipt and transaction verification. |
| [v16](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v16) | [#32](https://github.com/AlexJupiter/new-tibet-coin/pull/32) | Sepolia Safe correction. |
| [v15](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v15) | [#31](https://github.com/AlexJupiter/new-tibet-coin/pull/31) | Checks beside each command. |
| [v14](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v14) | [#30](https://github.com/AlexJupiter/new-tibet-coin/pull/30) | Mac setup. |
| [v13](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v13) | [#29](https://github.com/AlexJupiter/new-tibet-coin/pull/29) | Mac Terminal walkthrough. |
| [v12](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v12) | [#28](https://github.com/AlexJupiter/new-tibet-coin/pull/28) | Shared deployment commands. |
| [v11](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v11) | [#19](https://github.com/AlexJupiter/new-tibet-coin/pull/19), [#20](https://github.com/AlexJupiter/new-tibet-coin/pull/20), [#21](https://github.com/AlexJupiter/new-tibet-coin/pull/21), [#22](https://github.com/AlexJupiter/new-tibet-coin/pull/22), [#23](https://github.com/AlexJupiter/new-tibet-coin/pull/23), [#24](https://github.com/AlexJupiter/new-tibet-coin/pull/24), [#25](https://github.com/AlexJupiter/new-tibet-coin/pull/25), [#26](https://github.com/AlexJupiter/new-tibet-coin/pull/26), [#27](https://github.com/AlexJupiter/new-tibet-coin/pull/27) | PRs #19–23 accompanied the v10 audit. PRs #24–27 covered fixes and deployment instructions. |
| [v10](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v10) | [#10](https://github.com/AlexJupiter/new-tibet-coin/pull/10), [#11](https://github.com/AlexJupiter/new-tibet-coin/pull/11), [#12](https://github.com/AlexJupiter/new-tibet-coin/pull/12), [#13](https://github.com/AlexJupiter/new-tibet-coin/pull/13), [#14](https://github.com/AlexJupiter/new-tibet-coin/pull/14), [#16](https://github.com/AlexJupiter/new-tibet-coin/pull/16), [#17](https://github.com/AlexJupiter/new-tibet-coin/pull/17), [#18](https://github.com/AlexJupiter/new-tibet-coin/pull/18) | Sepolia testing and the shared release build. |
| [v9](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v9) | [#9](https://github.com/AlexJupiter/new-tibet-coin/pull/9) | Hardware wallet verification. |
| [v8](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v8) | [#8](https://github.com/AlexJupiter/new-tibet-coin/pull/8) | Network and Safe checks. |
| [v7](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v7) | [#7](https://github.com/AlexJupiter/new-tibet-coin/pull/7) | Build and security checks. |
| [v6](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v6) | [#6](https://github.com/AlexJupiter/new-tibet-coin/pull/6) | Dependency verification. |
| [v5](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v5) | [#5](https://github.com/AlexJupiter/new-tibet-coin/pull/5) | Ethereum RPC endpoints. |
| [v4](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v4) | [#4](https://github.com/AlexJupiter/new-tibet-coin/pull/4) | Simplified deployment instructions. |
| [v3](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v3) | [#3](https://github.com/AlexJupiter/new-tibet-coin/pull/3) | Production deployment steps. |
| [v2](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v2) | [#1](https://github.com/AlexJupiter/new-tibet-coin/pull/1), [#2](https://github.com/AlexJupiter/new-tibet-coin/pull/2) | Transfer restrictions and audit preparation. |
| [v1](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v1) | — | Initial audit package. |

**Closed without merging** · [#15](https://github.com/AlexJupiter/new-tibet-coin/pull/15), [#38](https://github.com/AlexJupiter/new-tibet-coin/pull/38), [#39](https://github.com/AlexJupiter/new-tibet-coin/pull/39), [#40](https://github.com/AlexJupiter/new-tibet-coin/pull/40), [#44](https://github.com/AlexJupiter/new-tibet-coin/pull/44). No candidate was cut from these PRs.

---

[↑ Back to top](#deployment-history) · [Audit status](../README.md#audit-status-of-the-v19-baseline) · [All guides](../README.md)
