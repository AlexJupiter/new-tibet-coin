# New Tibet Coin 1.0.0 · Ethereum mainnet

**Deployed 22 December 2026 at 15:16:23 UTC** · Ethereum chain ID 1 · [Block 26,686,779](https://etherscan.io/tx/0x7e5a9c8dcc49d9f173ba1487222dd32e366bc3ce3bb91d60a9d3dd9d3c9ef153)

The [NewTibetCoin contract](https://etherscan.io/address/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21#code) created 13 billion TIBET for the Foundation Safe. Each token has 18 decimals. Holders can delegate votes, issue signed allowances and burn spendable tokens. The contract has no upgrade mechanism or further minting function.

| Release field | Value |
| --- | --- |
| Contract | [`0x632aB1c29DBc91fec76AC87854f3B3F59da13e21`](https://etherscan.io/token/0x632aB1c29DBc91fec76AC87854f3B3F59da13e21) |
| Foundation Safe | [`0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1`](https://etherscan.io/address/0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1) |
| Mainnet tag target | `mainnet-v1.0.0` → [`6f7087ca759bc3851c664293161caed4901a6b85`](https://github.com/AlexJupiter/new-tibet-coin/commit/6f7087ca759bc3851c664293161caed4901a6b85) |
| Reviewed source | [audit-candidate-v25](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v25) · [Passing CI](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/50596327370) |
| Build | Foundry 1.8.4, Solidity 0.8.37, Cancun, optimizer enabled for 200 runs, via IR disabled, OpenZeppelin Contracts 5.6.0 |

General transfers started disabled. Opening them is irreversible and leaves individual grant locks intact. A Safe quorum controls when each grant’s cumulative release increases. The holder chooses the destination for a move and can return the full remaining lock to the Safe.

## Evidence

- [Deployment and verification](HISTORY.md#mainnet-verification) · [Mainnet JSON](../deployments/mainnet.json) · [Sepolia JSON](../deployments/sepolia.json)
- [Sepolia rehearsal, 21 December](SEPOLIA-RC25.md) covers grant moves, returns, release schedules, rounding, wallet operations and failed attempts.
- [Cure53 final report](../audits/NTF-01-report.v4.pdf) confirms fixes for all four findings. The RC25 review addressed the two RC20 findings.
- [Project test report](../audits/New-Tibet-Coin-RC25-Tests.pdf) lists 53 named checks. Both Foundry runs passed, including Amsterdam. Slither reported zero findings.

## Release files

The documentation and reports were collected after deployment. The source revision above identifies the code used for deployment. Verify the two release attachments with SHA-256.

```text
3513d201818779396eb9a7e26f7c51041996c641073146c2562943d497acd8e5  NTF-01-report.v4.pdf
07a4671613c466593dfa0353236febdb8c6f86a37c562d020555c30e8b7db66b  New-Tibet-Coin-RC25-Tests.pdf
```
