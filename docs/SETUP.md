# Development setup and local tests

[← README](../README.md) · [Deployment](DEPLOYMENT.md) · [Sepolia exercises](TESTING.md)

Start here on a new Mac. Steps 1a and 1b use a pinned checkout and run locally. You can finish the local checks without signing a transaction or funding a wallet.

[Install tools](#set-up-a-new-mac) · [Check versions](#check-the-versions) · [Build and test](#build-and-test) · [Build settings](#reproducible-build) · [CI checks](#what-ci-verifies) · [Local grant rehearsal](#local-anvil-example)

## Set up a new Mac

1. Download and open the `.pkg` installer from [Homebrew’s latest release](https://github.com/Homebrew/brew/releases/latest). Follow the installer’s prompts.
2. Open Terminal and install Git, jq and the version of Slither used in CI.

   ```sh
   brew install git jq pipx
   command -v bc >/dev/null || brew install bc
   pipx ensurepath
   pipx install slither-analyzer==0.11.6
   ```

3. Follow the [official Foundry installation steps](https://getfoundry.sh/introduction/installation/). At the **Install Foundry** step, use this command to select the project’s version.

   ```sh
   foundryup --install v1.8.4
   ```

4. Install and start [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/). **Keep Docker Desktop running through step 1b.** The local preflight uses it to replay the test transaction in Geth. Open a fresh Terminal so the new tools are on your path.

## Check the versions

Run each command below. The versions must match before you start step 1a.

| Command | Expected result |
| --- | --- |
| `forge --version` | `1.8.4` |
| `cast --version` | `1.8.4` |
| `anvil --version` | `1.8.4` |
| `slither --version` | `0.11.6` |
| `git --version` | A version is printed |
| `jq --version` | A version is printed |
| `command -v bc` | A path is printed. The signing checks use this calculator for exact values in wei. |
| `docker version` | Both client and server versions appear. If the server is missing, start Docker Desktop and wait for the engine to run. |

Forge downloads Solidity `0.8.37` during the first build.

## Build and test

**Deploying to Sepolia or mainnet?** Open the [deployment guide](DEPLOYMENT.md#before-you-begin) now. Start your record before checkout and follow steps 1–6 there. The instructions below are for local work.

1. Follow [step 1a](DEPLOYMENT.md#1-check-out-the-recorded-revision-and-test-it) for an approved tag. For the [v24 fix review](../AUDIT_SCOPE.md#manual-per-holder-candidate), verify `audit-candidate-v24` against the full review commit SHA. Check every dependency revision.
2. Continue through [step 1b](DEPLOYMENT.md#step-1b). It lists every command with its expected output, including code sizes, both test runs, coverage, the deployment preflight and Slither.
3. Stop after Slither. To try a grant on your own machine, use the [Anvil example](#local-anvil-example) below.

For a repeat run, open Docker Desktop and wait for the engine to start. Run each command separately in the checked-out repository. Stop on the first difference from [the step 1b results](DEPLOYMENT.md#step-1b).

```sh
forge fmt --check
forge build --sizes
forge test -vvv
forge test --hardfork amsterdam
forge coverage --report summary --no-match-coverage "(script|test)/"
docker info >/dev/null && bash test/deploy-preflight.sh
slither . --config-file slither.config.json
```

If Docker is unavailable, the preflight will not start. Once Docker is running, repeat the `docker info` line. Wait for `Local creation and preflight checks passed.` before running Slither.

## Reproducible build

- Solidity: `0.8.37+commit.f401782d`
- EVM version: `cancun`
- Optimizer: enabled, 200 runs
- Via IR: disabled
- Metadata bytecode hash: IPFS
- Foundry: `v1.8.4`
- Slither: `0.11.6`

Use the pinned checkout and build checks in [step 1](DEPLOYMENT.md#1-check-out-the-recorded-revision-and-test-it).
To reproduce the production contract coverage report, run the following command.

```sh
forge coverage --report summary --no-match-coverage "(script|test)/"
```

The current unit, fuzz and invariant suites reach 100% line, statement, branch and function
coverage for `src/NewTibetCoin.sol`.

## What CI verifies

Run `test/deploy-preflight.sh` with Foundry, jq, bc and Docker. CI checks that the preflight leaves the nonce and predicted address untouched, then mines a contract creation on each disposable Anvil chain. It verifies the preflight input hash and gas limit, receipt, expected address, deployed code, nonce and closed transfer gate. The test substitutes a public test key for the hardware device, exercises the production signing and publication checks and sends only to loopback. The preflight includes `bash test/deploy-signing.sh`, which checks altered signed fields, changes to gas estimates, fees and balance, nonce drift and device rejection offline. These tests simulate device responses. A physical rehearsal is still required. The network IDs model Sepolia and mainnet on loopback.

Anvil 1.8.4 can underestimate Amsterdam state gas. Its optional total transaction cap is enabled only for Osaka. CI independently replays the signed Amsterdam creation offline with pinned Geth, compares runtime code and checks both the code deposit cost and 15% headroom over receipt gas. The Safe and empty system queues are test stubs. This checks the creation transaction only.

## Check the documentation

When editing these guides, run `python3 .github/scripts/check_doc_links.py` from the repository root with Pandoc installed. Stage new files first so Git tracks them. The [documentation workflow](../.github/workflows/docs.yml) checks local files, screenshots and section links on pushes and pull requests.

## Local Anvil example

> **Local only.** Use a separate Terminal session for these commands. The example sets `ETH_RPC_URL` to a local node and uses test accounts. Close that session when you finish.

Use a fresh local node to rehearse with test accounts. The commands below impersonate a contract address as the Foundation Safe and exercise the real candidate token. The production multisig requires its usual signatures. In one terminal run `anvil --port 18547 --chain-id 31337 --silent`. In another run these commands from the repository root.

```bash
export ETH_RPC_URL=http://127.0.0.1:18547
test "$(cast chain-id)" = 31337 || exit 1
deployer=$(cast rpc eth_accounts | jq -r '.[0]')
holder=$(cast rpc eth_accounts | jq -r '.[1]')
safe=0x0000000000000000000000000000000000001234
cast rpc anvil_setCode "$safe" 0x00
cast rpc anvil_setBalance "$safe" 0x8AC7230489E80000
cast rpc anvil_impersonateAccount "$safe"
creation=$(forge inspect src/NewTibetCoin.sol:NewTibetCoin bytecode)
args=$(cast abi-encode 'args(address)' "$safe")
token=$(cast send --unlocked --from "$deployer" --json --create "${creation}${args#0x}" | jq -er .contractAddress)
safe_call() { cast send --unlocked --from "$safe" --json "$token" "$@"; }
read_token() { cast call "$token" "$@"; }
safe_call 'distributeLocked(address,uint128)' "$holder" "$(cast to-wei 1000)"
grant_id=$(read_token 'grants(address)(uint128,uint16,uint64)' "$holder" | awk 'NR == 3 {print $1}')
test "$grant_id" = 1 || exit 1  # First grant on this fresh deployment only
safe_call 'enableTransfers()'
read_token 'lockedBalanceOf(address)(uint256)' "$holder"     # 1000 TIBET in base units
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 0
safe_call 'setReleasedBps(address,uint64,uint16)' "$holder" "$grant_id" 2500
read_token 'lockedBalanceOf(address)(uint256)' "$holder"     # 750 TIBET
read_token 'spendableBalanceOf(address)(uint256)' "$holder"  # 250 TIBET

# Request, cancel, then request the same dedicated test destination again.
destination=$(cast rpc eth_accounts | jq -r '.[2]')
holder_call() { cast send --unlocked --from "$holder" --json "$token" "$@"; }
holder_call 'requestGrantMove(address)' "$destination"
read_token 'pendingGrantMove(address)(address,uint64)' "$holder"   # destination and request ID 1
holder_call 'cancelGrantMove()'
read_token 'pendingGrantMove(address)(address,uint64)' "$holder"   # zero address and ID 0
holder_call 'requestGrantMove(address)' "$destination"
request_id=$(read_token 'pendingGrantMove(address)(address,uint64)' "$holder" | awk 'NR == 2 {print $1}')
locked=$(read_token 'lockedBalanceOf(address)(uint256)' "$holder" | awk 'NR == 1 {print $1}')
test "$request_id" = 2 && test "$locked" = "$(cast to-wei 750)" || exit 1
safe_call 'moveLockedGrant(address,address,uint64,uint256,uint64)' "$holder" "$destination" "$grant_id" "$locked" "$request_id"
read_token 'balanceOf(address)(uint256)' "$holder"               # 250 TIBET
read_token 'lockedBalanceOf(address)(uint256)' "$destination"   # 750 TIBET
read_token 'grants(address)(uint128,uint16,uint64)' "$destination" # 1000 × 10^18, 2500, 1

# Simulate the month-three instruction. The grant ID stays the same.
safe_call 'setReleasedBps(address,uint64,uint16)' "$destination" "$grant_id" 5000
read_token 'lockedBalanceOf(address)(uint256)' "$destination"    # 500 TIBET
read_token 'spendableBalanceOf(address)(uint256)' "$destination" # 250 TIBET
cast send --unlocked --from "$destination" --json "$token" \
  'returnLockedGrant(uint64,uint256)' "$grant_id" "$(cast to-wei 500)"
read_token 'lockedBalanceOf(address)(uint256)' "$destination"    # zero locked
read_token 'balanceOf(address)(uint256)' "$destination"          # 250 TIBET
```

The move leaves the first 250 TIBET at the original wallet. The next release makes another 250 spendable at the destination. The destination then returns only the remaining 500 to the Safe, ending the grant.

---

[↑ Back to top](#development-setup-and-local-tests) · [Deploy and verify](DEPLOYMENT.md) · [All guides](../README.md)
