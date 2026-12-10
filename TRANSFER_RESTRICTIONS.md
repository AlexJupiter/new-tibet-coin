# TIBET unlock schedules

## Issuance and release

Only the immutable Foundation Safe can publish additional schedules or distribute an allocation. Signers call `distributeLocked(recipient, amount, scheduleId)` on the verified token with zero ETH. Enter amounts in token base units (18 decimals). An ordinary `transfer` from the Safe delivers unrestricted principal and never creates an allocation. Use a separate address for each simultaneous allocation. The destination may already own independently acquired TIBET.

The Safe calls `enableTransfers()` once at the Date of Public Tradability, when public exchange trading begins. Its block timestamp becomes `transfersEnabledAt` and is the shared UTC anchor for **every** schedule. Before that transaction, the Safe can distribute or burn its balance. Other holders can approve allowances and delegate votes. The token enforces a zero spendable balance for these holders until activation.

| ID | Holders | Release months from activation | Share per instalment |
| --- | --- | --- | --- |
| 1 | Early investors | 0, 3, 6, 9 | 25% |
| 2 | Founding team | 12, 15, 18, 21, 24, 27, 30, 33 | 12.5% |

Each launch anniversary uses the original UTC day and time. For a 31 January activation at 14:37:11 UTC, the first two quarterly anniversaries are 30 April and 31 July, both at 14:37:11 UTC. The contract handles leap years and Gregorian century exceptions. A release takes effect in the first block at or after the anniversary.

## Future rounds

The Foundation can publish a round with `addSchedule(firstUnlockMonths, instalments, startOffsetDays, intervalMonths)`. The four unsigned 16-bit integers are also the return values of `schedules(id)`, in that order. Both the count and interval must be positive. The two-argument `addSchedule(firstUnlockMonths, instalments)` publishes a quarterly schedule with zero day offset. Each call emits `ScheduleAdded` with its unique ID and all four immutable terms.

1. Add `startOffsetDays × 86,400` seconds to the activation timestamp to get the schedule's UTC anchor.
2. Instalment number `i` (starting at zero) falls `firstUnlockMonths + i × intervalMonths` calendar months after that anchor. Each date clamps independently. The final instalment releases the rounding remainder.

For example, the Safe could publish `addSchedule(0, 12, 60, 1)`. Activation on 31 January 2027 at 14:37:11 UTC gives a first release on 1 April 2027, a second on 1 May and a final release on 1 March 2028, all at the same UTC time. Only the investor and team schedules are created at deployment.

A grant issued after its first release is immediately spendable for the elapsed instalments. Once the final anniversary has passed, the entire new grant is immediately spendable. A wallet whose previous allocation has fully matured can receive a new one. [Preview and reconcile distributions](DEPLOYMENT.md#distribution-and-irreversible-release)

## Holder balances

- `balanceOf(holder)` includes all tokens in the wallet.
- `allocations(holder)` returns the schedule ID and original principal. ID zero identifies a wallet without a recorded allocation. A matured record can have a nonzero ID.
- `lockedBalanceOf(holder)` returns original principal minus the cumulative unlocked share, rounded down in base units when computing the unlocked share. The final instalment releases the remainder.
- `spendableBalanceOf(holder)` returns the amount available for an ordinary transfer or burn now. After activation it includes incoming purchases and any unlocked principal remaining in the wallet.

ERC-20 transfers, burns and allowance spending enforce the same floor. Approvals and permits can exceed the spendable balance. Voting power tracks the full delegated balance, including tokens under lock.

An investor receiving 1,000 TIBET can spend 250 at activation. After spending those tokens, the holder has 750 locked. At the three-month anniversary, another 250 becomes spendable. A separate purchase of 100 TIBET after activation adds 100 to the spendable balance.

## Staking and Foundation sign-off

The agreements permit staking. Locked tokens stay in the receiving wallet until release. A staking design for those tokens must account for balances in place. The Foundation's adviser should confirm the tax treatment of delivering beneficial ownership directly to holders.
