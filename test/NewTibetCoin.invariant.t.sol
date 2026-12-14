// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { StdInvariant } from "forge-std/StdInvariant.sol";
import { Test } from "forge-std/Test.sol";
import { ERC20Burnable } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract TokenActor {
    NewTibetCoin internal immutable TOKEN;

    constructor(NewTibetCoin token_) {
        TOKEN = token_;
    }

    function transferToken(address to, uint256 amount) external {
        require(TOKEN.transfer(to, amount), "transfer failed");
    }

    function approveMove(uint256 amount) external {
        TOKEN.approve(msg.sender, amount);
    }

    function returnGrant() external {
        TOKEN.returnLockedGrant();
    }

    function burnToken(uint256 amount) external {
        ERC20Burnable(address(TOKEN)).burn(amount);
    }
}

contract NewTibetCoinHandler {
    NewTibetCoin public token;
    TokenActor[3] internal actors;

    bool public lockedBalanceReductionObserved;
    bool public releaseObserved;
    mapping(address => uint128) public originalAmount;
    mapping(address => uint16) public expectedBps;

    function initialize(NewTibetCoin token_) external {
        require(address(token) == address(0), "already initialized");
        token = token_;
        actors[0] = new TokenActor(token_);
        actors[1] = new TokenActor(token_);
        actors[2] = new TokenActor(token_);
    }

    function distribute(uint256 actorSeed, uint256 amountSeed) external {
        uint256 balance = token.balanceOf(address(this));
        uint256 amount = _amount(amountSeed, balance);
        require(token.transfer(actorAddress(actorSeed), amount), "distribution failed");
    }

    function burnFromFoundation(uint256 amountSeed) external {
        uint256 balance = token.balanceOf(address(this));
        ERC20Burnable(address(token)).burn(_amount(amountSeed, balance));
    }

    function attemptLockedTransfer(uint256 actorSeed, uint256 recipientSeed, uint256 amountSeed)
        external
    {
        if (token.transfersEnabled()) return;

        TokenActor actor = actors[actorSeed % actors.length];
        uint256 balanceBefore = token.balanceOf(address(actor));

        try actor.transferToken(actorAddress(recipientSeed), _amount(amountSeed, balanceBefore)) {
            if (token.balanceOf(address(actor)) < balanceBefore) {
                lockedBalanceReductionObserved = true;
            }
        } catch { }
    }

    function attemptLockedBurn(uint256 actorSeed, uint256 amountSeed) external {
        if (token.transfersEnabled()) return;

        TokenActor actor = actors[actorSeed % actors.length];
        uint256 balanceBefore = token.balanceOf(address(actor));

        try actor.burnToken(_amount(amountSeed, balanceBefore)) {
            if (token.balanceOf(address(actor)) < balanceBefore) {
                lockedBalanceReductionObserved = true;
            }
        } catch { }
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
        originalAmount[holder] = amount;
        expectedBps[holder] = 0;
    }

    function advanceGrant(uint256 actorSeed, uint16 bpsSeed) external {
        address holder = actorAddress(actorSeed);
        uint16 previous = expectedBps[holder];
        if (!releaseObserved || originalAmount[holder] == 0 || previous == 10_000) return;
        uint16 next = previous + 1 + bpsSeed % (10_000 - previous);
        token.setReleasedBps(holder, next);
        expectedBps[holder] = next;
    }

    function moveGrant(uint256 fromSeed, uint256 toSeed) external {
        TokenActor actor = actors[fromSeed % actors.length];
        address from = address(actor);
        address to = actorAddress(toSeed);
        uint256 locked = token.lockedBalanceOf(from);
        if (locked == 0 || token.lockedBalanceOf(to) != 0) return;

        actor.approveMove(locked);
        token.moveLockedGrant(from, to);
        originalAmount[to] = originalAmount[from];
        expectedBps[to] = expectedBps[from];
        delete originalAmount[from];
        delete expectedBps[from];
    }

    function returnGrant(uint256 actorSeed) external {
        TokenActor actor = actors[actorSeed % actors.length];
        address holder = address(actor);
        if (token.lockedBalanceOf(holder) == 0) return;

        actor.returnGrant();
        delete originalAmount[holder];
        delete expectedBps[holder];
    }

    function transferAfterRelease(uint256 actorSeed, uint256 recipientSeed, uint256 amountSeed)
        external
    {
        if (!token.transfersEnabled()) return;

        uint256 actorIndex = actorSeed % actors.length;
        TokenActor actor = actors[actorIndex];
        uint256 recipientIndex =
            (actorIndex + 1 + (recipientSeed % (actors.length - 1))) % actors.length;
        uint256 balance = token.balanceOf(address(actor));
        actor.transferToken(address(actors[recipientIndex]), _amount(amountSeed, balance));
    }

    function burnAfterRelease(uint256 actorSeed, uint256 amountSeed) external {
        if (!token.transfersEnabled()) return;

        TokenActor actor = actors[actorSeed % actors.length];
        uint256 balance = token.balanceOf(address(actor));
        actor.burnToken(_amount(amountSeed, balance));
    }

    function actorAddress(uint256 seed) public view returns (address) {
        return address(actors[seed % actors.length]);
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

        bytes4[] memory selectors = new bytes4[](11);
        selectors[0] = handler.distribute.selector;
        selectors[1] = handler.burnFromFoundation.selector;
        selectors[2] = handler.attemptLockedTransfer.selector;
        selectors[3] = handler.attemptLockedBurn.selector;
        selectors[4] = handler.enableTransfers.selector;
        selectors[5] = handler.transferAfterRelease.selector;
        selectors[6] = handler.burnAfterRelease.selector;

        selectors[7] = handler.grant.selector;
        selectors[8] = handler.advanceGrant.selector;
        selectors[9] = handler.moveGrant.selector;
        selectors[10] = handler.returnGrant.selector;
        targetContract(address(handler));
        targetSelector(FuzzSelector({ addr: address(handler), selectors: selectors }));
    }

    function invariant_TotalSupplyNeverExceedsInitialSupply() public view {
        assertLe(token.totalSupply(), token.INITIAL_SUPPLY());
    }

    function invariant_OrdinaryDebitsStayBlockedBeforeListing() public view {
        assertFalse(handler.lockedBalanceReductionObserved());
    }

    function invariant_ReleaseNeverReverses() public view {
        if (handler.releaseObserved()) assertTrue(token.transfersEnabled());
    }

    function invariant_GrantProgressAndHolderFloors() public view {
        for (uint256 i; i < 3; ++i) {
            address who = handler.actorAddress(i);
            (uint128 amount, uint16 bps) = token.grants(who);
            assertEq(amount, handler.originalAmount(who));
            assertEq(bps, handler.expectedBps(who));
            uint256 balance = token.balanceOf(who);
            uint256 floor = (uint256(amount) * (10_000 - bps) + 9999) / 10_000;
            assertGe(balance, floor);
            assertEq(token.lockedBalanceOf(who), floor);
            assertEq(token.spendableBalanceOf(who), handler.releaseObserved() ? balance - floor : 0);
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
