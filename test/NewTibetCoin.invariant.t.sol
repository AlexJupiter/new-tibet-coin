// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { StdInvariant } from "forge-std/StdInvariant.sol";
import { Test } from "forge-std/Test.sol";
import { CommonBase } from "forge-std/Base.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract NewTibetCoinHandler is CommonBase {
    NewTibetCoin public token;
    address[3] internal actors;
    bytes32 constant PERMIT_TYPEHASH = keccak256(
        "Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"
    );

    bool public incorrectDebit;
    bool public releaseObserved;

    // Independent per-ID model. Only the test enumerates grants to recompute holder totals.
    struct ModelGrant {
        address holder;
        uint128 amount;
        uint16 bps;
        address requested;
    }

    uint64 public lastId;
    mapping(uint64 => ModelGrant) public model;
    mapping(address => uint256) public expectedAllowance;

    function initialize(NewTibetCoin token_) external {
        require(address(token) == address(0), "already initialized");
        token = token_;
        token.delegate(address(this));
        for (uint256 i; i < actors.length; ++i) {
            // Local signers let permit and ordinary debits exercise the same grant wallets.
            actors[i] = vm.addr(i + 1);
            vm.prank(actors[i]);
            token.delegate(actors[i]);
        }
    }

    function distribute(uint256 actorSeed, uint256 amountSeed) external {
        uint256 balance = token.balanceOf(address(this));
        uint256 amount = _amount(amountSeed, balance);
        require(token.transfer(actorAddress(actorSeed), amount), "distribution failed");
    }

    function burnFromFoundation(uint256 amountSeed) external {
        uint256 balance = token.balanceOf(address(this));
        token.burn(_amount(amountSeed, balance));
    }

    function delegate(uint256 actorSeed, uint256 delegateSeed) external {
        address to = actorAddress(delegateSeed);
        vm.prank(actorAddress(actorSeed));
        token.delegate(to);
    }

    function approve(uint256 actorSeed, uint256 amountSeed) external {
        address owner = actorAddress(actorSeed);
        uint256 amount = _amount(amountSeed, token.balanceOf(owner));
        vm.prank(owner);
        token.approve(address(this), amount);
        expectedAllowance[owner] = amount;
    }

    function permit(uint256 actorSeed, uint256 amountSeed) external {
        address owner = actorAddress(actorSeed);
        uint256 amount = _amount(amountSeed, token.balanceOf(owner));
        uint256 deadline = block.timestamp + 1 days;
        bytes32 hash = keccak256(
            abi.encode(PERMIT_TYPEHASH, owner, address(this), amount, token.nonces(owner), deadline)
        );
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), hash));
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(actorSeed % actors.length + 1, digest);
        token.permit(owner, address(this), amount, deadline, v, r, s);
        expectedAllowance[owner] = amount;
    }

    // Drive all four debit paths before and after listing. Expected denials stay inside this handler.
    function debit(uint256 actorSeed, uint256 amountSeed, uint8 pathSeed) external {
        uint256 i = actorSeed % actors.length;
        address from = actors[i];
        address to = actors[(i + 1) % actors.length];
        uint256 amount = _amount(amountSeed, token.balanceOf(from));
        uint8 path = pathSeed % 4;
        bool allowed = releaseObserved && amount <= token.spendableBalanceOf(from)
            && (path < 2 || amount <= expectedAllowance[from]);

        bytes memory payload;
        if (path == 0) payload = abi.encodeCall(token.transfer, (to, amount));
        else if (path == 1) payload = abi.encodeCall(token.burn, (amount));
        else if (path == 2) payload = abi.encodeCall(token.transferFrom, (from, to, amount));
        else payload = abi.encodeCall(token.burnFrom, (from, amount));

        if (path < 2) vm.prank(from);
        (bool success, bytes memory result) = address(token).call(payload);
        if (success != allowed) incorrectDebit = true;
        if (success && (path == 0 || path == 2) && !abi.decode(result, (bool))) {
            incorrectDebit = true;
        }
        if (allowed && path >= 2) expectedAllowance[from] -= amount;
    }

    function enableTransfers() external {
        if (token.transfersEnabled()) return;
        token.enableTransfers();
        releaseObserved = true;
    }

    function grant(uint256 actorSeed, uint256 amountSeed) external {
        address holder = actorAddress(actorSeed);
        uint128 amount = uint128(_amount(amountSeed, token.balanceOf(address(this))));
        if (amount == 0) return;
        token.distributeLocked(holder, amount);
        model[++lastId] = ModelGrant(holder, amount, 0, address(0));
    }

    function _id(uint256 seed) private view returns (uint64) {
        return lastId == 0 ? 0 : uint64(seed % lastId + 1);
    }

    function advanceGrant(uint256 seed, uint16 bpsSeed) external {
        uint64 id = _id(seed);
        ModelGrant storage g = model[id];
        if (!releaseObserved || g.amount == 0) return;
        uint16 next = bpsSeed % 4 == 0 ? 10_000 : g.bps + 1 + bpsSeed % (10_000 - g.bps);
        token.setReleasedBps(g.holder, id, next);
        if (next == 10_000) {
            delete model[id];
        } else {
            g.bps = next;
            delete g.requested;
        }
    }

    function requestMove(uint256 seed, uint256 toSeed) external {
        uint64 id = _id(seed);
        ModelGrant storage g = model[id];
        address to = actorAddress(toSeed);
        if (g.amount == 0 || g.holder == to) return;
        vm.prank(g.holder);
        token.requestGrantMove(id, to);
        g.requested = to;
    }

    function cancelMove(uint256 seed) external {
        uint64 id = _id(seed);
        ModelGrant storage g = model[id];
        if (g.requested == address(0)) return;
        vm.prank(g.holder);
        token.cancelGrantMove(id);
        delete g.requested;
    }

    function moveGrant(uint256 seed) external {
        uint64 id = _id(seed);
        ModelGrant storage g = model[id];
        if (g.requested == address(0)) return;
        token.moveLockedGrant(g.holder, g.requested, id);
        g.holder = g.requested;
        delete g.requested;
    }

    function returnGrant(uint256 seed) external {
        uint64 id = _id(seed);
        ModelGrant storage g = model[id];
        if (g.amount == 0) return;
        uint256 locked = (uint256(g.amount) * (10_000 - g.bps) + 9999) / 10_000;
        vm.prank(g.holder);
        token.returnLockedGrant(id, locked);
        delete model[id];
    }

    function actorAddress(uint256 seed) public view returns (address) {
        return actors[seed % actors.length];
    }

    function _amount(uint256 seed, uint256 maximum) internal pure returns (uint256) {
        return maximum == type(uint256).max ? seed : seed % (maximum + 1);
    }
}

