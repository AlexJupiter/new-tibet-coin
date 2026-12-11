# New Tibet Coin (TIBET)

TIBET is an immutable ERC-20 with 18 decimals. The constructor mints the entire supply of 13 billion tokens to the Foundation Safe. Holders can burn tokens, approve spending by signature and delegate votes on their full balance. [Token contract](src/NewTibetCoin.sol)

## Scheduled allocations

The Safe distributes purchased TIBET directly to holders with `distributeLocked`. At public listing it calls `enableTransfers()` once. Each scheduled release then becomes spendable automatically.

| Allocation | First release | Further releases |
| --- | --- | --- |
| Early investors | 25% at listing | 25% on days 90, 180 and 270 |
| Founding team | 12.5% on day 365 | 12.5% every 90 days through day 995 |

Each day is 86,400 seconds from activation. In Safe the Foundation enters the days after activation, the days between releases and the instalment count. Both day fields accept decimals, so the same call can use `30` days in production or `0.00347222` days (five minutes) on Sepolia. An ordinary holder can spend their full balance after listing. A scheduled holder can spend their unlocked share plus any independent purchases. Wallets can read the amount available to transfer or burn with `spendableBalanceOf(holder)`. [Interface and examples](TRANSFER_RESTRICTIONS.md) · [Transfer gas versus v19](DEPLOYMENT.md#holder-transfer-gas)

## Audit status

Cure53 verified the fixes in `audit-candidate-v19`. Independent review and a public Sepolia signing rehearsal for the unlock candidate are pending. [Final v19 report](audits/NTF-01-report.v2.pdf) · [Current review scope](AUDIT_SCOPE.md)

<a id="reproducible-build"></a>

## Build and test

Use Foundry 1.8.4 with the pinned submodules. The build targets Cancun with Solidity 0.8.37 and 200 optimizer runs.

```sh
git submodule update --init --recursive
forge build --sizes
forge test
```

The tests advance block time to just before and exactly at releases for launch and custom schedules. [Schedule tests](test/LockSchedules.t.sol)

<a id="1-check-out-the-recorded-revision-and-test-it"></a>
<a id="sepolia-only-token-exercises"></a>
<a id="sepolia-tibet-test-deployment"></a>
<a id="production-deployment"></a>

## Deploy on Sepolia or Ethereum mainnet

[Step-by-step operator walkthrough](WALKTHROUGH.md) · [Sepolia exercises](WALKTHROUGH.md#sepolia-only-token-exercises) · [Approval and deployment record](DEPLOYMENT.md) · [Distribution and activation checklist](DEPLOYMENT.md#distribution-and-irreversible-release)

<a id="recent-sepolia-deployment-attempts"></a>
<a id="previous-sepolia-test-deployment"></a>

The 2 December Sepolia rehearsal used v19. [Historical deployments and receipts](https://github.com/AlexJupiter/new-tibet-coin/blob/e4deedb5f42ce734bda339320612d3acb40ff95c/README.md#recent-sepolia-deployment-attempts)

[MIT license](LICENSE)
