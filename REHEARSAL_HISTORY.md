# Sepolia deployment attempt history

These are known on-chain attempts, checked against transaction and receipt data on 2 December
2026. A successful deployment receipt establishes contract creation. A complete rehearsal also
requires the approved commit, pre-signing record, both operators' checks and the behavioural
exercises in README steps 7–11. The historical records below do not establish that the current
candidate has completed that rehearsal.

## October attempts referenced by the audit

All four creations below used Sepolia (`11155111`), deployer
`0xc61Fd873d872b610Bc1b83Be36892Cbf3c445c83` and constructor Safe
`0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`.

| Date and time (UTC) | Nonce | Receipt | Signed gas limit / gas used | Transaction |
| --- | --- | --- | --- | --- |
| 5 October 2026, 13:44:36 | 0 | Success (`1`) | 2,548,092 / 1,960,071 | [e705f9a0…](https://sepolia.etherscan.io/tx/0xe705f9a0ddf12474ba2d95854293489f7b9250b405a14b2ee946b7d98190c6ca) |
| 23 October 2026, 14:25:48 | 1 | Failed (`0`), out of gas | 2,547,962 / 2,547,962 | [da8fce46…](https://sepolia.etherscan.io/tx/0xda8fce4674d77737ae9527b2fe74d5242add48eeab7a1a785dd1cde8bcbf9747) |
| 23 October 2026, 14:32:36 | 2 | Failed (`0`), out of gas | 3,919,942 / 3,919,942 | [51930460…](https://sepolia.etherscan.io/tx/0x51930460f3af530d66f1144b660628438a795785242b2bb3df34b72d084d8046) |
| 23 October 2026, 14:37:48 | 3 | Success (`1`) | 15,679,768 / 13,190,149 | [5920006f…](https://sepolia.etherscan.io/tx/0x5920006f86cda867a8769fcf98042e91552a5819297daaaca69d348fcccf448d) |

The nonce-0 contract was
[`0x8F7E653Ca0a6Eba7F3da162ea0380d737880DB92`](https://sepolia.etherscan.io/address/0x8F7E653Ca0a6Eba7F3da162ea0380d737880DB92).
The failed nonce-1 and nonce-2 attempts consumed their nonces and created no persistent contract.
Their computed addresses were `0x62891A862Ff8f9d84C37888D7359e8a1865D06B0` and
`0x5AC15C6298a10Af439b51790fa05675a353afE97` respectively.
The successful nonce-3 retry created
[`0x77e518f459F569da205119A16aE7C6d48e67275c`](https://sepolia.etherscan.io/address/0x77e518f459F569da205119A16aE7C6d48e67275c).
These superseded test deployments do not replace the required rehearsal of the final candidate.
The exact checkout SHAs and contemporaneous operator approvals for these attempts remain to be
reconciled with the original deployment records.

Discovery source was [the deployer's Blockscout transaction index](https://eth-sepolia.blockscout.com/address/0xc61Fd873d872b610Bc1b83Be36892Cbf3c445c83).
Transaction hashes, senders, nonces, gas limits, receipt status, gas used, blocks and timestamps
were then read from the Sepolia RPC. The failed receipts used their entire signed gas limits,
consistent with the indexer's out-of-gas classifications.

## 1 December 2026 deployment

| Property | Recorded value |
| --- | --- |
| Network | Sepolia (`11155111`) |
| Time (UTC) | 21:53:24 |
| Transaction | [4da30835…](https://sepolia.etherscan.io/tx/0x4da30835f049ff304905f82b0762c988bdc85b9ea986d9fadc91ec58e7888efb) |
| Deployer | `0xC5BE05D121e01cE6dF75aBE5ed859796f27a9fCa` |
| Mined nonce | `9` |
| Token | [`0x26E5Fa858C4231A85beE8B67D07Ac2850d959fC2`](https://sepolia.etherscan.io/address/0x26E5Fa858C4231A85beE8B67D07Ac2850d959fC2) |
| Foundation Safe | `0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1` |
| Receipt status / block | Success (`1`) / `12,252,850` |
| Signed gas limit / gas used | `15,679,864` / `13,190,161` |
| Source verification | [Sourcify exact creation and runtime match](https://sourcify.dev/#/lookup/0x26E5Fa858C4231A85beE8B67D07Ac2850d959fC2) |

Mined creation-input hash

```text
0x771d4a4c71bdf086753eceff38d2e26692317f16f683e1f9f101ddf8189510f1
```

Rebuilding the token at the v17 source/build baseline with its recorded Safe constructor argument
produced the same creation-input hash. This is a reconstruction after mining. It does not recover
the original pre-signing approval record. The original checkout's full SHA, saved pre-signing
values, two operators' signed-off records and complete steps 7–11 evidence have not been
established here. This deployment is not recorded as a completed v17 or v18 rehearsal.

## Earlier deployments

The [README's September record](README.md#previous-sepolia-test-deployment) retains the
28 September deployment and superseded earlier contract addresses. Add any further recovered
attempts with their outcome and evidence. This ledger covers known token attempts and does not
claim an exhaustive history of every deployer account.
