// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {ArbitrageBot} from "../src/ArbitrageBot.sol";

contract DeployArbitrage is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        address poolAddressesProvider = vm.envAddress("AAVE_POOL_ADDRESSES_PROVIDER");
        address uniswapRouter = vm.envAddress("UNISWAP_V2_ROUTER");
        address sushiswapRouter = vm.envAddress("SUSHISWAP_V2_ROUTER");

        vm.startBroadcast(deployerPrivateKey);

        new ArbitrageBot(
            poolAddressesProvider,
            uniswapRouter,
            sushiswapRouter
        );

        vm.stopBroadcast();
    }
}
