"""Compare RC20 and this checkout using signed, offline transactions on chain 31337."""

import json
import shutil
import subprocess
import tempfile
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RC20 = "debb3ae09dc0dbcffedd094cfa39c426ad904799"
SOURCE = "src/NewTibetCoin.sol"
GETH = ("ethereum/client-go:alltools-v1.17.8@sha256:"
        "17440ca5ca99471286df20c351b8e62c8a478a6ecd32eebcb07c43df1697148c")
UNIT = 10**18
PAIR = ("Issue both grants", "Four investor releases", "Eight team releases")


def run(*args, cwd=ROOT, data=None):
    return subprocess.check_output(args, cwd=cwd, input=data, text=True).strip()


def build(source):
    # Same paths, submodules, remappings, compiler and optimization for both.
    with tempfile.TemporaryDirectory() as work:
        root = Path(work)
        for name in ("foundry.toml", "remappings.txt"):
            shutil.copy(ROOT / name, root)
        shutil.copytree(ROOT / "lib", root / "lib", ignore=shutil.ignore_patterns(".git"))
        (root / "src").mkdir()
        (root / SOURCE).write_text(source)
        run("forge", "build", "--offline", "--quiet", SOURCE, cwd=root)
        artifact = json.loads((root / "out/NewTibetCoin.sol/NewTibetCoin.json").read_text())
        return tuple(artifact[k]["object"] for k in ("bytecode", "deployedBytecode"))


def fixture(code, multi, gas):
    # Public, disposable test scalars. No RPC or wallet configuration is used.
    keys = {run("cast", "wallet", "address", "--private-key", f"0x{i:064x}"): f"0x{i:064x}"
            for i in range(1, 6)}
    deployer, safe, ordinary, holder, dest = keys
    token = run("cast", "compute-address", deployer, "--nonce", "0").split()[-1]
    existing, fresh = (f"0x{i:040x}" for i in (101, 102))
    nonce = defaultdict(int)
    labels, txs = [], []

    def add(sender, label, method, *args):
        call = ([token, method, *map(str, args)] if method else
                ["--create", code + safe[2:].lower().zfill(64)])
        raw = run("cast", "mktx", "--chain", "31337", "--gas-price", "2",
                  "--priority-gas-price", "1", "--gas-limit", str(gas if not method else 1_500_000),
                  "--nonce", str(nonce[sender]), "--value", "0", "--private-key",
                  keys[sender], *call)
        tx = json.loads(run("cast", "decode-transaction", raw, "--json"))["data"]
        tx = json.loads(tx) if isinstance(tx, str) else tx
        assert tx.pop("signer").lower() == sender.lower()
        nonce[sender] += 1
        labels.append(label)
        txs.append(tx)

    send = "transfer(address,uint256)"
    grant = "distributeLocked(address,uint128)"
    release = "setReleasedBps(address,uint64,uint16)"
    move = "moveLockedGrant(address,address,uint64)"
    request = ("requestGrantMove(uint64,address)", 1, dest) if multi else (
        "requestGrantMove(address)", dest)
    add(deployer, "Deploy", None)
    add(safe, None, send, ordinary, 1000 * UNIT)
    add(safe, None, send, existing, 10 * UNIT)
    add(safe, "Issue first", grant, holder, 1000 * UNIT)

    # Compare one beneficiary receiving two rounds. RC20 needs two fresh wallets.
    # Both test addresses have 20 non-zero bytes for identical calldata pricing.
    investor = "0x" + "11" * 20
    team = investor if multi else "0x" + "22" * 20
    add(safe, PAIR[0], grant, investor, 1000 * UNIT)  # ID 2
    add(safe, PAIR[0], grant, team, 500 * UNIT)       # ID 3
    add(safe, "Open transfers", "enableTransfers()")
    add(safe, "Release 25%", release, holder, 1, 2500)
    add(ordinary, "Transfer to existing", send, existing, UNIT)
    add(ordinary, "Transfer to fresh", send, fresh, UNIT)
    add(holder, "Transfer with one grant", send, existing, UNIT)
    add(holder, "Request", *request)
    add(holder, "Cancel", *(["cancelGrantMove(uint64)", 1] if multi else ["cancelGrantMove()"]))
    add(holder, None, *request)
    add(safe, "Move 750 to empty", move, holder, dest, 1)
    add(safe, "Raise to 50%", release, dest, 1, 5000)
    for bps in range(2500, 10_001, 2500):
        add(safe, PAIR[1], release, investor, 2, bps)
    for bps in range(1250, 10_001, 1250):
        add(safe, PAIR[2], release, team, 3, bps)

    if multi:
        add(dest, "Return 500", "returnLockedGrant(uint64,uint256)", 1, 500 * UNIT)
        add(safe, None, grant, holder, 1000 * UNIT)  # ID 4
        add(safe, "Add overlapping grant", grant, holder, 500 * UNIT)
        add(holder, "Transfer with two grants", send, existing, UNIT)
        for _ in range(62):
            add(safe, None, grant, holder, UNIT)
        add(holder, "Transfer with 64 grants", send, existing, UNIT)
        add(safe, "Release one of 64", release, holder, 4, 2500)
        add(safe, None, grant, dest, 100 * UNIT)
        add(holder, None, "requestGrantMove(uint64,address)", 4, dest)
        add(safe, "Move to existing grant holder", move, holder, dest, 4)
    else:
        add(dest, "Return 500", "returnLockedGrant(uint256)", 500 * UNIT)

    alloc = {addr: {"balance": hex(10**20)} for addr in keys}
    # A delegated test signer satisfies the token's code check and calls it directly.
    # This isolates token costs from Safe validation, signature and batching overhead.
    alloc[safe]["code"] = "0xef0100" + f"{0x1234:040x}"
    for addr in ("0000000000000000000000000000000000001234",
                 "00000961ef480eb55e80d19ad83579a64c007002",
                 "0000bbddc7ce488642fb579f8b00f3a590007251",
                 "0000bff46984e3725691fa540a8c7589300d8282",
                 "000064d678505ad48f8ccb093bc65613800e8282"):
        alloc["0x" + addr] = {"balance": "0x0", "code": "0x00"}
    env = dict(currentCoinbase="0x" + "0"*40, currentGasLimit=hex(100_000_000),
               currentNumber="0x1", currentTimestamp="0x69a00000", currentRandom="0x1",
               currentBaseFee="0x1", currentExcessBlobGas="0x0", slotNumber="0x1",
               withdrawals=[], parentBeaconBlockRoot="0x" + "0"*64)
    return labels, dict(alloc=alloc, env=env, txs=txs), token


