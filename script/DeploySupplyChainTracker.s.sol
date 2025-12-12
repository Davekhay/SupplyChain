// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {SupplyChainTracker} from "../src/SupplyChainTracker.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

contract DeploySupplyChain is Script {
    function run() external returns (SupplyChainTracker, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getActiveNetworkConfig();

        vm.startBroadcast(config.deployerKey);

        SupplyChainTracker supplyChain = new SupplyChainTracker();

        console.log("=====================================");
        console.log("Supply Chain Tracker Deployment");
        console.log("=====================================");
        console.log("Network:", helperConfig.getNetworkName());
        console.log("Contract Address:", address(supplyChain));
        console.log("Deployer:", msg.sender);
        console.log("");

        // Grant roles to configured addresses
        if (config.manufacturer != address(0)) {
            supplyChain.grantRole(supplyChain.MANUFACTURER_ROLE(), config.manufacturer);
            console.log("Granted MANUFACTURER_ROLE to:", config.manufacturer);
        }

        if (config.distributor != address(0)) {
            supplyChain.grantRole(supplyChain.DISTRIBUTOR_ROLE(), config.distributor);
            console.log("Granted DISTRIBUTOR_ROLE to:", config.distributor);
        }

        if (config.retailer != address(0)) {
            supplyChain.grantRole(supplyChain.RETAILER_ROLE(), config.retailer);
            console.log("Granted RETAILER_ROLE to:", config.retailer);
        }

        vm.stopBroadcast();

        console.log("");
        console.log("=====================================");
        console.log("Next Steps:");
        console.log("1. Set base image URI: make set-base-uri");
        console.log("2. Manufacture product: make manufacture");
        console.log("3. View on OpenSea (Sepolia):");
        console.log("   https://testnets.opensea.io/assets/sepolia/", address(supplyChain), "/1");
        console.log("=====================================");

        return (supplyChain, helperConfig);
    }
}
