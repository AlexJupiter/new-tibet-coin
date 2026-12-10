// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract LockSchedulesTest is Test {
    NewTibetCoin token;
    address alice = makeAddr("Alice");
    address bob = makeAddr("Bob");
    uint256 constant LISTING = 1801406231; // 2027-01-31 14:37:11 UTC
    uint256 constant APRIL = 1809095831; // 2027-04-30, same UTC time
    uint256 constant JULY = 1817044631; // 2027-07-31
    uint256 constant OCTOBER = 1824993431; // 2027-10-31

    function setUp() public {
        token = new NewTibetCoin(address(this));
        vm.warp(LISTING);
    }

    function testSchedulePublicationAndActivation() public {
        assertEq(token.scheduleCount(), 2);
        (uint16 start, uint16 count, uint16 offset, uint16 interval) = token.schedules(1);
        assertEq(offset, 0);
        assertEq(interval, 3);
        assertEq(start, 0);
        assertEq(count, 4);
        (start, count, offset, interval) = token.schedules(2);
        assertEq(offset, 0);
        assertEq(interval, 3);
        assertEq(start, 12);
        assertEq(count, 8);
        vm.expectEmit(address(token));
        emit NewTibetCoin.ScheduleAdded(3, 5, 6, 0, 3);
        assertEq(token.addSchedule(5, 6), 3);
        assertEq(token.transfersEnabledAt(), 0);
        token.enableTransfers();
        assertEq(token.transfersEnabledAt(), LISTING);
    }

    function testInvestorFloorOrdinaryPurchasesAndAllSpends() public {
        assertTrue(token.transfer(alice, 100 ether));
        vm.expectEmit(address(token));
        emit NewTibetCoin.AllocationDistributed(alice, 1, 1000 ether);
        token.distributeLocked(alice, 1000 ether, 1);
        assertEq(token.lockedBalanceOf(alice), 1000 ether);
        assertEq(token.spendableBalanceOf(alice), 0);
        assertEq(token.spendableBalanceOf(address(this)), token.balanceOf(address(this)));
        vm.startPrank(alice);
        token.delegate(alice);
        assertTrue(token.approve(bob, type(uint256).max));
        vm.stopPrank();
        token.enableTransfers();
        assertEq(token.spendableBalanceOf(alice), 350 ether);
        vm.prank(alice);
        assertTrue(token.transfer(bob, 250 ether));
        vm.startPrank(bob);
        assertTrue(token.transferFrom(alice, bob, 50 ether));
        token.burnFrom(alice, 25 ether);
        vm.stopPrank();
        vm.prank(alice);
        token.burn(25 ether);
        _assertFloorBlocksAllSpends();
        vm.prank(bob);
        assertTrue(token.transfer(alice, 100 ether));
        assertEq(token.spendableBalanceOf(alice), 100 ether);
        assertEq(token.getVotes(alice), 850 ether);
        vm.warp(APRIL - 1);
        assertEq(token.lockedBalanceOf(alice), 750 ether);
        vm.warp(APRIL);
        assertEq(token.lockedBalanceOf(alice), 500 ether);
        vm.warp(JULY - 1);
        assertEq(token.lockedBalanceOf(alice), 500 ether);
        vm.warp(JULY);
        assertEq(token.lockedBalanceOf(alice), 250 ether);
        vm.warp(OCTOBER);
        assertEq(token.lockedBalanceOf(alice), 0);
    }

    function _assertFloorBlocksAllSpends() private {
        vm.startPrank(alice);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.burn(1);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transfer(bob, 1);
        vm.stopPrank();
        vm.startPrank(bob);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.burnFrom(alice, 1);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transferFrom(alice, bob, 1);
        vm.stopPrank();
        assertEq(token.allowance(alice, bob), type(uint256).max);
    }

    function testAllEightTeamQuarterBoundaries() public {
        uint256[8] memory dates = [
            uint256(1832942231),
            1840718231,
            1848667031,
            1856615831,
            1864564631,
            1872254231,
            1880203031,
            1888151831
        ];
        token.distributeLocked(alice, 1001, 2);
        token.enableTransfers();
        for (uint256 i; i < dates.length; ++i) {
            vm.warp(dates[i] - 1);
            assertEq(token.lockedBalanceOf(alice), 1001 - 1001 * i / 8);
            vm.warp(dates[i]);
            assertEq(token.lockedBalanceOf(alice), 1001 - 1001 * (i + 1) / 8);
        }
    }

    function testFuzzRoundingAndLateIssuance(uint96 amountSeed) public {
        uint256 amount = bound(uint256(amountSeed), 1, token.INITIAL_SUPPLY());
        token.enableTransfers();
        vm.warp(APRIL);
        uint32 id = token.addSchedule(0, 4);
        token.distributeLocked(alice, amount, id);
        assertEq(token.lockedBalanceOf(alice), amount - amount * 2 / 4);
        vm.warp(OCTOBER);
        assertEq(token.spendableBalanceOf(alice), amount);
    }

    function testMonthlyRoundWithDelayedStartAndLateGrant() public {
        token.enableTransfers();
        uint256 start = LISTING + 60 days; // 1 April 2027, 14:37:11 UTC
        vm.expectEmit(address(token));
        emit NewTibetCoin.ScheduleAdded(3, 0, 12, 60, 1);
        uint32 id = token.addSchedule(0, 12, 60, 1);
        token.distributeLocked(alice, 1201, id);
        vm.warp(start - 1);
        assertEq(token.lockedBalanceOf(alice), 1201);
        vm.warp(start);
        assertEq(token.spendableBalanceOf(alice), 100);
        vm.warp(start + 30 days - 1);
        assertEq(token.spendableBalanceOf(alice), 100);
        vm.warp(start + 30 days);
        token.distributeLocked(bob, 1201, id);
        assertEq(token.lockedBalanceOf(alice), 1001);
        assertEq(token.lockedBalanceOf(bob), 1001);
        vm.warp(start + 335 days); // 1 March 2028
        assertEq(token.lockedBalanceOf(alice), 0);
    }

    function testDayOffsetBeforeCalendarCliffAndRestoredMonthEnd() public {
        vm.warp(LISTING - 1 days); // 30 January
        uint32 id = token.addSchedule(1, 3, 1, 1);
        token.distributeLocked(alice, 3, id);
        token.enableTransfers(); // the one-day shift anchors this schedule to 31 January
        vm.warp(LISTING + 28 days - 1);
        assertEq(token.lockedBalanceOf(alice), 3);
        vm.warp(LISTING + 28 days);
        assertEq(token.lockedBalanceOf(alice), 2);
        vm.warp(LISTING + 59 days - 1);
        assertEq(token.lockedBalanceOf(alice), 2);
        vm.warp(LISTING + 59 days);
        assertEq(token.lockedBalanceOf(alice), 1);
        vm.warp(APRIL);
        assertEq(token.lockedBalanceOf(alice), 0);
    }

    function testFuzzLockNeverIncreases(
        uint16 offset,
        uint16 first,
        uint16 cadence,
        uint16 count,
        uint32 t,
        uint32 delta
    ) public {
        cadence = uint16(bound(uint256(cadence), 1, type(uint16).max));
        count = uint16(bound(uint256(count), 1, type(uint16).max));
        uint32 id = token.addSchedule(first, count, offset, cadence);
        token.distributeLocked(alice, 1001, id);
        token.enableTransfers();
        vm.warp(LISTING + uint256(t));
        uint256 before = token.lockedBalanceOf(alice);
        vm.warp(LISTING + uint256(t) + delta);
        assertLe(token.lockedBalanceOf(alice), before);
    }

    function testLeapFebruaryAndCenturyException() public {
        _assertFebruary(1827585431, 1835447831, 1843310231); // Nov 2027 -> Feb 29, May 30
        token = new NewTibetCoin(address(this));
        _assertFebruary(4099732631, 4107508631, 4115371031); // Nov 2099 -> Feb 28, May 30
    }

    function _assertFebruary(uint256 start, uint256 feb, uint256 may) private {
        vm.warp(start);
        token.distributeLocked(alice, 4, 1);
        token.enableTransfers();
        vm.warp(feb - 1);
        assertEq(token.lockedBalanceOf(alice), 3);
        vm.warp(feb);
        assertEq(token.lockedBalanceOf(alice), 2);
        vm.warp(may - 1);
        assertEq(token.lockedBalanceOf(alice), 2);
        vm.warp(may);
        assertEq(token.lockedBalanceOf(alice), 1);
    }

    function testOnlySafeMayIssueAndInputsAreValidated() public {
        vm.startPrank(bob);
        bytes memory unauthorized = abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, bob);
        vm.expectRevert(unauthorized);
        token.addSchedule(1, 1);
        vm.expectRevert(unauthorized);
        token.addSchedule(1, 1, 60, 1);
        vm.expectRevert(unauthorized);
        token.distributeLocked(alice, 1, 1);
        vm.stopPrank();
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.addSchedule(1, 0);
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.addSchedule(0, 4, 0, 0);
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.distributeLocked(alice, 1, 0);
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.distributeLocked(alice, 1, 3);
        vm.expectRevert(NewTibetCoin.InvalidAmount.selector);
        token.distributeLocked(alice, 0, 1);
        address[3] memory invalid = [address(0), address(this), address(token)];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidRecipient.selector);
            token.distributeLocked(invalid[i], 1, 1);
        }
        token.distributeLocked(alice, 1000, 1);
        vm.expectRevert(NewTibetCoin.ActiveAllocation.selector);
        token.distributeLocked(alice, 1, 2);
    }

    function testEvenFoundationAllowanceIsSubjectToTheHoldersLock() public {
        token.distributeLocked(alice, 1000, 1);
        vm.prank(alice);
        assertTrue(token.approve(address(this), 1000));

        vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
        token.transferFrom(alice, bob, 1);
        token.enableTransfers();
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transferFrom(alice, bob, 251);
        assertTrue(token.transferFrom(alice, bob, 250));
        assertEq(token.balanceOf(alice), 750);
        assertEq(token.lockedBalanceOf(alice), 750);
        (uint32 recipientSchedule,) = token.allocations(bob);
        assertEq(recipientSchedule, 0);
    }

    function testNewAllocationAfterMaturityKeepsExistingTokensSpendable() public {
        token.distributeLocked(alice, 4, 1);
        token.enableTransfers();
        vm.warp(OCTOBER);
        token.distributeLocked(alice, 8, 2);
        (uint32 id, uint256 original) = token.allocations(alice);
        assertEq(id, 2);
        assertEq(original, 8);
        assertEq(token.spendableBalanceOf(alice), 4);
        assertEq(token.lockedBalanceOf(alice), 8);
    }
}