def replay(code, runtime, multi, fork):
    gas = 25_000_000 if fork == "Amsterdam" else 5_000_000
    labels, block, token = fixture(code, multi, gas)
    out = json.loads(run("docker", "run", "--rm", "-i", "--network", "none",
                         "--entrypoint", "evm", GETH, "t8n", "--state.fork", fork,
                         "--state.chainid", "31337", "--state.reward", "-1",
                         "--input.alloc", "stdin", "--input.env", "stdin", "--input.txs", "stdin",
                         "--output.alloc", "stdout", "--output.result", "stdout",
                         data=json.dumps(block)))
    result = out["result"]
    if result.get("rejected"):
        raise RuntimeError(result["rejected"][:2])
    receipts = result["receipts"]
    assert len(receipts) == len(labels)
    deployed = next(v["code"] for addr, v in out["alloc"].items()
                    if addr.lower().removeprefix("0x") == token.lower()[2:])
    assert len(deployed) == len(runtime)
    costs = {}
    for i, (receipt, label) in enumerate(zip(receipts, labels)):
        assert int(receipt["status"], 16) == 1, (fork, i, label)
        if label:
            costs[label] = costs.get(label, 0) + int(receipt["gasUsed"], 16)
    costs["Pair total (14 calls)"] = sum(costs[k] for k in PAIR)
    if multi:
        samples = [costs[f"Transfer with {n}"] for n in ("one grant", "two grants", "64 grants")]
        assert len(set(samples)) == 1, samples
    return costs


if __name__ == "__main__":
    base = build(run("git", "show", f"{RC20}:{SOURCE}") + "\n")
    branch = build((ROOT / SOURCE).read_text())
    for name, pair in [("RC20", base), ("Multiple grants", branch)]:
        print(name, "initcode / runtime bytes:", *[len(bytes.fromhex(s[2:])) for s in pair], flush=True)
    for fork in ("Osaka", "Amsterdam"):
        before = replay(*base, False, fork)
        after = replay(*branch, True, fork)
        print(f"| {fork} | RC20 | Multiple grants | Delta |")
        print("| --- | ---: | ---: | ---: |")
        for label, amount in after.items():
            old = before.get(label)
            delta = f"{amount-old:+,}" if old else "—"
            print(f"| {label} | {format(old, ',') if old else '—'} | {amount:,} | {delta} |")
