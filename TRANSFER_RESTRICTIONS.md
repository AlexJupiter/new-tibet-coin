# TIBET unlock schedules

## Issuance and release

Only the immutable Foundation Safe can publish additional schedules or distribute an allocation. Signers call `distributeLocked(recipient, amount, scheduleId)` on the verified token with zero ETH. Enter amounts in token base units (18 decimals). An ordinary `transfer` from the Safe delivers unrestricted principal and never creates an allocation. Use a separate address for each simultaneous allocation. The destination may already own independently acquired TIBET.

The Safe calls `enableTransfers()` once at the Date of Public Tradability, when public exchange trading begins. Its block timestamp becomes `transfersEnabledAt` and is the shared UTC anchor for **every** schedule. Before that transaction, the Safe can distribute or burn its balance. Other holders can approve allowances and delegate votes. The token enforces a zero spendable balance for these holders until activation.

| ID | Holders | Days from activation | Share of original grant |
| --- | --- | --- | --- |
| 1 | Early investors | 0, 90, 180, 270 | 25% |
| 2 | Founding team | 365, 455, 545, 635, 725, 815, 905, 995 | 12.5% |

A day is exactly 86,400 seconds. Tokens become spendable in the first block at or after the boundary. With activation on 31 January 2027 at 14:37:11 UTC, the investor's final release is 28 October 2027 and the team's is 22 October 2029, both at 14:37:11 UTC. Before distribution, confirm that the agreed terms specify these fixed durations and the same listing trigger.

## Future rounds

In Safe Transaction Builder choose `addSchedule(daysAfterActivation, daysBetweenReleases, instalments)`. Enter **days** in the first two fields, for example `30` or `0.00347222`. Type the values directly without quotation marks. The first delay can be zero. The interval and instalment count must be positive.

The day fields accept ordinary decimal text with digits on both sides of any point, up to 18 fractional places and 24 characters in total. The contract converts each duration once to the nearest whole second (half rounds up). It rejects a positive duration that rounds to zero or a duration above the uint32 range after rounding. `schedules(id)` and `ScheduleAdded` report the resulting **seconds** and the instalment count.

Instalment number `i` (starting at zero) becomes due at `transfersEnabledAt + firstDelaySeconds + i × intervalSeconds`. The final instalment releases the rounding remainder.

- **Every 30 days after day 60.** `addSchedule("60", "30", 12)` releases one twelfth on days 60 through 390, every 30 days.
- **Every 365 days.** `addSchedule("365", "365", 4)` releases 25% on days 365, 730, 1,095 and 1,460.
- **One release on day 90.** `addSchedule("90", "1", 1)` releases 100% on day 90. With only one instalment the interval is never used.

A grant issued after its first release is immediately spendable for the elapsed instalments. Once the final instalment is due, the entire new grant is immediately spendable. A wallet whose previous allocation has fully matured can receive a new one. [Preview and reconcile distributions](DEPLOYMENT.md#distribution-and-irreversible-release)

## Holder balances

- `balanceOf(holder)` includes all tokens in the wallet.
- `allocations(holder)` returns the schedule ID and original principal. ID zero identifies a wallet without a recorded allocation. A matured record can have a nonzero ID.
- `lockedBalanceOf(holder)` returns original principal minus the cumulative unlocked share, rounded down in base units when computing the unlocked share. The final instalment releases the remainder.
- `spendableBalanceOf(holder)` returns the amount available for an ordinary transfer or burn now. After activation it includes incoming purchases and any unlocked principal remaining in the wallet.

ERC-20 transfers, burns and allowance spending enforce the same floor. Approvals and permits can exceed the spendable balance. Voting power tracks the full delegated balance, including tokens under lock.

An investor receiving 1,000 TIBET can spend 250 at activation. After spending those tokens, the holder has 750 locked. On day 90, another 250 becomes spendable. A separate purchase of 100 TIBET after activation adds 100 to the spendable balance.

## Staking and Foundation sign-off

The agreements permit staking. Locked tokens stay in the receiving wallet until release. A staking design for those tokens must account for balances in place. The Foundation's adviser should confirm the tax treatment of delivering beneficial ownership directly to holders.
