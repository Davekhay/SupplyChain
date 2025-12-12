// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {SupplyChainTracker} from "../../src/SupplyChainTracker.sol";

/**
 * @title GrantRoles
 * @notice Script to grant roles to addresses
 * @dev Run with: forge script script/interactions/GrantRoles.s.sol --broadcast
 */
contract GrantRoles is Script {
    address constant CONTRACT_ADDRESS = 0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB;
    
    bytes32 public constant MANUFACTURER_ROLE = keccak256("MANUFACTURER_ROLE");
    bytes32 public constant DISTRIBUTOR_ROLE = keccak256("DISTRIBUTOR_ROLE");
    bytes32 public constant RETAILER_ROLE = keccak256("RETAILER_ROLE");
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        SupplyChainTracker supplyChain = SupplyChainTracker(CONTRACT_ADDRESS);
        
        console.log("=====================================");
        console.log("Granting Roles");
        console.log("=====================================");
        
        // Grant roles if addresses are provided
        address manufacturer = vm.envOr("MANUFACTURER_ADDRESS", address(0));
        address distributor = vm.envOr("DISTRIBUTOR_ADDRESS", address(0));
        address retailer = vm.envOr("RETAILER_ADDRESS", address(0));
        
        if (manufacturer != address(0)) {
            supplyChain.grantRole(MANUFACTURER_ROLE, manufacturer);
            console.log("Granted MANUFACTURER_ROLE to:", manufacturer);
        }
        
        if (distributor != address(0)) {
            supplyChain.grantRole(DISTRIBUTOR_ROLE, distributor);
            console.log("Granted DISTRIBUTOR_ROLE to:", distributor);
        }
        
        if (retailer != address(0)) {
            supplyChain.grantRole(RETAILER_ROLE, retailer);
            console.log("Granted RETAILER_ROLE to:", retailer);
        }
        
        console.log("=====================================");
        
        vm.stopBroadcast();
    }
}

/**
 * @title GrantSelfAllRoles
 * @notice Grant yourself all three roles for testing
 */
contract GrantSelfAllRoles is Script {
    address constant CONTRACT_ADDRESS = 0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB;
    
    bytes32 public constant MANUFACTURER_ROLE = keccak256("MANUFACTURER_ROLE");
    bytes32 public constant DISTRIBUTOR_ROLE = keccak256("DISTRIBUTOR_ROLE");
    bytes32 public constant RETAILER_ROLE = keccak256("RETAILER_ROLE");
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        SupplyChainTracker supplyChain = SupplyChainTracker(CONTRACT_ADDRESS);
        
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=====================================");
        console.log("Granting All Roles to Deployer");
        console.log("=====================================");
        console.log("Address:", deployer);
        console.log("");
        
        supplyChain.grantRole(MANUFACTURER_ROLE, deployer);
        console.log("Granted MANUFACTURER_ROLE");
        
        supplyChain.grantRole(DISTRIBUTOR_ROLE, deployer);
        console.log("Granted DISTRIBUTOR_ROLE");
        
        supplyChain.grantRole(RETAILER_ROLE, deployer);
        console.log("Granted RETAILER_ROLE");
        
        console.log("");
        console.log("You can now test the full supply chain flow!");
        console.log("=====================================");
        
        vm.stopBroadcast();
    }
}