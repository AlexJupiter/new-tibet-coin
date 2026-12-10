# TIBET unlock schedule review

Review the complete candidate commit against `audit-candidate-v19` (`50c2b34a046ec795c1fe87d454d816c23b3527d9`). Record the full candidate SHA in the review and the Sepolia deployment record. Cure53's December 2026 fix verification covers v19. The new token bytecode and deployment changes await review. [Final v19 report](audits/NTF-01-report.v2.pdf) · [Historical scope and remediation](https://github.com/AlexJupiter/new-tibet-coin/blob/audit-candidate-v19/AUDIT_SCOPE.md)

## Code and configuration

- Review `src/NewTibetCoin.sol`, `src/UtcCalendar.sol` and inherited ERC-20, Burnable, Permit, Votes and Nonces behavior. Dependencies are OpenZeppelin v5.6.0 (`56a3de2cea907c9a500d32e70c275f68393b7ba6`) and forge-std v1.11.0 (`8e40513d678f392f398620b3ef2b418648b33e89`).
- Verify Solidity 0.8.37, Cancun target, optimizer on with 200 runs, via IR off, Foundry 1.8.4 and Slither 0.11.6. Review the pinned submodules, build settings, deployment and preview scripts, tests and CI.
- Review the target-fork gas policy, nonce and address binding, creation input and hardware-wallet signing path in [the walkthrough](README.md#deploy-on-sepolia-or-ethereum-mainnet) and [the rehearsal and distribution procedure](DEPLOYMENT.md).

## Properties to check

1. The constructor mints the entire 13 billion TIBET once to an immutable address with deployed code. Only burns can reduce supply. Operators independently authenticate the receiving Safe and its configuration.
2. Before listing only the Safe may transfer or burn its balance. Only the Safe may activate transfers, once, at the execution block's timestamp. The Safe cannot later pause transfers or adjust activation.
3. Only the Safe publishes immutable schedules or distributes its own tokens under one. A holder can receive one active allocation at a time. Independent balances, subsequent purchases and the voting units of a locked holder are preserved. Ordinary Safe transfers deliver unscheduled tokens.
4. The launch schedules release at months 0/3/6/9 and 12/15/18/21/24/27/30/33. Future schedules first shift activation by whole UTC days. Measure each calendar anniversary from that shifted anchor at the original time of day, clamping to the target month's final day. Check leap years, month-end recovery, field limits and late issuance.
5. The remaining lock is monotonic for each allocation. Cumulative rounding releases every base unit by maturity. Transfers, allowance spends and burns, including by the Safe as spender, preserve the floor. Permit and delegation cannot bypass it. Vote checkpoints and total supply stay consistent.
6. Reconcile every irreversible distribution and verify the exact activation calldata. Rehearse the reviewed artifact on public Sepolia before production approval.

The Foundation selects recipients, amounts, schedules and the listing transaction. External Safe administration, off-chain entitlement records, exchange and staking integrations, and tax treatment have separate owners. [Token terms and examples](TRANSFER_RESTRICTIONS.md)
