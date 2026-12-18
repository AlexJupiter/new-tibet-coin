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

    struct Move {
        address from;
        address to;
        uint64 grantId;
        uint256 amount;
        uint64 requestId;
    }

    Move[] internal history;
    bool public invalidMoveAccepted;
    bool public forbiddenDebit;
    bool public releaseObserved;
    uint64 internal lastId;
    mapping(address => uint64) public requestedId;
    mapping(address => uint64) public expectedId;
    mapping(address => uint128) public originalAmount;
    mapping(address => uint16) public expectedBps;
    mapping(address => address) public requested;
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

    // Drive all four debit paths before and after listing. Failed calls roll back the flag.
    function debit(uint256 actorSeed, uint256 amountSeed, uint8 pathSeed) external {
        uint256 i = actorSeed % actors.length;
        address from = actors[i];
        address to = actors[(i + 1) % actors.length];
        uint256 amount = _amount(amountSeed, token.balanceOf(from));
        uint8 path = pathSeed % 4;
        if (!releaseObserved || amount > token.spendableBalanceOf(from)) forbiddenDebit = true;
        if (path < 2) vm.prank(from);
        else if (amount > expectedAllowance[from]) forbiddenDebit = true;
        else expectedAllowance[from] -= amount;
        if (path == 0) require(token.transfer(to, amount));
        else if (path == 1) token.burn(amount);
        else if (path == 2) require(token.transferFrom(from, to, amount));
        else token.burnFrom(from, amount);
    }

    function enableTransfers() external {
        if (token.transfersEnabled()) return;
        token.enableTransfers();
        releaseObserved = true;
    }

    function grant(uint256 actorSeed, uint256 amountSeed) external {
        address holder = actorAddress(actorSeed);
        uint128 amount = uint128(_amount(amountSeed, token.balanceOf(address(this))));
        if (amount == 0 || token.lockedBalanceOf(holder) != 0) return;
        token.distributeLocked(holder, amount);
        expectedId[holder] = ++lastId;
        originalAmount[holder] = amount;
        expectedBps[holder] = 0;
    }

    function advanceGrant(uint256 actorSeed, uint16 bpsSeed) external {
        address holder = actorAddress(actorSeed);
        uint16 previous = expectedBps[holder];
        if (!releaseObserved || originalAmount[holder] == 0 || previous == 10_000) return;
        uint16 next = previous + 1 + bpsSeed % (10_000 - previous);
        token.setReleasedBps(holder, expectedId[holder], next);
        expectedBps[holder] = next;
        delete requested[holder];
        delete requestedId[holder];
    }

    function requestMove(uint256 fromSeed, uint256 toSeed) external {
        address from = actorAddress(fromSeed);
        address to = actorAddress(toSeed);
        if (token.lockedBalanceOf(from) == 0 || token.lockedBalanceOf(to) != 0) return;
        vm.prank(from);
        token.requestGrantMove(to);
        requested[from] = to;
        // The model counts every request, including cancellations and identical replacements.
        uint64 id = uint64(history.length + 1);
        requestedId[from] = id;
        history.push(Move(from, to, expectedId[from], token.lockedBalanceOf(from), id));
    }

    // Replay old Safe calldata across releases, cancellations, moves and wallet reuse.
    // If still live, change exactly one field. Even a successful no-op is a failure.
    function rejectInvalidMove(uint256 index, uint8 field) external {
        if (history.length == 0) return;
        Move memory m = history[index % history.length];
        if (requestedId[m.from] == m.requestId) {
            if (field % 3 == 0) ++m.amount;
            else if (field % 3 == 1) ++m.grantId;
            else --m.requestId;
        }
        // Reverts roll back all token state. Record unexpected success outside the call
        // so the invariant sees it even with fail_on_revert disabled.
        try token.moveLockedGrant(m.from, m.to, m.grantId, m.amount, m.requestId) {
            invalidMoveAccepted = true;
        } catch { }
    }

    function cancelMove(uint256 actorSeed) external {
        address from = actorAddress(actorSeed);
        if (requested[from] == address(0)) return;
        vm.prank(from);
        token.cancelGrantMove();
        delete requested[from];
        delete requestedId[from];
    }

    function moveGrant(uint256 fromSeed) external {
        address from = actorAddress(fromSeed);
        address to = requested[from];
        if (to == address(0) || token.lockedBalanceOf(to) != 0) return;
        token.moveLockedGrant(
            from, to, expectedId[from], token.lockedBalanceOf(from), requestedId[from]
        );
        expectedId[to] = expectedId[from];
        delete expectedId[from];
        originalAmount[to] = originalAmount[from];
        expectedBps[to] = expectedBps[from];
        delete originalAmount[from];
        delete expectedBps[from];
        delete requested[from];
        delete requestedId[from];
    }

    function returnGrant(uint256 actorSeed) external {
        address holder = actorAddress(actorSeed);
        uint256 locked = token.lockedBalanceOf(holder);
        if (locked == 0) return;
        vm.prank(holder);
        token.returnLockedGrant(expectedId[holder], locked);
        delete expectedId[holder];
        delete originalAmount[holder];
        delete expectedBps[holder];
        delete requested[holder];
        delete requestedId[holder];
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

        bytes4[] memory selectors = new bytes4[](14);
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
        selectors[13] = handler.rejectInvalidMove.selector;
        targetContract(address(handler));
        targetSelector(FuzzSelector({ addr: address(handler), selectors: selectors }));
    }

    function invariant_TotalSupplyNeverExceedsInitialSupply() public view {
        assertLe(token.totalSupply(), token.INITIAL_SUPPLY());
    }

    function invariant_OrdinaryDebitsRespectListingAndLocks() public view {
        assertFalse(handler.forbiddenDebit());
    }

    function invariant_ReleaseNeverReverses() public view {
        if (handler.releaseObserved()) assertTrue(token.transfersEnabled());
    }

    function invariant_StaleOrAlteredMovesAlwaysRevert() public view {
        assertFalse(handler.invalidMoveAccepted());
    }

    function invariant_GrantProgressAndHolderFloors() public view {
        for (uint256 i; i < 3; ++i) {
            address who = handler.actorAddress(i);
            (uint128 amount, uint16 bps, uint64 grantId) = token.grants(who);
            assertEq(grantId, handler.expectedId(who));
            (address destination, uint64 requestId) = token.pendingGrantMove(who);
            assertEq(destination, handler.requested(who));
            assertEq(requestId, handler.requestedId(who));
            assertEq(token.allowance(who, address(handler)), handler.expectedAllowance(who));
            assertEq(amount, handler.originalAmount(who));
            assertEq(bps, handler.expectedBps(who));
            uint256 balance = token.balanceOf(who);
            uint256 floor = (uint256(amount) * (10_000 - bps) + 9999) / 10_000;
            assertGe(balance, floor);
            assertEq(token.lockedBalanceOf(who), floor);
            assertEq(token.spendableBalanceOf(who), handler.releaseObserved() ? balance - floor : 0);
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
