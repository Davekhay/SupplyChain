// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function 
// fallback function 
// external
// public
// internal
// private
// view & pure functions

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title SupplyChainTracker
 * @author Ajaero David
 * @notice This contract tracks products through a supply chain using NFTs for authentication
 * @dev Implements ERC721 for product tokens and AccessControl for role-based permissions
 */
contract SupplyChainTracker is ERC721, AccessControl {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error SupplyChainTracker__ProductDoesNotExist();
    error SupplyChainTracker__NotAuthorized();
    error SupplyChainTracker__NotProductOwner();
    error SupplyChainTracker__InvalidRecipient();
    error SupplyChainTracker__InvalidTemperature();
    error SupplyChainTracker__InvalidHumidity();
    error SupplyChainTracker__InvalidStatusTransition();
    error SupplyChainTracker__ProductAlreadySold();
    error SupplyChainTracker__ProductDisputed();
    error SupplyChainTracker__CannotDisputeSoldProduct();
    error SupplyChainTracker__PackageAlreadyTampered();

    /*//////////////////////////////////////////////////////////////
                            TYPE DECLARATIONS
    //////////////////////////////////////////////////////////////*/
    enum ProductStatus {
        Manufactured,
        InTransitToDistributor,
        AtDistributor,
        InTransitToRetailer,
        AtRetailer,
        Sold,
        Disputed
    }

    struct Product {
        uint256 tokenId;
        string productName;
        string batchNumber;
        uint256 manufactureDate;
        string origin;
        ProductStatus status;
        address currentOwner;
        bool exists;
        bool packageTampered;        // NEW: Tamper detection flag
        uint256 tamperTimestamp;     // NEW: When tamper was detected
        address tamperDetectedBy;    // NEW: Who detected the tamper
    }

    struct Checkpoint {
        address actor;
        ProductStatus status;
        uint256 timestamp;
        string location;
        string notes;
        int256 temperature; // in Celsius * 100 (25.50°C = 2550)
        uint256 humidity;   // in Percentage * 100 (65.00% = 6500)
        bool sealIntact;    // NEW: Security seal status (true = intact)
    }

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    bytes32 public constant MANUFACTURER_ROLE = keccak256("MANUFACTURER_ROLE");
    bytes32 public constant DISTRIBUTOR_ROLE = keccak256("DISTRIBUTOR_ROLE");
    bytes32 public constant RETAILER_ROLE = keccak256("RETAILER_ROLE");

    uint256 private s_tokenIdCounter;
    
    mapping(uint256 tokenId => Product product) private s_products;
    mapping(uint256 tokenId => Checkpoint[] checkpoints) private s_productJourney;
    mapping(uint256 tokenId => bool authentic) private s_isAuthentic;
    
    // Base URI for images (can be updated by admin)
    string private s_baseImageURI;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event ProductManufactured(
        uint256 indexed tokenId, 
        string productName, 
        string batchNumber, 
        address indexed manufacturer
    );
    
    event StatusUpdated(
        uint256 indexed tokenId, 
        ProductStatus newStatus, 
        address indexed updatedBy, 
        string location
    );
    
    event ProductTransferred(
        uint256 indexed tokenId, 
        address indexed from, 
        address indexed to, 
        ProductStatus newStatus
    );
    
    event ProductDisputed(uint256 indexed tokenId, address indexed disputedBy, string reason);
    
    event PackageTampered(
        uint256 indexed tokenId,
        address indexed detectedBy,
        uint256 timestamp,
        string location
    );
    
    event SealBroken(
        uint256 indexed tokenId,
        address indexed reportedBy,
        uint256 timestamp,
        string location
    );

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/
    modifier productExists(uint256 tokenId) {
        if (!s_products[tokenId].exists) {
            revert SupplyChainTracker__ProductDoesNotExist();
        }
        _;
    }

    modifier onlySupplyChainRole() {
        if (
            !hasRole(MANUFACTURER_ROLE, msg.sender) 
            && !hasRole(DISTRIBUTOR_ROLE, msg.sender)
            && !hasRole(RETAILER_ROLE, msg.sender)
        ) {
            revert SupplyChainTracker__NotAuthorized();
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    constructor() ERC721("SupplyChainProduct", "SCP") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        s_baseImageURI = "ipfs://QmYourDefaultCID/"; // Default IPFS gateway
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Manufacturer creates a new product NFT
     * @param productName The name of the product
     * @param batchNumber The batch identification number
     * @param origin Where the product was manufactured
     * @param location Current location of the product
     * @param temperature Temperature in Celsius * 100
     * @param humidity Humidity percentage * 100
     * @return tokenId The ID of the newly minted product NFT
     */
    function manufactureProduct(
        string memory productName,
        string memory batchNumber,
        string memory origin,
        string memory location,
        int256 temperature,
        uint256 humidity
    ) external onlyRole(MANUFACTURER_ROLE) returns (uint256) {
        if (humidity > 10000) {  // Max 100.00%
            revert SupplyChainTracker__InvalidHumidity();
        }
        
        uint256 newTokenId = ++s_tokenIdCounter;
        
        _safeMint(msg.sender, newTokenId);
        
        s_products[newTokenId] = Product({
            tokenId: newTokenId,
            productName: productName,
            batchNumber: batchNumber,
            manufactureDate: block.timestamp,
            origin: origin,
            status: ProductStatus.Manufactured,
            currentOwner: msg.sender,
            exists: true,
            packageTampered: false,
            tamperTimestamp: 0,
            tamperDetectedBy: address(0)
        });
        
        s_isAuthentic[newTokenId] = true;
        
        s_productJourney[newTokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: ProductStatus.Manufactured,
                timestamp: block.timestamp,
                location: location,
                notes: "Product manufactured",
                temperature: temperature,
                humidity: humidity,
                sealIntact: true
            })
        );
        
        emit ProductManufactured(newTokenId, productName, batchNumber, msg.sender);
        
        return newTokenId;
    }

    /**
     * @notice Update the status of a product and add a checkpoint
     * @dev Validates status transitions and role permissions
     * @param tokenId The ID of the product
     * @param newStatus The new status to set
     * @param location Current location
     * @param notes Additional notes about the update
     * @param temperature Temperature reading
     * @param humidity Humidity reading
     * @param sealIntact Whether security seal is intact
     */
    function updateStatus(
        uint256 tokenId,
        ProductStatus newStatus,
        string memory location,
        string memory notes,
        int256 temperature,
        uint256 humidity,
        bool sealIntact
    ) external productExists(tokenId) onlySupplyChainRole {
        if (humidity > 10000) {
            revert SupplyChainTracker__InvalidHumidity();
        }
        
        Product storage product = s_products[tokenId];
        
        // Cannot update sold or disputed products
        if (product.status == ProductStatus.Sold) {
            revert SupplyChainTracker__ProductAlreadySold();
        }
        if (product.status == ProductStatus.Disputed) {
            revert SupplyChainTracker__ProductDisputed();
        }
        
        // Validate status transitions based on current role
        _validateStatusUpdate(msg.sender, product.status, newStatus);
        
        product.status = newStatus;
        
        // If seal is broken, emit event
        if (!sealIntact && !product.packageTampered) {
            emit SealBroken(tokenId, msg.sender, block.timestamp, location);
        }
        
        s_productJourney[tokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: newStatus,
                timestamp: block.timestamp,
                location: location,
                notes: notes,
                temperature: temperature,
                humidity: humidity,
                sealIntact: sealIntact
            })
        );
        
        emit StatusUpdated(tokenId, newStatus, msg.sender, location);
    }

    /**
     * @notice Transfer product to the next party in the supply chain
     * @dev Validates role-based transfers to enforce supply chain direction
     * @param tokenId The product ID to transfer
     * @param to Address of the recipient
     * @param newStatus The new status after transfer
     * @param location Location of transfer
     * @param notes Transfer notes
     */
    function transferProduct(
        uint256 tokenId,
        address to,
        ProductStatus newStatus,
        string memory location,
        string memory notes
    ) external productExists(tokenId) {
        if (ownerOf(tokenId) != msg.sender) {
            revert SupplyChainTracker__NotProductOwner();
        }
        if (to == address(0)) {
            revert SupplyChainTracker__InvalidRecipient();
        }
        
        // Enforce supply chain flow based on roles and status
        if (hasRole(MANUFACTURER_ROLE, msg.sender)) {
            // Manufacturer can only send to Distributor
            if (!hasRole(DISTRIBUTOR_ROLE, to)) {
                revert SupplyChainTracker__NotAuthorized();
            }
            if (newStatus != ProductStatus.InTransitToDistributor) {
                revert SupplyChainTracker__NotAuthorized();
            }
        } else if (hasRole(DISTRIBUTOR_ROLE, msg.sender)) {
            // Distributor can only send to Retailer
            if (!hasRole(RETAILER_ROLE, to)) {
                revert SupplyChainTracker__NotAuthorized();
            }
            if (newStatus != ProductStatus.InTransitToRetailer) {
                revert SupplyChainTracker__NotAuthorized();
            }
        } else {
            // Only Manufacturer and Distributor can call transferProduct
            // Retailer must use markAsSold() instead
            revert SupplyChainTracker__NotAuthorized();
        }
        
        _transfer(msg.sender, to, tokenId);
        
        s_products[tokenId].currentOwner = to;
        s_products[tokenId].status = newStatus;
        
        s_productJourney[tokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: newStatus,
                timestamp: block.timestamp,
                location: location,
                notes: notes,
                temperature: 0,
                humidity: 0,
                sealIntact: true
            })
        );
        
        emit ProductTransferred(tokenId, msg.sender, to, newStatus);
    }

    /**
     * @notice Mark a product as sold to final consumer
     * @dev Only retailers can mark products as sold, and only if currently at retailer
     * @param tokenId The product ID
     * @param consumer The end consumer address
     * @param location Sale location
     */
    function markAsSold(
        uint256 tokenId,
        address consumer,
        string memory location
    ) external productExists(tokenId) onlyRole(RETAILER_ROLE) {
        if (ownerOf(tokenId) != msg.sender) {
            revert SupplyChainTracker__NotProductOwner();
        }
        
        Product storage product = s_products[tokenId];
        
        // Product must be at retailer before selling
        if (product.status != ProductStatus.AtRetailer) {
            revert SupplyChainTracker__InvalidStatusTransition();
        }
        
        // Cannot sell disputed products
        if (product.status == ProductStatus.Disputed) {
            revert SupplyChainTracker__ProductDisputed();
        }
        
        if (consumer == address(0)) {
            revert SupplyChainTracker__InvalidRecipient();
        }
        
        _transfer(msg.sender, consumer, tokenId);
        
        product.currentOwner = consumer;
        product.status = ProductStatus.Sold;
        
        s_productJourney[tokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: ProductStatus.Sold,
                timestamp: block.timestamp,
                location: location,
                notes: "Sold to consumer",
                temperature: 0,
                humidity: 0,
                sealIntact: true
            })
        );
        
        emit StatusUpdated(tokenId, ProductStatus.Sold, msg.sender, location);
    }

    /**
     * @notice Flag a product as disputed (counterfeit or damaged)
     * @dev Anyone can dispute, but cannot dispute already sold products
     * @param tokenId The product ID
     * @param reason Reason for dispute
     */
    function disputeProduct(uint256 tokenId, string memory reason) 
        external 
        productExists(tokenId) 
    {
        Product storage product = s_products[tokenId];
        
        // Cannot dispute products that are already sold
        if (product.status == ProductStatus.Sold) {
            revert SupplyChainTracker__CannotDisputeSoldProduct();
        }
        
        // Cannot dispute already disputed products (prevent spam)
        if (product.status == ProductStatus.Disputed) {
            revert SupplyChainTracker__ProductDisputed();
        }
        
        product.status = ProductStatus.Disputed;
        s_isAuthentic[tokenId] = false;
        
        s_productJourney[tokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: ProductStatus.Disputed,
                timestamp: block.timestamp,
                location: "",
                notes: reason,
                temperature: 0,
                humidity: 0,
                sealIntact: false
            })
        );
        
        emit ProductDisputed(tokenId, msg.sender, reason);
    }
    
    /**
     * @notice Report package tampering with evidence
     * @dev Automatically disputes the product and marks as tampered
     * @param tokenId The product ID
     * @param location Where tamper was detected
     * @param evidence Description of tampering evidence
     */
    function reportTamper(
        uint256 tokenId,
        string memory location,
        string memory evidence
    ) external productExists(tokenId) {
        Product storage product = s_products[tokenId];
        
        // Cannot tamper already sold products
        if (product.status == ProductStatus.Sold) {
            revert SupplyChainTracker__CannotDisputeSoldProduct();
        }
        
        // Cannot report tamper twice
        if (product.packageTampered) {
            revert SupplyChainTracker__PackageAlreadyTampered();
        }
        
        // Mark as tampered
        product.packageTampered = true;
        product.tamperTimestamp = block.timestamp;
        product.tamperDetectedBy = msg.sender;
        
        // Automatically dispute the product
        product.status = ProductStatus.Disputed;
        s_isAuthentic[tokenId] = false;
        
        // Add checkpoint
        s_productJourney[tokenId].push(
            Checkpoint({
                actor: msg.sender,
                status: ProductStatus.Disputed,
                timestamp: block.timestamp,
                location: location,
                notes: string.concat("TAMPER DETECTED: ", evidence),
                temperature: 0,
                humidity: 0,
                sealIntact: false
            })
        );
        
        emit PackageTampered(tokenId, msg.sender, block.timestamp, location);
        emit ProductDisputed(tokenId, msg.sender, string.concat("Package tampered: ", evidence));
    }

    /*//////////////////////////////////////////////////////////////
                           VIEW & PURE FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Get product details
     * @param tokenId The product ID
     * @return Product struct containing all product information
     */
    function getProduct(uint256 tokenId) external view returns (Product memory) {
        return s_products[tokenId];
    }

    /**
     * @notice Get the complete journey of a product
     * @param tokenId The product ID
     * @return Array of all checkpoints for the product
     */
    function getProductJourney(uint256 tokenId) external view returns (Checkpoint[] memory) {
        return s_productJourney[tokenId];
    }

    /**
     * @notice Check if a product is authentic
     * @param tokenId The product ID
     * @return bool True if authentic, false if disputed
     */
    function isProductAuthentic(uint256 tokenId) external view returns (bool) {
        return s_isAuthentic[tokenId];
    }

    /**
     * @notice Get the current token ID counter
     * @return uint256 The current counter value
     */
    function getTokenIdCounter() external view returns (uint256) {
        return s_tokenIdCounter;
    }
    
    /**
     * @notice Check if a product package has been tampered with
     * @param tokenId The product ID
     * @return tampered True if package was tampered
     * @return timestamp When tamper was detected (0 if not tampered)
     * @return detectedBy Who detected the tamper (address(0) if not tampered)
     */
    function getTamperStatus(uint256 tokenId) 
        external 
        view 
        productExists(tokenId)
        returns (bool tampered, uint256 timestamp, address detectedBy) 
    {
        Product storage product = s_products[tokenId];
        return (
            product.packageTampered,
            product.tamperTimestamp,
            product.tamperDetectedBy
        );
    }
    
    /**
     * @notice Check if all seals remained intact throughout journey
     * @param tokenId The product ID
     * @return allIntact True if all checkpoints show intact seals
     */
    function areAllSealsIntact(uint256 tokenId) 
        external 
        view 
        productExists(tokenId)
        returns (bool allIntact) 
    {
        Checkpoint[] memory journey = s_productJourney[tokenId];
        for (uint256 i = 0; i < journey.length; i++) {
            if (!journey[i].sealIntact) {
                return false;
            }
        }
        return true;
    }

    /**
     * @notice Required override for AccessControl and ERC721 conflict
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
    
    /**
     * @notice Returns the token URI with dynamic metadata based on product status
     * @dev This makes the NFT dynamic - metadata changes as product moves through supply chain
     * @param tokenId The product/NFT ID
     * @return string Base64 encoded JSON metadata
     */
    function tokenURI(uint256 tokenId) 
        public 
        view 
        override 
        productExists(tokenId) 
        returns (string memory) 
    {
        Product memory product = s_products[tokenId];
        
        // Get status-specific image and color
        (string memory imageFileName, string memory statusColor) = _getStatusVisuals(product.status);
        
        // Build attributes array
        string memory attributes = _buildAttributes(tokenId, product);
        
        // Build complete metadata JSON
        bytes memory json = abi.encodePacked(
            '{',
                '"name":"', product.productName, ' #', Strings.toString(tokenId), '",',
                '"description":"Supply Chain Tracked Product - Batch: ', product.batchNumber, '. ',
                'Origin: ', product.origin, '. ',
                'Status: ', _statusToString(product.status), '.",',
                '"image":"', s_baseImageURI, imageFileName, '",',
                '"external_url":"https://yourproject.com/product/', Strings.toString(tokenId), '",',
                '"background_color":"', statusColor, '",',
                '"attributes":', attributes,
            '}'
        );
        
        // Encode as base64 and return
        return string(
            abi.encodePacked(
                'data:application/json;base64,',
                Base64.encode(json)
            )
        );
    }
    
    /**
     * @notice Update base image URI (admin only)
     * @param newBaseURI New IPFS or HTTP base URI for images
     */
    function setBaseImageURI(string memory newBaseURI) 
        external 
        onlyRole(DEFAULT_ADMIN_ROLE) 
    {
        s_baseImageURI = newBaseURI;
    }
    
    /**
     * @notice Get the current base image URI
     * @return string The base URI for NFT images
     */
    function getBaseImageURI() external view returns (string memory) {
        return s_baseImageURI;
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Validates status transitions based on role and current status
     * @dev Internal function to enforce business logic for status updates
     * @param actor Address attempting the update
     * @param currentStatus Current product status
     * @param newStatus Proposed new status
     */
    function _validateStatusUpdate(
        address actor,
        ProductStatus currentStatus,
        ProductStatus newStatus
    ) internal view {
        // Manufacturer validations
        if (hasRole(MANUFACTURER_ROLE, actor)) {
            // Manufacturer can only update Manufactured products
            if (currentStatus != ProductStatus.Manufactured) {
                revert SupplyChainTracker__NotAuthorized();
            }
            // Manufacturer shouldn't change status via updateStatus
            // They should use transferProduct instead
            if (newStatus != ProductStatus.Manufactured) {
                revert SupplyChainTracker__InvalidStatusTransition();
            }
        }
        
        // Distributor validations
        else if (hasRole(DISTRIBUTOR_ROLE, actor)) {
            // Distributor can update: InTransitToDistributor -> AtDistributor
            if (currentStatus == ProductStatus.InTransitToDistributor) {
                if (newStatus != ProductStatus.AtDistributor) {
                    revert SupplyChainTracker__InvalidStatusTransition();
                }
            }
            // Or AtDistributor -> AtDistributor (updating conditions)
            else if (currentStatus == ProductStatus.AtDistributor) {
                if (newStatus != ProductStatus.AtDistributor) {
                    revert SupplyChainTracker__InvalidStatusTransition();
                }
            }
            else {
                revert SupplyChainTracker__NotAuthorized();
            }
        }
        
        // Retailer validations
        else if (hasRole(RETAILER_ROLE, actor)) {
            // Retailer can update: InTransitToRetailer -> AtRetailer
            if (currentStatus == ProductStatus.InTransitToRetailer) {
                if (newStatus != ProductStatus.AtRetailer) {
                    revert SupplyChainTracker__InvalidStatusTransition();
                }
            }
            // Or AtRetailer -> AtRetailer (updating conditions)
            else if (currentStatus == ProductStatus.AtRetailer) {
                if (newStatus != ProductStatus.AtRetailer) {
                    revert SupplyChainTracker__InvalidStatusTransition();
                }
            }
            else {
                revert SupplyChainTracker__NotAuthorized();
            }
        }
        
        else {
            revert SupplyChainTracker__NotAuthorized();
        }
    }
    
    /**
     * @notice Get status-specific visuals for dynamic NFT
     * @param status The current product status
     * @return imageFileName The image file name for this status
     * @return statusColor The hex color for this status (without #)
     */
    function _getStatusVisuals(ProductStatus status) 
        internal 
        pure 
        returns (string memory imageFileName, string memory statusColor) 
    {
        if (status == ProductStatus.Manufactured) {
            return ("manufactured.png", "4CAF50"); // Green
        } else if (status == ProductStatus.InTransitToDistributor) {
            return ("in-transit-distributor.png", "2196F3"); // Blue
        } else if (status == ProductStatus.AtDistributor) {
            return ("at-distributor.png", "00BCD4"); // Cyan
        } else if (status == ProductStatus.InTransitToRetailer) {
            return ("in-transit-retailer.png", "FF9800"); // Orange
        } else if (status == ProductStatus.AtRetailer) {
            return ("at-retailer.png", "FFC107"); // Amber
        } else if (status == ProductStatus.Sold) {
            return ("sold.png", "8BC34A"); // Light Green
        } else {
            return ("disputed.png", "F44336"); // Red
        }
    }
    
    /**
     * @notice Build attributes array for NFT metadata
     * @param tokenId The token ID
     * @param product The product struct
     * @return string JSON array of attributes
     */
    function _buildAttributes(uint256 tokenId, Product memory product) 
        internal 
        view 
        returns (string memory) 
    {
        // Get tamper status
        (bool tampered, , ) = this.getTamperStatus(tokenId);
        bool allSealsIntact = this.areAllSealsIntact(tokenId);
        
        // Get journey length
        uint256 checkpointCount = s_productJourney[tokenId].length;
        
        return string(
            abi.encodePacked(
                '[',
                    '{"trait_type":"Status","value":"', _statusToString(product.status), '"},',
                    '{"trait_type":"Origin","value":"', product.origin, '"},',
                    '{"trait_type":"Batch Number","value":"', product.batchNumber, '"},',
                    '{"trait_type":"Authentic","value":"', s_isAuthentic[tokenId] ? 'Yes' : 'No', '"},',
                    '{"trait_type":"Tampered","value":"', tampered ? 'Yes' : 'No', '"},',
                    '{"trait_type":"All Seals Intact","value":"', allSealsIntact ? 'Yes' : 'No', '"},',
                    '{"trait_type":"Checkpoints","value":', Strings.toString(checkpointCount), ',',
                    '"display_type":"number"},',
                    '{"trait_type":"Manufacture Date","value":', Strings.toString(product.manufactureDate), ',',
                    '"display_type":"date"}',
                ']'
            )
        );
    }
    
    /**
     * @notice Convert ProductStatus enum to string
     * @param status The product status
     * @return string Human-readable status
     */
    function _statusToString(ProductStatus status) internal pure returns (string memory) {
        if (status == ProductStatus.Manufactured) return "Manufactured";
        if (status == ProductStatus.InTransitToDistributor) return "In Transit to Distributor";
        if (status == ProductStatus.AtDistributor) return "At Distributor";
        if (status == ProductStatus.InTransitToRetailer) return "In Transit to Retailer";
        if (status == ProductStatus.AtRetailer) return "At Retailer";
        if (status == ProductStatus.Sold) return "Sold";
        return "Disputed";
    }
}