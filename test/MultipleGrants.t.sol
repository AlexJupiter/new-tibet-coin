// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

/// @dev A dedicated holder that can request migration. No staking or reward accounting.
contract MigratingHolder {
    address immutable beneficiary;

    constructor(address user) {
        beneficiary = user;
    }

    function migrate(NewTibetCoin token, uint64 grantId, address to) external {
        require(msg.sender == beneficiary);
        token.requestGrantMove(grantId, to);
    }
}

contract MultipleGrantsTest is Test {
    NewTibetCoin token;
    address constant HOLDER = address(0xa11ce);
    address constant DEST = address(0xb0b);
    address constant OTHER = address(0xca401);

    function setUp() public {
        token = new NewTibetCoin(address(this));
    }

    function testIndependentRoundsBeforeAndAfterPartialRelease() public {
        token.distributeLocked(HOLDER, 1000 ether);
        token.enableTransfers();
        token.setReleasedBps(HOLDER, 1, 2500);
        token.distributeLocked(HOLDER, 500 ether);
        assertEq(token.lockedBalanceOf(HOLDER), 1250 ether);
        assertEq(token.spendableBalanceOf(HOLDER), 250 ether);

        token.setReleasedBps(HOLDER, 1, 5000);
        assertEq(token.lockedGrantAmount(1), 500 ether);
        assertEq(token.lockedGrantAmount(2), 500 ether);
        assertEq(token.lockedBalanceOf(HOLDER), 1000 ether);
        assertEq(token.spendableBalanceOf(HOLDER), 500 ether);
        token.setReleasedBps(HOLDER, 2, 1250);
        token.setReleasedBps(HOLDER, 1, 10_000);
        assertEq(token.spendableBalanceOf(HOLDER), 1062.5 ether);
        assertEq(token.lockedBalanceOf(HOLDER), 437.5 ether);
        _assertRetired(1);
        token.setReleasedBps(HOLDER, 2, 10_000);
        _assertRetired(2);
        assertEq(token.lockedBalanceOf(HOLDER), 0);
    }

    function testCancelReleaseAndReturnOnlyClearTheirOwnRequest() public {
        token.distributeLocked(HOLDER, 3);
        token.distributeLocked(HOLDER, 3);
        vm.startPrank(HOLDER);
        token.requestGrantMove(1, DEST);
        token.requestGrantMove(2, OTHER);
        vm.expectEmit(address(token));
        emit NewTibetCoin.PendingGrantMoveCleared(HOLDER, DEST, 1);
        token.cancelGrantMove(1);
        assertEq(token.pendingGrantMove(2), OTHER);
        token.requestGrantMove(1, DEST);
        vm.stopPrank();

        token.enableTransfers();
        token.setReleasedBps(HOLDER, 1, 1); // Rounds to zero newly available units.
        assertEq(token.pendingGrantMove(1), address(0));
        assertEq(token.pendingGrantMove(2), OTHER);
        assertEq(token.lockedBalanceOf(HOLDER), 6);
        vm.startPrank(HOLDER);
        token.requestGrantMove(1, DEST);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.returnLockedGrant(1, 6); // An aggregate return is invalid.
        token.returnLockedGrant(1, 3);
        vm.stopPrank();
        _assertRetired(1);
        assertEq(token.pendingGrantMove(2), OTHER);
        token.moveLockedGrant(HOLDER, OTHER, 2);
        assertEq(token.lockedBalanceOf(OTHER), 3);
        assertEq(token.lockedBalanceOf(HOLDER), 0);
    }

    function testMoveBetweenTwoHoldersWithOtherLiveGrantsAndRequests() public {
        token.distributeLocked(HOLDER, 1000);
        token.distributeLocked(HOLDER, 400);
        token.distributeLocked(DEST, 100);
        token.enableTransfers();
        token.setReleasedBps(HOLDER, 1, 2500);
        vm.startPrank(HOLDER);
        token.delegate(HOLDER);
        token.requestGrantMove(1, DEST);
        token.requestGrantMove(2, OTHER);
        vm.stopPrank();
        vm.startPrank(DEST);
        token.delegate(DEST);
        token.requestGrantMove(3, OTHER);
        vm.stopPrank();

        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(HOLDER, DEST, 2);
        token.moveLockedGrant(HOLDER, DEST, 1);
        assertEq(token.pendingGrantMove(2), OTHER);
        assertEq(token.pendingGrantMove(3), OTHER);
        assertEq(token.lockedBalanceOf(HOLDER), 400);
        assertEq(token.lockedBalanceOf(DEST), 850);
        assertEq(token.getVotes(HOLDER), 650);
        assertEq(token.getVotes(DEST), 850);
        vm.prank(HOLDER);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.requestGrantMove(1, OTHER);
        vm.prank(HOLDER);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.returnLockedGrant(1, 750);
        token.setReleasedBps(DEST, 1, 5000);
        assertEq(token.lockedBalanceOf(DEST), 600);
        assertEq(token.spendableBalanceOf(DEST), 250);
        token.moveLockedGrant(DEST, OTHER, 3);
        token.moveLockedGrant(HOLDER, OTHER, 2);
        assertEq(token.lockedBalanceOf(OTHER), 500);
        assertEq(token.spendableBalanceOf(HOLDER), 250);
        assertEq(token.spendableBalanceOf(DEST), 250);
    }

    function testEqualGrantsCannotShareConsentOrUseRetiredIds() public {
        token.distributeLocked(HOLDER, 50);
        token.distributeLocked(HOLDER, 50);
        vm.prank(HOLDER);
        token.requestGrantMove(1, DEST);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(HOLDER, DEST, 2);
        vm.prank(HOLDER);
        token.returnLockedGrant(1, 50);
        token.distributeLocked(HOLDER, 50);
        vm.prank(HOLDER);
        token.requestGrantMove(3, DEST);
        vm.prank(HOLDER);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.returnLockedGrant(1, 50);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.moveLockedGrant(HOLDER, DEST, 1);
        token.enableTransfers();
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(address(0), 0, 100);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(HOLDER, 1, 100);
        assertEq(token.pendingGrantMove(3), DEST);
        assertEq(token.lockedBalanceOf(HOLDER), 100);
    }

    function testVaultCanMigrateJustOneOfTwoGrantsBeforeListing() public {
        MigratingHolder first = new MigratingHolder(HOLDER);
        MigratingHolder second = new MigratingHolder(HOLDER);
        token.distributeLocked(HOLDER, 10);
        token.distributeLocked(address(first), 20);
        vm.prank(HOLDER);
        token.requestGrantMove(1, address(first));
        token.moveLockedGrant(HOLDER, address(first), 1);
        vm.expectRevert(NewTibetCoin.InvalidMoveRequest.selector);
        token.moveLockedGrant(address(first), address(second), 1);
        vm.prank(HOLDER);
        first.migrate(token, 1, address(second));
        token.moveLockedGrant(address(first), address(second), 1);
        assertEq(token.lockedBalanceOf(address(first)), 20);
        assertEq(token.lockedBalanceOf(address(second)), 10);
        token.enableTransfers();
        token.setReleasedBps(address(second), 1, 5000);
        assertEq(token.spendableBalanceOf(address(second)), 5);
    }

    function testTwoHalfUnitsDoNotCombineIntoOneSpendableUnit() public {
        token.distributeLocked(HOLDER, 1);
        token.distributeLocked(HOLDER, 1);
        token.enableTransfers();
        token.setReleasedBps(HOLDER, 1, 5000);
        token.setReleasedBps(HOLDER, 2, 5000);
        assertEq(token.lockedBalanceOf(HOLDER), 2);
        assertEq(token.spendableBalanceOf(HOLDER), 0);
        token.setReleasedBps(HOLDER, 1, 10_000);
        assertEq(token.lockedBalanceOf(HOLDER), 1);
        assertEq(token.spendableBalanceOf(HOLDER), 1);
    }

    function testFuzzSumOfTwoIndependentlyRoundedLocks(
        uint96 firstSeed,
        uint96 secondSeed,
        uint16 firstBps,
        uint16 secondBps
    ) public {
        uint128 first = uint128(bound(firstSeed, 1, token.INITIAL_SUPPLY() / 2));
        uint128 second = uint128(bound(secondSeed, 1, token.INITIAL_SUPPLY() / 2));
        firstBps = uint16(bound(firstBps, 1, 9999));
        secondBps = uint16(bound(secondBps, 1, 9999));
        token.distributeLocked(HOLDER, first);
        token.distributeLocked(HOLDER, second);
        token.enableTransfers();
        token.setReleasedBps(HOLDER, 2, secondBps);
        token.setReleasedBps(HOLDER, 1, firstBps);
        uint256 a = (uint256(first) * (10_000 - firstBps) + 9999) / 10_000;
        uint256 b = (uint256(second) * (10_000 - secondBps) + 9999) / 10_000;
        assertEq(token.lockedBalanceOf(HOLDER), a + b);
        vm.startPrank(HOLDER);
        token.burn(first + second - a - b);
        vm.expectRevert(NewTibetCoin.LockedBalance.selector);
        token.transfer(DEST, 1);
        token.returnLockedGrant(2, b);
        vm.stopPrank();
        assertEq(token.balanceOf(HOLDER), a);
        assertEq(token.lockedBalanceOf(HOLDER), a);
        assertEq(token.lockedGrantAmount(1), a);
    }

    function _assertRetired(uint64 id) private view {
        (uint128 amount, uint16 bps, address owner) = token.grants(id);
        assertEq(amount, 0);
        assertEq(bps, 0);
        assertEq(owner, address(0));
        assertEq(token.lockedGrantAmount(id), 0);
        assertEq(token.pendingGrantMove(id), address(0));
    }
}
