// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract GrantGasTest is Test {
    NewTibetCoin token;
    address constant HOLDER = address(0xa11ce);
    address constant EXISTING = address(0xb0b);
    address constant FRESH = address(0xfff);
    uint256 constant LISTING = 1801406231; // 31 January 2027, UTC

    function setUp() public {
        vm.warp(LISTING);
        token = new NewTibetCoin(address(this));
        assertTrue(token.transfer(HOLDER, 1000 ether));
        assertTrue(token.transfer(EXISTING, 10 ether));
        token.enableTransfers();
    }

    function _send(address from, address to) private {
        vm.warp(LISTING + 88 days); // Compare with the automatic candidate at its first quarter.
        vm.prank(from);
        assertTrue(token.transfer(to, 1 ether));
    }

    function testOrdinaryExisting() public {
        _send(HOLDER, EXISTING);
    }

    function testOrdinaryFresh() public {
        _send(HOLDER, FRESH);
    }

    function testAllocationAndInvestorTransfer() public {
        token.distributeLocked(FRESH, 1000 ether);
        token.setReleasedBps(FRESH, 2500);
        _send(FRESH, EXISTING);
    }

    function testInvestorRelease() public {
        token.distributeLocked(FRESH, 1000 ether);
        token.setReleasedBps(FRESH, 2500);
        token.setReleasedBps(FRESH, 5000);
    }
}
