// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { IERC20Errors } from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import { Test } from "forge-std/Test.sol";
import { Vm } from "forge-std/Vm.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

// Test recipient with an outgoing transfer path, not a staking implementation.
contract MockGrantVault {
    function withdraw(NewTibetCoin token, uint256 amount) external {
        require(token.transfer(msg.sender, amount));
    }
}

contract ManualGrantsTest is Test {
    NewTibetCoin token;
    address constant ALICE = address(0xa11ce);
    address constant BOB = address(0xb0b);

    function setUp() public {
        token = new NewTibetCoin(address(this));
    }

    function testListingPurchasesVotingAndPerHolderRelease() public {
        vm.expectEmit(address(token));
        emit NewTibetCoin.GrantDistributed(ALICE, 1, 1000 ether);
        token.distributeLocked(ALICE, 1000 ether);
        token.distributeLocked(BOB, 1000 ether);
        vm.prank(ALICE);
        token.delegate(ALICE);
        assertEq(token.getVotes(ALICE), 1000 ether);
        assertEq(token.lockedBalanceOf(ALICE), 1000 ether);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        assertEq(token.spendableBalanceOf(address(this)), token.balanceOf(address(this)));

        token.enableTransfers();
        assertEq(token.spendableBalanceOf(ALICE), 0);
        token.setReleasedBps(ALICE, 1, 2500);
        assertEq(token.spendableBalanceOf(ALICE), 250 ether);
        assertEq(token.spendableBalanceOf(BOB), 0);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 250 ether));
        assertTrue(token.transfer(ALICE, 100 ether));
        assertEq(token.spendableBalanceOf(ALICE), 100 ether);
        vm.warp(block.timestamp + 4 * 365 days);
        assertEq(token.lockedBalanceOf(ALICE), 750 ether);
        vm.expectEmit(address(token));
        emit NewTibetCoin.ReleaseUpdated(ALICE, 1, 5000);
        token.setReleasedBps(ALICE, 1, 5000);
        assertEq(token.spendableBalanceOf(ALICE), 350 ether);
        assertEq(token.getVotes(ALICE), 850 ether);
        assertEq(token.balanceOf(ALICE), 850 ether);
        assertEq(token.lockedBalanceOf(BOB), 1000 ether);
        assertEq(token.spendableBalanceOf(BOB), 250 ether);
        token.setReleasedBps(BOB, 2, 1250);
        assertEq(token.spendableBalanceOf(BOB), 375 ether);
    }

    function testOnlySafeMayIssueOrIncreaseAGrant() public {
        bytes memory denied = abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, ALICE);
        vm.prank(ALICE);
        vm.expectRevert(denied);
        token.distributeLocked(BOB, 10);
        token.distributeLocked(BOB, 10);
        vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
        token.setReleasedBps(BOB, 1, 1);
        token.enableTransfers();
        vm.prank(ALICE);
        vm.expectRevert(denied);
        token.setReleasedBps(BOB, 1, 1);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1, 1000);
        token.setReleasedBps(BOB, 1, 9000);
        uint16[3] memory invalid = [uint16(8999), 9000, 10001];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
            token.setReleasedBps(BOB, 1, invalid[i]);
        }
    }

    function testInvalidDistributionIsAtomicAndCannotLockExistingTokens() public {
        address[3] memory invalid = [address(0), address(this), address(token)];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
            token.distributeLocked(invalid[i], 1);
        }
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.distributeLocked(ALICE, 0);
        vm.expectRevert();
        token.distributeLocked(ALICE, type(uint128).max);
        (uint128 original,,) = token.grants(1);
        assertEq(original, 0);
        assertEq(token.balanceOf(ALICE), 0);
        assertTrue(token.transfer(ALICE, 100));
        token.distributeLocked(ALICE, 8);
        token.enableTransfers();
        token.distributeLocked(ALICE, 1);
        assertEq(token.spendableBalanceOf(ALICE), 100);
        token.setReleasedBps(ALICE, 1, 10000);
        token.distributeLocked(ALICE, 50);
        assertEq(token.spendableBalanceOf(ALICE), 108);
        assertEq(token.lockedBalanceOf(ALICE), 51);
    }

    function testQueuedReleaseCannotAffectReissuedGrant() public {
        token.distributeLocked(ALICE, 100 ether);
        token.enableTransfers();
        uint64 first = 1;
        vm.prank(ALICE);
        token.returnLockedGrant(1, 100 ether);

        token.distributeLocked(ALICE, 5000 ether);
        uint64 second = first + 1;
        vm.prank(ALICE);
        token.requestGrantMove(second, BOB);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, first, 10_000);
        assertEq(token.lockedBalanceOf(ALICE), 5000 ether);
        assertEq(token.pendingGrantMove(second), BOB);
        token.setReleasedBps(ALICE, second, 2500);
        assertEq(token.lockedBalanceOf(ALICE), 3750 ether);
    }

    function testQueuedMoveCannotAffectReissuedGrantWithSameDestination() public {
        token.distributeLocked(ALICE, 100 ether);
        vm.startPrank(ALICE);
        token.requestGrantMove(1, BOB);
        token.returnLockedGrant(1, 100 ether);
        vm.stopPrank();

        // Same source, destination and amount. Only the ID distinguishes the new grant.
        token.distributeLocked(ALICE, 100 ether);
        vm.prank(ALICE);
        token.requestGrantMove(2, BOB);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.moveLockedGrant(ALICE, BOB, 1);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.moveLockedGrant(ALICE, BOB, 0);
        assertEq(token.pendingGrantMove(2), BOB);
        assertEq(token.lockedBalanceOf(ALICE), 100 ether);
        assertEq(token.balanceOf(BOB), 0);

        vm.expectEmit(address(token));
        emit NewTibetCoin.LockedGrantMoved(ALICE, BOB, 2, 100 ether);
        token.moveLockedGrant(ALICE, BOB, 2);
        assertEq(token.pendingGrantMove(2), address(0));
        (,, address movedHolder) = token.grants(2);
        assertEq(movedHolder, BOB);

        token.enableTransfers();
        token.setReleasedBps(BOB, 2, 2500);
        vm.expectEmit(address(token));
        emit NewTibetCoin.LockedGrantReturned(BOB, 2, 75 ether);
        vm.prank(BOB);
        token.returnLockedGrant(2, 75 ether);
        assertEq(token.balanceOf(BOB), 25 ether);
        assertEq(token.lockedBalanceOf(BOB), 0);
    }

    function testMovedIdFollowsGrantAndOldWalletCanReceiveIdenticalGrant() public {
        token.distributeLocked(ALICE, 100);
        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        token.moveLockedGrant(ALICE, BOB, 1);
        (,, address holder) = token.grants(1);
        assertEq(holder, BOB);
        token.distributeLocked(ALICE, 100);
        token.enableTransfers();

        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1, 10_000);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(BOB, 2, 10_000);
        token.setReleasedBps(BOB, 1, 5000);
        token.setReleasedBps(ALICE, 2, 2500);
        assertEq(token.lockedBalanceOf(BOB), 50);
        assertEq(token.lockedBalanceOf(ALICE), 75);
    }

    function testFullReleaseAndRedistributionRejectOldAndZeroIds() public {
        token.enableTransfers();
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 0, 10_000);
        token.distributeLocked(ALICE, 100);
        token.setReleasedBps(ALICE, 1, 10_000);
        token.distributeLocked(ALICE, 100);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 0, 10_000);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1, 10_000);
        assertEq(token.spendableBalanceOf(ALICE), 100);
        token.setReleasedBps(ALICE, 2, 10_000);
        assertEq(token.spendableBalanceOf(ALICE), 200);
    }

    function testFuzzRoundingAndFullRelease(uint128 amountSeed, uint16 bpsSeed) public {
        uint128 amount = uint128(bound(amountSeed, 1, token.INITIAL_SUPPLY()));
        uint16 bps = uint16(bound(bpsSeed, 1, 9999));
        token.enableTransfers();
        token.distributeLocked(ALICE, amount);
        token.setReleasedBps(ALICE, 1, bps);
        uint256 floor = (uint256(amount) * (10000 - bps) + 9999) / 10000;
        assertEq(token.lockedBalanceOf(ALICE), floor);
        token.setReleasedBps(ALICE, 1, 10000);
        assertEq(token.spendableBalanceOf(ALICE), amount);
    }

    function testMoveLockedGrantBeforeListing() public {
        uint128 amount = 1_000_000 ether;
        token.distributeLocked(ALICE, amount);
        vm.prank(ALICE);
        token.delegate(ALICE);
        vm.prank(BOB);
        token.delegate(BOB);
        vm.expectEmit(address(token));
        emit NewTibetCoin.GrantMoveRequested(ALICE, BOB, 1, amount);
        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        assertEq(token.pendingGrantMove(1), BOB);
        assertEq(token.allowance(ALICE, address(this)), 0);
        assertEq(token.balanceOf(ALICE), amount);
        assertEq(token.getVotes(ALICE), amount);

        vm.expectEmit(address(token));
        emit NewTibetCoin.LockedGrantMoved(ALICE, BOB, 1, amount);
        token.moveLockedGrant(ALICE, BOB, 1);

        assertFalse(token.transfersEnabled());
        assertEq(token.pendingGrantMove(1), address(0));
        assertEq(token.allowance(ALICE, address(this)), 0);
        assertEq(token.balanceOf(ALICE), 0);
        assertEq(token.lockedBalanceOf(ALICE), 0);
        assertEq(token.getVotes(ALICE), 0);
        assertEq(token.balanceOf(BOB), amount);
        assertEq(token.lockedBalanceOf(BOB), amount);
        assertEq(token.getVotes(BOB), amount);
        assertEq(token.balanceOf(address(this)), token.INITIAL_SUPPLY() - amount);
        assertEq(token.totalSupply(), token.INITIAL_SUPPLY());

        vm.prank(BOB);
        vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
        token.transfer(ALICE, 1);
        token.enableTransfers();
        assertEq(token.spendableBalanceOf(BOB), 0);
        token.setReleasedBps(BOB, 1, 2500);
        assertEq(token.spendableBalanceOf(BOB), 250_000 ether);
    }

    function testMovePartiallyReleasedGrantToContractAfterListing() public {
        MockGrantVault vault = new MockGrantVault();
        token.distributeLocked(ALICE, 1000 ether);
        token.enableTransfers();
        token.setReleasedBps(ALICE, 1, 2500);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 150 ether));
        assertTrue(token.transfer(ALICE, 30 ether));
        assertTrue(token.transfer(address(vault), 10 ether));

        vm.prank(ALICE);
        token.requestGrantMove(1, address(vault));
        assertEq(token.allowance(ALICE, address(this)), 0);
        bytes memory denied = abi.encodeWithSelector(
            IERC20Errors.ERC20InsufficientAllowance.selector, address(this), 0, 1
        );
        vm.expectRevert(denied);
        token.transferFrom(ALICE, BOB, 1);
        vm.expectRevert(denied);
        token.burnFrom(ALICE, 1);
        token.moveLockedGrant(ALICE, address(vault), 1);

        (uint128 original, uint16 bps, address holder) = token.grants(1);
        assertEq(holder, address(vault));
        assertEq(original, 1000 ether);
        assertEq(bps, 2500);
        assertEq(token.balanceOf(ALICE), 130 ether);
        assertEq(token.spendableBalanceOf(ALICE), 130 ether);
        assertEq(token.allowance(ALICE, address(this)), 0);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1, 5000);
        assertEq(token.lockedBalanceOf(address(vault)), 750 ether);
        assertEq(token.spendableBalanceOf(address(vault)), 10 ether);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        vault.withdraw(token, 10 ether + 1);

        token.setReleasedBps(address(vault), 1, 5000);
        vault.withdraw(token, 260 ether);
        assertEq(token.balanceOf(address(vault)), 500 ether);
        assertEq(token.lockedBalanceOf(address(vault)), 500 ether);
    }

    function testOnlySafeCanAcceptAndOnlyForRequestedDestination() public {
        address carol = address(0xca401);
        token.distributeLocked(ALICE, 100);
        vm.prank(ALICE);
        token.approve(address(this), 100);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, BOB, 1);

        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        vm.expectRevert(abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, BOB));
        vm.prank(BOB);
        token.moveLockedGrant(ALICE, BOB, 1);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, carol, 1);

        vm.prank(ALICE);
        token.requestGrantMove(1, carol);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, BOB, 1);
        token.moveLockedGrant(ALICE, carol, 1);
        assertEq(token.allowance(ALICE, address(this)), 100);
        assertEq(token.pendingGrantMove(1), address(0));
        assertEq(token.lockedBalanceOf(carol), 100);
        token.distributeLocked(ALICE, 100);
        token.enableTransfers();
        token.setReleasedBps(carol, 1, 10_000);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, carol, 2);
    }

    function testOnlyHolderCanCancelPendingMove() public {
        token.distributeLocked(ALICE, 100);
        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        vm.prank(BOB);
        token.cancelGrantMove(1);
        assertEq(token.pendingGrantMove(1), BOB);

        vm.expectEmit(address(token));
        emit NewTibetCoin.PendingGrantMoveCleared(ALICE, BOB, 1);
        vm.prank(ALICE);
        token.cancelGrantMove(1);
        assertEq(token.pendingGrantMove(1), address(0));
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, BOB, 1);
        assertEq(token.lockedBalanceOf(ALICE), 100);
    }

    function testEveryReleaseClearsRequestEvenWhenAmountRoundsToSameValue() public {
        token.distributeLocked(ALICE, 100);
        token.enableTransfers();
        uint16[3] memory targets = [uint16(1), 2500, 10_000];
        for (uint256 i; i < targets.length; ++i) {
            vm.prank(ALICE);
            token.requestGrantMove(1, BOB);
            token.setReleasedBps(ALICE, 1, targets[i]);
            assertEq(token.pendingGrantMove(1), address(0));
            if (targets[i] == 10_000) token.distributeLocked(ALICE, 100);
            uint64 grantId = targets[i] == 10_000 ? 2 : 1;
            vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
            token.moveLockedGrant(ALICE, BOB, grantId);
        }
    }

    function testMoveRechecksDestinationAndRequiresLiveGrant() public {
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        token.distributeLocked(ALICE, 100);
        vm.prank(ALICE);
        token.requestGrantMove(1, BOB);
        token.distributeLocked(BOB, 50);
        address[4] memory invalid = [address(0), address(this), address(token), ALICE];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
            vm.prank(ALICE);
            token.requestGrantMove(1, invalid[i]);
            vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
            token.moveLockedGrant(ALICE, invalid[i], 1);
        }
        assertEq(token.pendingGrantMove(1), BOB);
        assertEq(token.balanceOf(ALICE), 100);
        assertEq(token.lockedBalanceOf(BOB), 50);

        token.moveLockedGrant(ALICE, BOB, 1);
        assertEq(token.lockedBalanceOf(BOB), 150);
        token.enableTransfers();
        token.setReleasedBps(BOB, 2, 10_000);
        assertEq(token.lockedBalanceOf(BOB), 100);
        assertEq(token.spendableBalanceOf(BOB), 50);
        token.setReleasedBps(BOB, 1, 10_000);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.moveLockedGrant(BOB, ALICE, 1);
    }

    function testReturnBeforeListingGoesOnlyToSafeAndCanBeRedistributed() public {
        uint128 amount = 1_000_000 ether;
        token.distributeLocked(ALICE, amount);
        assertTrue(token.transfer(ALICE, 12 ether));
        vm.prank(ALICE);
        token.delegate(ALICE);

        vm.expectEmit(address(token));
        emit NewTibetCoin.LockedGrantReturned(ALICE, 1, amount);
        vm.prank(ALICE);
        token.returnLockedGrant(1, amount);

        assertFalse(token.transfersEnabled());
        assertEq(token.balanceOf(ALICE), 12 ether);
        assertEq(token.getVotes(ALICE), 12 ether);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        assertEq(token.lockedBalanceOf(ALICE), 0);
        assertEq(token.lockedBalanceOf(address(this)), 0);
        assertEq(token.balanceOf(address(this)), token.INITIAL_SUPPLY() - 12 ether);
        assertEq(token.totalSupply(), token.INITIAL_SUPPLY());
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        vm.prank(ALICE);
        token.returnLockedGrant(1, amount);

        token.distributeLocked(BOB, amount);
        token.enableTransfers();
        assertEq(token.spendableBalanceOf(ALICE), 12 ether);
        assertEq(token.lockedBalanceOf(BOB), amount);
        assertEq(token.spendableBalanceOf(BOB), 0);
    }

    function testReturnAfterListingKeepsReleasedTokensAndPurchases() public {
        token.distributeLocked(ALICE, 1000 ether);
        token.enableTransfers();
        token.setReleasedBps(ALICE, 1, 2500);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 100 ether));
        assertTrue(token.transfer(ALICE, 10 ether));
        uint256 treasury = token.balanceOf(address(this));

        vm.startPrank(ALICE);
        token.approve(address(this), 750 ether);
        token.requestGrantMove(1, BOB);
        token.returnLockedGrant(1, 750 ether);
        vm.stopPrank();
        assertEq(token.pendingGrantMove(1), address(0));
        assertEq(token.allowance(ALICE, address(this)), 750 ether);

        (uint128 original, uint16 bps,) = token.grants(1);
        assertEq(original, 0);
        assertEq(bps, 0);
        assertEq(token.balanceOf(ALICE), 160 ether);
        assertEq(token.spendableBalanceOf(ALICE), 160 ether);
        assertEq(token.spendableBalanceOf(address(this)), treasury + 750 ether);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1, 5000);
        token.distributeLocked(ALICE, 750 ether);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(ALICE, BOB, 2);
        assertEq(token.lockedBalanceOf(ALICE), 750 ether);
        assertEq(token.spendableBalanceOf(ALICE), 160 ether);
    }

    function testReturnRejectsZeroPartialAndStaleAmounts() public {
        token.distributeLocked(ALICE, 100);
        token.enableTransfers();
        token.setReleasedBps(ALICE, 1, 2500);
        vm.startPrank(ALICE);
        token.requestGrantMove(1, BOB);
        uint256[3] memory invalid = [uint256(0), 74, 100];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
            token.returnLockedGrant(1, invalid[i]);
        }
        vm.stopPrank();
        assertEq(token.lockedBalanceOf(ALICE), 75);
        assertEq(token.balanceOf(ALICE), 100);
        assertEq(token.pendingGrantMove(1), BOB);
    }

    function testReturnRequiresCallersOwnOutstandingLock() public {
        token.distributeLocked(ALICE, 100);
        vm.prank(ALICE);
        token.approve(address(this), 100);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.returnLockedGrant(1, 100);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.moveLockedGrant(ALICE, address(this), 1);
        assertEq(token.lockedBalanceOf(ALICE), 100);

        token.enableTransfers();
        token.setReleasedBps(ALICE, 1, 10_000);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        vm.prank(ALICE);
        token.returnLockedGrant(1, 0);
        assertEq(token.balanceOf(ALICE), 100);
    }

    function testListingOnlyOpensGeneralTransfers() public {
        assertTrue(token.transfer(ALICE, 7));
        token.distributeLocked(ALICE, 13);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        vm.recordLogs();
        token.enableTransfers();
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(logs.length, 1);
        assertEq(logs[0].topics[0], keccak256("TransfersEnabled()"));
        (uint128 original, uint16 bps,) = token.grants(1);
        assertEq(original, 13);
        assertEq(bps, 0);
        assertEq(token.lockedBalanceOf(ALICE), 13);
        assertEq(token.spendableBalanceOf(ALICE), 7);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 7));
        vm.prank(ALICE);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transfer(BOB, 1);
    }

    function testAllZeroValueDebitsRemainDisabledBeforeListing() public {
        for (uint160 path = 1; path <= 4; ++path) {
            vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
            _debit(path, ALICE, 0);
        }
    }

    function testEveryDebitRespectsTheFloorEvenForTheSafeAsSpender() public {
        token.enableTransfers();
        for (uint160 i = 1; i <= 4; ++i) {
            address who = address(0x100 + i);
            token.distributeLocked(who, 100);
            token.distributeLocked(who, 60);
            token.setReleasedBps(who, uint64(i * 2 - 1), 2500);
            token.setReleasedBps(who, uint64(i * 2), 5000);
            assertEq(token.lockedBalanceOf(who), 105);
            vm.prank(who);
            token.approve(address(this), 160);
            vm.expectRevert(NewTibetCoin.LockedBalance.selector);
            _debit(i, who, 56);
            assertEq(token.balanceOf(who), 160);
            assertEq(token.allowance(who, address(this)), 160);
            _debit(i, who, 55);
            assertEq(token.balanceOf(who), 105);
            assertEq(token.spendableBalanceOf(who), 0);
        }
        assertEq(token.totalSupply(), token.INITIAL_SUPPLY() - 110);
    }

    function _debit(uint160 path, address who, uint256 amount) private {
        if (path <= 2) vm.prank(who);
        if (path == 1) token.transfer(BOB, amount);
        else if (path == 2) token.burn(amount);
        else if (path == 3) token.transferFrom(who, BOB, amount);
        else token.burnFrom(who, amount);
    }
}
