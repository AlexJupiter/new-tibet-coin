const { test } = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const page = fs.readFileSync(path.join(__dirname, "../web/move-locked-funds/wallet.js"), "utf8");

const holder = "0x" + "11".repeat(20);
const token = "0x" + "22".repeat(20);
const custodian = "0x" + "33".repeat(20);
const encode = (n) => BigInt(n).toString(16).padStart(64, "0");

async function walletPage({ chain = "0xaa36a7", deployments = { "0xaa36a7": token } } = {}) {
  const elements = {};
  const get = (id) => elements[id] ??= {};
  const txs = [];
  let pending = 0n;
  const provider = {
    async request({ method, params }) {
      if (method === "eth_accounts" || method === "eth_requestAccounts") return [holder];
      if (method === "eth_chainId") return chain;
      if (method === "eth_blockNumber") return "0x10";
      if (method === "eth_getTransactionReceipt") return { status: "0x1" };
      const [tx] = params;
      assert.equal(tx.to, token);
      const selector = tx.data.slice(0, 10);
      if (method === "eth_call") {
        if (selector === "0x52a9039c") return "0x" + encode(1) + encode(1000n * 10n ** 18n);
        if (selector === "0x59355736") return "0x" + encode(750n * 10n ** 18n);
        if (selector === "0x749719b4") return "0x" + encode(pending ? custodian : 0) + encode(pending);
        if (selector === "0x9e745a9e") return "0x" + encode(0) + encode(4);
        return "0x";
      }
      assert.equal(method, "eth_sendTransaction");
      assert.equal(tx.chainId, chain);
      assert.equal(tx.from, holder);
      assert.equal(tx.value, "0x0");
      txs.push(tx.data);
      pending = selector === "0x676ee190" ? 1n : 0n;
      return "0x" + "ab".repeat(32);
    },
  };
  await vm.runInNewContext(page, {
    document: { getElementById: get, querySelectorAll: () => [] },
    window: { ethereum: provider },
    fetch: async () => ({ ok: true, json: async () => deployments }),
  });
  return { get, txs };
}

test("holder requests and cancels exactly one custody move", async () => {
  const { get, txs } = await walletPage();
  assert.equal(get("locked").textContent, "750 TIBET");
  assert.equal(get("request").hidden, false);
  get("destination").value = custodian;
  await get("request").onsubmit({ preventDefault() {} });
  assert.equal(get("pending").hidden, false);
  assert.equal(get("requested").textContent, custodian);
  assert.equal(get("nonce").textContent, "1");
  await get("cancel").onclick();
  assert.equal(get("pending").hidden, true);
  assert.deepEqual(txs, ["0x676ee190" + encode(custodian), "0x5c63f346" + encode(1)]);
});

test("unknown deployments and unsupported networks cannot sign", async () => {
  for (const options of [{ deployments: {} }, { chain: "0x89" }]) {
    const { get, txs } = await walletPage(options);
    assert.equal(get("wallet").hidden, true);
    assert.ok(get("status").textContent);
    await get("request").onsubmit({ preventDefault() {} });
    assert.equal(txs.length, 0);
  }
});
