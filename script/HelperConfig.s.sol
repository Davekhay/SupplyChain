// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";


contract HelperConfig is Script {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error HelperConfig__InvalidChainId();

    /*//////////////////////////////////////////////////////////////
                            TYPE DECLARATIONS
    //////////////////////////////////////////////////////////////*/
    struct NetworkConfig {
        address manufacturer;
        address distributor;
        address retailer;
        uint256 deployerKey;
    }

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    uint256 constant DEFAULT_ANVIL_PRIVATE_KEY =
        0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

    // Default Anvil addresses derived from default mnemonic
    address constant ANVIL_DEFAULT_ACCOUNT = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    address constant ANVIL_ACCOUNT_1 = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8;
    address constant ANVIL_ACCOUNT_2 = 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC;
    address constant ANVIL_ACCOUNT_3 = 0x90F79bf6EB2c4f870365E785982E1f101E93b906;

    NetworkConfig public activeNetworkConfig;

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    constructor() {
        if (block.chainid == 11155111) {
            activeNetworkConfig = getSepoliaConfig();
        } else if (block.chainid == 1) {
            activeNetworkConfig = getMainnetConfig();
        } else {
            activeNetworkConfig = getOrCreateAnvilConfig();
        }
    }

    
    function getSepoliaConfig() public view returns (NetworkConfig memory) {
        NetworkConfig memory sepoliaConfig = NetworkConfig({
            manufacturer: vm.envOr("SEPOLIA_MANUFACTURER", address(0)),
            distributor: vm.envOr("SEPOLIA_DISTRIBUTOR", address(0)),
            retailer: vm.envOr("SEPOLIA_RETAILER", address(0)),
            deployerKey: vm.envUint("PRIVATE_KEY")
        });

        return sepoliaConfig;
    }

    
    function getMainnetConfig() public view returns (NetworkConfig memory) {
        NetworkConfig memory mainnetConfig = NetworkConfig({
            manufacturer: vm.envOr("MAINNET_MANUFACTURER", address(0)),
            distributor: vm.envOr("MAINNET_DISTRIBUTOR", address(0)),
            retailer: vm.envOr("MAINNET_RETAILER", address(0)),
            deployerKey: vm.envUint("PRIVATE_KEY")
        });

        return mainnetConfig;
    }

    
    function getOrCreateAnvilConfig() public view returns (NetworkConfig memory) {
        // If already set, return existing config
        if (activeNetworkConfig.manufacturer != address(0)) {
            return activeNetworkConfig;
        }

        console.log("Using Anvil local network configuration");
        console.log("Manufacturer:", ANVIL_ACCOUNT_1);
        console.log("Distributor:", ANVIL_ACCOUNT_2);
        console.log("Retailer:", ANVIL_ACCOUNT_3);

        NetworkConfig memory anvilConfig = NetworkConfig({
            manufacturer: ANVIL_ACCOUNT_1,
            distributor: ANVIL_ACCOUNT_2,
            retailer: ANVIL_ACCOUNT_3,
            deployerKey: DEFAULT_ANVIL_PRIVATE_KEY
        });

        return anvilConfig;
    }

    
    function getActiveNetworkConfig() public view returns (NetworkConfig memory) {
        return activeNetworkConfig;
    }

   
    function getNetworkName() public view returns (string memory) {
        if (block.chainid == 11155111) {
            return "Sepolia";
        } else if (block.chainid == 1) {
            return "Mainnet";
        } else if (block.chainid == 31337) {
            return "Anvil";
        } else {
            return "Unknown";
        }
    }
}