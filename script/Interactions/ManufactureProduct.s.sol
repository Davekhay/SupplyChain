// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {SupplyChainTracker} from "../../src/SupplyChainTracker.sol";

/**
 * @title ManufactureProduct
 * @notice Script to manufacture a new product
 * @dev Run with: forge script script/interactions/ManufactureProduct.s.sol --broadcast
 */
contract ManufactureProduct is Script {
    address constant CONTRACT_ADDRESS = 0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        // Get parameters from environment or use defaults
        string memory productName = vm.envOr("PRODUCT_NAME", string("iPhone 15 Pro"));
        string memory batchNumber = vm.envOr("BATCH_NUMBER", string("BATCH-2024-001"));
        string memory origin = vm.envOr("ORIGIN", string("Shenzhen, China"));
        string memory location = vm.envOr("LOCATION", string("Factory Floor 3"));
        int256 temperature = vm.envOr("TEMPERATURE", int256(2500)); // 25°C
        uint256 humidity = vm.envOr("HUMIDITY", uint256(4500)); // 45%
        
        vm.startBroadcast(deployerPrivateKey);
        
        SupplyChainTracker supplyChain = SupplyChainTracker(CONTRACT_ADDRESS);
        
        console.log("=====================================");
        console.log("Manufacturing Product");
        console.log("=====================================");
        console.log("Product Name:", productName);
        console.log("Batch Number:", batchNumber);
        console.log("Origin:", origin);
        console.log("Location:", location);
        console.log("");
        
        uint256 tokenId = supplyChain.manufactureProduct(
            productName,
            batchNumber,
            origin,
            location,
            temperature,
            humidity
        );
        
        console.log("Success! Product manufactured with Token ID:", tokenId);
        console.log("");
        console.log("View on Etherscan:");
        console.log("https://sepolia.etherscan.io/token/", CONTRACT_ADDRESS, "?a=", tokenId);
        console.log("");
        console.log("View on OpenSea:");
        console.log("https://testnets.opensea.io/assets/sepolia/", CONTRACT_ADDRESS, "/", tokenId);
        console.log("=====================================");
        
        vm.stopBroadcast();
    }
}