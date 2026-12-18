# Sepolia deployment history

[← README](../README.md) · [October and December attempts](#recent-sepolia-deployment-attempts) · [September test](#previous-sepolia-test-deployment)

> These addresses and hashes belong to earlier versions. For a new deployment, start with the [current walkthrough](DEPLOYMENT.md) and create a [new record](DEPLOYMENT.md#deployment-record).

## Recent Sepolia deployment attempts

**Historical records only.** No public Sepolia deployment of v20 is recorded here.

These transaction facts were checked against RPC receipts on 2 December 2026. October attempts
used deployer [0xc61F…5c83](https://sepolia.etherscan.io/address/0xc61Fd873d872b610Bc1b83Be36892Cbf3c445c83)
and Safe [0x407A…443e](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e).
The December attempts used deployer [0xC5BE…9fCa](https://sepolia.etherscan.io/address/0xC5BE05D121e01cE6dF75aBE5ed859796f27a9fCa)
and the Safe in [step 2b](DEPLOYMENT.md#step-2b).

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
Both mined creation-input hashes matched the earlier reference <code>0x771d4a4c<wbr>71bdf086<wbr>753eceff<wbr>38d2e266<wbr>92317f16<wbr>f683e1f9<wbr>f101ddf8<wbr>189510f1</code>. For v21, use the [solo 2-of-3 hash](SOLO-SEPOLIA.md#recalculate-the-creation-input-hash) or the [Foundation 3-of-5 hash](DEPLOYMENT.md#step-4) for the selected Safe. Earlier checkout SHAs and
pre-signing approval records remain to be reconciled.

**Historical v19 rehearsal.** The operator confirmed completion of deployment steps 1–6 on
2 December using `audit-candidate-v19`, commit
<code>50c2b34a<wbr>046ec795<wbr>c1fe87d4<wbr>54d816c2<wbr>3b3527d9</code>.
The receipt succeeded, and RPC checks confirmed the approved Safe, full initial supply and
locked transfers. [Sourcify reports exact creation and runtime matches](https://sourcify.dev/server/v2/contract/11155111/0x8C73470F00dBD32E86560BEbA10b385C955D1ee5).
The separate token exercises in steps 7–11 are not included in this completed run.
Retain the token address, deployment transaction, tag/SHA and completed deployment note with
pre-signing gas figures, both operators’ independent receipt checks and source/bytecode results
alongside the [final Cure53 report](../audits/NTF-01-report.v2.pdf).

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

---

[↑ Back to top](#sepolia-deployment-history) · [Audit status](../README.md#audit-status-of-the-v19-baseline) · [All guides](../README.md)
