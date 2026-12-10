// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

// This fixture can also compile against v19 for the two ordinary-holder cases.
interface IScheduledDistribution {
    function distributeLocked(address recipient, uint256 amount, uint32 id) external;
}

contract HolderGasTest is Test {
    NewTibetCoin token;
    address constant HOLDER = address(0xa11ce);
    address constant INVESTOR = address(0x101);
    address constant EXISTING = address(0xb0b);
    address constant FRESH = address(0xfff);
    uint256 constant LISTING = 1801406231; // 31 January 2027

    function setUp() public {
        vm.warp(LISTING);
        token = new NewTibetCoin(address(this));
        assertTrue(token.transfer(HOLDER, 1000 ether));
        assertTrue(token.transfer(EXISTING, 10 ether));
        token.enableTransfers();
    }

    function _send(address from, address to) private {
        vm.prank(from);
        assertTrue(token.transfer(to, 1 ether));
    }

    function testOrdinaryExisting() public {
        vm.warp(LISTING + 89 days);
        _send(HOLDER, EXISTING);
    }

    function testOrdinaryFresh() public {
        vm.warp(LISTING + 89 days);
        _send(HOLDER, FRESH);
    }

    function testInvestorExisting() public {
        IScheduledDistribution(address(token)).distributeLocked(INVESTOR, 1000 ether, 1);
        vm.warp(LISTING + 89 days);
        _send(INVESTOR, EXISTING);
    }

    function testMaturedExisting() public {
        IScheduledDistribution(address(token)).distributeLocked(INVESTOR, 1000 ether, 1);
        vm.warp(LISTING + 273 days);
        _send(INVESTOR, EXISTING);
    }
}