contract NewTibetCoinInvariantTest is StdInvariant, Test {
    NewTibetCoin internal token;
    NewTibetCoinHandler internal handler;

    function setUp() public {
        handler = new NewTibetCoinHandler();
        token = new NewTibetCoin(address(handler));
        handler.initialize(token);

        bytes4[] memory selectors = new bytes4[](13);
        selectors[0] = handler.distribute.selector;
        selectors[1] = handler.burnFromFoundation.selector;
        selectors[2] = handler.approve.selector;
        selectors[3] = handler.permit.selector;
        selectors[4] = handler.enableTransfers.selector;
        selectors[5] = handler.debit.selector;
        selectors[6] = handler.delegate.selector;
        selectors[7] = handler.grant.selector;
        selectors[8] = handler.advanceGrant.selector;
        selectors[9] = handler.requestMove.selector;
        selectors[10] = handler.cancelMove.selector;
        selectors[11] = handler.moveGrant.selector;
        selectors[12] = handler.returnGrant.selector;
        targetContract(address(handler));
        targetSelector(FuzzSelector({ addr: address(handler), selectors: selectors }));
    }

    function invariant_TotalSupplyNeverExceedsInitialSupply() public view {
        assertLe(token.totalSupply(), token.INITIAL_SUPPLY());
    }

    function invariant_OrdinaryDebitsRespectListingAndLocks() public view {
        assertFalse(handler.incorrectDebit());
    }

    function invariant_ReleaseNeverReverses() public view {
        if (handler.releaseObserved()) assertTrue(token.transfersEnabled());
    }

    function invariant_GrantProgressAndHolderFloors() public view {
        uint256[3] memory floors;
        address[3] memory actors;
        for (uint256 i; i < 3; ++i) {
            actors[i] = handler.actorAddress(i);
        }
        uint64 last = handler.lastId();
        for (uint64 id = 1; id <= last; ++id) {
            (address owner, uint128 amount, uint16 bps, address request) = handler.model(id);
            (uint128 actual, uint16 progress, address holder) = token.grants(id);
            assertEq(holder, owner);
            assertEq(actual, amount);
            assertEq(progress, bps);
            assertEq(token.pendingGrantMove(id), request);
            uint256 locked = (uint256(amount) * (10_000 - bps) + 9999) / 10_000;
            assertEq(token.lockedGrantAmount(id), locked);
            if (request != address(0)) assertGt(locked, 0);
            for (uint256 i; i < 3; ++i) {
                if (actors[i] == owner) floors[i] += locked;
            }
        }
        assertEq(token.lockedBalanceOf(address(handler)), 0);
        for (uint256 i; i < 3; ++i) {
            address who = actors[i];
            uint256 balance = token.balanceOf(who);
            assertEq(token.allowance(who, address(handler)), handler.expectedAllowance(who));
            assertGe(balance, floors[i]);
            assertEq(token.lockedBalanceOf(who), floors[i]);
            assertEq(
                token.spendableBalanceOf(who), handler.releaseObserved() ? balance - floors[i] : 0
            );
        }
    }

    function invariant_VotesFollowEveryDelegatedBalance() public view {
        // Every address in this model delegates. The treasury always delegates to itself.
        assertEq(token.getVotes(address(handler)), token.balanceOf(address(handler)));
        for (uint256 i; i < 3; ++i) {
            address delegatee = handler.actorAddress(i);
            uint256 expected;
            for (uint256 j; j < 3; ++j) {
                address holder = handler.actorAddress(j);
                if (token.delegates(holder) == delegatee) expected += token.balanceOf(holder);
            }
            assertEq(token.getVotes(delegatee), expected);
        }
    }

    function invariant_AllSupplyIsAccountedFor() public view {
        uint256 accounted = token.balanceOf(address(handler));
        accounted += token.balanceOf(handler.actorAddress(0));
        accounted += token.balanceOf(handler.actorAddress(1));
        accounted += token.balanceOf(handler.actorAddress(2));
        assertEq(accounted, token.totalSupply());
    }
}
