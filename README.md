# New Tibet Coin (`TIBET`)

Minimal fixed-supply ERC-20 with a [New Tibet Foundation](https://newtibet.com/)-controlled, one-way transfer release.

## Contract summary

| Property | Value |
| --- | --- |
| Name | New Tibet Coin |
| Symbol | `TIBET` (release candidate) |
| Decimals | 18 |
| Initial supply | 13,000,000,000 TIBET |
| Initial holder | Constructor-supplied Foundation Safe |
| Future minting | None |
| Upgradeability | None |
| Extensions | Burnable, EIP-2612 Permit, ERC20Votes |

The project-specific implementation is [`src/NewTibetCoin.sol`](src/NewTibetCoin.sol).
OpenZeppelin Contracts v5.6.0 supplies the standard token behavior.

## Transfer restriction

- Before release, the Foundation Safe can distribute tokens but no other holder can transfer or
  burn them.
- The Foundation Safe can call `enableTransfers()` once.
- Release is global and irreversible.
- There is no owner framework, pause, blacklist, tax, rebase, confiscation, distributor registry,
  individual lock, administrator migration or external mint function.

See [`TRANSFER_RESTRICTIONS.md`](TRANSFER_RESTRICTIONS.md) for the operating sequence and
[`AUDIT_SCOPE.md`](AUDIT_SCOPE.md) for the audit boundary.

<a id="sepolia-tibet-test-deployment"></a>
<a id="production-deployment"></a>

## Deploy on Sepolia or Ethereum mainnet

Two operators use the same commands on Sepolia and Ethereum mainnet. Steps 1–3 build the token, check the receiving Safe and simulate the deployment. Step 4b is where the deployer signs and broadcasts. Steps 5–6 verify the mined transaction, bytecode, supply and transfer lock.

### Before you begin

**Set up your Mac.** Open Terminal in an empty working directory and type `bash`. Keep this session open through step 6. You’ll use Git for the checkout, `curl` for installation, `jq` for JSON, **Foundry v1.8.4** for building and deployment, and **Slither 0.11.6** for static analysis. The install commands use Python 3.12, matching CI.

If you already have the tools installed, start with the version check. Otherwise, install the Homebrew packages first, then Foundry and Slither.

<details>
<summary>Install Git, jq and Python with Homebrew</summary>

macOS includes Bash and curl. If `brew` is missing, install [Homebrew](https://brew.sh/) and complete its printed shell setup first.

<table>
<thead><tr><th align="left">Terminal command</th><th align="left">What it does</th></tr></thead>
<tbody>
<tr><td valign="top"><code>brew install git jq python@3.12</code></td><td valign="top">Installs Git, jq and Python 3.12 using Homebrew.</td></tr>
</tbody>
</table>

</details>

<details>
<summary>Install Foundry and Slither</summary>

[Foundryup](https://github.com/foundry-rs/foundry/blob/master/foundryup/README.md#installing) installs Forge, Cast and Anvil. The last three commands install [Slither](https://pypi.org/project/slither-analyzer/0.11.6/) in a dedicated Python environment.

<table>
<thead><tr><th align="left">Terminal command</th><th align="left">What it does</th></tr></thead>
<tbody>
<tr><td valign="top"><code>export PATH="$HOME/.<wbr>foundry/bin:<wbr>$PATH"</code></td><td valign="top">Makes the Foundry binaries available in this Terminal session.</td></tr>
<tr><td valign="top"><code>command -v foundryup</code></td><td valign="top">Checks for Foundryup. If a path is printed, skip the installer in the next row.</td></tr>
<tr><td valign="top"><code>curl -fsSL https://<wbr>foundry.<wbr>paradigm.xyz | bash</code></td><td valign="top">Run this only if the previous command printed no path. Downloads and runs the official Foundryup installer.</td></tr>
<tr><td valign="top"><code>foundryup --install v1.8.4</code></td><td valign="top">Installs the pinned versions of Forge, Cast and Anvil.</td></tr>
<tr><td valign="top"><code>python3.12 -m venv "$HOME/.venvs/<wbr>new-tibet"</code></td><td valign="top">Creates an isolated Python environment for Slither.</td></tr>
<tr><td valign="top"><code>source "$HOME/.venvs/<wbr>new-tibet/bin/<wbr>activate"</code></td><td valign="top">Activates the environment in the current shell.</td></tr>
<tr><td valign="top"><code>python -m pip install 'slither-<wbr>analyzer==0.<wbr>11.6'</code></td><td valign="top">Installs the project’s pinned Slither version into that environment.</td></tr>
</tbody>
</table>

In a later Terminal session, run the `export PATH` and `source` lines again to use these installations.

</details>

<details>
<summary>Check the installed versions</summary>

| Tool and command | Expected result |
| --- | --- |
| **Forge**<br>`forge --version` | `forge Version: 1.8.4` |
| **Cast**<br>`cast --version` | `cast Version: 1.8.4` |
| **Anvil**<br>`anvil --version` | `anvil Version: 1.8.4` |
| **Slither**<br>`slither --version` | `0.11.6` |
| **Python for the Slither install**<br>`python3.12 --version` | `Python 3.12.x` (any patch release) |
| **Bash**<br>`bash --version` | Version is printed. The project does not pin one. |
| **Git**<br>`git --version` | Version is printed. The project does not pin one. |
| **curl**<br>`curl --version` | Version is printed. The project does not pin one. |
| **jq**<br>`jq --version` | Version is printed. The project does not pin one. |
| **Solidity compiler**<br>`forge build --sizes` in step 1b | `0.8.37` (Forge installs it on first build if needed) |

Compare the first line of each tool’s output with its row. Git fetches OpenZeppelin and forge-std in step 1a.

</details>

**Have these ready for the deployment.**

- **Signing wallet and Safe.** Connect the approved Trezor or Ledger deployer account to [MetaMask](https://metamask.io/download/). Fund that account with ETH on the selected network for gas. Have the approved Foundation Safe address and complete owner list available to both operators.
- **Network access.** The walkthrough supplies a public Sepolia RPC. For mainnet, obtain the Foundation’s authenticated RPC URL. For either network, have two independent RPC providers for the receipt checks and an Etherscan API key for source verification.
- **Release evidence.** For Sepolia, have the candidate tag and its full commit SHA from passing CI. For mainnet, have the approved release tag and the full SHA from the successful Sepolia rehearsal. Open a [deployment record](DEPLOYMENT.md#deployment-record) for this attempt and complete the [mainnet approvals](DEPLOYMENT.md#before-mainnet) before a production run. Keep RPC credentials, API keys and wallet secrets out of the record, repository and shell history.

### Deployment steps

Follow your network’s column from top to bottom. Step 1 downloads and tests the approved code. In step 2a, type the chain ID once when Terminal asks for it. Copy the command in monospace from each bullet into the same Bash session and press Return. A command may wrap on screen and still copies as one line. If Terminal asks for a value, enter it and press Return again. Wait for the command to finish before copying the next line. Stop if a check fails.

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**1a. Download the version to rehearse**

Run the commands below one at a time. At **Tag**, paste <code>audit-<wbr>candidate-<wbr>v12</code>. At **Commit SHA**, paste the full 40-character SHA from the [tagged commit](https://github.com/AlexJupiter/new-tibet-coin/commit/audit-candidate-v12). Check that [CI for this tag](https://github.com/AlexJupiter/new-tibet-coin/actions?query=branch%3Aaudit-candidate-v12) passed for that commit, then record the tag and SHA.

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

<ul>
<li><p><code>set -euo pipefail</code> — <code>-e</code> exits this Bash session if a command such as <code>git clone</code> fails without an error handler. <code>-u</code> flags a variable you try to use before setting it. <code>-o pipefail</code> makes a pipeline report failure if any command in it fails.</p></li>
<li><p><code>git clone --no-checkout https://<wbr>github.com/<wbr>AlexJupiter/<wbr>new-tibet-<wbr>coin.git new-tibet-coin</code> — Downloads the repository into a folder named <code>new-tibet-coin</code>. The working files appear after you choose a tag.</p></li>
<li><p><code>cd new-tibet-coin</code> — Moves Terminal into the downloaded repository. Run the remaining checkout commands there.</p></li>
<li><p><code>read -r -p 'Tag: ' tag</code> — Waits for the tag from your network’s column. Paste it and press Return.</p></li>
<li><p><code>git checkout --detach "refs/tags/<wbr>$tag^{tag}"</code> — Opens the commit behind that annotated tag. Detached HEAD is expected when checking out a tag.</p></li>
<li><p><code>read -r -p 'Commit SHA: ' approved_sha</code> — Waits for the full, approved 40-character commit SHA. Paste it and press Return.</p></li>
<li><p><code>git rev-parse HEAD</code> — Prints the full SHA of the code you checked out.</p></li>
<li><p><code>test "$(git rev-parse HEAD)" = "$approved_<wbr>sha" &amp;&amp; echo "Commit verified" || { echo "Commit SHA mismatch"; exit 1; }</code> — Compares that SHA with your approved value. Continue when you see <code>Commit verified</code>. A mismatch exits this Bash session.</p></li>
<li><p><code>git submodule update --init --recursive</code> — Downloads the dependency revisions recorded by the commit, including nested dependencies.</p></li>
<li><p><code>git status --short</code> — Lists local changes. A clean checkout prints nothing.</p></li>
<li><p><code>git submodule status --recursive</code> — Lists the dependency SHAs. Compare all five with the list below.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

The printed SHA must match the record and the working tree must be clean. Compare all five submodule paths and commits with the pins directly below.

</td>
<td width="50%" valign="top">

The printed SHA must match **both** the approved record and the successful Sepolia rehearsal. If it differs, rehearse that SHA first. The working tree must be clean. Compare all five submodule paths and commits with the pins directly below.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Expected submodule paths and commits (5)</summary>

Every line of `git submodule status --recursive` must start with a space. Ignore Git’s descriptive text in parentheses.

<div><samp>lib/forge-std</samp><br><code><samp>8e40513d<wbr>678f392f<wbr>398620b3<wbr>ef2b4186<wbr>48b33e89</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-contracts</samp><br><code><samp>56a3de2c<wbr>ea907c9a<wbr>500d32e7<wbr>0c275f68<wbr>393b7ba6</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>erc4626-tests</samp><br><code><samp>232ff9ba<wbr>8194e406<wbr>967f52ec<wbr>c5cb52ed<wbr>764209e9</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>forge-std</samp><br><code><samp>3b20d60d<wbr>14b343ee<wbr>4f908cb8<wbr>079495c0<wbr>7f5e8981</samp></code></div>
<div><samp>lib/openzepp<wbr>elin-<wbr>contracts/lib/<wbr>halmos-<wbr>cheatcodes</samp><br><code><samp>7328abe1<wbr>00445fc5<wbr>3885c21d<wbr>0e713b95<wbr>293cf14c</samp></code></div>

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
<li><p><code>git -C lib/openzepp<wbr>elin-contracts   tag --points-at HEAD</code> — Shows the tag on the checked-out OpenZeppelin dependency. Expect <code>v5.6.0</code>.</p></li>
<li><p><code>git -C lib/forge-std tag --points-at HEAD</code> — Shows the tag on the checked-out Foundry test library. Expect <code>v1.11.0</code>.</p></li>
<li><p><code>grep -n '"TIBET"'   src/NewTibet<wbr>Coin.sol test/NewTibet<wbr>Coin.t.sol</code> — Finds the token symbol in the contract and its test. Expect two matching lines.</p></li>
<li><p><code>forge --version</code> — Records the Forge version used for this build. Expect <code>1.8.4</code>.</p></li>
<li><p><code>cast --version</code> — Records the Cast version used for the chain checks. Expect <code>1.8.4</code>.</p></li>
<li><p><code>forge fmt --check</code> — Checks Solidity formatting. A passing check leaves the files untouched.</p></li>
<li><p><code>forge build --sizes</code> — Compiles the contracts and prints their sizes. Compare the token’s sizes with the figures below.</p></li>
<li><p><code>forge test -vvv</code> — Runs the unit, fuzz and invariant tests. Save the output and check the totals below.</p></li>
<li><p><code>bash test/deploy-<wbr>preflight.sh</code> — Exercises the deployment preflight on a local Anvil chain. Expect it to finish without sending a transaction.</p></li>
<li><p><code>slither . --config-file slither.<wbr>config.json</code> — Runs the project’s configured Slither analysis. Expect zero findings.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Expect OpenZeppelin `v5.6.0`, forge-std `v1.11.0`, two `TIBET` matches and Forge/Cast `1.8.4`. Formatting must pass. Solidity `0.8.37` must report 7,929 runtime and 10,946 creation-code bytes. Stop on compiler errors or unexpected token warnings.

Expect 17 tests passed, zero failed or skipped. Each fuzz test runs 1,000 times. All four grouped invariants must pass (256 runs, 16,384 calls). Require the Anvil preflight to pass without sending and Slither to report zero findings.

</td>
<td width="50%" valign="top">

Expect OpenZeppelin `v5.6.0`, forge-std `v1.11.0`, two `TIBET` matches and Forge/Cast `1.8.4`. Formatting must pass. Solidity `0.8.37` must report 7,929 runtime and 10,946 creation-code bytes. Stop on compiler errors or unexpected token warnings.

Expect 17 tests passed, zero failed or skipped. Each fuzz test runs 1,000 times. All four grouped invariants must pass (256 runs, 16,384 calls). Require the Anvil preflight to pass without sending and Slither to report zero findings.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`11155111`**. At **RPC URL**, press Return to use the public Sepolia endpoint, or paste your own. At **Deployer address**, paste the approved hardware-wallet test account from MetaMask, funded with Sepolia ETH.

</td>
<td width="50%" valign="top">

**2a. Confirm the network and deployer**

At **Chain ID**, type **`1`**. At **RPC URL**, paste the Foundation’s authenticated mainnet endpoint. At **Deployer address**, paste the approved production hardware-wallet account from MetaMask, funded with mainnet ETH.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Enter the chain ID, RPC URL and deployer address</summary>

<ul>
<li><p><code>read -r -p 'Chain ID: ' EXPECTED_<wbr>CHAIN_ID</code> — Type <code>11155111</code> for Sepolia or <code>1</code> for Ethereum mainnet, then press Return.</p></li>
<li><p><code>read -rs -p 'RPC URL (hidden; press Return for public Sepolia): ' RPC_URL</code> — Paste the RPC URL at the hidden prompt. On Sepolia, pressing Return selects the public endpoint.</p></li>
<li><p><code>printf '\n'</code> — Starts a new line after the hidden prompt so the next prompt is legible.</p></li>
<li><p><code>read -r -p 'Deployer address: ' DEPLOYER</code> — Paste the approved hardware-wallet deployer address from the selected account in MetaMask.</p></li>
</ul>

</details>

<details>
<summary>Check the connection before continuing</summary>

<ul>
<li><p><code>stop() { printf 'Stop: %s\n' "$*" &gt;&amp;2; exit 1; }</code> — Defines the error handler used below. A failed check prints its reason and closes this deployment shell.</p></li>
<li><p><code>[[ "$EXPECTED_<wbr>CHAIN_ID" == 11155111 || "$EXPECTED_<wbr>CHAIN_ID" == 1 ]] || stop 'Unsupported chain ID'</code> — Accepts only the two chain IDs in the walkthrough.</p></li>
<li><p><code>[[ -n "$RPC_URL" || "$EXPECTED_<wbr>CHAIN_ID" == 11155111 ]] || stop 'Missing mainnet RPC URL'</code> — Requires the Foundation’s RPC URL on mainnet. Sepolia may use the default.</p></li>
<li><p><code>RPC_URL=<wbr>"${RPC_URL:-<wbr>https://<wbr>ethereum-<wbr>sepolia-rpc.<wbr>publicnode.<wbr>com}"</code> — Fills in the public Sepolia endpoint if you left its prompt blank.</p></li>
<li><p><code>[[ "$DEPLOYER" =~ ^0x[[:xdigit:<wbr>]]{40}$ ]] || stop 'Invalid deployer address'</code> — Checks that the deployer address has <code>0x</code> followed by 40 hexadecimal characters.</p></li>
<li><p><code>actual_chain=<wbr>"$(cast chain-id --rpc-url "$RPC_URL")"</code> — Asks the RPC provider which chain it serves.</p></li>
<li><p><code>[[ "$actual_<wbr>chain" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'RPC returned a different chain ID'</code> — Stops if the RPC reports a different chain from the one you selected.</p></li>
<li><p><code>printf 'Connected to chain %s\n' "$actual_<wbr>chain"</code> — Prints the verified chain ID for the deployment record.</p></li>
<li><p><code>readonly EXPECTED_<wbr>CHAIN_ID RPC_URL DEPLOYER</code> — Locks the chain, RPC URL and deployer values for this shell session.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

The RPC must return `11155111`.

</td>
<td width="50%" valign="top">

The RPC must return `1`.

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
<li><p><code>safe_<wbr>settings[111<wbr>55111]=<wbr>"0x407A99ABb<wbr>d7Ada345<wbr>6944200d697a<wbr>F7b0cf5443e 3 2"</code> — Records the approved Sepolia Safe address and its 2-of-3 signing threshold.</p></li>
<li><p><code>safe_<wbr>settings[1]=<wbr>"0xf8F7A81C9<wbr>F2FE238432f<wbr>A63a1B46<wbr>031F185F11b1 5 3"</code> — Records the approved mainnet Safe address and its 3-of-5 signing threshold.</p></li>
<li><p><code>read -r FOUNDATION_<wbr>SAFE_ADDRESS owner_count threshold &lt;&lt;&lt; "${safe_<wbr>settings[$EX<wbr>PECTED_CHAIN_<wbr>ID]}"</code> — Selects the Safe address, owner count and threshold for the chain you entered in step 2a.</p></li>
<li><p><code>readonly FOUNDATION_<wbr>SAFE_ADDRESS owner_count threshold</code> — Prevents the selected Safe settings from being overwritten in this session.</p></li>
<li><p><code>rpc=(--rpc-url "$RPC_URL")</code> — Saves the RPC option for the following Cast commands.</p></li>
<li><p><code>read -r -a owners -p 'Approved owner addresses (space-<wbr>separated): '</code> — Paste the owner addresses from the approved record, separated by spaces. Press Return after the last address.</p></li>
<li><p><code>[[ ${#owners[@]} -eq "$owner_count" ]] || stop 'Wrong number of approved owners'</code> — Stops if the number of addresses you entered differs from the expected count.</p></li>
<li><p><code>approved_<wbr>owners="$(jq -cn --args '$ARGS.<wbr>positional | map(ascii_<wbr>downcase) | sort' "${owners[@]<wbr>}")"</code> — Lowercases and sorts the approved addresses so their order and letter case do not affect the comparison.</p></li>
<li><p><code>jq -e 'unique == . and all(.[]; test("^0x[0-<wbr>9a-f]{40}$"))' &lt;&lt;&lt; "$approved_<wbr>owners" &gt;/dev/null || stop 'Invalid or duplicate approved owner'</code> — Rejects duplicate addresses and entries that are not 20-byte hexadecimal addresses.</p></li>
<li><p><code>readonly approved_<wbr>owners</code> — Locks the approved owner list for the checks before simulation and signing.</p></li>
</ul>

</details>

<details>
<summary>Check the live Safe on the selected network</summary>

<ul>
<li><p><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'Wrong RPC chain'</code> — Confirms the RPC still serves the selected chain.</p></li>
<li><p><code>safe_code=<wbr>"$(cast code "$FOUNDATION_<wbr>SAFE_ADDRESS" "${rpc[@]}")"</code> — Reads the deployed bytecode at the expected Safe address.</p></li>
<li><p><code>[[ "$safe_code" =~ ^0x([[:xdigit:<wbr>]]{2})+$ ]] || stop 'No code at the Safe address'</code> — Stops if the address has no contract code.</p></li>
<li><p><code>raw_owners=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code> — Asks the Safe for its current owners and captures the encoded reply.</p></li>
<li><p><code>decoded_<wbr>owners="$(cast abi-decode --json 'getOwners()<wbr>(address[])' "$raw_<wbr>owners")"</code> — Decodes the reply into an address list.</p></li>
<li><p><code>live_owners=<wbr>"$(jq -ce '.data[0] | arrays | map(ascii_<wbr>downcase) | sort' &lt;&lt;&lt; "$decoded_<wbr>owners")"</code> — Lowercases and sorts the live addresses in the same way as the approved list.</p></li>
<li><p><code>[[ "$live_owners" == "$approved_<wbr>owners" ]] || stop 'Unexpected Safe owners'</code> — Stops if any owner is missing, extra or different.</p></li>
<li><p><code>live_<wbr>threshold=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getThreshol<wbr>d()(uint256)' "${rpc[@]}")"</code> — Asks the Safe how many signatures it currently requires.</p></li>
<li><p><code>[[ "$live_<wbr>threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code> — Stops if the live threshold differs from the approved threshold for this chain.</p></li>
<li><p><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_<wbr>SAFE_ADDRESS" "$live_<wbr>threshold" "$live_owners"</code> — Prints the verified Safe, threshold and owner list for both operators to record.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require nonempty code, all **three test owners** and threshold **2**. Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. The Safe receives the entire initial supply, and its address is immutable.

</td>
<td width="50%" valign="top">

Require nonempty code, all **five production owners** and threshold **3**. Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. The Safe receives the entire initial supply, and its address is immutable.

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
<li><p><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code> — Reads the deployer’s latest confirmed nonce.</p></li>
<li><p><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code> — Reads the pending nonce, including transactions the provider can see waiting to be mined. Compare it with the confirmed value.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Resolve any pending transaction if the readings differ. Use the matching decimal nonce.

</td>
<td width="50%" valign="top">

Resolve any pending transaction if the readings differ. Use the matching decimal nonce.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>EXPECTED_<wbr>NONCE=<wbr>"&lt;MATCHING DECIMAL NONCE&gt;"</code> — Replace the placeholder with the matching decimal nonce you approved in the previous check.</p></li>
<li><p><code>cast compute-<wbr>address "$DEPLOYER"   --nonce "$EXPECTED_<wbr>NONCE"</code> — Predicts the token contract address from the deployer and nonce. Both operators record and approve it.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Both operators record and approve the chain, deployer, nonce and computed token address together. Reserve the deployer until the transaction is mined.

</td>
<td width="50%" valign="top">

Both operators record and approve the chain, deployer, nonce and computed token address together. Reserve the deployer until the transaction is mined.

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
<li><p><code>EXPECTED_<wbr>TOKEN_ADDRESS=<wbr>"&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code> — Replace the placeholder with the predicted token address both operators approved.</p></li>
<li><p><code>export EXPECTED_<wbr>CHAIN_ID RPC_URL DEPLOYER FOUNDATION_<wbr>SAFE_ADDRESS EXPECTED_NONCE EXPECTED_<wbr>TOKEN_ADDRESS</code> — Passes the six existing values to Forge and the deployment helper.</p></li>
<li><p><code>forge script   script/Deploy<wbr>NewTibetCoin.<wbr>s.sol:Deploy<wbr>NewTibetCoin   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_<wbr>NONCE"   --rpc-url "$RPC_URL" -vvvv</code> — Simulates the deployment with the approved sender and nonce. Review the trace before proceeding.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Review the trace together. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.

</td>
<td width="50%" valign="top">

Review the trace together. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Sepolia**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match <code>EXPECTED_<wbr>NONCE</code>.

</td>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Ethereum mainnet**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match <code>EXPECTED_<wbr>NONCE</code>.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code> — Checks that the confirmed nonce still matches the approved nonce.</p></li>
<li><p><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code> — Checks that the pending nonce also matches. Resolve any difference before opening the wallet.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Record the active fork using <code>cast rpc e<wbr>th_<wbr>config -<wbr>-<wbr>rpc-<wbr>url "$RPC_<wbr>URL"</code> if supported, or record the method as unavailable. To run the helper without opening the wallet:

</td>
<td width="50%" valign="top">

Record the active fork using <code>cast rpc e<wbr>th_<wbr>config -<wbr>-<wbr>rpc-<wbr>url "$RPC_<wbr>URL"</code> if supported, or record the method as unavailable. To run the helper without opening the wallet:

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>scripts/<wbr>deploy.sh --check-only</code> — Runs the read-only preflight against the selected network and prints the gas estimate, required headroom, nonce and creation-input hash.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

The helper estimates the exact creation input on the target RPC. It retains Forge’s 800% local multiplier, requires at least 15% above the network estimate (rounded up) and caps the gas limit at 16,777,216.

</td>
<td width="50%" valign="top">

The helper estimates the exact creation input on the target RPC. It retains Forge’s 800% local multiplier, requires at least 15% above the network estimate (rounded up) and caps the gas limit at 16,777,216.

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
<li><p><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_<wbr>CHAIN_ID" ]] || stop 'Wrong RPC chain'</code> — Confirms the RPC still serves the selected chain.</p></li>
<li><p><code>safe_code=<wbr>"$(cast code "$FOUNDATION_<wbr>SAFE_ADDRESS" "${rpc[@]}")"</code> — Reads the deployed bytecode at the expected Safe address.</p></li>
<li><p><code>[[ "$safe_code" =~ ^0x([[:xdigit:<wbr>]]{2})+$ ]] || stop 'No code at the Safe address'</code> — Stops if the address has no contract code.</p></li>
<li><p><code>raw_owners=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code> — Asks the Safe for its current owners and captures the encoded reply.</p></li>
<li><p><code>decoded_<wbr>owners="$(cast abi-decode --json 'getOwners()<wbr>(address[])' "$raw_<wbr>owners")"</code> — Decodes the reply into an address list.</p></li>
<li><p><code>live_owners=<wbr>"$(jq -ce '.data[0] | arrays | map(ascii_<wbr>downcase) | sort' &lt;&lt;&lt; "$decoded_<wbr>owners")"</code> — Lowercases and sorts the live addresses in the same way as the approved list.</p></li>
<li><p><code>[[ "$live_owners" == "$approved_<wbr>owners" ]] || stop 'Unexpected Safe owners'</code> — Stops if any owner is missing, extra or different.</p></li>
<li><p><code>live_<wbr>threshold=<wbr>"$(cast call "$FOUNDATION_<wbr>SAFE_ADDRESS" 'getThreshol<wbr>d()(uint256)' "${rpc[@]}")"</code> — Asks the Safe how many signatures it currently requires.</p></li>
<li><p><code>[[ "$live_<wbr>threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code> — Stops if the live threshold differs from the approved threshold for this chain.</p></li>
<li><p><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_<wbr>SAFE_ADDRESS" "$live_<wbr>threshold" "$live_owners"</code> — Prints the verified Safe, threshold and owner list for both operators to record.</p></li>
</ul>

</details>

<details open>
<summary>Sign and broadcast once</summary>

<ul>
<li><p><code>scripts/<wbr>deploy.sh</code> — <strong>Run once.</strong> Repeats the preflight and opens the hardware-wallet signing flow for the deployment transaction. Review the wallet fields below before approving.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using <code>-<wbr>-<wbr>browser -<wbr>-<wbr>broadcast <wbr>-<wbr>-<wbr>slow</code>.

Both operators must see **Sepolia**, the approved sender, contract creation with zero ETH value and an acceptable maximum fee. **Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.** Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.

Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.

</td>
<td width="50%" valign="top">

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using <code>-<wbr>-<wbr>browser -<wbr>-<wbr>broadcast <wbr>-<wbr>-<wbr>slow</code>.

Both operators must see **Ethereum mainnet**, the approved sender, contract creation with zero ETH value and an acceptable maximum fee. **Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.** Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.

Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Bash session and a **different RPC provider** for Sepolia. Read the same transaction through both.

</td>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Bash session and a **different RPC provider** for mainnet. Read the same transaction through both.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>TX_HASH=<wbr>"&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code> — Replace the placeholder with the deployment transaction hash saved in step 4b.</p></li>
<li><p><code>read -rs -p "Verification RPC URL: " CHECK_RPC_URL</code> — Enter this operator’s independent verification RPC URL at the hidden prompt.</p></li>
<li><p><code>printf '\n'</code> — Starts a new line after the hidden prompt.</p></li>
<li><p><code>cast chain-id --rpc-url "$CHECK_RPC_<wbr>URL"</code> — Prints the verification provider’s chain ID. Compare it with the selected network.</p></li>
<li><p><code>cast receipt "$TX_HASH" --rpc-url "$CHECK_RPC_<wbr>URL"</code> — Reads the mined receipt. Check for success and the preapproved contract address.</p></li>
<li><p><code>MINED_TX=<wbr>"$(cast tx "$TX_HASH" --json   --rpc-url "$CHECK_RPC_<wbr>URL")"</code> — Loads the mined transaction from this provider for comparison with the signing record.</p></li>
<li><p><code>jq '{chainId, from, to, nonce, value, gas}'   &lt;&lt;&lt; "$MINED_TX"</code> — Prints the chain ID, sender, destination, nonce, value and transaction gas limit.</p></li>
<li><p><code>MINED_INPUT=<wbr>"$(jq -er '.input' &lt;&lt;&lt; "$MINED_TX")"</code> — Extracts the creation input from the mined transaction.</p></li>
<li><p><code>cast keccak "$MINED_INPUT"</code> — Hashes the mined input. Compare it with the creation-input hash recorded before signing.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require chain ID `11155111`, receipt status `1`, the approved sender and <samp>contract<wbr>Address</samp> equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

</td>
<td width="50%" valign="top">

Require chain ID `1`, receipt status `1`, the approved sender and <samp>contract<wbr>Address</samp> equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Return to the original deployment session. Use the token address approved in step 3a and confirmed on both receipts. Encode the **Safe** as constructor argument. Enter the API key at the hidden prompt.

</td>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Return to the original deployment session. Use the token address approved in step 3a and confirmed on both receipts. Encode the **Safe** as constructor argument. Enter the API key at the hidden prompt.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<ul>
<li><p><code>TOKEN_ADDRESS=<wbr>"${EXPECTED_<wbr>TOKEN_ADDRESS:<wbr>?}"</code> — Uses the token address approved in step 3a and confirmed on both independent receipts.</p></li>
<li><p><code>CONSTRUCTOR_<wbr>ARGS="$(cast abi-encode   'constructor<wbr>(address)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS")"</code> — Encodes the receiving Safe address as the token constructor argument.</p></li>
<li><p><code>read -rs -p "Etherscan API key: " ETHERSCAN_API_<wbr>KEY</code> — Enter the Etherscan API key at the hidden prompt.</p></li>
<li><p><code>printf '\n'</code> — Starts a new line after the hidden prompt.</p></li>
<li><p><code>export ETHERSCAN_API_<wbr>KEY</code> — Makes the key available to Forge’s Etherscan verification command.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>contract --verifier etherscan   --chain "$EXPECTED_<wbr>CHAIN_ID" --watch   --constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code> — Submits the pinned source and constructor arguments to Etherscan for this address and chain. Wait for verification to finish.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Continue only after Etherscan verifies this exact address on the chosen chain. If already verified, confirm the token address on the explorer.

</td>
<td width="50%" valign="top">

Continue only after Etherscan verifies this exact address on the chosen chain. If already verified, confirm the token address on the explorer.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>contract --verifier sourcify   --chain "$EXPECTED_<wbr>CHAIN_ID" --watch   --constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code> — Submits the same source and constructor arguments to Sourcify. Require <code>exact_match</code>.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require Sourcify <code>exact_<wbr>match</code>.

</td>
<td width="50%" valign="top">

Require Sourcify <code>exact_<wbr>match</code>.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<ul>
<li><p><code>forge verify-<wbr>bytecode --verifier etherscan   --chain "$EXPECTED_<wbr>CHAIN_ID" --rpc-url "$RPC_URL"   --encoded-<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/NewTibet<wbr>Coin.sol:New<wbr>TibetCoin</code> — Compares the deployed creation and runtime bytecode with the build from the pinned checkout. Both must match.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require both creation and runtime bytecode to match. If Foundry reports `Contract source code not verified`, return to the Etherscan check.

</td>
<td width="50%" valign="top">

Require both creation and runtime bytecode to match. If Foundry reports `Contract source code not verified`, return to the Etherscan check.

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
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS" 'name()(stri<wbr>ng)'   --rpc-url "$RPC_URL"</code> — Reads the token name. Expect <code>New Tibet Coin</code>.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS" 'symbol()(st<wbr>ring)'   --rpc-url "$RPC_URL"</code> — Reads the token symbol. Expect <code>TIBET</code>.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'total<wbr>Supply()(uin<wbr>t256)' --rpc-url "$RPC_URL"</code> — Reads the total supply. Compare the base-unit value with the figure below.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'foundation<wbr>Safe()(addre<wbr>ss)' --rpc-url "$RPC_URL"</code> — Reads the immutable receiving Safe. It must match the address both operators verified.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'balance<wbr>Of(address)(<wbr>uint256)'   "$FOUNDATION_<wbr>SAFE_ADDRESS" --rpc-url "$RPC_URL"</code> — Reads the Safe’s token balance. At deployment it must equal the entire supply.</p></li>
<li><p><code>cast call "$TOKEN_<wbr>ADDRESS"   'transfers<wbr>Enabled()(bo<wbr>ol)' --rpc-url "$RPC_URL"</code> — Checks the transfer lock. Expect <code>false</code> for <code>transfers<wbr>Enabled()</code>.</p></li>
</ul>

</details>

</td>
</tr>
<tr>
<td colspan="2">

**On both networks**, supply and Safe balance must each be `13000000000000000000000000000` base units (13 billion TIBET).

</td>
</tr>
<tr>
<td width="50%" valign="top">

Both operators confirm `New Tibet Coin`, `TIBET`, the verified Safe, and `false` for transfers. Stop and investigate any difference before distribution or announcement.

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

Continue with the [Sepolia-only token exercises](#sepolia-only-token-exercises).

</td>
<td width="50%" valign="top">

Both operators confirm `New Tibet Coin`, `TIBET`, the verified Safe, and `false` for transfers. Stop and investigate any difference before distribution or announcement.

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

End the deployment here. The Foundation separately approves [production distribution and irreversible release](DEPLOYMENT.md#distribution-and-irreversible-release).

</td>
</tr>
</tbody>
</table>

## Sepolia-only token exercises

Run steps 7–11 only on the verified Sepolia deployment. Replace `<DEPLOYED TOKEN CONTRACT ADDRESS>`
with the Sepolia token approved in step 3 and verified in steps 5–6. Confirm Sepolia in MetaMask
and the Safe interface before every transaction. These exercises burn test tokens and permanently
enable transfers on the test token.

### 7. Prepare three test accounts while transfers are disabled

The token starts with transfers disabled and can never be disabled again after release. Complete
Steps 7–10 before calling `enableTransfers()`.

Prepare three ordinary EOA test accounts controlled by the testers:

- **Token holder:** receives tokens from the Safe and signs the permit and delegation.
- **Permit spender:** receives the permit and attempts `transferFrom`.
- **Second recipient:** receives tokens only after release.

Do not use the Safe itself as the permit signer. A Safe contract cannot produce a normal EOA
EIP-2612 signature; it uses ordinary `approve` transactions instead.

From the Sepolia Safe, send exactly 10 `TIBET` to the token holder. Safe displays may accept
`10` tokens, while raw contract calls use `10000000000000000000` base units. Confirm:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'balanceOf(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The balance must be `10000000000000000000` and the transfer state must still be `false`.

Attempt a direct transfer of one token from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<TOKEN HOLDER ADDRESS>"
```

The call must revert while transfers are disabled. MetaMask may refuse to submit it after gas
estimation detects the revert; that is expected. Recheck both balances and confirm that neither
changed.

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

Now prove that the Foundation Safe can burn its own tokens during the locked distribution phase:

1. Open the Sepolia Safe and choose **New transaction → Transaction Builder**.
2. Enter the deployed token address.
3. Select `burn(uint256)`.
4. Enter `1000000000000000000`, meaning exactly one token.
5. Obtain the required Safe approvals and execute the transaction.

Then run:

```sh
cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'totalSupply()(uint256)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfersEnabled()(bool)' \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The total supply must now be `12999999999000000000000000000`, exactly one token below the
initial supply, while `transfersEnabled()` must remain `false`. Burning is irreversible.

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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'nonces(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

The allowance must be `1000000000000000000`, and the nonce must have increased by exactly one.

From the permit spender, attempt to use that allowance while transfers are still disabled:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" \
  'transferFrom(address,address,uint256)' \
  "<TOKEN HOLDER ADDRESS>" "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com" \
  --browser \
  --from "<PERMIT SPENDER ADDRESS>"
```

This must revert. Confirm that the holder still has 10 tokens, the recipient has zero, and the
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

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'getVotes(address)(uint256)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"

cast call "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'numCheckpoints(address)(uint32)' \
  "<TOKEN HOLDER ADDRESS>" \
  --rpc-url "https://ethereum-sepolia-rpc.publicnode.com"
```

`delegates()` must return the holder address, `getVotes()` must return
`10000000000000000000`, and `numCheckpoints()` must be at least `1`. Voting delegation must not
change token balances or enable transfers.

### 11. Release transfers and repeat the restricted operations

Only after every locked-state test above has passed:

1. In the Safe Transaction Builder, enter the deployed token address and select
   `enableTransfers()` with no arguments.
2. Obtain the required Safe approvals and execute the transaction.
3. Confirm that `transfersEnabled()` now returns `true`.

Repeat the permit spender's `transferFrom` command from Step 9. It must now succeed, reducing the
holder's balance and votes from 10 tokens to 9 and consuming the one-token allowance.

Send one additional token directly from the holder:

```sh
cast send "<DEPLOYED TOKEN CONTRACT ADDRESS>" 'transfer(address,uint256)' \
  "<SECOND RECIPIENT ADDRESS>" 1000000000000000000 \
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

This must succeed. The expected final values are:

- Holder balance: `7000000000000000000`
- Holder current votes: `7000000000000000000`
- Permit allowance: `0`
- Total supply: `12999999998000000000000000000`
- Transfers enabled: `true`

Check those values using the `balanceOf`, `getVotes`, `allowance`, `totalSupply` and
`transfersEnabled` read commands shown above.

`enableTransfers()` and both burns are irreversible, even on Sepolia. Record the deployment
transaction, contract address, commit SHA, deployer, Safe, source-verification links, failed
locked transfer and burn attempts, successful permit transaction, failed locked `transferFrom`,
delegation transaction, release transaction and successful post-release transfer and burn.
Add the completed deployment to the historical Sepolia table later in this README.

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
To reproduce the production contract coverage report, run:

```sh
forge coverage --report summary --no-match-coverage "(script|test)/"
```

The current unit, fuzz and invariant suites reach 100% line, statement, branch and function
coverage for `src/NewTibetCoin.sol`.

## Security warning

Never commit private keys, keystores, RPC credentials or API keys. Cure53 audited
[`audit-candidate-v10`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v10).
[`audit-candidate-v12`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v12) is the candidate for Cure53’s fix review and the Sepolia rehearsal. [See the changes since the audited v10](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v10...audit-candidate-v12). [Only the README changed since v11](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v11...audit-candidate-v12).
Mainnet deployment requires Cure53’s review of the fixes and Foundation approval of the final release.

## License

MIT
