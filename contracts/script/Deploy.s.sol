// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/Router.sol";
import "../src/adapters/LayerZeroAdapter.sol";
import "../src/MockPoolManager.sol";

contract Deploy is Script {
    function run() external {
        uint256 deployerPrivateKey;
        try vm.envUint("PRIVATE_KEY") returns (uint256 key) {
            deployerPrivateKey = key;
        } catch {
            // Use default test private key for local deployment
            deployerPrivateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;
        }
        vm.startBroadcast(deployerPrivateKey);

        // Get addresses based on chain
        address lzEndpoint;
        address poolManager;
        
        if (block.chainid == 11124) { // Abstract mainnet/testnet
            lzEndpoint = vm.envAddress("LAYERZERO_ENDPOINT_MAINNET");
            // Use Uniswap V3 Router as pool manager
            poolManager = vm.envAddress("UNISWAP_V3_ROUTER");
        } else {
            // Local/mock deployment
            lzEndpoint = address(0x1234567890123456789012345678901234567890);
            // Deploy mock pool manager for local testing
            MockPoolManager mockPool = new MockPoolManager();
            poolManager = address(mockPool);
            console.log("MockPoolManager deployed at:", poolManager);
        }

        // Deploy Router first
        Router router = new Router(poolManager);
        console.log("Router deployed at:", address(router));

        // Deploy LayerZero Adapter
        LayerZeroAdapter adapter = new LayerZeroAdapter(lzEndpoint, address(router));
        console.log("LayerZeroAdapter deployed at:", address(adapter));

        // Add adapter to router
        router.addBridgeAdapter(address(adapter));
        console.log("Adapter added to router");

        vm.stopBroadcast();
    }
}