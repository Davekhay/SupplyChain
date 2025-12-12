# 🔗 SupplyChain Tracker

A blockchain-based supply chain tracking system using NFTs for product authentication and journey verification.

## 📋 Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Quick Start](#quick-start)
- [Deployment Info](#deployment-info)
- [Usage Examples](#usage-examples)
- [Smart Contract Functions](#smart-contract-functions)
- [Testing](#testing)
- [Security](#security)
- [License](#license)

## ✨ Features

- **NFT-Based Product Tracking**: Each product is represented as a unique ERC721 NFT
- **Role-Based Access Control**: Manufacturers, Distributors, and Retailers have specific permissions
- **Complete Journey Tracking**: Every checkpoint is recorded on-chain
- **Tamper Detection**: Built-in mechanisms to detect package tampering
- **Temperature & Humidity Monitoring**: Environmental conditions tracked at each stage
- **Dynamic NFT Metadata**: NFT metadata updates as product moves through supply chain
- **Dispute Mechanism**: Anyone can flag suspicious products
- **OpenSea Compatible**: View products on OpenSea testnet

## 🏗 Architecture

### Contracts

```
src/
├── SupplyChainTracker.sol    # Main contract
└── ...

script/
├── DeploySupplyChainTracker.s.sol
├── HelperConfig.s.sol
└── interactions/
    ├── ManufactureProduct.s.sol
    ├── TransferProduct.s.sol
    └── GrantRoles.s.sol

test/
└── SupplyChainTrackerTest.t.sol
```

### Supply Chain Flow

```
Manufactured → InTransit → AtDistributor → InTransit → AtRetailer → Sold
     ↓              ↓             ↓              ↓           ↓        ↓
 Manufacturer   Manufacturer  Distributor   Distributor  Retailer  Consumer
```


### Access Control

- **DEFAULT_ADMIN_ROLE**: Can grant/revoke all roles
- **MANUFACTURER_ROLE**: Can manufacture products and transfer to distributors
- **DISTRIBUTOR_ROLE**: Can receive from manufacturers, transfer to retailers
- **RETAILER_ROLE**: Can receive from distributors, sell to consumers

### Security Features

- ✅ Role-based permissions using OpenZeppelin AccessControl
- ✅ Product status validation
- ✅ Tamper detection and reporting
- ✅ Seal integrity tracking
- ✅ Dispute mechanism
- ✅ Cannot modify sold products

### Known Limitations

- Roles must be granted by admin before use
- Cannot reverse product status (one-way flow)
- Once sold, product cannot be updated
- Base image URI can be changed by admin

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Write tests for new features
4. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🔗 Links

- [Etherscan (Sepolia)](https://sepolia.etherscan.io/address/0xc59110be3b4120622ecae49bf9b24f779684d4bb)
- [OpenSea (Testnet)](https://testnets.opensea.io/assets/sepolia/0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB)
- [Foundry Documentation](https://book.getfoundry.sh/)

