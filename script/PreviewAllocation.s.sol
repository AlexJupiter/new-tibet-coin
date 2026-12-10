// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Script, console2 } from "forge-std/Script.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

/// @notice Simulate the signer's exact distribution on a local fork of the target RPC.
contract PreviewAllocation is Script {
    function run() external {
        NewTibetCoin token = NewTibetCoin(vm.envAddress("TOKEN_ADDRESS"));
        address recipient = vm.envAddress("RECIPIENT");
        uint256 amount = vm.envUint("AMOUNT");
        uint256 id = vm.envUint("SCHEDULE_ID");
        require(id <= type(uint32).max && block.chainid == vm.envUint("EXPECTED_CHAIN_ID"));
        address safe = vm.envAddress("FOUNDATION_SAFE_ADDRESS");
        require(token.foundationSafe() == safe);
        console2.log("Block", block.number);
        console2.log("Token", address(token));
        console2.log("Safe", safe);
        console2.log("Recipient", recipient);
        console2.log("Schedule ID", id);
        (uint16 first, uint16 count, uint16 offset, uint16 interval) = token.schedules(uint32(id));
        console2.log("Start offset in days", offset);
        console2.log("First release month", first);
        console2.log("Instalments", count);
        console2.log("Months between releases", interval);
        console2.log("Principal (base units)", amount);
        console2.logBytes(abi.encodeCall(token.distributeLocked, (recipient, amount, uint32(id))));
        vm.prank(safe);
        token.distributeLocked(recipient, amount, uint32(id));
        uint256 locked = token.lockedBalanceOf(recipient);
        console2.log("Locked from this grant", locked);
        console2.log("Immediately spendable from this grant", amount - locked);
        console2.log(
            "Immediately spendable (basis points, rounded down)",
            (amount - locked) * 10_000 / amount
        );
    }
}
