// SPDX-License-Identifier: MIT
pragma solidity 0.8.37;

import { Script } from "forge-std/Script.sol";
import { NewTibetCoin } from "../src/NewTibetCoin.sol";

contract DeployNewTibetCoin is Script {
    error DeploymentInvariantFailed();
    error UnexpectedChain(uint256 expected, uint256 actual);
    error UnexpectedTokenAddress(address expected, address actual);

    function run() external returns (NewTibetCoin token) {
        uint256 expectedChainId = vm.envUint("EXPECTED_CHAIN_ID");
        address foundationSafe = vm.envAddress("FOUNDATION_SAFE_ADDRESS");
        address expectedToken = vm.envAddress("EXPECTED_TOKEN_ADDRESS");

        if (block.chainid != expectedChainId) {
            revert UnexpectedChain(expectedChainId, block.chainid);
        }

        vm.startBroadcast();
        token = new NewTibetCoin(foundationSafe);
        vm.stopBroadcast();

        if (address(token) != expectedToken) {
            revert UnexpectedTokenAddress(expectedToken, address(token));
        }
        (uint16 investorStart, uint16 investorCount) = token.schedules(1);
        (uint16 teamStart, uint16 teamCount) = token.schedules(2);
        if (
            token.foundationSafe() != foundationSafe
                || token.totalSupply() != token.INITIAL_SUPPLY()
                || token.balanceOf(foundationSafe) != token.INITIAL_SUPPLY()
                || token.transfersEnabled() || token.scheduleCount() != 2 || investorStart != 0
                || investorCount != 4 || teamStart != 12 || teamCount != 8
        ) {
            revert DeploymentInvariantFailed();
        }
    }
}
