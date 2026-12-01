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

Two operators follow **one column from top to bottom**. Use a fresh Bash session (`bash`) in an empty parent directory. Replace angle-bracketed placeholders before running each command separately, and stop on any error or unexpected result. Keep the original deployment session open through step 6.

Keep a [deployment record](DEPLOYMENT.md#deployment-record) for the chosen network. Keep RPC credentials, explorer keys and wallet secrets out of the record, repository and shell history.

<a id="1-check-out-the-recorded-revision-and-test-it"></a>

<table>
<thead><tr><th scope="col" width="50%">Sepolia rehearsal</th><th scope="col" width="50%">Production · Ethereum mainnet</th></tr></thead>
<tbody>
<tr>
<td width="50%" valign="top">

**1a. Pin the checkout**

Open a rehearsal record. Copy the full 40-character SHA of the chosen `main` commit from its [passing CI run](https://github.com/AlexJupiter/new-tibet-coin/actions/workflows/ci.yml?query=branch%3Amain). The original <code>audit-<wbr>candidate-<wbr>v10</code> tag predates the fixes.

<div>
<div><code>git clone --no-checkout   https://<wbr>github.<wbr>com/<wbr>AlexJupiter/<wbr>new-<wbr>tibet-<wbr>coin.<wbr>git   tibet-sepolia</code></div>
<div><code>cd tibet-sepolia</code></div>
<div><code>git checkout --detach   "&lt;FULL MAIN COMMIT SHA&gt;"</code></div>
<div><code>git submodule update --init --recursive</code></div>
<div><code>git rev-parse HEAD</code></div>
<div><code>git status --short</code></div>
<div><code>git submodule status --recursive</code></div>
</div>

The printed SHA must match the record and the working tree must be clean. Compare all five submodules with the list below.

<details>
<summary>Expected submodule paths and commits (5)</summary>

Each output line must start with a space. Ignore the descriptive text in parentheses.

<ul>
<li><code>lib/forge-std</code><br><code>8e40513d678f<wbr>392f398620b3<wbr>ef2b418648b33e89</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts</code><br><code>56a3de2cea90<wbr>7c9a500d32e7<wbr>0c275f68393b7ba6</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>erc4626-<wbr>tests</code><br><code>232ff9ba8194<wbr>e406967f52ec<wbr>c5cb52ed764209e9</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>forge-<wbr>std</code><br><code>3b20d60d14b3<wbr>43ee4f908cb8<wbr>079495c07f5e8981</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>halmos-<wbr>cheatcodes</code><br><code>7328abe10044<wbr>5fc53885c21d<wbr>0e713b95293cf14c</code></li>
</ul>

</details>

</td>
<td width="50%" valign="top">

**1a. Pin the checkout**

Complete the [Foundation approvals](DEPLOYMENT.md#before-mainnet). Use the approved release tag after Cure53’s fix review.

<div>
<div><code>git clone --no-checkout   https://<wbr>github.<wbr>com/<wbr>AlexJupiter/<wbr>new-<wbr>tibet-<wbr>coin.<wbr>git   tibet-mainnet</code></div>
<div><code>cd tibet-mainnet</code></div>
<div><code>git checkout --detach   "refs/<wbr>tags/<wbr>&lt;APPROVED RELEASE TAG&gt;"</code></div>
<div><code>git submodule update --init --recursive</code></div>
<div><code>git rev-parse HEAD</code></div>
<div><code>git status --short</code></div>
<div><code>git submodule status --recursive</code></div>
</div>

The printed SHA must match **both** the approved record and the successful Sepolia rehearsal. If it differs, rehearse that SHA first. The working tree must be clean. Compare all five submodules with the list below.

<details>
<summary>Expected submodule paths and commits (5)</summary>

Each output line must start with a space. Ignore the descriptive text in parentheses.

<ul>
<li><code>lib/forge-std</code><br><code>8e40513d678f<wbr>392f398620b3<wbr>ef2b418648b33e89</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts</code><br><code>56a3de2cea90<wbr>7c9a500d32e7<wbr>0c275f68393b7ba6</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>erc4626-<wbr>tests</code><br><code>232ff9ba8194<wbr>e406967f52ec<wbr>c5cb52ed764209e9</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>forge-<wbr>std</code><br><code>3b20d60d14b3<wbr>43ee4f908cb8<wbr>079495c07f5e8981</code></li>
<li><code>lib/<wbr>openzeppelin-<wbr>contracts/<wbr>lib/<wbr>halmos-<wbr>cheatcodes</code><br><code>7328abe10044<wbr>5fc53885c21d<wbr>0e713b95293cf14c</code></li>
</ul>

</details>

</td>
</tr>
<tr>
<td width="50%" valign="top">

**1b. Build and test**

Install `jq` and Slither `0.11.6` if needed. Run each check and save its output.

<div>
<div><code>git -C lib/<wbr>openzeppelin-<wbr>contracts   tag --points-at HEAD</code></div>
<div><code>git -C lib/forge-std tag --points-at HEAD</code></div>
<div><code>grep -n '"TIBET"'   src/<wbr>NewTibetCoin.<wbr>sol test/<wbr>NewTibetCoin.<wbr>t.<wbr>sol</code></div>
<div><code>foundryup --install v1.8.4</code></div>
<div><code>forge --version</code></div>
<div><code>cast --version</code></div>
<div><code>forge fmt --check</code></div>
<div><code>forge build --sizes</code></div>
<div><code>forge test -vvv</code></div>
<div><code>bash test/<wbr>deploy-<wbr>preflight.<wbr>sh</code></div>
<div><code>slither . --config-file slither.<wbr>config.<wbr>json</code></div>
</div>

Expect OpenZeppelin `v5.6.0`, forge-std `v1.11.0`, two `TIBET` matches and Forge/Cast `1.8.4`. Formatting must pass. Solidity `0.8.37` must report 7,929 runtime and 10,946 creation-code bytes. Stop on compiler errors or unexpected token warnings.

Expect 17 tests passed, zero failed or skipped. Each fuzz test runs 1,000 times. All four grouped invariants must pass (256 runs, 16,384 calls). Require the Anvil preflight to pass without sending and Slither to report zero findings.

</td>
<td width="50%" valign="top">

**1b. Build and test**

Install `jq` and Slither `0.11.6` if needed. Run each check and save its output.

<div>
<div><code>git -C lib/<wbr>openzeppelin-<wbr>contracts   tag --points-at HEAD</code></div>
<div><code>git -C lib/forge-std tag --points-at HEAD</code></div>
<div><code>grep -n '"TIBET"'   src/<wbr>NewTibetCoin.<wbr>sol test/<wbr>NewTibetCoin.<wbr>t.<wbr>sol</code></div>
<div><code>foundryup --install v1.8.4</code></div>
<div><code>forge --version</code></div>
<div><code>cast --version</code></div>
<div><code>forge fmt --check</code></div>
<div><code>forge build --sizes</code></div>
<div><code>forge test -vvv</code></div>
<div><code>bash test/<wbr>deploy-<wbr>preflight.<wbr>sh</code></div>
<div><code>slither . --config-file slither.<wbr>config.<wbr>json</code></div>
</div>

Expect OpenZeppelin `v5.6.0`, forge-std `v1.11.0`, two `TIBET` matches and Forge/Cast `1.8.4`. Formatting must pass. Solidity `0.8.37` must report 7,929 runtime and 10,946 creation-code bytes. Stop on compiler errors or unexpected token warnings.

Expect 17 tests passed, zero failed or skipped. Each fuzz test runs 1,000 times. All four grouped invariants must pass (256 runs, 16,384 calls). Require the Anvil preflight to pass without sending and Slither to report zero findings.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**2a. Select the network and deployer**

Use the approved hardware-wallet test account in MetaMask, funded with Sepolia ETH for the fee.

<div>
<div><code>export EXPECTED_<wbr>CHAIN_<wbr>ID=<wbr>11155111</code></div>
<div><code>export FOUNDATION_<wbr>SAFE_<wbr>ADDRESS=<wbr>0x407A99ABbd<wbr>7Ada34569442<wbr>00d697aF7b0c<wbr>f5443e</code></div>
<div><code>export DEPLOYER=<wbr>"&lt;SEPOLIA DEPLOYER ADDRESS&gt;"</code></div>
<div><code>export RPC_<wbr>URL=<wbr>https://<wbr>ethereum-<wbr>sepolia-<wbr>rpc.<wbr>publicnode.<wbr>com</code></div>
<div><code>cast chain-id --rpc-url "$RPC_URL"</code></div>
</div>

The RPC must return `11155111`.

</td>
<td width="50%" valign="top">

**2a. Select the network and deployer**

Use the approved production hardware-wallet account in MetaMask, funded with mainnet ETH for the fee. Enter the Foundation’s authenticated mainnet endpoint at the hidden prompt.

<div>
<div><code>export EXPECTED_<wbr>CHAIN_<wbr>ID=<wbr>1</code></div>
<div><code>export FOUNDATION_<wbr>SAFE_<wbr>ADDRESS=<wbr>0xf8F7A81C9F<wbr>2FE238432f<wbr>A63a1B46031F<wbr>185F11b1</code></div>
<div><code>export DEPLOYER=<wbr>"&lt;MAINNET DEPLOYER ADDRESS&gt;"</code></div>
<div><code>read -rs -p "Private mainnet RPC URL: " RPC_URL</code></div>
<div><code>printf '\n'</code></div>
<div><code>export RPC_URL</code></div>
<div><code>cast chain-id --rpc-url "$RPC_URL"</code></div>
</div>

The RPC must return `1`.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**2b. Verify the receiving Safe**

<div>
<div><code>cast code "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   'getOwners()<wbr>(address[])' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   'getThreshol<wbr>d()(uint256)' --rpc-url "$RPC_URL"</code></div>
</div>

Require nonempty code, all **three test owners** and threshold **2**. Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. The Safe receives the entire initial supply, and its address is immutable.

</td>
<td width="50%" valign="top">

**2b. Verify the receiving Safe**

<div>
<div><code>cast code "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   'getOwners()<wbr>(address[])' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS"   'getThreshol<wbr>d()(uint256)' --rpc-url "$RPC_URL"</code></div>
</div>

Require nonempty code, all **five production owners** and threshold **3**. Both operators compare the address and every owner with the approved record, Safe interface and the network’s explorer. Verify the official proxy and implementation, modules, guard, fallback handler, spending permissions and queued transactions. Stop on any difference. The Safe receives the entire initial supply, and its address is immutable.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**3a. Approve the nonce and token address**

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

Resolve any pending transaction if the readings differ. Use the matching decimal nonce.

<div>
<div><code>export EXPECTED_<wbr>NONCE=<wbr>"&lt;MATCHING DECIMAL NONCE&gt;"</code></div>
<div><code>cast compute-address "$DEPLOYER"   --nonce "$EXPECTED_<wbr>NONCE"</code></div>
</div>

Both operators record and approve the chain, deployer, nonce and computed token address together. Reserve the deployer until the transaction is mined.

</td>
<td width="50%" valign="top">

**3a. Approve the nonce and token address**

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

Resolve any pending transaction if the readings differ. Use the matching decimal nonce.

<div>
<div><code>export EXPECTED_<wbr>NONCE=<wbr>"&lt;MATCHING DECIMAL NONCE&gt;"</code></div>
<div><code>cast compute-address "$DEPLOYER"   --nonce "$EXPECTED_<wbr>NONCE"</code></div>
</div>

Both operators record and approve the chain, deployer, nonce and computed token address together. Reserve the deployer until the transaction is mined.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**3b. Simulate without signing**

<div>
<div><code>export EXPECTED_<wbr>TOKEN_<wbr>ADDRESS=<wbr>"&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code></div>
<div><code>forge script   script/<wbr>DeployNewTibet<wbr>Coin.<wbr>s.<wbr>sol:<wbr>DeployNewTibet<wbr>Coin   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_<wbr>NONCE"   --rpc-url "$RPC_URL" -vvvv</code></div>
</div>

Review the trace together. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.

</td>
<td width="50%" valign="top">

**3b. Simulate without signing**

<div>
<div><code>export EXPECTED_<wbr>TOKEN_<wbr>ADDRESS=<wbr>"&lt;APPROVED COMPUTED TOKEN ADDRESS&gt;"</code></div>
<div><code>forge script   script/<wbr>DeployNewTibet<wbr>Coin.<wbr>s.<wbr>sol:<wbr>DeployNewTibet<wbr>Coin   --sender "$DEPLOYER"   --sender-nonce "$EXPECTED_<wbr>NONCE"   --rpc-url "$RPC_URL" -vvvv</code></div>
</div>

Review the trace together. Expect one token creation, the approved Safe constructor argument, correct metadata, full supply in the Safe, transfers locked and no unexpected call. Stop on any failed assertion or mismatch.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Sepolia**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match `EXPECTED_NONCE`.

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

Record the active fork using `cast rpc eth_config --rpc-url "$RPC_URL"` if supported, or record the method as unavailable. To run the helper without opening the wallet:

<div>
<div><code>scripts/<wbr>deploy.<wbr>sh --check-only</code></div>
</div>

The helper estimates the exact creation input on the target RPC. It retains Forge’s 800% local multiplier, requires at least 15% above the network estimate (rounded up) and caps the gas limit at 16,777,216.

</td>
<td width="50%" valign="top">

**4a. Check the network gas estimate**

Connect the approved Trezor or Ledger account through MetaMask and select **Ethereum mainnet**. Close other apps using the device. Never enter the recovery phrase or private key into MetaMask. Both nonce reads must still match `EXPECTED_NONCE`.

<div>
<div><code>cast nonce "$DEPLOYER" --block latest   --rpc-url "$RPC_URL"</code></div>
<div><code>cast nonce "$DEPLOYER" --block pending   --rpc-url "$RPC_URL"</code></div>
</div>

Record the active fork using `cast rpc eth_config --rpc-url "$RPC_URL"` if supported, or record the method as unavailable. To run the helper without opening the wallet:

<div>
<div><code>scripts/<wbr>deploy.<wbr>sh --check-only</code></div>
</div>

The helper estimates the exact creation input on the target RPC. It retains Forge’s 800% local multiplier, requires at least 15% above the network estimate (rounded up) and caps the gas limit at 16,777,216.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**4b. Sign and broadcast once**

When both operators are ready, run this **once**. The helper repeats its preflight immediately before opening the wallet.

<div>
<div><code>scripts/<wbr>deploy.<wbr>sh</code></div>
</div>

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using `--browser --broadcast --slow`.

Both operators must see **Sepolia**, the approved sender, contract creation with zero ETH value and an acceptable maximum fee. **Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.** Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.

Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.

</td>
<td width="50%" valign="top">

**4b. Sign and broadcast once**

When both operators are ready, run this **once**. The helper repeats its preflight immediately before opening the wallet.

<div>
<div><code>scripts/<wbr>deploy.<wbr>sh</code></div>
</div>

Record the fresh estimate, minimum gas limit, proposed Forge limit, approved nonce and creation-input hash. Forge constructs the final request in a second invocation using `--browser --broadcast --slow`.

Both operators must see **Ethereum mainnet**, the approved sender, contract creation with zero ETH value and an acceptable maximum fee. **Cancel if the final nonce or gas limit differs from the helper’s output or any required field is hidden.** Then approve on the hardware wallet and record the transaction hash. The device may display raw bytecode. Verify its mined input in step 5.

Rerun the preflight after changes to inputs, tools, source or network conditions, including a fork. For a failed or uncertain attempt, check transaction status and pending nonce before retrying. Log every failed or superseded attempt and restart at step 3a.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Bash session and a **different RPC provider** for Sepolia. Read the same transaction through both.

<div>
<div><code>TX_<wbr>HASH=<wbr>"&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code></div>
<div><code>read -rs -p "Verification RPC URL: " CHECK_RPC_URL</code></div>
<div><code>printf '\n'</code></div>
<div><code>cast chain-id --rpc-url "$CHECK_<wbr>RPC_<wbr>URL"</code></div>
<div><code>cast receipt "$TX_HASH" --rpc-url "$CHECK_<wbr>RPC_<wbr>URL"</code></div>
<div><code>MINED_<wbr>TX=<wbr>"$(cast tx "$TX_HASH" --json   --rpc-url "$CHECK_<wbr>RPC_<wbr>URL")"</code></div>
<div><code>jq '{chainId, from, to, nonce, value, gas}'   &lt;&lt;&lt; "$MINED_TX"</code></div>
<div><code>MINED_<wbr>INPUT=<wbr>"$(jq -er '.input' &lt;&lt;&lt; "$MINED_TX")"</code></div>
<div><code>cast keccak "$MINED_INPUT"</code></div>
</div>

Require chain ID `11155111`, receipt status `1`, the approved sender and `contractAddress` equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

</td>
<td width="50%" valign="top">

**5. Verify the mined transaction independently**

Each operator uses their own Bash session and a **different RPC provider** for mainnet. Read the same transaction through both.

<div>
<div><code>TX_<wbr>HASH=<wbr>"&lt;DEPLOYMENT TRANSACTION HASH&gt;"</code></div>
<div><code>read -rs -p "Verification RPC URL: " CHECK_RPC_URL</code></div>
<div><code>printf '\n'</code></div>
<div><code>cast chain-id --rpc-url "$CHECK_<wbr>RPC_<wbr>URL"</code></div>
<div><code>cast receipt "$TX_HASH" --rpc-url "$CHECK_<wbr>RPC_<wbr>URL"</code></div>
<div><code>MINED_<wbr>TX=<wbr>"$(cast tx "$TX_HASH" --json   --rpc-url "$CHECK_<wbr>RPC_<wbr>URL")"</code></div>
<div><code>jq '{chainId, from, to, nonce, value, gas}'   &lt;&lt;&lt; "$MINED_TX"</code></div>
<div><code>MINED_<wbr>INPUT=<wbr>"$(jq -er '.input' &lt;&lt;&lt; "$MINED_TX")"</code></div>
<div><code>cast keccak "$MINED_INPUT"</code></div>
</div>

Require chain ID `1`, receipt status `1`, the approved sender and `contractAddress` equal to the preapproved token address. Compare chain, sender, null `to`, nonce, zero value, transaction gas limit and input hash with step 4b. Use `cast to-dec` for hex quantities. The gas limit is the transaction’s `gas` field. Record both checks and stop on any missing or mismatched field.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Return to the original deployment session. Use the token address approved in step 3a and confirmed on both receipts. Encode the **Safe** as constructor argument. Enter the API key at the hidden prompt.

<div>
<div><code>TOKEN_<wbr>ADDRESS=<wbr>"${EXPECTED_<wbr>TOKEN_<wbr>ADDRESS:<wbr>?}"</code></div>
<div><code>CONSTRUCTOR_<wbr>ARGS=<wbr>"$(cast abi-encode   'constructor<wbr>(address)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS")"</code></div>
<div><code>read -rs -p "Etherscan API key: " ETHERSCAN_<wbr>API_<wbr>KEY</code></div>
<div><code>printf '\n'</code></div>
<div><code>export ETHERSCAN_<wbr>API_<wbr>KEY</code></div>
</div>

<div>
<div><code>forge verify-contract --verifier etherscan   --chain 11155111 --watch   --<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Continue only after Etherscan verifies this exact address on the chosen chain. If already verified, confirm the token address on the explorer.

<div>
<div><code>forge verify-contract --verifier sourcify   --chain 11155111 --watch   --<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Require Sourcify `exact_match`.

<div>
<div><code>forge verify-bytecode --verifier etherscan   --chain 11155111 --rpc-url "$RPC_URL"   --<wbr>encoded-<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Require both creation and runtime bytecode to match. If Foundry reports `Contract source code not verified`, return to the Etherscan check.

</td>
<td width="50%" valign="top">

**6a. Verify source and deployed bytecode**

Return to the original deployment session. Use the token address approved in step 3a and confirmed on both receipts. Encode the **Safe** as constructor argument. Enter the API key at the hidden prompt.

<div>
<div><code>TOKEN_<wbr>ADDRESS=<wbr>"${EXPECTED_<wbr>TOKEN_<wbr>ADDRESS:<wbr>?}"</code></div>
<div><code>CONSTRUCTOR_<wbr>ARGS=<wbr>"$(cast abi-encode   'constructor<wbr>(address)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS")"</code></div>
<div><code>read -rs -p "Etherscan API key: " ETHERSCAN_<wbr>API_<wbr>KEY</code></div>
<div><code>printf '\n'</code></div>
<div><code>export ETHERSCAN_<wbr>API_<wbr>KEY</code></div>
</div>

<div>
<div><code>forge verify-contract --verifier etherscan   --chain 1 --watch   --<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Continue only after Etherscan verifies this exact address on the chosen chain. If already verified, confirm the token address on the explorer.

<div>
<div><code>forge verify-contract --verifier sourcify   --chain 1 --watch   --<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Require Sourcify `exact_match`.

<div>
<div><code>forge verify-bytecode --verifier etherscan   --chain 1 --rpc-url "$RPC_URL"   --<wbr>encoded-<wbr>constructor-<wbr>args "$CONSTRUCTOR_<wbr>ARGS"   "$TOKEN_<wbr>ADDRESS"   src/<wbr>NewTibetCoin.<wbr>sol:<wbr>NewTibetCoin</code></div>
</div>

Require both creation and runtime bytecode to match. If Foundry reports `Contract source code not verified`, return to the Etherscan check.

</td>
</tr>
<tr>
<td width="50%" valign="top">

**6b. Confirm the locked state**

<div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS" 'name()(string)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS" 'symbol()(st<wbr>ring)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'totalSupply<wbr>()(uint256)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'foundation<wbr>Safe()(address)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'balance<wbr>Of(address)(<wbr>uint256)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS" --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'transfers<wbr>Enabled()(bool)' --rpc-url "$RPC_URL"</code></div>
</div>

Both operators confirm `New Tibet Coin`, `TIBET`, the verified Safe, and `false` for transfers. Supply and Safe balance must each be <code>130000000000<wbr>000000000000<wbr>00000</code> base units (13 billion TIBET). Stop and investigate any difference before distribution or announcement.

**Deployment verified. Transfers locked.** Record the token address in the deployment record and Safe address book.

Continue with the [Sepolia-only token exercises](#sepolia-only-token-exercises).

</td>
<td width="50%" valign="top">

**6b. Confirm the locked state**

<div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS" 'name()(string)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS" 'symbol()(st<wbr>ring)'   --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'totalSupply<wbr>()(uint256)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'foundation<wbr>Safe()(address)' --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'balance<wbr>Of(address)(<wbr>uint256)'   "$FOUNDATION_<wbr>SAFE_<wbr>ADDRESS" --rpc-url "$RPC_URL"</code></div>
<div><code>cast call "$TOKEN_<wbr>ADDRESS"   'transfers<wbr>Enabled()(bool)' --rpc-url "$RPC_URL"</code></div>
</div>

Both operators confirm `New Tibet Coin`, `TIBET`, the verified Safe, and `false` for transfers. Supply and Safe balance must each be <code>130000000000<wbr>000000000000<wbr>00000</code> base units (13 billion TIBET). Stop and investigate any difference before distribution or announcement.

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

Never commit private keys, keystores, RPC credentials or API keys. Cure53 audited the original
candidate. Mainnet deployment requires Cure53's review of the fixes and Foundation approval of
the final release.

## License

MIT
