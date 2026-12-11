// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract LockSchedulesTest is Test {
    NewTibetCoin token;
    address alice = makeAddr("Alice");
    address bob = makeAddr("Bob");
    uint256 constant LISTING = 1801406231; // 2027-01-31 14:37:11 UTC

    function setUp() public {
        token = new NewTibetCoin(address(this));
        vm.warp(LISTING);
    }

    function _assertLockedAt(uint256 timestamp, uint256 expected) private {
        vm.warp(timestamp);
        assertEq(token.lockedBalanceOf(alice), expected);
    }

    function testSchedulePublicationAndActivation() public {
        assertEq(token.scheduleCount(), 2);
        (uint32 delay, uint32 interval, uint16 count) = token.schedules(1);
        assertEq(delay, 0);
        assertEq(interval, 90 days);
        assertEq(count, 4);
        (delay, interval, count) = token.schedules(2);
        assertEq(delay, 365 days);
        assertEq(interval, 90 days);
        assertEq(count, 8);
        vm.expectEmit(address(token));
        emit NewTibetCoin.ScheduleAdded(3, 60 days, 30 days, 6);
        assertEq(token.addSchedule("60", "30", 6), 3);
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
        _assertLockedAt(LISTING + 90 days - 1, 750 ether);
        _assertLockedAt(LISTING + 90 days, 500 ether);
        _assertLockedAt(LISTING + 180 days - 1, 500 ether);
        _assertLockedAt(LISTING + 180 days, 250 ether);
        _assertLockedAt(LISTING + 270 days - 1, 250 ether);
        _assertLockedAt(LISTING + 270 days, 0);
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

    function testAllEightTeamReleases() public {
        uint16[8] memory daysDue = [uint16(365), 455, 545, 635, 725, 815, 905, 995];
        token.distributeLocked(alice, 1001, 2);
        token.enableTransfers();
        for (uint256 i; i < daysDue.length; ++i) {
            uint256 boundary = LISTING + uint256(daysDue[i]) * 1 days;
            _assertLockedAt(boundary - 1, 1001 - 1001 * i / 8);
            _assertLockedAt(boundary, 1001 - 1001 * (i + 1) / 8);
        }
    }

    function testFuzzRoundingAndLateIssuance(uint96 amountSeed) public {
        uint256 amount = bound(uint256(amountSeed), 1, token.INITIAL_SUPPLY());
        token.enableTransfers();
        vm.warp(LISTING + 90 days);
        uint32 id = token.addSchedule("0", "90", 4);
        token.distributeLocked(alice, amount, id);
        assertEq(token.lockedBalanceOf(alice), amount - amount * 2 / 4);
        vm.warp(LISTING + 270 days);
        assertEq(token.spendableBalanceOf(alice), amount);
    }

    function testOneMonthInFiveMinutes() public {
        // Scale a fixed 30-day month to five minutes: each production day is ten seconds.
        uint32 investor = token.addSchedule("0", "0.01041667", 4);
        uint32 team = token.addSchedule("0.04224537", "0.01041667", 8);
        uint32 monthly = token.addSchedule("0.00347222", "0.00347222", 4);
        (uint32 first, uint32 interval, uint16 count) = token.schedules(monthly);
        assertEq(first, 300);
        assertEq(interval, 300);
        assertEq(count, 4);
        address carol = makeAddr("Carol");
        token.distributeLocked(alice, 1000 ether, investor);
        token.distributeLocked(bob, 1000 ether, team);
        token.distributeLocked(carol, 1000 ether, monthly);
        assertEq(token.spendableBalanceOf(alice), 0);
        token.enableTransfers();
        uint256 start = token.transfersEnabledAt();

        assertEq(token.spendableBalanceOf(alice), 250 ether);
        assertEq(token.spendableBalanceOf(bob), 0);
        vm.warp(start + 5 minutes - 1);
        assertEq(token.spendableBalanceOf(carol), 0);
        vm.startPrank(carol);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transfer(address(this), 250 ether);
        vm.warp(start + 5 minutes);
        assertEq(token.spendableBalanceOf(carol), 250 ether);
        assertTrue(token.transfer(address(this), 250 ether));
        vm.stopPrank();

        for (uint256 i = 1; i < 4; ++i) {
            uint256 boundary = start + i * 15 minutes;
            _assertLockedAt(boundary - 1, (4 - i) * 250 ether);
            _assertLockedAt(boundary, (3 - i) * 250 ether);
        }
        for (uint256 i; i < 8; ++i) {
            uint256 boundary = start + 3650 + i * 15 minutes;
            vm.warp(boundary - 1);
            assertEq(token.spendableBalanceOf(bob), i * 125 ether);
            vm.warp(boundary);
            assertEq(token.spendableBalanceOf(bob), (i + 1) * 125 ether);
        }
    }

    function testThirtyDayRoundWithDelayedStartAndLateGrant() public {
        token.enableTransfers();
        uint256 start = LISTING + 60 days; // 1 April 2027, 14:37:11 UTC
        vm.expectEmit(address(token));
        emit NewTibetCoin.ScheduleAdded(3, 60 days, 30 days, 12);
        uint32 id = token.addSchedule("60", "30", 12);
        token.distributeLocked(alice, 1201, id);
        _assertLockedAt(start - 1, 1201);
        vm.warp(start);
        assertEq(token.spendableBalanceOf(alice), 100);
        vm.warp(start + 30 days - 1);
        assertEq(token.spendableBalanceOf(alice), 100);
        vm.warp(start + 30 days);
        token.distributeLocked(bob, 1201, id);
        assertEq(token.lockedBalanceOf(alice), 1001);
        assertEq(token.lockedBalanceOf(bob), 1001);
        _assertLockedAt(start + 330 days - 1, 101);
        _assertLockedAt(start + 330 days, 0);
    }

    function testFour365DayReleasesAcrossLeapDay() public {
        uint32 id = token.addSchedule("365", "365", 4);
        token.distributeLocked(alice, 1000, id);
        token.enableTransfers();
        _assertLockedAt(LISTING + 365 days, 750);
        // The second release is 30 January 2029, one day before the calendar anniversary.
        _assertLockedAt(1864478231 - 1, 750);
        _assertLockedAt(1864478231, 500);
        _assertLockedAt(LISTING + 1460 days, 0);
    }

    function testSingleReleaseWithLateGrantAfterMaturity() public {
        uint32 id = token.addSchedule("0.00070602", "0.00001157", 1);
        token.distributeLocked(alice, 1, id);
        token.enableTransfers();
        _assertLockedAt(LISTING + 60, 1);
        _assertLockedAt(LISTING + 61, 0);
        vm.warp(LISTING + 62);
        token.distributeLocked(bob, 1001, id);
        assertEq(token.spendableBalanceOf(bob), 1001);
    }

    // Six decimal places of a day have enough precision to round-trip every whole second.
    function _decimalDays(uint32 duration) private pure returns (string memory) {
        uint256 millionths = (uint256(duration) * 1_000_000 + 12 hours) / 1 days;
        bytes memory fraction = bytes(vm.toString(1_000_000 + millionths % 1_000_000));
        fraction[0] = ".";
        return string.concat(vm.toString(millionths / 1_000_000), string(fraction));
    }

    function testDecimalDayInputsAndRounding() public {
        uint32 id = token.addSchedule("1.5", "0.00015625", 4); // 13.5 seconds rounds up.
        (uint32 delay, uint32 interval,) = token.schedules(id);
        assertEq(delay, 36 hours);
        assertEq(interval, 14);
        id = token.addSchedule("0.0000", _decimalDays(type(uint32).max), 1);
        (delay, interval,) = token.schedules(id);
        assertEq(delay, 0);
        assertEq(interval, type(uint32).max);
    }

    function testInvalidDecimalDaysCannotPublish() public {
        string[12] memory bad = [
            "",
            ".5",
            "1.",
            "1.2.3",
            "-1",
            "1e2",
            " 2",
            "2,5",
            "0.000001",
            "0.1234567890123456789",
            "49711",
            "1234567890123456789012345"
        ];
        for (uint256 i; i < bad.length; ++i) {
            vm.expectRevert();
            token.addSchedule(bad[i], "1", 1);
            vm.expectRevert();
            token.addSchedule("0", bad[i], 1);
        }
        assertEq(token.scheduleCount(), 2);
    }

    function testFuzzReleaseBoundaries(uint32 delay, uint32 interval, uint16 count, uint16 index)
        public
    {
        interval = uint32(bound(uint256(interval), 1, type(uint32).max));
        count = uint16(bound(uint256(count), 1, type(uint16).max));
        index = uint16(bound(uint256(index), 0, count - 1));
        uint256 amount = 1001;
        token.distributeLocked(
            alice, amount, token.addSchedule(_decimalDays(delay), _decimalDays(interval), count)
        );
        token.enableTransfers();
        uint256 boundary = LISTING + delay + uint256(index) * interval;
        if (boundary > LISTING) _assertLockedAt(boundary - 1, amount - amount * index / count);
        uint256 locked = amount - amount * (uint256(index) + 1) / count;
        _assertLockedAt(boundary, locked);
        _assertLockedAt(boundary + interval - 1, locked);
        _assertLockedAt(LISTING + delay + uint256(count) * interval, 0);
    }

    function testOnlySafeMayIssueAndInputsAreValidated() public {
        vm.startPrank(bob);
        bytes memory unauthorized = abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, bob);
        vm.expectRevert(unauthorized);
        token.addSchedule("1", "1", 1);
        vm.expectRevert(unauthorized);
        token.distributeLocked(alice, 1, 1);
        vm.stopPrank();
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.addSchedule("1", "1", 0);
        vm.expectRevert(NewTibetCoin.InvalidSchedule.selector);
        token.addSchedule("0", "0", 4);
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
        vm.warp(LISTING + 270 days);
        token.distributeLocked(alice, 8, 2);
        (uint32 id, uint256 original) = token.allocations(alice);
        assertEq(id, 2);
        assertEq(original, 8);
        assertEq(token.spendableBalanceOf(alice), 4);
        assertEq(token.lockedBalanceOf(alice), 8);
    }
}
