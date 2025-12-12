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

## 🚀 Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Node.js](https://nodejs.org/) (for frontend, optional)
- Sepolia testnet ETH

### Installation

```bash
# Clone the repository
git clone <your-repo>
cd SupplyChain

# Install dependencies
make install

# Build the project
make build

# Run tests
make test
```

### Setup Environment

Create a `.env` file:

```bash
PRIVATE_KEY=your_private_key_here
ETHERSCAN_API_KEY=your_etherscan_api_key
```

## 📍 Deployment Info

### Sepolia Testnet

- **Contract Address**: `0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB`
- **Deployer**: `0x8Cd5A30a985d3c3F6312Ba81F42fBC8FB3D3355D`
- **Etherscan**: [View on Etherscan](https://sepolia.etherscan.io/address/0xc59110be3b4120622ecae49bf9b24f779684d4bb)
- **Network**: Sepolia (Chain ID: 11155111)
- **Verified**: ✅ Yes

### Role Identifiers

```solidity
MANUFACTURER_ROLE = 0x828634d95e775031b9ff576c159e5db9c3f497e05a4293b0130a62df6a8481c6
DISTRIBUTOR_ROLE  = keccak256("DISTRIBUTOR_ROLE")
RETAILER_ROLE     = keccak256("RETAILER_ROLE")
```

## 📖 Usage Examples

### 1. Grant Yourself All Roles (Testing)

```bash
forge script script/interactions/GrantRoles.s.sol:GrantSelfAllRoles \
  --rpc-url $SEPOLIA_RPC \
  --broadcast \
  -vvvv
```

Or use Makefile:
```bash
# Grant specific roles
make grant-manufacturer ADDRESS=0x...
make grant-distributor ADDRESS=0x...
make grant-retailer ADDRESS=0x...
```

### 2. Manufacture a Product

```bash
# Set environment variables
export PRODUCT_NAME="iPhone 15 Pro"
export BATCH_NUMBER="BATCH-2024-001"
export ORIGIN="Shenzhen, China"
export LOCATION="Factory Floor 3"

# Run the script
forge script script/interactions/ManufactureProduct.s.sol \
  --rpc-url $SEPOLIA_RPC \
  --broadcast \
  -vvvv
```

Or use Makefile:
```bash
make manufacture NAME="iPhone 15" BATCH="B001" ORIGIN="China"
```

### 3. Transfer Through Supply Chain

```bash
# Transfer to distributor
export TOKEN_ID=1
export DISTRIBUTOR_ADDRESS=0x...

forge script script/interactions/TransferProduct.s.sol:TransferToDistributor \
  --rpc-url $SEPOLIA_RPC \
  --broadcast \
  -vvvv

# Update status at distributor
forge script script/interactions/TransferProduct.s.sol:UpdateStatusAtDistributor \
  --rpc-url $SEPOLIA_RPC \
  --broadcast \
  -vvvv
```

### 4. View Product Information

```bash
# Get product details
make get-product TOKEN_ID=1

# Get complete journey
make get-journey TOKEN_ID=1

# Check authenticity
make is-authentic TOKEN_ID=1
```

### 5. Using Cast (Foundry CLI)

```bash
# Check if address has manufacturer role
cast call 0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB \
  "hasRole(bytes32,address)" \
  0x828634d95e775031b9ff576c159e5db9c3f497e05a4293b0130a62df6a8481c6 \
  0xYourAddress \
  --rpc-url $SEPOLIA_RPC

# Get token counter
cast call 0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB \
  "getTokenIdCounter()" \
  --rpc-url $SEPOLIA_RPC
```

## 📚 Smart Contract Functions

### Core Functions

#### Manufacture Product
```solidity
function manufactureProduct(
    string memory productName,
    string memory batchNumber,
    string memory origin,
    string memory location,
    int256 temperature,
    uint256 humidity
) external returns (uint256 tokenId)
```

#### Update Status
```solidity
function updateStatus(
    uint256 tokenId,
    ProductStatus newStatus,
    string memory location,
    string memory notes,
    int256 temperature,
    uint256 humidity,
    bool sealIntact
) external
```

#### Transfer Product
```solidity
function transferProduct(
    uint256 tokenId,
    address to,
    ProductStatus newStatus,
    string memory location,
    string memory notes
) external
```

#### Mark as Sold
```solidity
function markAsSold(
    uint256 tokenId,
    address consumer,
    string memory location
) external
```

#### Dispute Product
```solidity
function disputeProduct(
    uint256 tokenId,
    string memory reason
) external
```

#### Report Tamper
```solidity
function reportTamper(
    uint256 tokenId,
    string memory location,
    string memory evidence
) external
```

### View Functions

```solidity
function getProduct(uint256 tokenId) external view returns (Product memory)
function getProductJourney(uint256 tokenId) external view returns (Checkpoint[] memory)
function isProductAuthentic(uint256 tokenId) external view returns (bool)
function getTamperStatus(uint256 tokenId) external view returns (bool, uint256, address)
function areAllSealsIntact(uint256 tokenId) external view returns (bool)
function tokenURI(uint256 tokenId) public view returns (string memory)
```

## 🧪 Testing

```bash
# Run all tests
make test

# Run with coverage
make test-coverage

# Run with gas report
make test-gas

# Run specific test
forge test --match-test test_ManufactureProduct_Success -vvvv

# Create gas snapshot
make snapshot
```

### Test Coverage

- ✅ 83 test functions
- ✅ Constructor tests
- ✅ Role-based access control
- ✅ Complete supply chain flow
- ✅ Edge cases and fuzz testing
- ✅ Integration tests
- ✅ Dynamic NFT metadata

## 🔒 Security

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

## 📊 Contract Size Optimization

Original size: **32,062 bytes** ❌ (over limit)  
Optimized size: **16,272 bytes** ✅ (under 24,576 limit)

Optimizations applied:
- Solidity optimizer enabled (200 runs)
- Via-IR compilation pipeline
- ~50% size reduction

## 🛠 Makefile Commands

```bash
make help              # Show all available commands
make build             # Build the project
make test              # Run tests
make deploy-sepolia    # Deploy to Sepolia
make grant-self-manufacturer  # Grant yourself manufacturer role
make manufacture       # Manufacture a product
make get-product TOKEN_ID=1  # View product details
make etherscan         # Open contract on Etherscan
make opensea TOKEN_ID=1  # Open product on OpenSea
```

## 📱 Frontend Integration

### Web3 Setup

```javascript
import { ethers } from 'ethers';

const CONTRACT_ADDRESS = '0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB';
const SEPOLIA_RPC = 'https://eth-sepolia.g.alchemy.com/v2/...';

const provider = new ethers.providers.JsonRpcProvider(SEPOLIA_RPC);
const contract = new ethers.Contract(CONTRACT_ADDRESS, ABI, provider);

// Read product info
const product = await contract.getProduct(tokenId);
console.log(product);
```

## 🌐 OpenSea Integration

View your products on OpenSea:
```
https://testnets.opensea.io/assets/sepolia/0xC59110BE3b4120622eCaE49Bf9b24F779684D4BB/{tokenId}
```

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

