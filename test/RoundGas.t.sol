// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Test } from "forge-std/Test.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

// This same fixture compiles against v19 and both candidates; run only supported calls.
interface IRoundCalls {
    function distributeLocked(address recipient, uint256 amount, uint32 id) external;
    function releaseInstalment(uint32 id, uint16 target) external;
}

contract RoundGasTest is Test {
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
        vm.warp(LISTING + 88 days); // 29 April: both candidates have released exactly 1/4.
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
        IRoundCalls(address(token)).distributeLocked(FRESH, 1000 ether, 1);
        _send(FRESH, EXISTING);
    }

    function testInvestorRelease() public {
        IRoundCalls(address(token)).releaseInstalment(1, 2);
    }
}
