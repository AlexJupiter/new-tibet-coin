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

```bash
brew install git jq python@3.12
```

</details>

<details>
<summary>Install Foundry and Slither</summary>

[Foundryup](https://github.com/foundry-rs/foundry/blob/master/foundryup/README.md#installing) installs Forge (build and deployment), Cast (chain queries and verification) and Anvil (the local preflight test). Run the following in the deployment shell.

```bash
export PATH="$HOME/.foundry/bin:$PATH"
```

```bash
command -v foundryup
```

If the last command printed no path, install Foundryup.

```bash
curl -fsSL https://foundry.paradigm.xyz | bash
```

Install the pinned Foundry version.

```bash
foundryup --install v1.8.4
```

Install [Slither 0.11.6](https://pypi.org/project/slither-analyzer/0.11.6/) in a dedicated Python environment.

```bash
python3.12 -m venv "$HOME/.venvs/new-tibet"
```

```bash
source "$HOME/.venvs/new-tibet/bin/activate"
```

```bash
python -m pip install 'slither-analyzer==0.11.6'
```

In a later Terminal session, run the `export PATH` and `source` lines again to use these installations.

</details>

<details>
<summary>Check the installed versions</summary>

| Tool | Command | Expected result |
| --- | --- | --- |
| Forge | `forge --version` | `forge Version: 1.8.4` |
| Cast | `cast --version` | `cast Version: 1.8.4` |
| Anvil | `anvil --version` | `anvil Version: 1.8.4` |
| Slither | `slither --version` | `0.11.6` |
| Python for the Slither install | `python3.12 --version` | `Python 3.12.x` (any patch release) |
| Bash | `bash --version` | Version is printed. The project does not pin one. |
| Git | `git --version` | Version is printed. The project does not pin one. |
| curl | `curl --version` | Version is printed. The project does not pin one. |
| jq | `jq --version` | Version is printed. The project does not pin one. |
| Solidity compiler | `forge build --sizes` in step 1b | `0.8.37` (Forge installs it on first build if needed) |

Compare the first line of each tool’s output with its row. Git fetches OpenZeppelin and forge-std in step 1a.

</details>

**Have these ready for the deployment.**

- **Signing wallet and Safe.** Connect the approved Trezor or Ledger deployer account to [MetaMask](https://metamask.io/download/). Fund that account with ETH on the selected network for gas. Have the approved Foundation Safe address and complete owner list available to both operators.
- **Network access.** The walkthrough supplies a public Sepolia RPC. For mainnet, obtain the Foundation’s authenticated RPC URL. For either network, have two independent RPC providers for the receipt checks and an Etherscan API key for source verification.
- **Release evidence.** For Sepolia, have the candidate tag and its full commit SHA from passing CI. For mainnet, have the approved release tag and the full SHA from the successful Sepolia rehearsal. Open a [deployment record](DEPLOYMENT.md#deployment-record) for this attempt and complete the [mainnet approvals](DEPLOYMENT.md#before-mainnet) before a production run. Keep RPC credentials, API keys and wallet secrets out of the record, repository and shell history.

### Deployment steps

Follow your network’s column from top to bottom. Step 1 downloads and tests the approved code. In step 2a, type the chain ID once when Terminal asks for it. Copy one command at a time into the same Bash session and press Return. If Terminal asks for a value, enter it and press Return again. Wait for the command to finish before copying the next line. Stop if a check fails.

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**1a. Download the version to rehearse**

Run the commands below one at a time. At **Tag**, paste `audit-candidate-v11`. At **Commit SHA**, paste `d014b4cdf7f1eb517adf4b896d4b67ccd818c61c`. Record both values for the rehearsal. [Passing CI run for this commit](https://github.com/AlexJupiter/new-tibet-coin/actions/runs/46658167138).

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

Start in the empty directory you prepared. The first command makes a failed check exit this Bash session.

```bash
set -euo pipefail
```

```bash
git clone --no-checkout https://github.com/AlexJupiter/new-tibet-coin.git new-tibet-coin
```

```bash
cd new-tibet-coin
```

Enter the tag from your column when prompted, then check it out.

```bash
read -r -p 'Tag: ' tag
```

```bash
git checkout --detach "refs/tags/$tag^{tag}"
```

Enter the expected commit SHA from your column. The comparison prints **Commit verified** on a match and stops the session on a mismatch.

```bash
read -r -p 'Commit SHA: ' approved_sha
```

```bash
git rev-parse HEAD
```

```bash
test "$(git rev-parse HEAD)" = "$approved_sha" && echo "Commit verified" || { echo "Commit SHA mismatch"; exit 1; }
```

Fetch and check the pinned dependencies.

```bash
git submodule update --init --recursive
```

```bash
git status --short
```

```bash
git submodule status --recursive
```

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

<div><samp>lib/forge-std</samp><br><code><samp>8e40513d678f392f398620b3ef2b418648b33e89</samp></code></div>
<div><samp>lib/openzeppelin-contracts</samp><br><code><samp>56a3de2cea907c9a500d32e70c275f68393b7ba6</samp></code></div>
<div><samp>lib/openzeppelin-contracts/lib/erc4626-tests</samp><br><code><samp>232ff9ba8194e406967f52ecc5cb52ed764209e9</samp></code></div>
<div><samp>lib/openzeppelin-contracts/lib/forge-std</samp><br><code><samp>3b20d60d14b343ee4f908cb8079495c07f5e8981</samp></code></div>
<div><samp>lib/openzeppelin-contracts/lib/halmos-cheatcodes</samp><br><code><samp>7328abe100445fc53885c21d0e713b95293cf14c</samp></code></div>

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

<div>
<div><code>git -C lib/openzeppelin-contracts   tag --points-at HEAD</code></div>
<div><code>git -C lib/forge-std tag --points-at HEAD</code></div>
<div><code>grep -n '"TIBET"'   src/NewTibetCoin.sol test/NewTibetCoin.t.sol</code></div>
<div><code>forge --version</code></div>
<div><code>cast --version</code></div>
<div><code>forge fmt --check</code></div>
<div><code>forge build --sizes</code></div>
<div><code>forge test -vvv</code></div>
<div><code>bash test/deploy-preflight.sh</code></div>
<div><code>slither . --config-file slither.config.json</code></div>
</div>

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

Run one prompt at a time. Use the values in your network’s column above.

```bash
read -r -p 'Chain ID: ' EXPECTED_CHAIN_ID
```

```bash
read -rs -p 'RPC URL (hidden; press Return for public Sepolia): ' RPC_URL
```

```bash
printf '\n'
```

```bash
read -r -p 'Deployer address: ' DEPLOYER
```

</details>

<details>
<summary>Check the connection before continuing</summary>

<div>
<div><code>stop() { printf 'Stop: %s\n' "$*" &gt;&amp;2; exit 1; }</code></div>
<div><code>[[ "$EXPECTED_CHAIN_ID" == 11155111 || "$EXPECTED_CHAIN_ID" == 1 ]] || stop 'Unsupported chain ID'</code></div>
<div><code>[[ -n "$RPC_URL" || "$EXPECTED_CHAIN_ID" == 11155111 ]] || stop 'Missing mainnet RPC URL'</code></div>
<div><code>RPC_URL="${RPC_URL:-https://ethereum-sepolia-rpc.publicnode.com}"</code></div>
<div><code>[[ "$DEPLOYER" =~ ^0x[[:xdigit:]]{40}$ ]] || stop 'Invalid deployer address'</code></div>
<div><code>actual_chain="$(cast chain-id --rpc-url "$RPC_URL")"</code></div>
<div><code>[[ "$actual_chain" == "$EXPECTED_CHAIN_ID" ]] || stop 'RPC returned a different chain ID'</code></div>
<div><code>printf 'Connected to chain %s\n' "$actual_chain"</code></div>
<div><code>readonly EXPECTED_CHAIN_ID RPC_URL DEPLOYER</code></div>
</div>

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

Run each line. The first two store the Safe address, owner count and threshold for each network. The third selects the settings for the chain ID you entered.

<div>
<div><code>safe_settings[11155111]="0x407A99ABbd7Ada3456944200d697aF7b0cf5443e 3 2"</code></div>
<div><code>safe_settings[1]="0xf8F7A81C9F2FE238432fA63a1B46031F185F11b1 5 3"</code></div>
<div><code>read -r FOUNDATION_SAFE_ADDRESS owner_count threshold &lt;&lt;&lt; "${safe_settings[$EXPECTED_CHAIN_ID]}"</code></div>
<div><code>readonly FOUNDATION_SAFE_ADDRESS owner_count threshold</code></div>
<div><code>rpc=(--rpc-url "$RPC_URL")</code></div>
</div>

At the owner prompt, paste the addresses from the approved record, separated by spaces.

```bash
read -r -a owners -p 'Approved owner addresses (space-separated): '
```

<div>
<div><code>[[ ${#owners[@]} -eq "$owner_count" ]] || stop 'Wrong number of approved owners'</code></div>
<div><code>approved_owners="$(jq -cn --args '$ARGS.positional | map(ascii_downcase) | sort' "${owners[@]}")"</code></div>
<div><code>jq -e 'unique == . and all(.[]; test("^0x[0-9a-f]{40}$"))' &lt;&lt;&lt; "$approved_owners" &gt;/dev/null || stop 'Invalid or duplicate approved owner'</code></div>
<div><code>readonly approved_owners</code></div>
</div>

</details>

<details>
<summary>Check the live Safe on the selected network</summary>

<div>
<div><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_CHAIN_ID" ]] || stop 'Wrong RPC chain'</code></div>
<div><code>safe_code="$(cast code "$FOUNDATION_SAFE_ADDRESS" "${rpc[@]}")"</code></div>
<div><code>[[ "$safe_code" =~ ^0x([[:xdigit:]]{2})+$ ]] || stop 'No code at the Safe address'</code></div>
<div><code>raw_owners="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code></div>
<div><code>decoded_owners="$(cast abi-decode --json 'getOwners()(address[])' "$raw_owners")"</code></div>
<div><code>live_owners="$(jq -ce '.data[0] | arrays | map(ascii_downcase) | sort' &lt;&lt;&lt; "$decoded_owners")"</code></div>
<div><code>[[ "$live_owners" == "$approved_owners" ]] || stop 'Unexpected Safe owners'</code></div>
<div><code>live_threshold="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getThreshold()(uint256)' "${rpc[@]}")"</code></div>
<div><code>[[ "$live_threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code></div>
<div><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_SAFE_ADDRESS" "$live_threshold" "$live_owners"</code></div>
</div>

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

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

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

<div>
<div><code>EXPECTED_NONCE="&lt;MATCHING DECIMAL NONCE&gt;"</code></div>
<div><code>cast compute-address "$DEPLOYER"   --nonce "$EXPECTED_NONCE"</code></div>
</div>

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

Enter the token address approved in step 3a. The `export` line passes the six existing values to Forge and the deployment helper.

<div>
<div><code>EXPECTED_TOKEN_ADDRESS="&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code></div>
<div><code>export EXPECTED_CHAIN_ID RPC_URL DEPLOYER FOUNDATION_SAFE_ADDRESS EXPECTED_NONCE EXPECTED_TOKEN_ADDRESS</code></div>
<div><code>forge script   <samp>script/DeployNewTibetCoin.s.sol:DeployNewTibetCoin</samp>   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_NONCE"   --rpc-url "$RPC_URL" -vvvv</code></div>
</div>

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

Connect the approved Trezor or Ledger account through MetaMask and select **Sepolia**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match `EXPECTED_NONCE`.

</td>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Ethereum mainnet**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match `EXPECTED_NONCE`.

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Record the active fork using `cast rpc eth_config --rpc-url "$RPC_URL"` if supported, or record the method as unavailable. To run the helper without opening the wallet:

</td>
<td width="50%" valign="top">

Record the active fork using `cast rpc eth_config --rpc-url "$RPC_URL"` if supported, or record the method as unavailable. To run the helper without opening the wallet:

</td>
</tr>
<tr>
<td colspan="2">

<details open>
<summary>Run on either network</summary>

<div>
<div><code>scripts/deploy.sh --check-only</code></div>
</div>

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

<div>
<div><code>[[ "$(cast chain-id "${rpc[@]}")" == "$EXPECTED_CHAIN_ID" ]] || stop 'Wrong RPC chain'</code></div>
<div><code>safe_code="$(cast code "$FOUNDATION_SAFE_ADDRESS" "${rpc[@]}")"</code></div>
<div><code>[[ "$safe_code" =~ ^0x([[:xdigit:]]{2})+$ ]] || stop 'No code at the Safe address'</code></div>
<div><code>raw_owners="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")"</code></div>
<div><code>decoded_owners="$(cast abi-decode --json 'getOwners()(address[])' "$raw_owners")"</code></div>
<div><code>live_owners="$(jq -ce '.data[0] | arrays | map(ascii_downcase) | sort' &lt;&lt;&lt; "$decoded_owners")"</code></div>
<div><code>[[ "$live_owners" == "$approved_owners" ]] || stop 'Unexpected Safe owners'</code></div>
<div><code>live_threshold="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getThreshold()(uint256)' "${rpc[@]}")"</code></div>
<div><code>[[ "$live_threshold" == "$threshold" ]] || stop 'Unexpected Safe threshold'</code></div>
<div><code>printf 'Safe %s, threshold %s, owners %s\n' "$FOUNDATION_SAFE_ADDRESS" "$live_threshold" "$live_owners"</code></div>
</div>

</details>

<details open>
<summary>Sign and broadcast once</summary>

After the Safe checks above pass, run this single command.

```bash
scripts/deploy.sh
```

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using `--browser --broadcast --slow`.

Both operators must see **Sepolia**, the approved sender, contract creation with zero ETH value and an acceptable maximum fee. **Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.** Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.

Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.

</td>
<td width="50%" valign="top">

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using `--browser --broadcast --slow`.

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

<div>
<div><code>TX_HASH="&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code></div>
<div><code>read -rs -p "Verification RPC URL: " CHECK_RPC_URL</code></div>
<div><code>printf '\n'</code></div>
<div><code>cast chain-id --rpc-url "$CHECK_RPC_URL"</code></div>
<div><code>cast receipt "$TX_HASH" --rpc-url "$CHECK_RPC_URL"</code></div>
<div><code>MINED_TX="$(cast tx "$TX_HASH" --json   --rpc-url "$CHECK_RPC_URL")"</code></div>
<div><code>jq '{chainId, from, to, nonce, value, gas}'   &lt;&lt;&lt; "$MINED_TX"</code></div>
<div><code>MINED_INPUT="$(jq -er '.input' &lt;&lt;&lt; "$MINED_TX")"</code></div>
<div><code>cast keccak "$MINED_INPUT"</code></div>
</div>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require chain ID `11155111`, receipt status `1`, the approved sender and <samp>contractAddress</samp> equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

</td>
<td width="50%" valign="top">

Require chain ID `1`, receipt status `1`, the approved sender and <samp>contractAddress</samp> equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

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

<div>
<div><code>TOKEN_ADDRESS="${EXPECTED_TOKEN_ADDRESS:?}"</code></div>
<div><code>CONSTRUCTOR_ARGS="$(cast abi-encode   'constructor(address)'   "$FOUNDATION_SAFE_ADDRESS")"</code></div>
<div><code>read -rs -p "Etherscan API key: " ETHERSCAN_API_KEY</code></div>
<div><code>printf '\n'</code></div>
<div><code>export ETHERSCAN_API_KEY</code></div>
</div>

</details>

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<div>
<div><code>forge verify-contract --verifier etherscan   --chain "$EXPECTED_CHAIN_ID" --watch   --constructor-args "$CONSTRUCTOR_ARGS"   "$TOKEN_ADDRESS"   <samp>src/NewTibetCoin.sol:NewTibetCoin</samp></code></div>
</div>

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

<div>
<div><code>forge verify-contract --verifier sourcify   --chain "$EXPECTED_CHAIN_ID" --watch   --constructor-args "$CONSTRUCTOR_ARGS"   "$TOKEN_ADDRESS"   <samp>src/NewTibetCoin.sol:NewTibetCoin</samp></code></div>
</div>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

Require Sourcify `exact_match`.

</td>
<td width="50%" valign="top">

Require Sourcify `exact_match`.

</td>
</tr>
<tr>
<td colspan="2">

<details>
<summary>Run on either network</summary>

<div>
<div><code>forge verify-bytecode --verifier etherscan   --chain "$EXPECTED_CHAIN_ID" --rpc-url "$RPC_URL"   --encoded-constructor-args "$CONSTRUCTOR_ARGS"   "$TOKEN_ADDRESS"   <samp>src/NewTibetCoin.sol:NewTibetCoin</samp></code></div>
</div>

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

<div>
<div><code>cast call "$TOKEN_ADDRESS" 'name()(string)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_ADDRESS" 'symbol()(string)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_ADDRESS"   'totalSupply()(uint256)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_ADDRESS"   'foundationSafe()(address)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_ADDRESS"   'balanceOf(address)(uint256)'   "$FOUNDATION_SAFE_ADDRESS" --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_ADDRESS"   'transfersEnabled()(bool)' --rpc-url "$RPC_URL"</code></div>
</div>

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
[`audit-candidate-v11`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v11) is the candidate for fix review and the Sepolia rehearsal. [Compare the two candidates](https://github.com/AlexJupiter/new-tibet-coin/compare/audit-candidate-v10...audit-candidate-v11).
Mainnet deployment requires Cure53’s review of the fixes and Foundation approval of the final release.

## License

MIT
