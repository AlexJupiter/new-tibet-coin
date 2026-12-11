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
        if (
            token.foundationSafe() != foundationSafe
                || token.totalSupply() != token.INITIAL_SUPPLY()
                || token.balanceOf(foundationSafe) != token.INITIAL_SUPPLY()
                || token.transfersEnabled() || token.scheduleCount() != 2
                || !_launchSchedule(token, 1, 0, 4) || !_launchSchedule(token, 2, 365 days, 8)
        ) {
            revert DeploymentInvariantFailed();
        }
    }

    function _launchSchedule(NewTibetCoin token, uint32 id, uint32 first, uint16 instalments)
        private
        view
        returns (bool)
    {
        (uint32 delay, uint32 interval, uint16 count) = token.schedules(id);
        return delay == first && interval == 90 days && count == instalments;
    }
}
