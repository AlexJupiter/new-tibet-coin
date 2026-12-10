// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { stdStorage, StdStorage } from "forge-std/StdStorage.sol";
import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract ManualRoundsTest is Test {
    using stdStorage for StdStorage;
    NewTibetCoin token;
    address constant ALICE = address(0xa11ce);
    address constant BOB = address(0xb0b);

    function setUp() public {
        token = new NewTibetCoin(address(this));
    }

    function testListingAndInvestorReconciliation() public {
        token.distributeLocked(ALICE, 1000 ether, 1);
        vm.prank(ALICE);
        token.delegate(ALICE);
        assertEq(token.balanceOf(ALICE), 1000 ether);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        assertEq(token.spendableBalanceOf(address(this)), token.balanceOf(address(this)));
        assertEq(token.getVotes(ALICE), 1000 ether);
        vm.warp(1_800_000_000);
        vm.expectEmit(address(token));
        emit NewTibetCoin.TransfersEnabled();
        vm.expectEmit(address(token));
        emit NewTibetCoin.InstalmentReleased(1, 0, 1);
        token.enableTransfers();
        assertEq(token.transfersEnabledAt(), block.timestamp);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 250 ether));
        assertTrue(token.transfer(ALICE, 100 ether));
        assertEq(token.balanceOf(ALICE), 850 ether);
        assertEq(token.lockedBalanceOf(ALICE), 750 ether);
        assertEq(token.spendableBalanceOf(ALICE), 100 ether);
        uint32 checkpoints = token.numCheckpoints(ALICE);
        vm.roll(block.number + 1);
        vm.recordLogs();
        token.releaseInstalment(1, 2);
        assertEq(vm.getRecordedLogs().length, 1);
        assertEq(token.numCheckpoints(ALICE), checkpoints);
        assertEq(token.getVotes(ALICE), 850 ether);
        assertEq(token.totalSupply(), token.INITIAL_SUPPLY());
        assertEq(token.balanceOf(ALICE), 850 ether);
        assertEq(token.lockedBalanceOf(ALICE), 500 ether);
        assertEq(token.spendableBalanceOf(ALICE), 350 ether);
    }

    function testClockCannotReleaseButFoundationCanSignEarlyOrCatchUp() public {
        token.distributeLocked(ALICE, 80, 2);
        token.distributeLocked(BOB, 40, 1);
        token.distributeLocked(address(42), 16, 2);
        token.enableTransfers();
        uint256 listed = vm.snapshotState();
        vm.warp(block.timestamp + 4 * 365 days);
        assertEq(token.lockedBalanceOf(ALICE), 80);
        assertEq(token.lockedBalanceOf(BOB), 30);
        assertTrue(vm.revertToState(listed)); // Separate scenario: an early team signature.
        vm.warp(block.timestamp + 1);
        token.releaseInstalment(2, 1);
        assertEq(token.lockedBalanceOf(ALICE), 70);
        assertEq(token.lockedBalanceOf(address(42)), 14);
        vm.warp(block.timestamp + 4 * 365 days);
        token.releaseInstalment(2, 2);
        token.releaseInstalment(2, 3);
        assertEq(token.lockedBalanceOf(ALICE), 50);
        assertEq(token.lockedBalanceOf(BOB), 30);
    }

    function testOnlySafeMayManageRoundsAndAllocate() public {
        bytes memory denied = abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, ALICE);
        vm.startPrank(ALICE);
        vm.expectRevert(denied);
        token.addRound(4);
        vm.expectRevert(denied);
        token.distributeLocked(BOB, 17, 1);
        vm.expectRevert(denied);
        token.releaseInstalment(1, 1);
        vm.stopPrank();
        vm.expectRevert(NewTibetCoin.InvalidInstalment.selector);
        token.addRound(0);
        assertEq(token.roundCount(), 2);
        vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
        token.releaseInstalment(1, 1);
        token.enableTransfers();
        vm.prank(ALICE);
        vm.expectRevert(denied);
        token.releaseInstalment(1, 2);
        _rejectRelease(0, 0);
        _rejectRelease(99, 1);
        _rejectRelease(1, 0);
        _rejectRelease(1, 1);
        _rejectRelease(1, 3);
        token.releaseInstalment(1, 2);
        _rejectRelease(1, 2);
        token.releaseInstalment(1, 3);
        token.releaseInstalment(1, 4);
        _rejectRelease(1, 5);
        (uint16 total, uint16 progress) = token.rounds(1);
        assertEq(total, 4);
        assertEq(progress, 4);
    }

    function _rejectRelease(uint32 id, uint16 target) private {
        vm.expectRevert(NewTibetCoin.InvalidInstalment.selector);
        token.releaseInstalment(id, target);
    }

    function testRoundingLateGrantsAndWalletReuse() public {
        vm.expectEmit(address(token));
        emit NewTibetCoin.RoundAdded(3, 12);
        uint32 id = token.addRound(12);
        token.distributeLocked(ALICE, 1, id);
        token.enableTransfers();
        for (uint16 i = 1; i <= 5; ++i) {
            token.releaseInstalment(id, i);
        }
        vm.expectEmit(address(token));
        emit NewTibetCoin.AllocationDistributed(BOB, id, 13);
        token.distributeLocked(BOB, 13, id);
        assertEq(token.spendableBalanceOf(BOB), 5);
        for (uint16 i = 6; i <= 11; ++i) {
            token.releaseInstalment(id, i);
        }
        assertEq(token.lockedBalanceOf(ALICE), 1);
        assertEq(token.lockedBalanceOf(BOB), 2);
        token.releaseInstalment(id, 12);
        assertEq(token.spendableBalanceOf(ALICE), 1);
        assertEq(token.spendableBalanceOf(BOB), 13);
        token.distributeLocked(address(42), 19, id);
        assertEq(token.spendableBalanceOf(address(42)), 19);
        uint32 later = token.addRound(1);
        token.distributeLocked(ALICE, 9, later);
        assertEq(token.lockedBalanceOf(ALICE), 9);
        assertEq(token.spendableBalanceOf(ALICE), 1);
    }

    function testLargestRoundReleasesAllDust() public {
        uint16 maximum = type(uint16).max;
        uint32 id = token.addRound(maximum);
        token.distributeLocked(ALICE, 1, id);
        token.enableTransfers();
        // Seed the penultimate state; use the real release path for the uint16 limit.
        stdstore.enable_packed_slots()
            .target(address(token))
            .sig("rounds(uint32)")
            .with_key(uint256(id))
            .depth(1)
            .checked_write(uint256(maximum - 1));
        assertEq(token.lockedBalanceOf(ALICE), 1);
        token.releaseInstalment(id, maximum);
        assertEq(token.lockedBalanceOf(ALICE), 0);
        _rejectRelease(id, maximum);
    }

    function testAllocationRejectionsAreAtomic() public {
        address[3] memory invalid = [address(0), address(this), address(token)];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidAllocation.selector);
            token.distributeLocked(invalid[i], 1, 1);
        }
        vm.expectRevert(NewTibetCoin.InvalidAllocation.selector);
        token.distributeLocked(ALICE, 0, 1);
        vm.expectRevert(NewTibetCoin.InvalidRound.selector);
        token.distributeLocked(ALICE, 1, 0);
        vm.expectRevert();
        token.distributeLocked(ALICE, type(uint256).max, 1);
        (uint32 id, uint224 amount) = token.allocations(ALICE);
        assertEq(id, 0);
        assertEq(amount, 0);
        assertEq(token.balanceOf(address(this)), token.INITIAL_SUPPLY());
        assertTrue(token.transfer(ALICE, 100));
        token.distributeLocked(ALICE, 8, 2);
        vm.expectRevert(NewTibetCoin.InvalidAllocation.selector);
        token.distributeLocked(ALICE, 99, 1);
        (id, amount) = token.allocations(ALICE);
        assertEq(id, 2);
        assertEq(amount, 8);
        assertEq(token.balanceOf(ALICE), 108);
        token.enableTransfers();
        assertEq(token.spendableBalanceOf(ALICE), 100);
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
            token.distributeLocked(who, 100, 1);
            vm.prank(who);
            token.approve(address(this), 100);
            vm.expectRevert(NewTibetCoin.LockedBalance.selector);
            _debit(i, who, 26);
            assertEq(token.balanceOf(who), 100);
            assertEq(token.allowance(who, address(this)), 100);
            _debit(i, who, 25);
            assertEq(token.balanceOf(who), 75);
            assertEq(token.spendableBalanceOf(who), 0);
        }
        assertEq(token.totalSupply(), token.INITIAL_SUPPLY() - 50);
    }

    function _debit(uint160 path, address who, uint256 amount) private {
        if (path <= 2) vm.prank(who);
        if (path == 1) token.transfer(BOB, amount);
        else if (path == 2) token.burn(amount);
        else if (path == 3) token.transferFrom(who, BOB, amount);
        else token.burnFrom(who, amount);
    }
}
