// Fixed-width ABI for this page. The signing wallet submits only a request or cancellation.
const selector = {
  allocation: "0x52a9039c", locked: "0x59355736", pending: "0x749719b4",
  request: "0x676ee190", cancel: "0x5c63f346", terms: "0x9e745a9e",
};
const zero = "0x" + "0".repeat(40);
const addressPattern = /^0x[0-9a-fA-F]{40}$/;
const el = (id) => document.getElementById(id);
const word = (hex) => hex.slice(2).padStart(64, "0");
const provider = window.ethereum;
const networks = { "0x1": "Ethereum mainnet", "0xaa36a7": "Sepolia" };
let session = null;
let revision = 0;
let transactionPending = false;
let deployments;

function rpc(method, params = []) {
  return provider.request({ method, params });
}

function call(token, data, block) {
  return rpc("eth_call", [{ to: token, data }, block]);
}

function words(result, count) {
  if (!new RegExp("^0x[0-9a-fA-F]{" + (64 * count) + "}$").test(result)) {
    throw Error("The token returned an unexpected response. Check the deployment and refresh.");
  }
  return result.slice(2).match(/.{64}/g);
}

function amount(baseUnits) {
  const scale = 10n ** 18n;
  const fraction = (baseUnits % scale).toString().padStart(18, "0").replace(/0+$/, "");
  return (baseUnits / scale).toLocaleString("en") + (fraction ? "." + fraction : "") + " TIBET";
}

function setBusy(busy) {
  for (const button of document.querySelectorAll("button")) button.disabled = busy;
}

async function refresh(connect = false) {
  const ticket = ++revision;
  session = null;
  transactionPending = false;
  el("wallet").hidden = true;
  el("request").hidden = true;
  el("pending").hidden = true;
  el("connect").hidden = false;
  setBusy(true);
  try {
    if (!provider) throw Error("Open this page in a browser with an Ethereum wallet.");
    const accounts = await rpc(connect ? "eth_requestAccounts" : "eth_accounts");
    if (!accounts.length) {
      if (ticket === revision) el("status").textContent = "";
      return;
    }
    const holder = accounts[0];
    const chain = await rpc("eth_chainId");
    deployments ??= await fetch("./deployments.json", { cache: "no-store" }).then((response) => {
      if (!response.ok) throw Error("Could not load the Foundation deployment list.");
      return response.json();
    });
    const token = deployments[chain];
    if (!networks[chain]) throw Error("Select Ethereum mainnet or Sepolia in your wallet.");
    if (!addressPattern.test(token) || token.toLowerCase() === zero) {
      throw Error("The Foundation has not published a custody-enabled deployment for " + networks[chain] + ".");
    }
    const block = await rpc("eth_blockNumber");
    const argument = word(holder);
    const [allocation, balance, pending] = await Promise.all([
      call(token, selector.allocation + argument, block),
      call(token, selector.locked + argument, block),
      call(token, selector.pending + argument, block),
    ]);
    const [id] = words(allocation, 2);
    const locked = BigInt("0x" + words(balance, 1)[0]);
    const [destinationWord, nonce] = words(pending, 2);
    const destination = "0x" + destinationWord.slice(-40);
    let schedule = "No allocation";
    if (BigInt("0x" + id)) {
      const [first, count] = words(await call(token, selector.terms + id, block), 2);
      schedule = "#" + BigInt("0x" + id) + " · " + BigInt("0x" + count) +
        " quarterly instalments, first at month " + BigInt("0x" + first);
    }
    if (ticket !== revision) return;
    session = { ticket, holder, token, chain, destination, nonce };
    el("network").textContent = networks[chain];
    el("holder").textContent = holder;
    el("token").textContent = token;
    el("schedule").textContent = schedule;
    el("locked").textContent = amount(locked);
    el("wallet").hidden = false;
    el("connect").hidden = true;
    el("pending").hidden = destination === zero;
    el("requested").textContent = destination;
    el("nonce").textContent = BigInt("0x" + nonce).toString();
    el("request").hidden = destination !== zero || locked === 0n;
    el("status").textContent = "";
  } catch (error) {
    if (ticket === revision) el("status").textContent = error.message;
  } finally {
    if (ticket === revision) setBusy(false);
  }
}

async function submit(cancel) {
  const snapshot = session;
  if (!snapshot || transactionPending) return;
  const { holder, chain, token, nonce, ticket } = snapshot;
  transactionPending = true;
  setBusy(true);
  try {
    let data;
    if (cancel) {
      data = selector.cancel + nonce;
    } else {
      const destination = el("destination").value.trim();
      if (!addressPattern.test(destination)) throw Error("Enter a 42-character Ethereum address.");
      if ([zero, holder, token].some((address) => address.toLowerCase() === destination.toLowerCase())) {
        throw Error("Choose a different custodian or affiliate address.");
      }
      data = selector.request + word(destination);
    }
    const tx = { from: holder, to: token, value: "0x0", data };
    await rpc("eth_call", [tx, "latest"]);
    const [activeChain, accounts] = await Promise.all([rpc("eth_chainId"), rpc("eth_accounts")]);
    if (ticket !== revision || chain !== activeChain || accounts[0]?.toLowerCase() !== holder.toLowerCase()) {
      throw Error("Your wallet changed. Refresh before signing.");
    }
    const hash = await rpc("eth_sendTransaction", [{ ...tx, chainId: chain }]);
    if (ticket !== revision) return;
    el("status").textContent = "Submitted " + hash + ". Waiting for confirmation.";
    for (let attempt = 0; attempt < 60; attempt++) {
      if (ticket !== revision) return;
      const receipt = await rpc("eth_getTransactionReceipt", [hash]);
      if (receipt) {
        if (receipt.status !== "0x1") throw Error("The transaction reverted. Refresh to see the current request.");
        await refresh();
        if (session?.holder === holder && session.chain === chain) {
          el("status").textContent = (cancel ? "Cancellation confirmed. " : "Request confirmed. ") + hash;
        }
        return;
      }
      await new Promise((resolve) => setTimeout(resolve, 2000));
    }
    if (ticket === revision) el("status").textContent = "Awaiting confirmation. Refresh to check transaction " + hash;
  } catch (error) {
    if (ticket === revision) el("status").textContent = error.message;
  } finally {
    if (ticket === revision) {
      transactionPending = false;
      setBusy(false);
    }
  }
}

el("connect").onclick = () => refresh(true);
el("refresh").onclick = () => refresh();
el("cancel").onclick = () => submit(true);
el("request").onsubmit = (event) => {
  event.preventDefault();
  return submit(false);
};
provider?.on?.("accountsChanged", () => refresh());
provider?.on?.("chainChanged", () => refresh());
refresh();
