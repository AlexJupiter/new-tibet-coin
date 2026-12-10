// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract ManualGrantsTest is Test {
    NewTibetCoin token;
    address constant ALICE = address(0xa11ce);
    address constant BOB = address(0xb0b);

    function setUp() public {
        token = new NewTibetCoin(address(this));
    }

    function testListingPurchasesVotingAndPerHolderRelease() public {
        vm.expectEmit(address(token));
        emit NewTibetCoin.GrantDistributed(ALICE, 1000 ether, 2500);
        token.distributeLocked(ALICE, 1000 ether, 2500);
        token.distributeLocked(BOB, 1000 ether, 0);
        vm.prank(ALICE);
        token.delegate(ALICE);
        assertEq(token.getVotes(ALICE), 1000 ether);
        assertEq(token.lockedBalanceOf(ALICE), 1000 ether);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        assertEq(token.spendableBalanceOf(address(this)), token.balanceOf(address(this)));

        token.enableTransfers();
        assertEq(token.spendableBalanceOf(ALICE), 250 ether);
        assertEq(token.spendableBalanceOf(BOB), 0);
        vm.prank(ALICE);
        assertTrue(token.transfer(BOB, 250 ether));
        assertTrue(token.transfer(ALICE, 100 ether));
        assertEq(token.spendableBalanceOf(ALICE), 100 ether);
        vm.warp(block.timestamp + 4 * 365 days);
        assertEq(token.lockedBalanceOf(ALICE), 750 ether);
        vm.expectEmit(address(token));
        emit NewTibetCoin.ReleaseUpdated(ALICE, 5000);
        token.setReleasedBps(ALICE, 5000);
        assertEq(token.spendableBalanceOf(ALICE), 350 ether);
        assertEq(token.getVotes(ALICE), 850 ether);
        assertEq(token.balanceOf(ALICE), 850 ether);
        assertEq(token.lockedBalanceOf(BOB), 1000 ether);
        assertEq(token.spendableBalanceOf(BOB), 250 ether);
        token.setReleasedBps(BOB, 1250);
        assertEq(token.spendableBalanceOf(BOB), 375 ether);
    }

    function testOnlySafeMayIssueOrIncreaseAGrant() public {
        bytes memory denied = abi.encodeWithSelector(NewTibetCoin.Unauthorized.selector, ALICE);
        vm.prank(ALICE);
        vm.expectRevert(denied);
        token.distributeLocked(BOB, 10, 0);
        token.distributeLocked(BOB, 10, 0);
        vm.expectRevert(NewTibetCoin.TransfersDisabled.selector);
        token.setReleasedBps(BOB, 1);
        token.enableTransfers();
        vm.prank(ALICE);
        vm.expectRevert(denied);
        token.setReleasedBps(BOB, 1);
        vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
        token.setReleasedBps(ALICE, 1000);
        token.setReleasedBps(BOB, 9000);
        uint16[3] memory invalid = [uint16(8999), 9000, 10001];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidRelease.selector);
            token.setReleasedBps(BOB, invalid[i]);
        }
    }

    function testInvalidDistributionIsAtomicAndCannotLockExistingTokens() public {
        address[3] memory invalid = [address(0), address(this), address(token)];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
            token.distributeLocked(invalid[i], 1, 0);
        }
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.distributeLocked(ALICE, 0, 0);
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.distributeLocked(ALICE, 1, 10001);
        vm.expectRevert();
        token.distributeLocked(ALICE, type(uint128).max, 0);
        (uint128 original,) = token.grants(ALICE);
        assertEq(original, 0);
        assertEq(token.balanceOf(ALICE), 0);
        assertTrue(token.transfer(ALICE, 100));
        token.distributeLocked(ALICE, 8, 0);
        token.enableTransfers();
        vm.expectRevert(NewTibetCoin.InvalidGrant.selector);
        token.distributeLocked(ALICE, 1, 0);
        assertEq(token.spendableBalanceOf(ALICE), 100);
        token.setReleasedBps(ALICE, 10000);
        token.distributeLocked(ALICE, 50, 0);
        assertEq(token.spendableBalanceOf(ALICE), 108);
        assertEq(token.lockedBalanceOf(ALICE), 50);
    }

    function testFuzzRoundingAndFullRelease(uint128 amountSeed, uint16 bpsSeed) public {
        uint128 amount = uint128(bound(amountSeed, 1, token.INITIAL_SUPPLY()));
        uint16 bps = uint16(bound(bpsSeed, 0, 9999));
        token.enableTransfers();
        token.distributeLocked(ALICE, amount, bps);
        uint256 floor = (uint256(amount) * (10000 - bps) + 9999) / 10000;
        assertEq(token.lockedBalanceOf(ALICE), floor);
        token.setReleasedBps(ALICE, 10000);
        assertEq(token.spendableBalanceOf(ALICE), amount);
    }

    function testFullInitialPercentageStillWaitsForListing() public {
        token.distributeLocked(ALICE, 13, 10000);
        assertEq(token.spendableBalanceOf(ALICE), 0);
        assertEq(token.lockedBalanceOf(ALICE), 13);
        token.enableTransfers();
        assertEq(token.spendableBalanceOf(ALICE), 13);
        assertEq(token.lockedBalanceOf(ALICE), 0);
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
            token.distributeLocked(who, 100, 2500);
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
