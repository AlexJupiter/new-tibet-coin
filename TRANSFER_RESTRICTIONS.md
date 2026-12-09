# TIBET quarterly unlocks and approved custody moves

## Issuance and release

Only the immutable Foundation Safe can publish additional schedules or distribute an allocation. Signers call `distributeLocked(recipient, amount, scheduleId)` on the verified token with zero ETH. Enter amounts in token base units (18 decimals). An ordinary `transfer` from the Safe delivers unrestricted principal and never creates an allocation. Use a separate address for each simultaneous allocation. The destination may already own independently acquired TIBET.

The Safe calls `enableTransfers()` once at the Date of Public Tradability, when public exchange trading begins. Its block timestamp becomes `transfersEnabledAt` and is the shared UTC anchor for **every** schedule. Before that transaction, the Safe can distribute or burn its balance. Other holders can approve and delegate. Their only permitted balance reduction is an approved custody move.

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

## Custody and affiliate transfers

1. The holder opens `/move-locked-funds/`, connects on the correct network, enters the custodian or affiliate address and signs `requestCustodyMove(destination)` with zero ETH. They can cancel with `cancelCustodyMove(nonce)`.
2. The Foundation verifies the holder's relationship to the destination off-chain. Signers read `custodyRequests(source)` on the verified token and compare the destination and request number with the holder's request.
3. In Safe Transaction Builder, call either `approveCustodyMove(source, destination, nonce)` or `declineCustodyMove(source, destination, nonce)` on the verified token with zero ETH. Approval executes the move. A cancelled, replaced, declined or executed request cannot authorize another move. Failed execution rolls back atomically.
4. Approval moves exactly the remaining locked amount at execution. It moves the allocation's original principal and schedule, leaves the source's unlocked balance in place, and emits `CustodyMoved`. A destination may already hold unrestricted tokens. A destination that acquired an active allocation in the interim cannot receive the move. A request that matures before approval can be cancelled or declined.

For an investor who received 1,000 TIBET, approval immediately after activation moves 750 TIBET. Approval at the next quarterly anniversary moves 500. The next instalment at the destination is still 250 in either case.

### Holder page

Serve the contents of [web/move-locked-funds](web/move-locked-funds) at `https://newtibet.com/move-locked-funds/`, with its index also reachable at the extensionless URL. The page uses an injected Ethereum wallet and reads the connected chain. Set the verified token address in `deployments.json` under `"0xaa36a7"` (Sepolia) or `"0x1"` (Ethereum). Publish a chain entry only after verifying that deployment. An empty deployment list keeps signing disabled. Run `node --test test/custody-page.test.cjs` to exercise the page.

## Staking and Foundation sign-off

The agreements permit staking. A non-custodial staking design could measure locked balances while tokens stay in the holder's wallet. A staking service that takes custody needs separate rules for deposits, rewards, withdrawals and continued enforcement of the lock. The implemented custody move requires holder initiation and individual Safe approval. It supplies no general staking transfer permission. The Foundation's adviser should confirm the tax treatment of delivering beneficial ownership directly to holders.
