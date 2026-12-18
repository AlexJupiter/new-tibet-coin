# Deploy on Sepolia or Ethereum mainnet

[← README](../README.md) · [Setup](SETUP.md) · [Approvals](#before-mainnet) · [Deployment record](#deployment-record) · [Notes](#keep-a-deployment-note) · [Steps 1–6](#deployment-steps)

> **Practising without Foundation signers?** Use the [solo Sepolia guide](SOLO-SEPOLIA.md) for the 2-of-3 test Safe and its [own creation-input hash](SOLO-SEPOLIA.md#recalculate-the-creation-input-hash). Use the same v21 commit for both rehearsal paths. The two columns below cover the formal Foundation runs with the existing 3-of-5 Safe.

**Sepolia rehearsal · [`audit-candidate-v21`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v21).** Use [the review checklist](../AUDIT_SCOPE.md#manual-per-holder-candidate) for local checks. Mainnet requires its own approved release tag. The [previous Sepolia deployments](HISTORY.md#recent-sepolia-deployment-attempts) use older bytecode. Keep each attempt separate. The mainnet column applies only after [production approval](#before-mainnet).

Two operators use the same commands on Sepolia and Ethereum mainnet. Steps 1–3 build the token, check the receiving Safe and simulate the deployment. Step 4b is where the deployer signs and broadcasts. Steps 5–6 verify the mined transaction, bytecode, supply and transfer lock.

**Before step 1**, [install the tools](SETUP.md#set-up-a-new-mac) and [check the versions](SETUP.md#check-the-versions). Keep this guide open when you check out the tagged code. Use the instructions for the exact build being rehearsed.

## Before you begin

**Have these ready for the deployment.**

- **Signing wallet and Safe.** Use the approved Ledger or Trezor deployer directly with Cast. Confirm its checksummed address and account path on the intended device before the rehearsal. Fund that account with ETH for gas. Have both operators check the approved Safe address, owner list and threshold for this network. If the approved settings differ from step 2b, stop and reconcile them before continuing.
- **Network access.** The walkthrough supplies a public Sepolia RPC. For mainnet, copy an Ethereum Mainnet HTTPS endpoint from a Foundation-approved RPC provider’s dashboard. For either network, have two independent RPC providers for the receipt checks and an Etherscan API key for source verification.
- **Release evidence.** For Sepolia, have the candidate tag and its full commit SHA from passing CI. For mainnet, have the approved release tag and the full SHA from the successful Sepolia rehearsal. Open a [deployment record](#deployment-record) for this attempt and complete the [mainnet approvals](#before-mainnet) before a production run. Keep RPC credentials, API keys and wallet secrets out of the record, repository and shell history.

See the [Foundation guide](FOUNDATION.md) for the Safe fields and the [local rehearsal](SETUP.md#local-anvil-example) for the Anvil example. The deployment preflight uses a 16,777,216 gas ceiling before Amsterdam and 26,000,000 on Amsterdam, with a fresh target estimate and at least 15% headroom. The v20 audit and earlier public rehearsals predate these fixes.

Use [steps 1–6](#deployment-steps) for the pinned build, network checks and signing instructions. Record the commit behind the approved tag and the passing CI run for that exact SHA. Keep separate Sepolia and mainnet records.

After step 6 on **public Sepolia**, follow the [token and grant exercises](TESTING.md) with the intended provider and signing device. Rehearse the exact candidate, verify the signed fields and receipt against the live estimate and approved input hash, and check the actual Safe and token state. Rehearse distribution, standalone listing, release, move, cancellation and return before mainnet. Include the [stale transaction drill](TESTING.md#test-the-safe-queue) with a test Safe.

## Before mainnet

- Obtain written verification of the grant move and deployment fixes from Cure53 and resolve outstanding findings. Send subsequent changes to the
  reviewed instructions as a separate diff. Record the report, reviewed commit and any fix review.
- Obtain Foundation approval for the final token name and symbol, Safe, deployer, deployment
  parameters and launch timing. Create a signed or annotated release tag on the approved commit.
  It must resolve to the exact SHA successfully rehearsed on Sepolia. Record the tag, SHA, Sepolia
  transaction and passing CI run.
- Have two representatives verify the canonical mainnet Safe, all five approved owners and the
  3-of-5 threshold. Confirm the official proxy and implementation, modules, guard, fallback
  handler, spending permissions and pending queue. Check hardware-wallet and backup arrangements.
  Save the approvals before broadcasting. The token permanently binds the receiving Safe.
- Rehearse signer replacement while quorum remains and test the agreed recovery procedure on a test Safe. Record how the Foundation will maintain signing access throughout the schedule. If quorum becomes unrecoverable, outstanding grants can remain locked indefinitely. Signers can also release early or omit a holder.
- Run `scripts/deploy.sh --check-only` with the intended provider and approved deployment inputs before signing. If the gas probe cannot identify the network rules, stop and verify the provider response. Never guess a gas ceiling.

## Deployment record

During [steps 1–6](#deployment-steps), keep the following
values with the Foundation's records. Identify RPC providers by name and omit credentials.

| When | Record |
| --- | --- |
| Before checkout | Network, chain ID, purpose, date, both operators, approved full commit SHA, CI run, and final tag and approvals for mainnet |
| After the build | Clean checkout, submodule SHAs, compiler and Foundry versions, EVM target, optimizer settings, build sizes, tests, Anvil creation receipts, Geth replay gas and Slither output |
| Before signing | Verified Safe address, owner list, threshold and settings. Approved chain, deployer, matching latest and pending nonce, precomputed token address, signed-off simulation, approved gas limit, creation-input hash, maximum fee and priority fee in wei per gas |
| At the signing prompt | Active network fork or RPC method unavailable, provider, fresh network gas estimate, minimum and proposed gas limits, creation-input hash, and both operators' confirmation of the displayed chain, sender, zero value, nonce, gas limit and fee |
| For every submission | Transaction hash if available, outcome, and resolution of every failed, pending, uncertain or superseded attempt, including the newly approved nonce and address for any retry |
| After mining | Each operator's name, independent RPC provider, chain, successful receipt, sender, contract address and comparison of the mined transaction fields and input hash against the preflight |
| Before recognising the deployment | Etherscan and Sourcify verification links, creation/runtime bytecode results, token metadata, immutable Safe, supply and Safe balance, locked transfer state, and the token address entered in the Safe address book |

Complete the record before distribution or announcement. If an immutable value differs, abandon
that deployment and resolve the discrepancy before a replacement.

## Keep a deployment note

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

Device type and account path =
Maximum fee and priority fee in wei per gas =
Verified signed transaction hash and submitted transaction hash =
Mined receipt status and contract address from step 5 =

Mined creation-input hash from step 5 =
```

Record the separate `Gas ceiling:` line as well. The five-line preflight block starts with `Network gas estimate:` and ends with `Creation input hash:`. Save the fresh block printed immediately before wallet approval in step 4b. Keep RPC credentials and API keys out of this note.

## Deployment steps

| Step | Open the instructions | What to have at the end |
| --- | --- | --- |
| 1 | [Check out the release](#step-1) · [Build and test](#step-1b) | Matching commit, dependencies and passing checks |
| 2 | [Connect to the network](#step-2) · [Check the Safe](#step-2b) | Confirmed chain, deployer, owners and threshold |
| 3 | [Approve the nonce and address](#step-3) · [Simulate](#step-3b) | Approved address and expected creation trace |
| 4 | [Check gas](#step-4) · [Sign and broadcast once](#step-4b) | Saved preflight, transaction hash and contract address |
| 5 | [Verify the transaction](#step-5) | Two independent receipt checks and matching input hash |
| 6 | [Verify source and bytecode](#step-6) · [Read the token state](#step-6b) | Verified token, full supply in the Safe and transfers disabled |

Expand each command section as you reach it, including the ones that start closed. Commands spanning both columns apply to either network. Keep the [deployment note](#keep-a-deployment-note) and [record checklist](#deployment-record) to hand.

Follow your network’s column from top to bottom. Step 1 downloads and tests the approved code. In step 2a, type the chain ID once when Terminal asks for it. Copy the command in monospace from each bullet into the same Terminal tab and press Return. A command may wrap on screen and still copies as one line. If Terminal asks for a value, enter it and press Return again. Wait for the command to finish before copying the next line. Stop if a check fails.

<a id="step-1"></a>

## 1. Check out the release and run the tests

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**1a. Download the version to rehearse**

Run the commands below one at a time. Paste these exact values when Terminal asks.

- **Tag:** Enter `audit-candidate-v21` for this Sepolia rehearsal. Confirm the annotated tag against the Foundation record.
- **Commit SHA:** Match the full 40-character commit behind that tag to the approved record and a successful [Solidity CI run](https://github.com/AlexJupiter/new-tibet-coin/actions/workflows/ci.yml) on that commit.

Save both values to Notes. An annotated tag has its own object ID. Use the commit SHA it points to, even if `main` has advanced.

</td>
<td width="50%" valign="top">

**1a. Download the version to deploy**

Run the same commands one at a time. At **Tag**, paste the Foundation-approved release tag. At **Commit SHA**, paste the full 40-character SHA from the successful Sepolia rehearsal. Obtain the [mainnet approvals](#before-mainnet) first.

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

<a id="step-1b"></a>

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
<summary>1b · Build, test and compare the expected results · both networks</summary>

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
<tr><td>Runtime Size (B)</td><td>11,304</td></tr>
<tr><td>Initcode Size (B)</td><td>14,606</td></tr>
</tbody>
</table>
<p>Both sizes must match. Stop on a size mismatch, compiler errors or unexpected warnings in <code>src/NewTibetCoin.sol</code>.</p>
</li>
<li><p><code>forge test -vvv</code></p>
<p>Wait for the final summary. Expect <code>47 tests passed, 0 failed, 0 skipped (47 total tests)</code>.</p>
<table>
<thead><tr><th>Output section</th><th>Expected result</th></tr></thead>
<tbody>
<tr><td>Base token tests</td><td>18 passed</td></tr>
<tr><td>Manual grant tests</td><td>26 passed</td></tr>
<tr><td>Gas comparison tests</td><td>2 passed</td></tr>
<tr><td>Invariant suite</td><td>1 passed, 0 failed, 0 skipped</td></tr>
</tbody>
</table>
<p>The seven invariant checks each show <code>[PASS]</code> inside one grouped suite. Each fuzz test must show <code>runs: 1000</code>. The invariant group must show <code>runs: 256, calls: 16384</code>. Gas, timings and individual handler call counts vary between runs.</p>
<p>Save the output. Stop if a test fails, is skipped, or any of these totals differ.</p>
</li>
<li><p><code>forge test --hardfork amsterdam</code></p>
<p>Run the same 47 tests under Amsterdam rules. Require zero failures and zero skips. This changes the test execution rules only. Keep the Solidity build target at <code>cancun</code>.</p></li>
<li><p><code>forge coverage --report summary --no-match-coverage "(script|test)/"</code></p>
<p>For <code>src/NewTibetCoin.sol</code> expect 100% coverage of 78 lines, 90 statements, 31 branches and 15 functions.</p></li>
<li><p><code>bash test/deploy-<wbr>preflight.sh</code></p>
<p>Runs the preflight and mines a creation transaction on each disposable Anvil chain, Amsterdam and Osaka. Geth independently replays the signed Amsterdam transaction offline. Neither test uses a public network or the operator’s wallet.</p>
<p>Check both <code>Anvil mined CREATE</code> lines and <code>Geth Amsterdam gas used</code>. Require a successful exit and the final line <code>Local creation and preflight checks passed.</code></p>
<p>The local test uses a stub Safe and a public test key in place of the device. It also runs <code>bash test/deploy-signing.sh</code> to check rejection of changed fields before publication. Use the fresh estimate, limits and creation hash from the actual target in step 4.</p>
</li>
<li><p><code>slither . --config-file slither.<wbr>config.json</code></p>
<p>Wait for the analysis summary. Expect <code>0 result(s) found</code>. Stop on any finding or analysis error.</p>
</li>
</ul>

</details>

</td>
</tr>
</tbody>
</table>

[↑ Deployment steps](#deployment-steps) · [Note template](#keep-a-deployment-note)

<a id="step-2"></a>

## 2. Confirm the network, deployer and Safe

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`11155111`**. At **RPC URL**, press Return to use the public Sepolia endpoint, or paste your own. At **Deployer address**, paste the approved hardware-wallet test account in checksummed form, funded with Sepolia ETH.

</td>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`1`**. At **RPC URL**, paste the full **Ethereum Mainnet HTTPS endpoint** copied from your Foundation-approved provider’s dashboard. A managed provider such as [Infura](https://docs.infura.io/get-started/infura/) is sufficient. This is what “Foundation RPC” means.

The URL may include your provider API key. Enter it at the hidden prompt below and keep it out of Notes and the repository. Cast uses this endpoint for checks and publication. The device signs directly. Continue only when the connection check prints **`Connected to chain 1`**. Step 5 still uses two independent RPC providers.

At **Deployer address**, paste the approved production hardware-wallet account in checksummed form, funded with mainnet ETH.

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
<p>Paste the approved checksummed address of the account on your signing device.</p></li>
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
<li><p><code>[[ "$(cast to-check-sum-address "$DEPLOYER")" == "$DEPLOYER" ]] || stop 'Deployer address must be checksummed'</code></p>
<p>Confirms the EIP-55 checksum before locking the deployer address for this shell session.</p></li>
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

<a id="step-2b"></a>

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
</tbody>
</table>

[↑ Deployment steps](#deployment-steps) · [Note template](#keep-a-deployment-note)

<a id="step-3"></a>

## 3. Approve the token address and simulate

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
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
<summary>3a · Compare the confirmed and pending nonces · both networks</summary>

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
<summary>3a · Save the approved nonce and compute the token address · both networks</summary>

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

<a id="step-3b"></a>

**3b. Simulate without signing**

</td>
<td width="50%" valign="top">

**3b. Simulate without signing**

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>3b · Simulate the deployment and inspect the trace · both networks</summary>

<ul>
<li><p><code>EXPECTED_<wbr>TOKEN_ADDRESS=<wbr>"&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code></p>
<p>Copy the checksummed address exactly as printed in step 3a. The shell helper independently recomputes it from the approved deployer and nonce and stops on a mismatch.</p></li>
<li><p><code>export EXPECTED_<wbr>CHAIN_ID RPC_URL DEPLOYER FOUNDATION_<wbr>SAFE_ADDRESS EXPECTED_NONCE EXPECTED_<wbr>TOKEN_ADDRESS</code></p>
<p>Passes the six existing values to Forge and the deployment helper.</p></li>
<li><p><code>forge script   script/Deploy<wbr>NewTibetCoin.<wbr>s.sol:Deploy<wbr>NewTibetCoin   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_<wbr>NONCE"   --rpc-url "$RPC_URL" -vvvv</code></p>
<p>Both operators review the trace. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.</p>
</li>
</ul>

</details>

</td>
</tr>
</tbody>
</table>

[↑ Deployment steps](#deployment-steps) · [Note template](#keep-a-deployment-note)

<a id="step-4"></a>

## 4. Check gas and sign once

> **Step 4b broadcasts a real transaction.** Finish the gas and Safe checks first. If a receipt is missing, check the transaction status and pending nonce before any retry.

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Confirm the provider is on **Sepolia**. Complete the checks below before connecting the device. Never enter a recovery phrase or private key.

</td>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Confirm the provider is on **Ethereum mainnet**. Complete the checks below before connecting the device. Never enter a recovery phrase or private key.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>4a · Confirm the nonce has not changed · both networks</summary>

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
<summary>4a · Check the gas ceiling, multiplier and creation-input hash · both networks</summary>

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
<p>For the <strong>3-of-5 Foundation Safe</strong> in step 2b and this exact build, the expected creation input hash is <code>0x2b2126fa<wbr>0c147937<wbr>9ee4f4f9<wbr>effe42e0<wbr>a3086a4b<wbr>071ae2c6<wbr>0d6ebe6e<wbr>b6000889</code>. Each operator must reproduce it independently from the build and ABI-encoded Safe argument. A deployment address can differ between networks even when this input hash is identical.</p>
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

<a id="step-4b"></a>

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
<summary>Confirm the signing account and fee limits</summary>

<p>Close other apps using the device. Connect and unlock the approved hardware wallet. For Ledger, open its Ethereum app. Cast communicates directly with the device. If it cannot connect or display the necessary details, stop and rehearse the intended setup on Sepolia before continuing. Do not switch to a software key or browser.</p>
<ol>
<li><p><code>export DEPLOYER_WALLET=ledger</code></p>
<p>For Trezor use <code>export DEPLOYER_WALLET=trezor</code> instead. Select one device.</p></li>
<li><p><code>export DEPLOYER_HD_PATH=""</code></p>
<p>Leave this empty for the default account. For another account, enter the exact approved derivation path in double quotes. This is an account path, never a seed phrase. The helper reads the device address and stops if it differs from the approved deployer.</p></li>
<li><p><code>export APPROVED_INPUT_HASH="&lt;FULL VERIFIED CREATION INPUT HASH&gt;"</code></p>
<p>Copy the single 66-character value including <code>0x</code> from step 4a after both independent builds agree. Do not include spaces or line breaks.</p></li>
<li><p><code>export APPROVED_GAS_LIMIT="&lt;FORGE GAS LIMIT TO SIGN&gt;"</code></p>
<p>Use the exact decimal <strong>Forge gas limit to sign</strong> from step 4a, without commas. The network estimate and minimum are different values.</p></li>
<li><p><code>cast base-fee latest --rpc-url "$RPC_URL"</code></p>
<p><code>cast balance "$DEPLOYER" --block latest --rpc-url "$RPC_URL"</code></p>
<p><code>export MAX_FEE_WEI="&lt;APPROVED MAXIMUM WEI PER GAS&gt;"</code></p>
<p><code>export PRIORITY_FEE_WEI="&lt;APPROVED TIP IN WEI PER GAS&gt;"</code></p>
<p>Read the current base fee and deployer balance in wei. Both operators agree on current fee caps for this network with headroom above the base fee. Use whole decimal wei per gas. For example, 2 gwei is 2000000000 wei. The tip cannot exceed the maximum. Multiply the gas limit by the maximum fee per gas for the maximum cost in wei. Before signing and again before submission, the helper uses <code>bc</code> to check that the maximum fee covers the latest base fee and the deployer balance covers the maximum cost. A failed read or shortfall stops the run. The helper never raises an approved fee. Record these inputs with the device type and path.</p></li>
</ol>

</details>

<details open>
<summary>Sign and broadcast once</summary>

<ul>
<li><p><code>scripts/<wbr>deploy.sh</code></p>
<p><strong>Run once.</strong> The helper simulates once, repeats the network checks and compares the new creation hash and gas limit with the values approved in step 4a. Save the ceiling, multiplier and five lines from <code>Network gas estimate:</code> through <code>Creation input hash:</code>. If a check fails, stop. Review any change with both operators before repeating step 4a.</p>
<p>Both operators verify the chain, deployer, contract creation, zero ETH value, nonce, gas limit and fee caps. Compare the prompts with the record. Cancel on a mismatch or missing required field. Approval signs the transaction. The helper decodes those exact signed bytes and verifies the recovered signer, chain, nonce, creation data, gas, fees, empty access list, zero value and transaction hash. It rechecks network headroom, base fee, available balance and the confirmed and pending nonces before submitting the same bytes to the approved RPC.</p>
<p>Record <code>Verified signed transaction hash:</code> and <code>Submitted transaction hash:</code>. These must match. Submission does not confirm success. Check the receipt in step 5. If submission is uncertain, use the verified signed hash to investigate before any retry. Treat any signed transaction as potentially usable until the nonce is consumed. Never share signed bytes.</p>
<p>Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.</p>
</li>
</ul>

</details>

</td>
</tr>
</tbody>
</table>

[↑ Deployment steps](#deployment-steps) · [Note template](#keep-a-deployment-note)

<a id="step-5"></a>

## 5. Verify the mined transaction

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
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
<summary>5 · Check the receipt, transaction fields and creation-input hash · both networks</summary>

<ul>
<li><p><code>TX_HASH=<wbr>"&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code></p>
<p>Copy the full <code>0x</code> value after <code>Submitted transaction hash:</code> in step 4b. It must match the verified signed transaction hash and contain 66 characters including <code>0x</code>.</p>
<p>The creation input hash identifies the deployment data only. Use the transaction hash for this receipt lookup.</p></li>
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
<li><p><code>jq '{chainId, from, to, nonce, value, gas, maxFeePerGas, maxPriorityFeePerGas}'   &lt;&lt;&lt; "$MINED_TX"</code></p>
<p>Check the selected chain, approved sender and nonce, zero value, approved gas limit and both fee caps. For Sepolia, <code>chainId</code> is <code>0xaa36a7</code> (11155111). For mainnet, it is <code>0x1</code>. Contract creation has <code>"to": null</code>, and zero ETH value appears as <code>"value": "0x0"</code>.</p>
<p>Compare the nonce, <code>gas</code> and both fees with the signing record from step 4b. Use <code>cast to-dec</code> to compare hexadecimal quantities. Stop if every field is <code>null</code>, a required field is missing, or a value differs from the signing record.</p>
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
</tbody>
</table>

[↑ Deployment steps](#deployment-steps) · [Note template](#keep-a-deployment-note)

<a id="step-6"></a>

## 6. Verify source, bytecode and token state

Complete all three verification checks in 6a before 6b. Expand the Etherscan, Sourcify and bytecode sections in order.

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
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
<summary>6a · Set the token address, constructor argument and Etherscan key · both networks</summary>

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
<summary>6a · Verify the source on Etherscan · both networks</summary>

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
<summary>6a · Verify the source on Sourcify · both networks</summary>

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
<summary>6a · Compare creation and runtime bytecode · both networks</summary>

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

<a id="step-6b"></a>

**6b. Confirm the locked state**

</td>
<td width="50%" valign="top">

**6b. Confirm the locked state**

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>6b · Check token details, supply, Safe balance and transfer lock · both networks</summary>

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

Continue with the [Sepolia-only token exercises](TESTING.md).

</td>
<td width="50%" valign="top">

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

End the deployment here. The Foundation separately approves [production distribution and irreversible release](FOUNDATION.md#distribution-and-irreversible-release).

</td>
</tr>
</tbody>
</table>

---

[↑ Back to top](#deploy-on-sepolia-or-ethereum-mainnet) · [Deployment steps](#deployment-steps) · [Sepolia tests](TESTING.md) · [Foundation approvals and distribution](FOUNDATION.md#distribution-and-irreversible-release) · [All guides](../README.md)
