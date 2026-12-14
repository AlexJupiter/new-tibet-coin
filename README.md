# TIBETunlocktest on Sepolia

> **Test deployment only.** The token below uses the [v20 contract](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v20) with only the ticker changed. This branch is for testing the grant flows. Its bytecode differs from v20.

| Deployment | Value |
| --- | --- |
| Network | Sepolia · chain ID `11155111` |
| Token Contract | [`0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57`](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57) |
| Foundation Multisig (test Safe) | [`0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) |
| Initial balance | 13,000,000,000 TIBETunlocktest in the Safe, 18 decimals |
| Initial state | General transfers disabled |
| Mint | [Block 12,338,192](https://sepolia.etherscan.io/tx/0x57c02ca759796a95c193d7acbd8b14946b45bde0716f44be283fd1341d552451) |
| Verification | [Etherscan source](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#code) · [Sourcify exact match](https://sourcify.dev/server/verify-ui/jobs/46ff4705-1fc5-4ef1-9d9b-37c58c1ceca1) · [Receipt and state checks](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/49385045793) |

Use the **test token address above** for the [Sepolia exercises](#sepolia-only-token-exercises). If Safe Transaction Builder needs a custom ABI, paste the [test contract ABI](deployments/TIBETunlocktest.abi.json). Complete the locked-state exercises before calling `enableTransfers()`. That call is irreversible on this deployment.

The build and deployment instructions below refer to the unmodified v20 candidate. For this already deployed test token, start at [step 7](#7-prepare-the-test-accounts-while-transfers-are-disabled) or [the grant exercise](#10a-rehearse-a-locked-grant-before-listing).

---

# New Tibet Coin (`TIBET`)

Fixed-supply ERC-20 with direct-wallet grants released individually by the [New Tibet Foundation](https://newtibet.com/) Safe.

> **Release candidate · [audit-candidate-v20](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v20)**
>
> This revision introduces manual grant releases. The Cure53 report covers v19. Independent review of v20 and a public Sepolia rehearsal are still pending. Mainnet deployment needs separate Foundation approval.

[Build and test](#1-check-out-the-recorded-revision-and-test-it) · [Local grant rehearsal](TRANSFER_RESTRICTIONS.md#local-anvil-example) · [Deploy and verify](#deploy-on-sepolia-or-ethereum-mainnet) · [Sepolia exercises](#sepolia-only-token-exercises) · [Safe signing guide](TRANSFER_RESTRICTIONS.md)

## Contract summary

| Property | Value |
| --- | --- |
| Name | New Tibet Coin |
| Symbol | `TIBET` (release candidate) |
| Decimals | 18 |
| Initial supply | 13,000,000,000 TIBET |
| Initial holder | Foundation Multisig (the Safe passed to the constructor) |
| Future minting | None |
| Upgradeability | None |
| Extensions | Burnable, EIP-2612 Permit, ERC20Votes |

The project-specific implementation is [`src/NewTibetCoin.sol`](src/NewTibetCoin.sol).
OpenZeppelin Contracts v5.6.0 supplies the standard token behavior.

## Audit status of the v19 baseline

[Final Cure53 report (PDF)](audits/NTF-01-report.v2.pdf), updated **2 December 2026**.
Cure53 confirmed both Low-severity findings addressed in
[`audit-candidate-v19`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v19),
commit [`50c2b34a`](https://github.com/AlexJupiter/new-tibet-coin/commit/50c2b34a046ec795c1fe87d454d816c23b3527d9).

| Finding | Fix-verification status |
| --- | --- |
| NTF-01-001 · Target-network deployment gas checks | Addressed, confirmed by Cure53 |
| NTF-01-002 · Approved deployment-address binding | Addressed, confirmed by Cure53 |

## Manual release candidate

Review [the changes since v19](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v19...audit-candidate-v20) with the [candidate audit scope](AUDIT_SCOPE.md#manual-per-holder-candidate). The [deployment record](DEPLOYMENT.md) lists what to verify.

A holder receives the entire allocation in their own wallet and can delegate votes on the full balance. They never need to claim. The Foundation Multisig signs each release on the agreed date. Opening transfers leaves every grant locked at its current level.

### One grant, two wallets

The **Foundation Multisig** is the Foundation Safe named in the deployment instructions. In this example, one **Grant Receiver** controls two wallets. The first address receives the initial grant. The second address receives the remaining locked tokens if the receiver asks to move them.

| Action | Grant Receiver’s First Address | Grant Receiver’s Second Address |
| --- | --- | --- |
| The Foundation Multisig [issues 1,000 TIBET](#issue-the-grant). | 1,000 locked | Empty |
| The Foundation Multisig [opens transfers](#open-transfers). | 1,000 locked | Empty |
| The Foundation Multisig [releases 25%](#release-25-at-the-first-address). | 250 spendable, 750 locked | Empty |
| The receiver [requests a move](#request-a-move) from the first address. | 250 spendable, 750 locked | Empty |
| The Foundation Multisig [executes the move](#execute-the-move). | 250 spendable | 750 locked |
| At month 3, the Foundation Multisig [raises the cumulative release to 50%](#raise-the-release-to-50-at-the-second-address). | 250 spendable | 250 spendable, 500 locked |

The token assigns a [grant ID](#find-the-grant-id-on-etherscan) when the distribution succeeds. A [move](TRANSFER_RESTRICTIONS.md#move-a-locked-grant) preserves that ID, the original amount and the release percentage. Reissuing a returned grant creates a new ID. Queued moves and releases for the old ID will fail. [Check the Safe nonce before replacing a stale proposal](DEPLOYMENT.md#resolve-a-stale-safe-transaction).

| At listing · 25% at the first address | Month 3 · 50% at the second address |
| --- | --- |
| ![Release form with the grant receiver’s first address, grant ID 1 and 2500 basis points](docs/images/manual-release.svg) | ![Release form with the grant receiver’s second address, grant ID 1 and 5000 basis points](docs/images/manual-custody-release.svg) |

*These forms use example ID `1`. After the move, change `holder` to the Grant Receiver’s Second Address and `releasedBps` from `2500` to `5000`. Keep the same grant ID.*

The [Sepolia exercises](#10a-rehearse-a-locked-grant-before-listing) add a return and reissue before listing. Use the new ID for the second grant.

### What signers and holders control

- **Receiving wallet.** Before sending or moving a grant, [confirm who controls the wallet](TRANSFER_RESTRICTIONS.md#verify-the-destination) and that it holds funds for just that person. The lock applies to the whole address. Using an exchange deposit address or a shared pool could freeze someone else’s tokens. The Foundation [cannot recover a mistaken grant on its own](TRANSFER_RESTRICTIONS.md#if-a-grant-goes-to-the-wrong-address), even before listing.
- **Move.** Before or after listing, the holder calls `requestGrantMove(to)`. Only the Foundation Multisig can execute `moveLockedGrant(from, to, grantId)` for that destination and the current grant. The holder may replace the request or call `cancelGrantMove()`. A release, move or return clears it. When a move and release are both due, [move first, then release at the new address](TRANSFER_RESTRICTIONS.md#move-a-locked-grant) with the same ID. ERC-20 approvals and permits stay separate.
- **Return.** The holder can [return the entire lock](TRANSFER_RESTRICTIONS.md#return-a-grant-to-the-foundation-safe) to the Foundation Multisig with `returnLockedGrant(expectedAmount)`. The grant ends. Reissuing 750 starts at 0% on a new basis, so 50% would release 375.
- **Timing.** The Foundation keeps the timetable off-chain. A quorum can release early or omit someone. Permanent loss of quorum can leave grants locked indefinitely.

Track each allocation by its indexed `grantId` in `GrantDistributed`, `ReleaseUpdated`, `LockedGrantMoved` and `LockedGrantReturned`. A move keeps the ID. A return records it one last time before any new allocation.

[Safe signing guide and local rehearsal](TRANSFER_RESTRICTIONS.md) · [Automatic alternative in PR #40](https://github.com/AlexJupiter/new-tibet-coin/pull/40) · [Audit scope](AUDIT_SCOPE.md)

<a id="sepolia-tibet-test-deployment"></a>
<a id="production-deployment"></a>

## Deploy on Sepolia or Ethereum mainnet

**Use the v20 build checks and the approved record for your network.** The [previous Sepolia deployments](#recent-sepolia-deployment-attempts) use older bytecode. Keep each attempt separate. The mainnet column applies only after [production approval](DEPLOYMENT.md#before-mainnet).

Two operators use the same commands on Sepolia and Ethereum mainnet. Steps 1–3 build the token, check the receiving Safe and simulate the deployment. Step 4b is where the deployer signs and broadcasts. Steps 5–6 verify the mined transaction, bytecode, supply and transfer lock.

### Before you begin

**Set up a new Mac**

1. Download and open the `.pkg` installer from [Homebrew’s latest release](https://github.com/Homebrew/brew/releases/latest). Follow the installer’s prompts.
2. Open Terminal and install Git, jq and the version of Slither used in CI.

   ```sh
   brew install git jq pipx
   pipx ensurepath
   pipx install slither-analyzer==0.11.6
   ```

3. Follow the [official Foundry installation steps](https://getfoundry.sh/introduction/installation/). At the **Install Foundry** step, use this command to select the project’s version.

   ```sh
   foundryup --install v1.8.4
   ```

4. Install and start [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/). The local deployment check pulls a pinned Geth image. Open a fresh Terminal so the new tools are on your path.

**Check the versions**

Run each command below. The versions must match before you start step 1a.

| Command | Expected result |
| --- | --- |
| `forge --version` | `1.8.4` |
| `cast --version` | `1.8.4` |
| `anvil --version` | `1.8.4` |
| `slither --version` | `0.11.6` |
| `git --version` | A version is printed |
| `jq --version` | A version is printed |
| `docker version` | Client and server versions are printed |

Forge downloads Solidity `0.8.37` during the first build.

**Have these ready for the deployment.**

- **Signing wallet and Safe.** Connect the approved Trezor or Ledger deployer account to [MetaMask](https://metamask.io/download/). Fund that account with ETH on the selected network for gas. Have the approved Foundation Safe address and complete owner list available to both operators.
- **Network access.** The walkthrough supplies a public Sepolia RPC. For mainnet, copy an Ethereum Mainnet HTTPS endpoint from a Foundation-approved RPC provider’s dashboard. For either network, have two independent RPC providers for the receipt checks and an Etherscan API key for source verification.
- **Release evidence.** For Sepolia, have the candidate tag and its full commit SHA from passing CI. For mainnet, have the approved release tag and the full SHA from the successful Sepolia rehearsal. Open a [deployment record](DEPLOYMENT.md#deployment-record) for this attempt and complete the [mainnet approvals](DEPLOYMENT.md#before-mainnet) before a production run. Keep RPC credentials, API keys and wallet secrets out of the record, repository and shell history.

### Keep a deployment note

Create a note for this deployment in Notes or another document and paste this template into it. Fill it in when a step says **Save to Notes**.

```text
Network and chain ID =
Release tag and full commit SHA =
Deployer address =
Foundation Safe address =
Approved nonce =
Approved token address =

Preflight before wallet approval
[paste the gas ceiling and multiplier from step 4b]
[paste the five labelled lines from step 4b]

Successful deployment receipt
[paste the Hash and Contract Address lines from step 4b]

Mined creation-input hash from step 5 =
```

Record the separate `Gas ceiling:` line as well. The five-line preflight block starts with `Network gas estimate:` and ends with `Creation input hash:`. Save the fresh block printed immediately before wallet approval in step 4b. Keep RPC credentials and API keys out of this note.

### Deployment steps

Follow your network’s column from top to bottom. Step 1 downloads and tests the approved code. In step 2a, type the chain ID once when Terminal asks for it. Copy the command in monospace from each bullet into the same Terminal tab and press Return. A command may wrap on screen and still copies as one line. If Terminal asks for a value, enter it and press Return again. Wait for the command to finish before copying the next line. Stop if a check fails.

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**1a. Download the version to rehearse**

Run the commands below one at a time. Paste these exact values when Terminal asks.

- **Tag:** <code>audit-<wbr>candidate-<wbr>v20</code>
- **Commit SHA:** Open [the v20 tag](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v20) and copy the full 40-character SHA from its linked commit. Match it to the approved rehearsal record and a successful [Solidity CI run](https://github.com/AlexJupiter/new-tibet-coin/actions/workflows/ci.yml) on that commit.

Save both values to Notes. An annotated tag has its own object ID. Use the commit SHA it points to, even if `main` has advanced.

</td>
<td width="50%" valign="top">

**1a. Download the version to deploy**

Run the same commands one at a time. At **Tag**, paste the Foundation-approved release tag. At **Commit SHA**, paste the full 40-character SHA from the successful Sepolia rehearsal. Obtain the [mainnet approvals](DEPLOYMENT.md#before-mainnet) first.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Download and check the tagged commit · one command at a time</summary>

Run the command on the first line of each step. If a command fails, stop and resolve the error before continuing.

<ul>
<li><p><code>git clone --no-checkout https://<wbr>github.com/<wbr>AlexJupiter/<wbr>new-tibet-<wbr>coin.git new-tibet-coin</code></p>
<p>Downloads the repository into a folder named <code>new-tibet-coin</code>. The working files appear after you choose a tag.</p></li>
<li><p><code>cd new-tibet-coin</code></p>
<p>Moves Terminal into the downloaded repository. Run the remaining checkout commands there.</p></li>
<li><p><code>printf 'Tag: ' &amp;&amp; read -r tag</code></p>
<p>Waits for the tag from your network’s column. Paste it and press Return.</p></li>
<li><p><code>git checkout --detach "refs/tags/<wbr>$tag^{tag}"</code></p>
<p>Opens the commit behind that annotated tag. Detached HEAD is expected when checking out a tag.</p></li>
<li><p><code>printf 'Commit SHA: ' &amp;&amp; read -r approved_sha</code></p>
<p>Copy the <strong>Commit SHA</strong> from your network’s column above, paste it at the prompt and press Return.</p></li>
<li><p><code>git rev-parse HEAD</code></p>
<p>The full SHA must match the approved record. For mainnet, it must also match the successful Sepolia rehearsal. Rehearse a different SHA before deploying it. <strong>Save to Notes</strong> the release tag and this full commit SHA.</p>
</li>
<li><p><code>test "$(git rev-parse HEAD)" = "$approved_<wbr>sha" &amp;&amp; echo "Commit verified" || { echo "Commit SHA mismatch"; false; }</code></p>
<p>Continue when you see <code>Commit verified</code>. If it prints <code>Commit SHA mismatch</code>, enter the <strong>Tag</strong> and <strong>Commit SHA</strong> from your network’s column again, then repeat the checkout and this check.</p></li>
<li><p><code>git submodule update --init --recursive</code></p>
<p>Downloads the dependency revisions recorded by the commit, including nested dependencies.</p></li>
<li><p><code>git status --short</code></p>
<p>Lists local changes. A clean checkout prints nothing.</p></li>
<li><p><code>git submodule status --recursive</code></p>
<p>Expect five paths with exactly these commits. Every output line must start with a space. Ignore the descriptive text in parentheses. Stop if any path is missing or prefixed with <code>-</code>, <code>+</code> or <code>U</code>. Incomplete recursive dependencies can change the creation hash even when the bytecode lengths match.</p>
<div><samp>lib/forge-std</samp><br><code><samp>8e40513d<wbr>678f392f<wbr>398620b3<wbr>ef2b4186<wbr>48b33e89</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-contracts</samp><br><code><samp>56a3de2c<wbr>ea907c9a<wbr>500d32e7<wbr>0c275f68<wbr>393b7ba6</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>erc4626-tests</samp><br><code><samp>232ff9ba<wbr>8194e406<wbr>967f52ec<wbr>c5cb52ed<wbr>764209e9</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>forge-std</samp><br><code><samp>3b20d60d<wbr>14b343ee<wbr>4f908cb8<wbr>079495c0<wbr>7f5e8981</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>halmos-<wbr>cheatcodes</samp><br><code><samp>7328abe1<wbr>00445fc5<wbr>3885c21d<wbr>0e713b95<wbr>293cf14c</samp></code></div>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**1b. Build and test**

Run each build and test check below and save its output.

</td>
<td width="50%" valign="top">

**1b. Build and test**

Run each build and test check below and save its output.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>git -C lib/openzepp<wbr>elin-contracts rev-parse HEAD</code></p>
<p>Verify OpenZeppelin <code>v5.6.0</code> against the full <code>56a3de2c…</code> SHA in step 1a.</p></li>
<li><p><code>git -C lib/forge-std rev-parse HEAD</code></p>
<p>Verify forge-std <code>v1.11.0</code> against the full <code>8e40513d…</code> SHA in step 1a.</p></li>
<li><p><code>grep -n '"TIBET"'   src/NewTibet<wbr>Coin.sol test/NewTibet<wbr>Coin.t.sol</code></p>
<p>Expect one result from each file. Compare the text after the filename and line number with these two entries.</p>
<table>
<thead><tr><th>File</th><th>Expected matching text</th></tr></thead>
<tbody>
<tr><td><code>src/NewTibet<wbr>Coin.sol</code></td><td><code>ERC20("New Tibet Coin", "TIBET")</code></td></tr>
<tr><td><code>test/NewTibet<wbr>Coin.t.sol</code></td><td><code>assertEq(token.<wbr>symbol(), "TIBET");</code></td></tr>
</tbody>
</table>
<p>Prefixes such as <code>:26:</code> and <code>:29:</code> are line numbers and can change. Stop if either entry is missing or the matching text differs.</p>
</li>
<li><p><code>forge --version</code></p>
<p>Records the Forge version used for this build. Expect <code>1.8.4</code>.</p></li>
<li><p><code>cast --version</code></p>
<p>Records the Cast version used for the chain checks. Expect <code>1.8.4</code>.</p></li>
<li><p><code>forge fmt --check</code></p>
<p>A pass produces no formatting diff. Stop if it reports formatting differences or an error.</p>
</li>
<li>
<p><code>forge build --sizes</code></p>
<p>Builds with Solidity <code>0.8.37</code>. Find the <code>NewTibetCoin</code> row in the output and check these two columns.</p>
<table>
<thead><tr><th>Column</th><th>Expected bytes</th></tr></thead>
<tbody>
<tr><td>Runtime Size (B)</td><td>10,903</td></tr>
<tr><td>Initcode Size (B)</td><td>14,205</td></tr>
</tbody>
</table>
<p>Both sizes must match. Stop on a size mismatch, compiler errors or unexpected warnings in <code>src/NewTibetCoin.sol</code>.</p>
</li>
<li><p><code>forge test -vvv</code></p>
<p>Wait for the final summary. Expect <code>42 tests passed, 0 failed, 0 skipped (42 total tests)</code>.</p>
<table>
<thead><tr><th>Output section</th><th>Expected result</th></tr></thead>
<tbody>
<tr><td>Base token tests</td><td>18 passed</td></tr>
<tr><td>Manual grant tests</td><td>21 passed</td></tr>
<tr><td>Gas comparison tests</td><td>2 passed</td></tr>
<tr><td>Invariant suite</td><td>1 passed, 0 failed, 0 skipped</td></tr>
</tbody>
</table>
<p>The six invariant checks each show <code>[PASS]</code> inside one grouped suite. Each fuzz test must show <code>runs: 1000</code>. The invariant group must show <code>runs: 256, calls: 16384</code>. Gas, timings and individual handler call counts vary between runs.</p>
<p>Save the output. Stop if a test fails, is skipped, or any of these totals differ.</p>
</li>
<li><p><code>forge test --hardfork amsterdam</code></p>
<p>Run the same 42 tests under Amsterdam rules. Require zero failures and zero skips. This changes the test execution rules only. Keep the Solidity build target at <code>cancun</code>.</p></li>
<li><p><code>forge coverage --report summary --no-match-coverage "(script|test)/"</code></p>
<p>For <code>src/NewTibetCoin.sol</code> expect 100% coverage of 74 lines, 85 statements, 27 branches and 15 functions.</p></li>
<li><p><code>bash test/deploy-<wbr>preflight.sh</code></p>
<p>Runs the preflight and mines a creation transaction on each disposable Anvil chain, Amsterdam and Osaka. Geth independently replays the signed Amsterdam transaction offline. Neither test uses a public network or the operator’s wallet.</p>
<p>Check both <code>Anvil mined CREATE</code> lines and <code>Geth Amsterdam gas used</code>. Require a successful exit and the final line <code>Local creation and preflight checks passed.</code></p>
<p>The v20 test fixture uses a stub Safe. Geth used 17,793,474 gas against a proposed 22,162,203. Use the fresh estimate, limits and creation hash from the actual target in step 4.</p>
</li>
<li><p><code>slither . --config-file slither.<wbr>config.json</code></p>
<p>Wait for the analysis summary. Expect <code>0 result(s) found</code>. Stop on any finding or analysis error.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`11155111`**. At **RPC URL**, press Return to use the public Sepolia endpoint, or paste your own. At **Deployer address**, paste the approved hardware-wallet test account from MetaMask, funded with Sepolia ETH.

</td>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`1`**. At **RPC URL**, paste the full **Ethereum Mainnet HTTPS endpoint** copied from your Foundation-approved provider’s dashboard. A managed provider such as [Infura](https://docs.infura.io/get-started/infura/) is sufficient. This is what “Foundation RPC” means.

The URL may include your provider API key. Enter it at the hidden prompt below and keep it out of Notes and the repository. It connects the CLI to Ethereum for reads and simulation. Signing stays with MetaMask and your hardware wallet. Continue only when the connection check prints **`Connected to chain 1`**. Step 5 still uses two independent RPC providers.

At **Deployer address**, paste the approved production hardware-wallet account from MetaMask, funded with mainnet ETH.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Enter the chain ID, RPC URL and deployer address</summary>

<ul>
<li><p><code>printf 'Chain ID: ' &amp;&amp; read -r EXPECTED_<wbr>CHAIN_ID</code></p>
<p>Type <code>11155111</code> for Sepolia or <code>1</code> for Ethereum mainnet, then press Return.</p></li>
<li><p><code>printf 'RPC URL (hidden; press Return for public Sepolia): ' &amp;&amp; read -rs RPC_URL</code></p>
<p>Paste the full HTTPS endpoint, including its provider API key if present. Typed characters are hidden. On Sepolia, pressing Return selects the public endpoint.</p></li>
<li><p><code>printf '\n'</code></p>
<p>Starts a new line after the hidden prompt so the next prompt is legible.</p></li>
<li><p><code>printf 'Deployer address: ' &amp;&amp; read -r DEPLOYER</code></p>
<p>Paste the approved hardware-wallet deployer address from the selected account in MetaMask.</p></li>
</ul>

</details>

<details>
<summary>Check the connection before continuing</summary>

<ul>
<li><p><code>stop() { printf 'Stop: %s\n' "$*" &gt;&amp;2; return 1; }</code></p>
<p>A failed check prints its reason and returns to the prompt. Correct the input and rerun the failed check before continuing.</p></li>
<li><p><code>[[ "$EXPECTED_<wbr>CHAIN_ID" == 11155111 || "$EXPECTED_<wbr>CHAIN_ID" == 1 ]] || stop 'Unsupported chain ID'</code></p>
<p>Accepts only the two chain IDs in the walkthrough.</p></li>
<li><p><code>[[ -n "$RPC_URL" || "$EXPECTED_<wbr>CHAIN_ID" == 11155111 ]] || stop 'Missing mainnet RPC URL'</code></p>
<p>Requires your approved mainnet provider URL. Sepolia may use the default.</p></li>
<li><p><code>RPC_URL=<wbr>"${RPC_URL:-<wbr>https://<wbr>ethereum-<wbr>sepolia-rpc.<wbr>publicnode.<wbr>com}"</code></p>
<p>Fills in the public Sepolia endpoint if you left its prompt blank.</p></li>
<li><p><code>[[ "$DEPLOYER" =~ ^0x[[:xdigit:<wbr>]]{40}$ ]] || stop 'Invalid deployer address'</code></p>
<p>Checks that the deployer address has <code>0x</code> followed by 40 hexadecimal characters.</p></li>
<li><p><code>actual_chain=<wbr>"$(cast chain-id --rpc-url "$RPC_URL")"</code></p>
<p>Asks the RPC provider which chain it serves.</p></li>
<li><p><code>[[ "$actual_<wbr>chain" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'RPC returned a different chain ID'</code></p>
<p>Stops if the RPC reports a different chain from the one you selected.</p></li>
<li><p><code>printf 'Connected to chain %s\n' "$actual_<wbr>chain"</code></p>
<p>Expect <code>Connected to chain 11155111</code> for Sepolia or <code>Connected to chain 1</code> for mainnet. <strong>Save to Notes</strong> the network, chain ID and deployer address entered above.</p>
</li>
<li><p><code>readonly EXPECTED_<wbr>CHAIN_ID RPC_URL DEPLOYER</code></p>
<p>Locks the chain, RPC URL and deployer values for this shell session.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**2b. Verify the receiving Safe**

</td>
<td width="50%" valign="top">

**2b. Verify the receiving Safe**

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Select the receiving Safe and enter the approved owners</summary>

<ul>
<li><p><code>FOUNDATION_<wbr>SAFE_ADDRESS=<wbr>0xf8F7A81C9<wbr>F2FE238432f<wbr>A63a1B46<wbr>031F185F11b1</code></p>
<p>Sets the Foundation Safe used for this Sepolia rehearsal and the mainnet deployment. Both operators confirm this address against the approved record for the selected network. <strong>Save to Notes</strong> the full Safe address.</p></li>
<li><p><code>owner_count=5</code></p>
<p>The Safe must have all five approved owners.</p></li>
<li><p><code>threshold=3</code></p>
<p>The Safe must require three signatures to execute a transaction.</p></li>
<li><p><code>readonly FOUNDATION_<wbr>SAFE_ADDRESS owner_count threshold</code></p>
<p>Prevents the selected Safe settings from being overwritten in this session.</p></li>
<li><p><code>rpc=(--rpc-url "$RPC_URL")</code></p>
<p>Saves the RPC option for the following Cast commands.</p></li>
<li><p><code>printf 'Owners for %s (%s total, space-<wbr>separated): ' "$FOUNDATION_<wbr>SAFE_ADDRESS" "$owner_count" &amp;&amp; read -r owner_line</code></p>
<p>The prompt shows the Safe address and asks for five owners. Copy all five owner addresses from the approved record for this Safe, separated by spaces, then press Return.</p></li>
<li><p><code>approved_<wbr>owners="$(jq -Rc '[scan("[^[:space:]]+") | ascii_<wbr>downcase] | sort' &lt;&lt;&lt; "$owner_line")"</code></p>
<p>Lowercases and sorts the approved addresses so their order and letter case do not affect the comparison.</p></li>
<li><p><code>[[ "$(jq length &lt;&lt;&lt; "$approved_<wbr>owners")" == "$owner_count" ]] || stop "Expected $owner_count owners, got $(jq length &lt;&lt;&lt; "$approved_<wbr>owners")"</code></p>
<p>No output means all five addresses were entered. A message such as <code>Stop: Expected 5 owners, got 4</code> means the list has the wrong count. Repeat the owner prompt and sorting command immediately above, then rerun this check. Continue only when it passes.</p></li>
<li><p><code>jq -e 'unique == . and all(.[]; test("^0x[0-<wbr>9a-f]{40}$"))' &lt;&lt;&lt; "$approved_<wbr>owners" &gt;/dev/null || stop 'Invalid or duplicate approved owner'</code></p>
<p>Rejects duplicate addresses and entries that are not 20-byte hexadecimal addresses.</p></li>
<li><p><code>readonly approved_<wbr>owners</code></p>
<p>Locks the approved owner list for the checks before simulation and signing.</p></li>
</ul>

</details>

<details>
<summary>Check the live Safe on the selected network</summary>

<ul>
<li><p><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'Wrong RPC chain'</code></p>
<p>Confirms the RPC still serves the selected chain.</p></li>
<li><p><code>safe_code=<wbr>"$(cast code "$FOUNDATION_<wbr>SAFE_ADDRESS" "${rpc[@]}")"</code></p>
<p>Reads the deployed bytecode at the expected Safe address.</p></li>
<li><p><code>[[ "$safe_code" =~ ^0x([[:xdigit:<wbr>]]{2})+$ ]] || stop 'No code at the Safe address'</code></p>
<p>Stops if the address has no contract code.</p></li>
<li><p><code>raw_owners=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code></p>
<p>Asks the Safe for its current owners and captures the encoded reply.</p></li>
<li><p><code>decoded_<wbr>owners="$(cast abi-decode --json 'getOwners()<wbr>(address[])' "$raw_<wbr>owners")"</code></p>
<p>Decodes the reply into an address list.</p></li>
<li><p><code>live_owners=<wbr>"$(jq -ce '.data[0] | arrays | map(ascii_<wbr>downcase) | sort' &lt;&lt;&lt; "$decoded_<wbr>owners")"</code></p>
<p>Lowercases and sorts the live addresses in the same way as the approved list.</p></li>
<li><p><code>[[ "$live_owners" == "$approved_<wbr>owners" ]] || stop 'Unexpected Safe owners'</code></p>
<p>Stops if any owner is missing, extra or different.</p></li>
<li><p><code>live_<wbr>threshold=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getThreshol<wbr>d()(uint256)' "${rpc[@]}")"</code></p>
<p>Asks the Safe how many signatures it currently requires.</p></li>
<li><p><code>[[ "$live_<wbr>threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code></p>
<p>Stops if the live threshold differs from the approved threshold for this chain.</p></li>
<li><p><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_<wbr>SAFE_ADDRESS" "$live_<wbr>threshold" "$live_owners"</code></p>
<p>Record the verified Safe, threshold and owner list. Expect five owners and threshold <code>3</code>.</p>
<p>Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. This Safe receives the entire initial supply, and its address is immutable.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**3a. Approve the nonce and token address**

</td>
<td width="50%" valign="top">

**3a. Approve the nonce and token address**

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></p>
<p>Reads the deployer’s latest confirmed nonce.</p></li>
<li><p><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></p>
<p>The pending nonce must match the confirmed nonce from the preceding command. Resolve any pending transaction before continuing, then use the matching decimal nonce.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>EXPECTED_<wbr>NONCE=<wbr>"&lt;MATCHING DECIMAL NONCE&gt;"</code></p>
<p>Replace the placeholder with the matching decimal nonce you approved in the previous check. <strong>Save to Notes</strong> this decimal number as the approved nonce.</p></li>
<li><p><code>cast compute-<wbr>address "$DEPLOYER"   --nonce "$EXPECTED_<wbr>NONCE"</code></p>
<p>Both operators record and approve the chain, deployer, nonce and computed token address together. <strong>Save to Notes</strong> the full <code>0x</code> address printed by this command as the approved token address. Reserve the deployer until the transaction is mined.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**3b. Simulate without signing**

</td>
<td width="50%" valign="top">

**3b. Simulate without signing**

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>EXPECTED_<wbr>TOKEN_ADDRESS=<wbr>"&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code></p>
<p>Replace the placeholder with the predicted token address both operators approved.</p></li>
<li><p><code>export EXPECTED_<wbr>CHAIN_ID RPC_URL DEPLOYER FOUNDATION_<wbr>SAFE_ADDRESS EXPECTED_NONCE EXPECTED_<wbr>TOKEN_ADDRESS</code></p>
<p>Passes the six existing values to Forge and the deployment helper.</p></li>
<li><p><code>forge script   script/Deploy<wbr>NewTibetCoin.<wbr>s.sol:Deploy<wbr>NewTibetCoin   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_<wbr>NONCE"   --rpc-url "$RPC_URL" -vvvv</code></p>
<p>Both operators review the trace. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Sepolia**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask.

</td>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Ethereum mainnet**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></p>
<p>The confirmed nonce must still equal <code>EXPECTED_<wbr>NONCE</code>.</p></li>
<li><p><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></p>
<p>The pending nonce must also equal <code>EXPECTED_<wbr>NONCE</code>. Resolve any difference before opening the wallet.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>cast rpc eth_config --rpc-url "$RPC_URL"</code></p>
<p>Record the active fork if the RPC supports this method. If the method is unavailable, record that result.</p></li>
<li><p><code>scripts/<wbr>deploy.sh --check-only</code></p>
<p>Prints the network gas estimate, minimum gas limit, Forge gas limit to sign, approved nonce and creation-input hash. Record these values.</p>
<p>The helper probes the target’s gas rules and checks the exact creation input against a fresh RPC estimate. The proposed limit must cover the estimate plus 15%, rounded up, and stay within the project ceiling.</p>
<table>
<thead><tr><th>Target rules</th><th>Forge multiplier</th><th>Gas ceiling</th></tr></thead>
<tbody>
<tr><td>Before Amsterdam</td><td>150%</td><td>16,777,216</td></tr>
<tr><td>Amsterdam</td><td>850%</td><td>26,000,000</td></tr>
</tbody>
</table>
<p>Record the ceiling and multiplier. Stop if the probe fails, the result disagrees with the network rules or the helper returns an error. Verify the provider and rerun without overriding the checks.</p>
<p>For v20 with the exact Safe in step 2b, the creation input hash on either chain must be <code>0xe14480e3<wbr>2c776873<wbr>b90f8cac<wbr>73d1ddf0<wbr>491d93ea<wbr>81db4cc1<wbr>978d198e<wbr>eaec18b2</code>. Reproduce it independently from the build and the ABI-encoded Safe constructor argument.</p>
<p><code>creation="$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)"</code></p>
<p><code>args="$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS")"</code></p>
<p><code>cast keccak "${creation}${args#0x}"</code></p>
<p>Stop if the hashes differ. A change to the approved Safe or build requires a new reference and review. Compare the hash again with the final preflight in step 4b and the mined input in step 5.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**4b. Sign and broadcast once**

When both operators are ready, repeat the Safe checks below one line at a time. Then run the broadcast command **once**. The helper repeats its preflight before opening the wallet.

</td>
<td width="50%" valign="top">

**4b. Sign and broadcast once**

When both operators are ready, repeat the Safe checks below one line at a time. Then run the broadcast command **once**. The helper repeats its preflight before opening the wallet.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Recheck the live Safe immediately before signing</summary>

<ul>
<li><p><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'Wrong RPC chain'</code></p>
<p>Confirms the RPC still serves the selected chain.</p></li>
<li><p><code>safe_code=<wbr>"$(cast code "$FOUNDATION_<wbr>SAFE_ADDRESS" "${rpc[@]}")"</code></p>
<p>Reads the deployed bytecode at the expected Safe address.</p></li>
<li><p><code>[[ "$safe_code" =~ ^0x([[:xdigit:<wbr>]]{2})+$ ]] || stop 'No code at the Safe address'</code></p>
<p>Stops if the address has no contract code.</p></li>
<li><p><code>raw_owners=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code></p>
<p>Asks the Safe for its current owners and captures the encoded reply.</p></li>
<li><p><code>decoded_<wbr>owners="$(cast abi-decode --json 'getOwners()<wbr>(address[])' "$raw_<wbr>owners")"</code></p>
<p>Decodes the reply into an address list.</p></li>
<li><p><code>live_owners=<wbr>"$(jq -ce '.data[0] | arrays | map(ascii_<wbr>downcase) | sort' &lt;&lt;&lt; "$decoded_<wbr>owners")"</code></p>
<p>Lowercases and sorts the live addresses in the same way as the approved list.</p></li>
<li><p><code>[[ "$live_owners" == "$approved_<wbr>owners" ]] || stop 'Unexpected Safe owners'</code></p>
<p>Stops if any owner is missing, extra or different.</p></li>
<li><p><code>live_<wbr>threshold=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getThreshol<wbr>d()(uint256)' "${rpc[@]}")"</code></p>
<p>Asks the Safe how many signatures it currently requires.</p></li>
<li><p><code>[[ "$live_<wbr>threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code></p>
<p>Stops if the live threshold differs from the approved threshold for this chain.</p></li>
<li><p><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_<wbr>SAFE_ADDRESS" "$live_<wbr>threshold" "$live_owners"</code></p>
<p>Record the verified Safe, threshold and owner list. Expect five owners and threshold <code>3</code>.</p>
<p>Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. This Safe receives the entire initial supply, and its address is immutable.</p>
</li>
</ul>

</details>

<details open>
<summary>Sign and broadcast once</summary>

<ul>
<li><p><code>scripts/<wbr>deploy.sh</code></p>
<p><strong>Run once.</strong> The helper repeats its preflight and opens the hardware-wallet signing flow. <strong>Before approving, save to Notes</strong> the gas ceiling and multiplier plus the five complete output lines from <code>Network gas estimate:</code> through <code>Creation input hash:</code>. These contain the estimate, minimum and proposed gas limits, approved nonce and creation-input hash. Forge constructs the final request using <code>--browser --broadcast --slow</code>.</p>
<p>Before approving, both operators check the selected network (Sepolia or Ethereum mainnet), approved sender, contract creation with zero ETH value and an acceptable maximum fee. <strong>Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.</strong> Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.</p>
<p>After approval, wait for the deployment receipt. <strong>Save to Notes</strong> the complete <code>✅ [Success] Hash:</code> and <code>Contract Address:</code> lines. The transaction hash has 66 characters including <code>0x</code>. The token contract address has 42 characters including <code>0x</code>. Step 5 uses the transaction hash. Step 6 uses the approved token address, which must match the receipt.</p>
<p>Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Terminal session and a **different RPC provider** for Sepolia. Read the same transaction through both.

</td>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Terminal session and a **different RPC provider** for mainnet. Read the same transaction through both.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>TX_HASH=<wbr>"&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code></p>
<p>In Terminal, press <strong>⌘F</strong> and search for <code>[Success] Hash:</code> in the output from <code>scripts/<wbr>deploy.sh</code> in step 4b. Copy the full <code>0x</code> value after <code>Hash:</code>, replace the text inside the quotes with it, then press Return. It must contain 66 characters including <code>0x</code>.</p>
<p>The earlier <code>Creation input hash:</code> identifies the deployment data. Use the <code>Hash:</code> value from the successful deployment receipt for this step. If the receipt has not appeared, check the transaction status from step 4b before continuing.</p></li>
<li><p><code>printf "Verification RPC URL: " &amp;&amp; read -rs CHECK_RPC_URL</code></p>
<p>For Sepolia, a public verification endpoint is <code>https://<wbr>sepolia.gateway.<wbr>tenderly.co</code>. Paste it at the hidden prompt and press Return. The other operator must use a different RPC provider. For mainnet, enter the operator’s independent mainnet RPC URL.</p></li>
<li><p><code>printf '\n'</code></p>
<p>Starts a new line after the hidden prompt.</p></li>
<li><p><code>cast chain-id --rpc-url "$CHECK_RPC_<wbr>URL"</code></p>
<p>Expect <code>11155111</code> for Sepolia or <code>1</code> for mainnet. Both operators must get the selected chain ID from their independent providers.</p>
</li>
<li><p><code>cast receipt "$TX_HASH" --rpc-url "$CHECK_RPC_<wbr>URL"</code></p>
<p>Expect status <code>1</code>, the approved sender, and <code>contract<wbr>Address</code> equal to the preapproved token address. Both operators record the result. Stop if a field is missing or differs.</p>
</li>
<li><p><code>MINED_TX=<wbr>"$(cast tx "$TX_HASH" --json --rpc-url "$CHECK_RPC_<wbr>URL" | jq -ce '(.data // .) | select(.input != null)')"</code></p>
<p>Loads the transaction and extracts its fields from Cast’s JSON response. A successful capture prints nothing. Stop if the command fails.</p></li>
<li><p><code>jq '{chainId, from, to, nonce, value, gas}'   &lt;&lt;&lt; "$MINED_TX"</code></p>
<p>Expect six fields with the selected chain, approved sender, approved nonce, zero value and the gas limit that was signed. For Sepolia, <code>chainId</code> is <code>0xaa36a7</code> (11155111). For mainnet, it is <code>0x1</code>. Contract creation has <code>"to": null</code>, and zero ETH value appears as <code>"value": "0x0"</code>.</p>
<p>Compare the nonce and <code>gas</code> with the signing record from step 4b. Use <code>cast to-dec</code> to compare hexadecimal quantities. Stop if every field is <code>null</code>, a required field is missing, or a value differs from the signing record.</p>
</li>
<li><p><code>MINED_INPUT=<wbr>"$(jq -er '.input' &lt;&lt;&lt; "$MINED_TX")"</code></p>
<p>Extracts the creation input from the mined transaction. A successful capture prints nothing. You can recreate this temporary value by repeating the read-only commands in step 5 with the transaction hash from Notes.</p></li>
<li><p><code>cast keccak "$MINED_INPUT"</code></p>
<p>This prints one <code>0x</code> hash. <strong>Save to Notes</strong> the full line as the mined creation-input hash. Compare it character for character with the <code>Creation input hash:</code> value in your saved preflight block from step 4b.</p>
<p>Both operators record whether the hashes match. Stop on a mismatch. If the pre-signing value is missing from Notes, press <strong>⌘F</strong> in Terminal and search for <code>Creation input hash:</code> in the final preflight output before wallet approval.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Use the values in your deployment note. The **Contract Address** from the receipt must match your **Approved token address**. The **Foundation Safe address** is the constructor argument.

</td>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Use the values in your deployment note. The **Contract Address** from the receipt must match your **Approved token address**. The **Foundation Safe address** is the constructor argument.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Restore settings if you opened a new Terminal tab</summary>

<p>Open the repository directory. Run these commands one at a time, replacing each placeholder with its value from Notes.</p>

<ul>
<li><p><code>EXPECTED_<wbr>CHAIN_ID="&lt;CHAIN ID FROM NOTES&gt;"</code></p>
<p>Use <code>11155111</code> for the Sepolia rehearsal or <code>1</code> for mainnet.</p></li>
<li><p><code>FOUNDATION_<wbr>SAFE_ADDRESS="&lt;FOUNDATION SAFE ADDRESS FROM NOTES&gt;"</code></p>
<p>Paste the full Safe address saved in step 2b.</p></li>
<li><p><code>printf 'RPC URL: ' &amp;&amp; read -rs RPC_URL</code></p>
<p>Enter the RPC URL for that network. For Sepolia, the public endpoint is <code>https://<wbr>ethereum-<wbr>sepolia-rpc.<wbr>publicnode.<wbr>com</code>.</p></li>
<li><p><code>printf '\n'</code></p>
<p>Starts a new line after the hidden prompt. Continue with the token-address command below.</p></li>
</ul>

</details>

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>EXPECTED_<wbr>TOKEN_ADDRESS="&lt;APPROVED TOKEN ADDRESS FROM NOTES&gt;"</code></p>
<p>Paste the 42-character <strong>Approved token address</strong> computed in step 3a. Step 5 must have confirmed the receipt matches it.</p></li>
<li><p><code>TOKEN_ADDRESS="${EXPECTED_<wbr>TOKEN_ADDRESS:?}"</code></p>
<p>Uses the approved address for the source, bytecode and state checks below. Success prints nothing. An unset or empty approved address produces an error.</p></li>
<li><p><code>CONSTRUCTOR_<wbr>ARGS="$(cast abi-encode   'constructor<wbr>(address)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS")"</code></p>
<p>Encodes the Foundation Safe address from your note. A successful capture prints nothing. This value can be recreated with this command whenever needed.</p></li>
<li><p><code>printf "Etherscan API key: " &amp;&amp; read -rs ETHERSCAN_API_<wbr>KEY</code></p>
<p>Enter the Etherscan API key at the hidden prompt.</p></li>
<li><p><code>printf '\n'</code></p>
<p>Starts a new line after the hidden prompt.</p></li>
<li><p><code>export ETHERSCAN_API_<wbr>KEY</code></p>
<p>Makes the key available to Forge’s Etherscan verification command.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>contract --verifier etherscan   --chain "$EXPECTED_<wbr>CHAIN_ID" --watch   --constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code></p>
<p>Wait for Etherscan to confirm verification of this exact token address on the selected chain. If it is already verified, confirm the token address on the explorer before continuing.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>contract --verifier sourcify   --chain "$EXPECTED_<wbr>CHAIN_ID" --watch   --constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code></p>
<p>Submits the same source and constructor arguments to Sourcify. Require <code>exact_match</code>.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>bytecode --verifier etherscan   --chain "$EXPECTED_<wbr>CHAIN_ID" --rpc-url "$RPC_URL"   --encoded-<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code></p>
<p>Both creation and runtime bytecode must match the pinned build. If Foundry reports <code>Contract source code not verified</code>, complete the Etherscan check first. Stop on any mismatch.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**6b. Confirm the locked state**

</td>
<td width="50%" valign="top">

**6b. Confirm the locked state**

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS" 'name()(stri<wbr>ng)'   --rpc-url "$RPC_URL"</code></p>
<p>Reads the token name. Expect <code>New Tibet Coin</code>.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS" 'symbol()(st<wbr>ring)'   --rpc-url "$RPC_URL"</code></p>
<p>Reads the token symbol. Expect <code>TIBET</code>.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'total<wbr>Supply()(uin<wbr>t256)' --rpc-url "$RPC_URL"</code></p>
<p>Expect <code>13000000<wbr>00000000<wbr>00000000<wbr>00000</code> base units, equal to <code>1.3e28</code>: <strong>13 billion TIBET with 18 decimals</strong>. Cast may show <code>[1.3e28]</code> beside the full number. Compare the full integer for an exact match; the bracketed scientific notation is rounded. Stop if the full integer differs.</p>
</li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'foundation<wbr>Safe()(addre<wbr>ss)' --rpc-url "$RPC_URL"</code></p>
<p>Reads the immutable receiving Safe. It must match the address both operators verified.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'balance<wbr>Of(address)(<wbr>uint256)'   "$FOUNDATION_<wbr>SAFE_ADDRESS" --rpc-url "$RPC_URL"</code></p>
<p>Before distribution, expect <code>13000000<wbr>00000000<wbr>00000000<wbr>00000</code> base units = <code>1.3e28</code> = <strong>13 billion TIBET</strong>. Compare the full integer, even if Cast also shows <code>[1.3e28]</code>. Stop if it differs.</p>
<p>In Safe, open <strong>Assets → Tokens</strong> on the selected network to look for the token. Its dollar valuation comes from external price feeds and can show zero for a new Sepolia token. Record the token balance returned by this contract call. See <a href="https://help.safe.global/articles/6230138832-managing-assets">Safe’s asset-display guide</a>.</p>
</li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'transfers<wbr>Enabled()(bo<wbr>ol)' --rpc-url "$RPC_URL"</code></p>
<p>Expect <code>false</code>. Both operators confirm the result. Stop and investigate any difference before distribution or announcement.</p>
</li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

Continue with the [Sepolia-only token exercises](#sepolia-only-token-exercises).

</td>
<td width="50%" valign="top">

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

End the deployment here. The Foundation separately approves [production distribution and irreversible release](DEPLOYMENT.md#distribution-and-irreversible-release).

</td>
</tr>
</tbody>
</table>

## Sepolia-only token exercises

Use **TIBETunlocktest** on Sepolia (chain ID `11155111`). Replace `<DEPLOYED TOKEN CONTRACT ADDRESS>` with `0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57`. The **Foundation Multisig** in these tests is the [test Safe](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e). The exercises burn test tokens and permanently enable transfers. Check the current state before repeating a step.

[Read Contract](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#readContract) · [Write Contract](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#writeContract) · [Safe ABI](deployments/TIBETunlocktest.abi.json)

| Stage | What to test |
| --- | --- |
| [7–10 · Set up the wallets](#7-prepare-the-test-accounts-while-transfers-are-disabled) | Check transfers, burns, permits and voting while transfers are disabled. |
| [10a · Test a locked grant](#10a-rehearse-a-locked-grant-before-listing) | Issue 1,000 TIBET, cancel a request, move the grant, return it and record the new ID after reissue. |
| [11 · Open transfers](#11-release-transfers-and-repeat-the-restricted-operations) | Check the grant stays locked, release 25% and repeat the ordinary holder tests. |
| [12 · Move the remaining lock](#12-move-a-partially-released-grant-and-exercise-the-safe-queue) | Move 750 TIBET, raise the release to 50%, return 500 and test the Safe queue. |

### 7. Prepare the test accounts while transfers are disabled

Complete steps 7–10a before calling `enableTransfers()`. Opening transfers is irreversible.

Use five distinct test wallets in addition to the **Foundation Multisig**. Fund the signing wallets with Sepolia ETH for gas. Keep the ordinary transfer tests separate from the grant tests.

| Test wallet | Purpose |
| --- | --- |
| **Token Holder** | Receives 10 TIBET from the Foundation Multisig and signs the permit and delegation. |
| **Permit Spender** | Uses the permit to try `transferFrom`. |
| **Transfer Recipient** | Receives ordinary transfers after listing. |
| **Grant Receiver’s First Address** | Receives 1,000 locked TIBET, requests the move and can cancel it. |
| **Grant Receiver’s Second Address** | Receives the locked tokens when the Foundation Multisig executes the move. Signs the return. |

Use a regular wallet for the Token Holder. The permit test requires an EIP-2612 signature from that wallet.

From the **Foundation Multisig** on Sepolia, send exactly 10 TIBET to the Token Holder. Enter `10` if Safe asks for whole tokens or `10000000000000000000` for a raw contract call. Check the balance with the following command.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'balanceOf(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `10000000000000000000`, meaning 10 TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `false`. Transfers must still be disabled.


Attempt a direct transfer of one token from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

The call must revert while transfers are disabled. MetaMask may stop it before submission.
Run the `balanceOf` command above with each address. Expect 10 TIBET for the holder and zero for the transfer recipient.

### 8. Test burning while transfers are disabled

First attempt to burn one token from the ordinary holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'burn(uint256)' \
  1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must revert because an ordinary holder cannot reduce its balance while locked. Confirm that
the holder still owns 10 tokens and that `totalSupply()` has not changed.

Next, test the Foundation Multisig’s ability to burn its own tokens while transfers are disabled.

1. Open the **Foundation Multisig** on Sepolia and choose **New transaction → Transaction Builder**.
2. In **To Address**, paste the **Token Contract** address.
3. Select `burn(uint256)`.
4. Enter `1000000000000000000`, meaning exactly one token.
5. Obtain the required Safe approvals and execute the transaction.

Then run:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'totalSupply()(uint256)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `12999999999000000000000000000`, exactly one token below the initial supply. Burning is irreversible.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `false`. The burn must leave transfers disabled.


### 9. Test EIP-2612 permit while transfers are disabled

A permit should successfully create an allowance while locked, but that allowance must not let
the spender move the holder's tokens until release.

Read the holder's current permit nonce:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Create a temporary local file named `permit.json` with the following content. Replace every
address placeholder and replace `<NONCE RETURNED ABOVE>` with the exact nonce:

```json
{
  "types": {
    "EIP712Domain": [
      { "name": "name", "type": "string" },
      { "name": "version", "type": "string" },
      { "name": "chainId", "type": "uint256" },
      { "name": "verifyingContract", "type": "address" }
    ],
    "Permit": [
      { "name": "owner", "type": "address" },
      { "name": "spender", "type": "address" },
      { "name": "value", "type": "uint256" },
      { "name": "nonce", "type": "uint256" },
      { "name": "deadline", "type": "uint256" }
    ]
  },
  "primaryType": "Permit",
  "domain": {
    "name": "New Tibet Coin",
    "version": "1",
    "chainId": 11155111,
    "verifyingContract": "<DEPLOYED TOKEN CONTRACT ADDRESS>"
  },
  "message": {
    "owner": "<TOKEN HOLDER ADDRESS>",
    "spender": "<PERMIT SPENDER ADDRESS>",
    "value": "1000000000000000000",
    "nonce": "<NONCE RETURNED ABOVE>",
    "deadline": "2000000000"
  }
}
```

The deadline is a future Unix timestamp used only for this Sepolia test. Sign the typed data with
the token-holder account through MetaMask:

```sh
cast wallet sign --data --from-file permit.json \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

MetaMask must show the `New Tibet Coin` permit, Sepolia chain ID, deployed token address, spender
and one-token value. Reject the request if any field differs. Copy the returned 132-character
signature beginning with `0x`.

Run these commands in the same zsh or bash terminal to split the signature into the values required
by `permit()`:

```sh
PERMIT_SIGNATURE="<PASTE THE 0x SIGNATURE>"
R="0x${PERMIT_SIGNATURE:2:64}"
S="0x${PERMIT_SIGNATURE:66:64}"
V=$(cast to-dec "0x${PERMIT_SIGNATURE:130:2}")
if [ "$V" -lt 27 ]; then V=$((V + 27)); fi
printf 'v=%s\nr=%s\ns=%s\n' "$V" "$R" "$S"
```

`V` must be `27` or `28`; `R` and `S` must each be 66-character hexadecimal values including
`0x`. Submit the permit. The submitting account can be the permit spender because the holder has
already authorized it with the signature:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'permit(address,address,uint256,uint256,uint8,bytes32,bytes32)' \
  "<TOKEN HOLDER ADDRESS>" \
  "<PERMIT SPENDER ADDRESS>" \
  1000000000000000000 \
  2000000000 \
  "$V" "$R" "$S" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

Confirm the allowance and nonce:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'allowance(address,address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<PERMIT SPENDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `1000000000000000000`, meaning an allowance of one token.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect the permit nonce recorded before signing plus exactly one.


<a id="permit-spender-transfer"></a>

From the permit spender, attempt to use that allowance while transfers are still disabled:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'transferFrom(address,address,uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

This must revert. Confirm that the holder still has 10 tokens, the transfer recipient has zero, and the
one-token allowance remains available. This proves that permit cannot bypass the transfer lock.

### 10. Test voting while transfers are disabled

Before delegation, `getVotes()` should normally return zero for the holder even though it owns
tokens. Delegate the holder's voting power to itself:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'delegate(address)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

Confirm the delegate and current votes:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'delegates(address)(address)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect the token-holder address.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `10000000000000000000`, the voting power of 10 TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'numCheckpoints(address)(uint32)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect at least `1`. Delegation must leave balances and the transfer lock unchanged.


### 10a. Rehearse a locked grant before listing

#### Which address goes where?

[Read Contract](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#readContract) · [Write Contract](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#writeContract) · [Foundation Multisig on Sepolia](https://app.safe.global/home?safe=sep:0x407A99ABbd7Ada3456944200d697aF7b0cf5443e)

Save these four addresses before starting. The grant receiver needs two empty wallets they can sign from, separate from the ordinary test accounts in [step 7](#7-prepare-the-test-accounts-while-transfers-are-disabled).

| Address | Where to use it |
| --- | --- |
| **Foundation Multisig** | Open this Safe to issue the grant, execute a move or release tokens. Check that the token’s `foundationSafe()` returns this address. |
| **Token Contract** | Open this address on Sepolia Etherscan. In Safe Transaction Builder, paste it in the top **To Address** field for every token call. |
| **Grant Receiver’s First Address** | Enter this as `holder` when issuing the grant. Sign the request or cancellation from this wallet. Enter it as `from` when executing the move. |
| **Grant Receiver’s Second Address** | Enter this as `to (address)` in both move forms. After the move, use it as `holder` for releases and connect this wallet to return the lock. |

> **Use your own addresses.** The screenshots show example addresses from different deployments. Never copy addresses from them. Avoid exchange deposit addresses and pooled wallets. For another tester’s wallet, [confirm the address and who controls it](TRANSFER_RESTRICTIONS.md#verify-the-destination).

**On Sepolia Etherscan**, open the **Token Contract** and select **Contract → Read Contract**. Expand `balanceOf`, paste the Grant Receiver’s First Address and click **Query**. Repeat with the second address. Expect `0` for both. Repeat the check using `grants`. Both should return three zeros.

**In Safe**, use these steps for each transaction until the [queue test](#test-the-safe-queue).

1. Open the Safe specified for the action. Choose **New transaction → Transaction Builder**. Enter the **Token Contract** in **To Address**. If Safe asks for the ABI, paste the output of `jq '.abi' out/NewTibetCoin.sol/NewTibetCoin.json` from the matching build.
2. Choose the function under **Contract Method Selector**, fill in the fields shown below and select **Add new transaction**.
3. Check the token address against your deployment record. Check the method, inputs, **Sepolia** (chain ID `11155111`) and **0 ETH**. [Simulate the transaction](DEPLOYMENT.md#verify-safe-transactions). Stop if it fails or any value differs. Otherwise collect signatures, execute and wait for confirmation.

<details>
<summary>Check either grant receiver address in Terminal</summary>

Replace both placeholders. Run the checks with the Grant Receiver’s First Address, then repeat with the second address. The three values from `grants` are the original amount in base units, cumulative release in basis points and grant ID, in that order.

```sh
TOKEN_ADDRESS="<DEPLOYED TOKEN CONTRACT ADDRESS>"
GRANT_WALLET="<GRANT RECEIVER ADDRESS TO CHECK>"
SEPOLIA_RPC="https://ethereum-sepolia-rpc.publicnode.com"
cast chain-id --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'grants(address)(uint128,uint16,uint64)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'balanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'lockedBalanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'spendableBalanceOf(address)(uint256)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'pendingGrantMove(address)(address)' "$GRANT_WALLET" --rpc-url "$SEPOLIA_RPC"
cast call "$TOKEN_ADDRESS" 'transfersEnabled()(bool)' --rpc-url "$SEPOLIA_RPC"
```

Expect chain ID `11155111`. Stop if the network, token, recipient, ID or amounts differ from the approved test record.

</details>

#### Issue the grant

On Etherscan, open **Read Contract → transfersEnabled**. Continue only if it shows `false`.

In the **Foundation Multisig**, select `distributeLocked`. An ordinary transfer would leave the tokens unrestricted at listing. **The token assigns the grant ID automatically when the distribution succeeds.** The form asks for two inputs.

| Field | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s First Address**. Compare the full address with the one shown in that wallet. |
| `amount` | `1000000000000000000000` (1,000 TIBET in base units) |

![Foundation Multisig issuing 1,000 locked TIBET to the grant receiver’s first address](docs/images/manual-grant.jpg)

#### Find the grant ID on Etherscan

1. Wait for the **Foundation Multisig** to execute the distribution successfully. A queued proposal has no grant ID yet.
2. Open the **Token Contract** on Sepolia Etherscan and select **Contract → Read Contract → grants**.
3. Paste the **Grant Receiver’s First Address**, the same address you entered in `holder`. Click **Query**. This read requires no signature or gas.
4. Record the **third result**, `grantId`. Enter it as a plain integer when the Foundation Multisig calls `moveLockedGrant` or `setReleasedBps`.

![Etherscan grants query for a test wallet showing 1,000 TIBET, 0 basis points released and grantId 1 as the third result](docs/images/manual-grant-id.webp)

Here, `amount` is 1,000 TIBET, `releasedBps` is `0` and **`grantId` is `1`**. IDs increase across all holders, so yours may differ. An ID of `0` means no grant. If you see it, stop and compare the token and holder addresses with the executed Safe transaction.

**Check the balances.** In **Read Contract**, query `lockedBalanceOf` and `spendableBalanceOf` with the Grant Receiver’s First Address. Expect `1000000000000000000000` locked and `0` spendable.

#### Find an event on Sepolia Etherscan

An event is a record the token writes when a transaction succeeds. You can read it without connecting a wallet or signing anything.

Open the executed transaction using either route.

- **Safe** — Open **Transactions → History** in the Safe that executed the call. Expand the transaction and follow the explorer link beside its on-chain transaction hash. A queued proposal has no receipt yet.
- **MetaMask** — Open **Activity**, choose the confirmed transaction and select **View on block explorer**.

On the **Transaction Details** page, check that **Status** is **Success**. Click **Logs** next to **Overview**. If you see **Read Contract** and **Write Contract**, you’re on the contract page. Open the transaction hash first.

Press **⌘F** on Mac or **Ctrl+F** on Windows and search for the event name. Check that the log’s **Address** is the **Token Contract**. A Safe transaction can also contain logs from the multisig.

For the distribution you just executed, search for `GrantDistributed`. Match `holder` to the **Grant Receiver’s First Address**, `grantId` to the third result from `grants`, and `amount` to `1000000000000000000000`.

#### Request a move

**The Grant Receiver’s First Address signs the request. Paste the Grant Receiver’s Second Address into `to (address)`.** Entering the Foundation Multisig or the Token Contract here will cause the request to fail.

First, copy the second address from its wallet. On the token’s **Read Contract** tab, paste it into `lockedBalanceOf` and click **Query**. Continue only if the result is `0`. Choose the instructions below for the wallet that currently holds the grant.

**Regular wallet · Etherscan**

1. Open [Write Contract on Sepolia Etherscan](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#writeContract) and select **Connect to Web3**.
2. Connect the **Grant Receiver’s First Address**. Check the connected address before signing.
3. Expand `requestGrantMove`. Paste the **Grant Receiver’s Second Address** in **to (address)**. Do not select **Self**.
4. Choose **Write** and confirm in the first wallet. The form needs no amount or grant ID. Then [find the request on Etherscan](#find-grantmoverequested-on-etherscan).

![Etherscan requestGrantMove with the grant receiver’s second address in the only input, to (address)](docs/images/manual-request.svg)

**If the first address is itself a Safe · Transaction Builder**

Open the **grant receiver’s own Safe** at the first address. Use these fields, then sign and execute the request.

| Field | What to enter |
| --- | --- |
| **To Address** at the top | **Token Contract** |
| **Contract Method Selector** | `requestGrantMove` |
| **to (address)** below the method | **Grant Receiver’s Second Address** |

![Grant receiver’s Safe calling the token contract with the second address in the requestGrantMove to field](docs/images/manual-request-safe.svg)

#### Find GrantMoveRequested on Etherscan

[Open a real 1,000-token request on Sepolia Etherscan](https://sepolia.etherscan.io/tx/0xfbfbcc13173e1f91488e8fe17fd884c77ae57d3429f8daa320c77c3adb6b0b2e#eventlog). This example is from block `12338445` on this test token. Use your own transaction hash for a new request.

1. Open the confirmed `requestGrantMove` transaction. In MetaMask, open **Activity**, select the request and choose **View on block explorer**. If the first address is a Safe, open its **Transactions → History** and click the explorer link for the executed request.
2. On Sepolia Etherscan, select **Logs** on the **Transaction Details** page. Search for `GrantMoveRequested` with **⌘F** or **Ctrl+F**. This event appears automatically. There’s no `GrantMoveRequested` button under **Read Contract** or **Write Contract**.
3. Find the log whose **Address** matches the **Token Contract**. Compare its three fields with your request.

| Event field | Expected value |
| --- | --- |
| `holder` | **Grant Receiver’s First Address** (the wallet that requested the move) |
| `to` | **Grant Receiver’s Second Address** (the requested destination) |
| `amount` | `1000000000000000000000` before listing, or `750000000000000000000` for the 750-token request in step 12 |

The request event has no `grantId` field. [Look up the ID with `grants`](#find-the-grant-id-on-etherscan) using the first address. The tokens stay there until the Foundation Multisig executes the move.

**Is the request still active?** Open [Read Contract on Sepolia Etherscan](https://sepolia.etherscan.io/address/0x892bA663Fb4B49B518Dd41E8c85c06bA0729CC57#readContract) and expand **pendingGrantMove**. Paste the **Grant Receiver’s First Address** and click **Query**. The result should be the **Grant Receiver’s Second Address**. If you see the zero address, stop. The log records a past request, but there is no active request now.

#### Cancel and request again

1. From the **Grant Receiver’s First Address**, select `cancelGrantMove` in the same interface. It takes no inputs. Sign and wait for confirmation.
2. Query `pendingGrantMove` with the first address. Expect `0x0000000000000000000000000000000000000000`. The first address still holds the grant. Neither balance changes.
3. [Request the move again](#request-a-move). Leave it active. Confirm that querying `pendingGrantMove` with the first address returns the second address again.

#### Execute the move

Switch to the **Foundation Multisig**. In **Transaction Builder**, paste the **Token Contract** in **To Address** and select `moveLockedGrant`.

| Input | What to enter | Where to check it |
| --- | --- | --- |
| `from` | **Grant Receiver’s First Address** | The `holder` in the executed distribution |
| `to` | **Grant Receiver’s Second Address** | Query `pendingGrantMove` with the first address. Compare the result with the second wallet’s full address. |
| `grantId` | The current grant ID | Query `grants` with the first address. Use the third result. |

Query `lockedBalanceOf` with the **Grant Receiver’s Second Address** once more. If the result is `0` and all three inputs match, [execute the move](TRANSFER_RESTRICTIONS.md#move-a-locked-grant) as a separate transaction. Otherwise stop.

![Foundation Multisig calling moveLockedGrant from the grant receiver’s first address to the second address with example grant ID 1](docs/images/manual-move.svg)

**After the move**, query `grants` with both addresses. The first should return three zeros. The second should show the original amount, `0` released and the same grant ID. Query `pendingGrantMove` with the first address and expect the zero address. [Open the move transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantMoved`. Its `from` and `to` fields should match the first and second addresses, `grantId` should match the original ID and `amount` should be `1000000000000000000000`. Confirm `transfersEnabled()` is still `false`.

#### Return and reissue

1. Query `lockedBalanceOf` with the **Grant Receiver’s Second Address**. Connect that wallet to **Write Contract** or open its own Safe. Select `returnLockedGrant`, enter the full result (`1000000000000000000000`) in **expectedAmount** and execute. The token sends the lock directly to the Foundation Multisig.
2. [Open the return transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantReturned` with the same ID and a `Transfer` of 1,000 TIBET to the Foundation Multisig. Query `grants` with each receiver address. Both should return three zeros.
3. In the **Foundation Multisig**, [issue 1,000 locked TIBET to the Grant Receiver’s First Address again](#issue-the-grant). Expect 1,000 locked at the first address, zero at the second and `transfersEnabled()` still `false`.

> **Record the new grant ID for steps 11 and 12.** [Query `grants` again](#find-the-grant-id-on-etherscan) with the **Grant Receiver’s First Address**. If the original ID was `1` and the reissue gives `2`, enter `2` wherever the illustrations show `1`. A move keeps the ID. A return ends the grant.

### 11. Release transfers and repeat the restricted operations

#### Open transfers

**Finish steps 7–10a first.** Opening transfers is irreversible. In the **Foundation Multisig**, select `enableTransfers` with no inputs. The proposal must contain only one `CALL` to the token, with 0 ETH and exactly `0xaf35c6c7` in the data field. Keep the grant release separate.

![Safe Transaction Builder showing enableTransfers selected with no arguments](docs/images/manual-listing.svg)

Execute once. Wait for Safe to show success. [Open the transaction’s logs](#find-an-event-on-sepolia-etherscan) and search for `TransfersEnabled`. On Etherscan, open **Read Contract → transfersEnabled** or run this command.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

**Expect `true`.** Query `lockedBalanceOf` and `spendableBalanceOf` with the **Grant Receiver’s First Address**. It should still have 1,000 locked and zero spendable.

#### Release 25% at the first address

In a separate **Foundation Multisig** transaction, select `setReleasedBps`.

| Input | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s First Address** |
| `grantId` | The [new ID after reissue](#return-and-reissue) |
| `releasedBps` | `2500` (25%) |

![Release at the grant receiver’s first address with 2500 basis points. Replace example ID 1 with the reissued ID.](docs/images/manual-release.svg)

After execution, query `grants` with the **Grant Receiver’s First Address**. The second result should be `2500` and the third should be the reissued ID. [Open the release transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `ReleaseUpdated`. Compare `holder`, `grantId` and `releasedBps` with the three inputs above. The first address holds **250 spendable and 750 locked**. Leave both grant receiver wallets untouched until step 12.

#### Repeat the ordinary holder tests

Switch back to the permit spender, token holder and transfer recipient from step 7.

Repeat the [permit spender’s `transferFrom` command from step 9](#permit-spender-transfer). It must now succeed, reducing the
holder's balance and votes from 10 tokens to 9 and consuming the one-token allowance.

Send one additional token directly from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<TRANSFER RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must succeed, leaving the holder with eight tokens and eight votes.

Finally, burn one token from the ordinary holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'burn(uint256)' \
  1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

This must succeed. Confirm the final state with these read commands.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'balanceOf(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `7000000000000000000`, meaning seven TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `7000000000000000000`, the voting power of seven TIBET.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'allowance(address,address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<PERMIT SPENDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `0`. The one-token allowance has been consumed.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'totalSupply()(uint256)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `12999999998000000000000000000`, reflecting both one-token burns.

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

Expect `true`.

`enableTransfers()` and both burns are irreversible, even on Sepolia. Record the deployment
transaction, contract address, commit SHA, deployer, Safe, source-verification links, failed
locked transfer and burn attempts, successful permit transaction, failed locked `transferFrom`,
delegation transaction, release transaction and successful post-release transfer and burn.

### 12. Move a partially released grant and exercise the Safe queue

Use the same two grant receiver addresses and the [reissued grant ID](#return-and-reissue). Follow the [Safe transaction checks](DEPLOYMENT.md#verify-safe-transactions) for each proposal. On Sepolia you can simulate the month-three release immediately.

#### Move the remaining 750 TIBET

1. Connect the **Grant Receiver’s First Address**. [Request a move](#request-a-move) with the **Grant Receiver’s Second Address** in `to (address)`. Leave the request active. Query `pendingGrantMove` with the first address and check that it returns the second address.
2. In the **Foundation Multisig**, [execute the move](#execute-the-move) with the **Grant Receiver’s First Address** in `from`, the **Grant Receiver’s Second Address** in `to` and the ID from the 25% release in `grantId`. Move first because a release clears the pending request.
3. [Open the move transaction’s logs](#find-an-event-on-sepolia-etherscan). Find `LockedGrantMoved` and check `grantId` against the reissued ID and `amount` against `750000000000000000000` (750 TIBET). The first address keeps 250 spendable tokens.

On Etherscan, use the **Grant Receiver’s Second Address** for both queries.

| Read Contract | Expected result |
| --- | --- |
| `grants` | `1000000000000000000000`, `2500`, same ID. The original amount and release percentage carry over. |
| `lockedBalanceOf` | `750000000000000000000` (the remaining 750 TIBET) |

#### Raise the release to 50% at the second address

In the **Foundation Multisig**, select `setReleasedBps` again. The second address now holds the grant.

| Input | What to enter |
| --- | --- |
| `holder` | **Grant Receiver’s Second Address** |
| `grantId` | The same ID used for the move |
| `releasedBps` | `5000` (50% of the original 1,000 TIBET) |

![Release at the grant receiver’s second address with 5000 basis points. Replace example ID 1 with the ID from the move.](docs/images/manual-custody-release.svg)

[Open the release transaction’s logs](#find-an-event-on-sepolia-etherscan). Find `ReleaseUpdated` and check `holder` against the second address, `grantId` against the ID from the move and `releasedBps` against `5000`. Query `spendableBalanceOf` and `lockedBalanceOf` with the **Grant Receiver’s Second Address**. Expect **250 spendable and 500 locked**. The first address keeps its 250 spendable tokens.

#### Return the remaining 500 TIBET

1. Connect the **Grant Receiver’s Second Address**. Select `returnLockedGrant`. In **expectedAmount**, enter the full `lockedBalanceOf` result for this address (`500000000000000000000`) and execute.
2. [Open the return transaction’s logs](#find-an-event-on-sepolia-etherscan) and find `LockedGrantReturned` with the same ID and a `Transfer` of 500 TIBET to the Foundation Multisig.
3. Query `grants` with each grant receiver address. Both should return three zeros. `totalSupply()` should still match step 11.

| Checkpoint | Grant Receiver’s First Address | Grant Receiver’s Second Address |
| --- | --- | --- |
| After the 25% release and request | 250 spendable, 750 locked | Empty |
| After the move | 250 spendable | 750 locked |
| After the 50% release | 250 spendable | 250 spendable, 500 locked |
| After the return | 250 spendable | 250 spendable |

#### Test the Safe queue

This test shows how to [cancel a stale release](DEPLOYMENT.md#resolve-a-stale-safe-transaction) so the next one can go ahead. Each address starts with 250 spendable TIBET.

1. In the **Foundation Multisig**, call `distributeLocked` twice. Enter the **Grant Receiver’s First Address** in `holder` for the first grant and the **Grant Receiver’s Second Address** for the second. Enter `100000000000000000000` (100 TIBET) in `amount` for each. [Look up and record each new ID](#find-the-grant-id-on-etherscan) using its own holder address.
2. Queue two separate `setReleasedBps` proposals in the **Foundation Multisig**. Use the first address and its new ID, then the second address and its new ID. Set `releasedBps` to `2500` for both. Check that the second proposal’s Safe nonce is one higher than the first. Leave both unexecuted.
3. From the **Grant Receiver’s First Address**, call `returnLockedGrant(100000000000000000000)`. Query `grants` with that address and expect three zeros. The first proposal now refers to a grant that has ended.
4. In the **Foundation Multisig**, open the first proposal, select **Reject** and choose on-chain cancellation. Sign and execute the cancellation at the first proposal’s nonce. Wait until the Safe’s next nonce equals the second proposal’s nonce.
5. Check that `grants` still returns three zeros for the first address. Query `grants` with the **Grant Receiver’s Second Address**. Execute the second proposal only if its `holder` matches that address and its `grantId` matches the third result.

**Check the final balances.** The Grant Receiver’s First Address has 250 spendable and no grant. The Grant Receiver’s Second Address has 275 spendable and 75 locked. Record the transaction hashes, Safe nonces, grant IDs and balances before adding the run to the rehearsal record.

## Recent Sepolia deployment attempts

**Historical records only.** No public Sepolia deployment of v20 is recorded here.

These transaction facts were checked against RPC receipts on 2 December 2026. October attempts
used deployer [0xc61F…5c83](https://sepolia.etherscan.io/address/0xc61Fd873d872b610Bc1b83Be36892Cbf3c445c83)
and Safe [0x407A…443e](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e).
The December attempts used deployer [0xC5BE…9fCa](https://sepolia.etherscan.io/address/0xC5BE05D121e01cE6dF75aBE5ed859796f27a9fCa)
and the Safe in step 2b.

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
Both mined creation-input hashes matched the earlier reference <code>0x771d4a4c<wbr>71bdf086<wbr>753eceff<wbr>38d2e266<wbr>92317f16<wbr>f683e1f9<wbr>f101ddf8<wbr>189510f1</code>. Use the v20 hash in step 4a for the new candidate. Earlier checkout SHAs and
pre-signing approval records remain to be reconciled.

**Historical v19 rehearsal.** The operator confirmed completion of deployment steps 1–6 on
2 December using `audit-candidate-v19`, commit
<code>50c2b34a<wbr>046ec795<wbr>c1fe87d4<wbr>54d816c2<wbr>3b3527d9</code>.
The receipt succeeded, and RPC checks confirmed the approved Safe, full initial supply and
locked transfers. [Sourcify reports exact creation and runtime matches](https://sourcify.dev/server/v2/contract/11155111/0x8C73470F00dBD32E86560BEbA10b385C955D1ee5).
The separate token exercises in steps 7–11 are not included in this completed run.
Retain the token address, deployment transaction, tag/SHA and completed deployment note with
pre-signing gas figures, both operators’ independent receipt checks and source/bytecode results
alongside the [final Cure53 report](audits/NTF-01-report.v2.pdf).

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

## Reproducible build

- Solidity: `0.8.37+commit.f401782d`
- EVM version: `cancun`
- Optimizer: enabled, 200 runs
- Via IR: disabled
- Metadata bytecode hash: IPFS
- Foundry: `v1.8.4`
- Slither: `0.11.6`

Use the pinned checkout and build checks in [step 1](#1-check-out-the-recorded-revision-and-test-it).
To reproduce the production contract coverage report, run the following command.

```sh
forge coverage --report summary --no-match-coverage "(script|test)/"
```

The current unit, fuzz and invariant suites reach 100% line, statement, branch and function
coverage for `src/NewTibetCoin.sol`.

## Security warning

Never commit private keys, keystores, RPC credentials or API keys. Cure53’s fix review is complete
for the [reviewed v19 commit](https://github.com/AlexJupiter/new-tibet-coin/commit/50c2b34a046ec795c1fe87d454d816c23b3527d9),
as recorded in the [final report](audits/NTF-01-report.v2.pdf).
For v20, complete independent review, rehearse the exact commit on public Sepolia and obtain [Foundation approval](DEPLOYMENT.md#before-mainnet) before deploying to mainnet.

## License

MIT
