# TIBET quarterly unlocks

## Issuance and release

Only the immutable Foundation Safe can publish additional schedules or distribute an allocation. Signers call `distributeLocked(recipient, amount, scheduleId)` on the verified token with zero ETH. Enter amounts in token base units (18 decimals). An ordinary `transfer` from the Safe delivers unrestricted principal and never creates an allocation. Use a separate address for each simultaneous allocation. The destination may already own independently acquired TIBET.

The Safe calls `enableTransfers()` once at the Date of Public Tradability, when public exchange trading begins. Its block timestamp becomes `transfersEnabledAt` and is the shared UTC anchor for **every** schedule. Before that transaction, the Safe can distribute or burn its balance. Other holders can approve allowances and delegate votes. The token enforces a zero spendable balance for these holders until activation.

| ID | Holders | Release months from activation | Share per instalment |
| --- | --- | --- | --- |
| 1 | Early investors | 0, 3, 6, 9 | 25% |
| 2 | Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 12.5% |

Each anniversary uses the original UTC day and time. For a 31 January activation at 14:37:11 UTC, the first two quarterly anniversaries are 30 April and 31 July, both at 14:37:11 UTC. The contract handles leap years and Gregorian century exceptions. A release takes effect in the first block at or after the anniversary.

The Safe can call `addSchedule(firstUnlockMonths, instalments)` for a new round. Both parameters are unsigned 16-bit integers and the count must be positive. `ScheduleAdded` publishes each unique ID and immutable terms. Late distributions immediately inherit any elapsed releases. A fully matured address may receive a new allocation.

## Holder balances

- `balanceOf(holder)` includes all tokens in the wallet.
- `allocations(holder)` returns the schedule ID and original principal. ID zero identifies a wallet without a recorded allocation. A matured record can have a nonzero ID.
- `lockedBalanceOf(holder)` returns original principal minus the cumulative unlocked share, rounded down in base units when computing the unlocked share. The final instalment releases the remainder.
- `spendableBalanceOf(holder)` returns the amount available for an ordinary transfer or burn now. After activation it includes incoming purchases and any unlocked principal remaining in the wallet.

ERC-20 transfers, burns and allowance spending enforce the same floor. Approvals and permits can exceed the spendable balance. Voting power tracks the full delegated balance, including tokens under lock.

An investor receiving 1,000 TIBET can spend 250 at activation. After spending those tokens, the holder has 750 locked. At the three-month anniversary, another 250 becomes spendable. A separate purchase of 100 TIBET after activation adds 100 to the spendable balance.

## Staking and Foundation sign-off

The agreements permit staking. Locked tokens stay in the receiving wallet until release. A staking design for those tokens must account for balances in place. The Foundation's adviser should confirm the tax treatment of delivering beneficial ownership directly to holders.
