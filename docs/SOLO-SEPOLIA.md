# Solo Sepolia rehearsal with a 2-of-3 Safe

[← README](../README.md) · [Recalculate the hash](#recalculate-the-creation-input-hash) · [Token exercises](TESTING.md) · [Foundation deployment](DEPLOYMENT.md)

Use [`audit-candidate-v21`](https://github.com/AlexJupiter/new-tibet-coin/tree/audit-candidate-v21) to rehearse with a fresh test token. **Sepolia only, chain ID `11155111`.** You can do this alone if you control **two different owner accounts** on the test Safe. Each Safe transaction still needs two approvals.

| Role | What to use |
| --- | --- |
| Receiving Safe | [`0x407A99ABbd7Ada3456944200d697aF7b0cf5443e`](https://sepolia.etherscan.io/address/0x407A99ABbd7Ada3456944200d697aF7b0cf5443e) on Sepolia, with three owners and a threshold of two |
| Deployer | Your Ledger or Trezor test account with Sepolia ETH. It signs the deployment once. |
| Token contract | The new address computed in step 3. This is the **To Address** for token calls in Safe. |

The token permanently records this Safe as its administrator and mints all 13 billion test TIBET to it. Leave the Foundation Safe and its owners untouched. The [formal rehearsal and production procedure](DEPLOYMENT.md) still requires a tagged build, two independent operators and the existing 3-of-5 Foundation Safe. A solo run cannot satisfy those approvals.

## 1. Check out audit candidate 21

[Install and check the tools](SETUP.md#set-up-a-new-mac). Copy the full 40-character **merge commit SHA** for [PR #46](https://github.com/AlexJupiter/new-tibet-coin/pull/46). The commands below check that the annotated `audit-candidate-v21` tag points to this commit. Confirm [Solidity CI](https://github.com/AlexJupiter/new-tibet-coin/actions/workflows/ci.yml) passed for that exact commit. Start a [deployment note](DEPLOYMENT.md#keep-a-deployment-note) labelled **Solo Sepolia**. Record the tag, SHA, CI run and your name. Use the test Safe for the Safe field throughout.

Open a fresh Terminal tab in a folder that has no `new-tibet-coin-solo` subfolder. Type `bash` and press Return. Keep this shell for the whole run. Replace the placeholder below. Stop on any error or unexpected output. If a check exits Bash, start again in a fresh tab.

```bash
review_sha="<FULL COMMIT SHA>"
[[ "$review_sha" =~ ^[0-9a-f]{40}$ ]] || exit 1
git clone --no-checkout https://github.com/AlexJupiter/new-tibet-coin.git new-tibet-coin-solo || exit 1
cd new-tibet-coin-solo || exit 1
git checkout --detach 'refs/tags/audit-candidate-v21^{tag}' || exit 1
[[ "$(git rev-parse HEAD)" == "$review_sha" ]] || exit 1
git submodule update --init --recursive || exit 1
git status --short
git submodule status --recursive
```

Expect a clean checkout. Compare all five submodule revisions with the list at the end of [step 1a](DEPLOYMENT.md#step-1), then complete [step 1b, build and test](DEPLOYMENT.md#step-1b). Return here for step 2. Use the other guide’s 3-of-5 settings only for a formal run.

## 2. Verify your Sepolia Safe

Replace the deployer placeholder with the checksummed address displayed on your device. Run the following block. It locks this session to Sepolia and the test Safe.

```bash
set -o pipefail
readonly EXPECTED_CHAIN_ID=11155111
readonly FOUNDATION_SAFE_ADDRESS=0x407A99ABbd7Ada3456944200d697aF7b0cf5443e
readonly DEPLOYER="<CHECKSUMMED TEST DEPLOYER ADDRESS>"
[[ "$DEPLOYER" =~ ^0x[[:xdigit:]]{40}$ ]] || exit 1
[[ "$(cast to-check-sum-address "$DEPLOYER")" == "$DEPLOYER" ]] || exit 1
```

Run `read -rs -p 'Sepolia RPC URL (Return for public endpoint): ' RPC_URL` by itself. Paste your Sepolia endpoint or press Return for the default. Keep provider keys out of your notes.

```bash
printf '\n'
readonly RPC_URL="${RPC_URL:-https://ethereum-sepolia-rpc.publicnode.com}"
rpc=(--rpc-url "$RPC_URL")
[[ "$(cast chain-id "${rpc[@]}")" == 11155111 ]] || exit 1
```

Run `read -r -p 'Three test Safe owners: ' owner_line` by itself. Paste the **three public owner addresses** from your own records, separated by spaces. Include the third owner even if you will use only two to sign.

```bash
approved_owners="$(jq -Rc '[scan("[^[:space:]]+") | ascii_downcase] | sort' <<< "$owner_line")" || exit 1
jq -e 'length == 3 and unique == . and all(.[]; test("^0x[0-9a-f]{40}$"))' \
  <<< "$approved_owners" >/dev/null || exit 1
readonly approved_owners
check_solo_safe() {
  local code raw owners
  [[ "$EXPECTED_CHAIN_ID" == 11155111 && "$FOUNDATION_SAFE_ADDRESS" == 0x407A99ABbd7Ada3456944200d697aF7b0cf5443e ]] || return 1
  [[ "$(cast chain-id "${rpc[@]}")" == 11155111 ]] || return 1
  code="$(cast code "$FOUNDATION_SAFE_ADDRESS" "${rpc[@]}")" || return 1
  [[ "$code" =~ ^0x([[:xdigit:]]{2})+$ ]] || return 1
  raw="$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getOwners()' "${rpc[@]}")" || return 1
  owners="$(cast abi-decode --json 'getOwners()(address[])' "$raw" |
    jq -ce '.data[0] | arrays | map(ascii_downcase) | sort')" || return 1
  [[ "$owners" == "$approved_owners" ]] || return 1
  [[ "$(cast call "$FOUNDATION_SAFE_ADDRESS" 'getThreshold()(uint256)' "${rpc[@]}")" == 2 ]] || return 1
  printf 'Sepolia Safe %s, threshold 2, owners %s\n' "$FOUNDATION_SAFE_ADDRESS" "$owners"
}
check_solo_safe || { echo 'Stop. Check Sepolia, Safe deployment, owners and threshold.'; exit 1; }
```

Compare the printed address and all three owners with Safe and Sepolia Etherscan. Confirm the proxy, implementation, modules, guard, fallback handler, permissions and pending queue. If the Safe has no code on Sepolia or any check fails, stop. Keep the owner list and threshold unchanged.

## 3. Simulate the deployment

Use [steps 3a and 3b](DEPLOYMENT.md#step-3) in the Sepolia column. Perform the checks yourself for this practice run. Match the latest and pending deployer nonce, record the predicted token address, export the six variables and inspect the simulation. Expect one creation with your test Safe as constructor argument, the whole supply in that Safe and transfers disabled. Return here before step 4.

## Recalculate the creation-input hash

The hash covers the compiled creation bytecode followed by the ABI-encoded Safe address. Changing the Safe changes this hash. The owner list and threshold are checked separately. Compare your result with the **solo Sepolia reference** for v21.

```text
0x6ddf4f82ded4e3ee4d2b2184f965e03071907c7fbc80db1f6e77a148335ebca5
```

Run the block below in the same shell. For a **hash-only check** after step 1, first set `FOUNDATION_SAFE_ADDRESS=0x407A99ABbd7Ada3456944200d697aF7b0cf5443e` in a fresh Bash shell in the checkout. No wallet or RPC is needed for this calculation. The command removes the second `0x` prefix and keeps the full 32-byte constructor argument.

```bash
creation="$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)" || exit 1
args="$(cast abi-encode 'constructor(address)' "$FOUNDATION_SAFE_ADDRESS")" || exit 1
solo_hash="$(cast keccak "${creation}${args#0x}")" || exit 1
printf 'Solo creation input hash: %s\n' "$solo_hash"
[[ "$solo_hash" == 0x6ddf4f82ded4e3ee4d2b2184f965e03071907c7fbc80db1f6e77a148335ebca5 ]] || exit 1
readonly solo_hash
```

Stop on a mismatch. Recheck the commit, all five dependencies, compiler settings and Safe address. A changed build needs a fresh review of the reference hash. Never accept a new hash just because the preflight printed it.

## 4. Check gas and sign once

1. Keep the wallet disconnected. Repeat both [nonce checks](DEPLOYMENT.md#step-3) and confirm both still match `EXPECTED_NONCE`. Run `cast rpc eth_config --rpc-url "$RPC_URL"` and note the active fork or that the method is unavailable. Run `scripts/deploy.sh --check-only`. Save the preflight output. Check the [gas ceiling and 15% headroom](DEPLOYMENT.md#step-4). The **Creation input hash** must equal the solo reference above. The Foundation guide’s hash applies only to its 3-of-5 Safe.
2. **For a dry run, stop here.** To deploy test tokens, open only **Confirm the signing account and fee limits** in [step 4b](DEPLOYMENT.md#step-4b). Choose the hardware wallet and path. For the hash command use `export APPROVED_INPUT_HASH="$solo_hash"` after the comparison above. Set `APPROVED_GAS_LIMIT` to the exact **Forge gas limit to sign** from this run. Check the balance and set both fee caps in wei per gas.
3. Return here for the **only broadcast command**. It rechecks your test Safe before running the deployment helper. Check the device prompts against your note. Cancel if any required detail is missing or different. This sends a public Sepolia transaction.

```bash
check_solo_safe && [[ -n "$solo_hash" && "$APPROVED_INPUT_HASH" == "$solo_hash" ]] && scripts/deploy.sh
```

If a check fails, stop and resolve it. After signing, save the last preflight block and both transaction hashes. The verified signed hash and submitted hash must match each other. If submission is uncertain, check the transaction and pending nonce before any retry.

## 5–6. Verify the new test token

- Run [step 5](DEPLOYMENT.md#step-5) twice with different Sepolia RPC providers. Use the **submitted transaction hash** to fetch each receipt. Check status, sender, contract address and all signed fields. The mined creation-input hash must match the solo reference and both preflight runs.
- Complete [step 6](DEPLOYMENT.md#step-6) using the test Safe as the constructor argument. Verify source and bytecode, then check `foundationSafe()` against the full address in step 2. Confirm all 13 billion test TIBET are there and `transfersEnabled()` is false.

## 7–12. Practise the Safe transactions

Open [Sepolia exercises](TESTING.md#test-sequence). For this run, **Foundation Multisig** means your 2-of-3 test Safe. Keep the five test wallets in step 7 separate. Propose each Safe transaction with one owner, switch to a second owner to confirm it, then execute when the exercise calls for it. Sign holder requests, cancellations and returns from the relevant grant wallet.

Record the transaction hashes, including the [stale proposal drill](TESTING.md#test-the-safe-queue). Close the Terminal tab afterwards. For a formal run, start with a fresh checkout, session and record using the [3-of-5 Foundation procedure](DEPLOYMENT.md). Recalculate the input hash and gas limit there.
