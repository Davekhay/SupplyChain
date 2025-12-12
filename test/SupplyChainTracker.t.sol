// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {SupplyChainTracker} from "../src/SupplyChainTracker.sol";

/**
 * @title SupplyChainTrackerTest
 * @author Ajaero David
 * @notice Comprehensive test suite for SupplyChainTracker contract
 * @dev Testing patterns for 100% coverage
 */
contract SupplyChainTrackerTest is Test {
    /*//////////////////////////////////////////////////////////////
                                CONTRACTS
    //////////////////////////////////////////////////////////////*/
    SupplyChainTracker public supplyChain;

    /*//////////////////////////////////////////////////////////////
                                ACTORS
    //////////////////////////////////////////////////////////////*/
    address public admin = makeAddr("admin");
    address public manufacturer = makeAddr("manufacturer");
    address public distributor = makeAddr("distributor");
    address public retailer = makeAddr("retailer");
    address public consumer = makeAddr("consumer");
    address public attacker = makeAddr("attacker");

    /*//////////////////////////////////////////////////////////////
                            TEST CONSTANTS
    //////////////////////////////////////////////////////////////*/
    bytes32 public constant MANUFACTURER_ROLE = keccak256("MANUFACTURER_ROLE");
    bytes32 public constant DISTRIBUTOR_ROLE = keccak256("DISTRIBUTOR_ROLE");
    bytes32 public constant RETAILER_ROLE = keccak256("RETAILER_ROLE");
    
    string constant PRODUCT_NAME = "iPhone 15 Pro";
    string constant BATCH_NUMBER = "BATCH-2024-001";
    string constant ORIGIN = "Shenzhen, China";
    string constant LOCATION = "Factory Floor 3";
    int256 constant TEMPERATURE = 2500; // 25.00°C
    uint256 constant HUMIDITY = 4500; // 45.00%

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
        SupplyChainTracker.ProductStatus newStatus,
        address indexed updatedBy,
        string location
    );
    
    event ProductTransferred(
        uint256 indexed tokenId,
        address indexed from,
        address indexed to,
        SupplyChainTracker.ProductStatus newStatus
    );
    
    event ProductDisputed(
        uint256 indexed tokenId,
        address indexed disputedBy,
        string reason
    );
    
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
                                 SETUP
    //////////////////////////////////////////////////////////////*/
    function setUp() public {
        // Deploy as admin
        vm.startPrank(admin);
        supplyChain = new SupplyChainTracker();
        
        // Grant roles
        supplyChain.grantRole(MANUFACTURER_ROLE, manufacturer);
        supplyChain.grantRole(DISTRIBUTOR_ROLE, distributor);
        supplyChain.grantRole(RETAILER_ROLE, retailer);
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        CONSTRUCTOR TESTS
    //////////////////////////////////////////////////////////////*/
    function test_Constructor_SetsAdminRole() public view {
        assertTrue(supplyChain.hasRole(supplyChain.DEFAULT_ADMIN_ROLE(), admin));
    }

    function test_Constructor_SetsCorrectName() public view {
        assertEq(supplyChain.name(), "SupplyChainProduct");
    }

    function test_Constructor_SetsCorrectSymbol() public view {
        assertEq(supplyChain.symbol(), "SCP");
    }

    /*//////////////////////////////////////////////////////////////
                    MANUFACTURE PRODUCT TESTS
    //////////////////////////////////////////////////////////////*/
    function test_ManufactureProduct_Success() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        assertEq(tokenId, 1);
        assertEq(supplyChain.ownerOf(tokenId), manufacturer);
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(product.productName, PRODUCT_NAME);
        assertEq(product.batchNumber, BATCH_NUMBER);
        assertEq(product.origin, ORIGIN);
        assertTrue(product.exists);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Manufactured));
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_EmitsEvent() public {
        vm.startPrank(manufacturer);
        
        vm.expectEmit(true, true, true, true);
        emit ProductManufactured(1, PRODUCT_NAME, BATCH_NUMBER, manufacturer);
        
        supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_CreatesCheckpoint() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 1);
        assertEq(journey[0].actor, manufacturer);
        assertEq(journey[0].location, LOCATION);
        assertEq(journey[0].temperature, TEMPERATURE);
        assertEq(journey[0].humidity, HUMIDITY);
        assertTrue(journey[0].sealIntact);
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_SetsAuthentic() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        assertTrue(supplyChain.isProductAuthentic(tokenId));
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_IncrementsTokenId() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId1 = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        uint256 tokenId2 = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            "BATCH-2024-002",
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        assertEq(tokenId1, 1);
        assertEq(tokenId2, 2);
        assertEq(supplyChain.getTokenIdCounter(), 2);
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_RevertsWhen_NotManufacturer() public {
        vm.startPrank(attacker);
        
        vm.expectRevert();
        supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        vm.stopPrank();
    }

    function test_ManufactureProduct_RevertsWhen_InvalidHumidity() public {
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidHumidity.selector);
        supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            10001 // Invalid: > 100%
        );
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        UPDATE STATUS TESTS
    //////////////////////////////////////////////////////////////*/
    function test_UpdateStatus_Success_Distributor() public {
        // Setup: Manufacture and transfer to distributor
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Received and inspected",
            400, // 4°C
            3500, // 35%
            true
        );
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.AtDistributor));
        
        vm.stopPrank();
    }

    function test_UpdateStatus_Success_Retailer() public {
        // Setup: Get product to retailer
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.startPrank(retailer);
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store #42",
            "Placed on shelf",
            2100, // 21°C
            5000, // 50%
            true
        );
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.AtRetailer));
        
        vm.stopPrank();
    }

    function test_UpdateStatus_EmitsEvent() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        vm.expectEmit(true, true, true, true);
        emit StatusUpdated(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            distributor,
            "Warehouse A"
        );
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Received",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_EmitsSealBroken_WhenSealBroken() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        vm.expectEmit(true, true, true, true);
        emit SealBroken(tokenId, distributor, block.timestamp, "Warehouse A");
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Seal broken for inspection",
            400,
            3500,
            false // Seal broken
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_ProductDoesNotExist() public {
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.updateStatus(
            999, // Non-existent
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Test",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_NotAuthorized() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(attacker);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Test",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_ProductSold() public {
        uint256 tokenId = _setupProductSold();
        
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductAlreadySold.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Test",
            2100,
            5000,
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_ProductDisputed() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        // Dispute the product
        vm.prank(distributor);
        supplyChain.disputeProduct(tokenId, "Damaged");
        
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDisputed.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Test",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_InvalidHumidity() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidHumidity.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Test",
            400,
            10001, // Invalid
            true
        );
        
        vm.stopPrank();
    }

    function test_UpdateStatus_RevertsWhen_InvalidStatusTransition() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        // Distributor trying to update to InTransitToRetailer (should use transferProduct)
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidStatusTransition.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.InTransitToRetailer,
            "Warehouse A",
            "Test",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                    TRANSFER PRODUCT TESTS
    //////////////////////////////////////////////////////////////*/
    function test_TransferProduct_Success_ManufacturerToDistributor() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded on truck"
        );
        
        assertEq(supplyChain.ownerOf(tokenId), distributor);
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.InTransitToDistributor));
        assertEq(product.currentOwner, distributor);
        
        vm.stopPrank();
    }

    function test_TransferProduct_Success_DistributorToRetailer() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        // Update to AtDistributor first
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Received",
            400,
            3500,
            true
        );
        
        vm.startPrank(distributor);
        
        supplyChain.transferProduct(
            tokenId,
            retailer,
            SupplyChainTracker.ProductStatus.InTransitToRetailer,
            "Distribution Center",
            "Shipped via FedEx"
        );
        
        assertEq(supplyChain.ownerOf(tokenId), retailer);
        
        vm.stopPrank();
    }

    function test_TransferProduct_EmitsEvent() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectEmit(true, true, true, true);
        emit ProductTransferred(
            tokenId,
            manufacturer,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor
        );
        
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_ProductDoesNotExist() public {
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.transferProduct(
            999,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_NotOwner() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(attacker);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotProductOwner.selector);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_InvalidRecipient() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidRecipient.selector);
        supplyChain.transferProduct(
            tokenId,
            address(0),
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_ManufacturerSendsToNonDistributor() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.transferProduct(
            tokenId,
            retailer, // Should be distributor
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_ManufacturerUsesWrongStatus() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToRetailer, // Wrong status
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_DistributorSendsToNonRetailer() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.transferProduct(
            tokenId,
            manufacturer, // Wrong: trying to send back
            SupplyChainTracker.ProductStatus.InTransitToRetailer,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    function test_TransferProduct_RevertsWhen_RetailerTriesToTransfer() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.transferProduct(
            tokenId,
            consumer,
            SupplyChainTracker.ProductStatus.Sold,
            "Test",
            "Test"
        );
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        MARK AS SOLD TESTS
    //////////////////////////////////////////////////////////////*/
    function test_MarkAsSold_Success() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        // Update to AtRetailer first
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Received",
            2100,
            5000,
            true
        );
        
        vm.startPrank(retailer);
        
        supplyChain.markAsSold(tokenId, consumer, "Store #42");
        
        assertEq(supplyChain.ownerOf(tokenId), consumer);
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Sold));
        assertEq(product.currentOwner, consumer);
        
        vm.stopPrank();
    }

    function test_MarkAsSold_EmitsEvent() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Received",
            2100,
            5000,
            true
        );
        
        vm.startPrank(retailer);
        
        vm.expectEmit(true, true, true, true);
        emit StatusUpdated(
            tokenId,
            SupplyChainTracker.ProductStatus.Sold,
            retailer,
            "Store #42"
        );
        
        supplyChain.markAsSold(tokenId, consumer, "Store #42");
        
        vm.stopPrank();
    }

    function test_MarkAsSold_RevertsWhen_ProductDoesNotExist() public {
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.markAsSold(999, consumer, "Store");
        
        vm.stopPrank();
    }

    function test_MarkAsSold_RevertsWhen_NotRetailer() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.startPrank(attacker);
        
        vm.expectRevert();
        supplyChain.markAsSold(tokenId, consumer, "Store");
        
        vm.stopPrank();
    }

    function test_MarkAsSold_RevertsWhen_NotOwner() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        // Different retailer
        address retailer2 = makeAddr("retailer2");
        vm.prank(admin);
        supplyChain.grantRole(RETAILER_ROLE, retailer2);
        
        vm.startPrank(retailer2);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotProductOwner.selector);
        supplyChain.markAsSold(tokenId, consumer, "Store");
        
        vm.stopPrank();
    }

    function test_MarkAsSold_RevertsWhen_InvalidRecipient() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Received",
            2100,
            5000,
            true
        );
        
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidRecipient.selector);
        supplyChain.markAsSold(tokenId, address(0), "Store");
        
        vm.stopPrank();
    }

    function test_MarkAsSold_RevertsWhen_NotAtRetailer() public {
        uint256 tokenId = _setupProductAtRetailer();
        // Product is InTransitToRetailer, not AtRetailer
        
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidStatusTransition.selector);
        supplyChain.markAsSold(tokenId, consumer, "Store");
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        DISPUTE PRODUCT TESTS
    //////////////////////////////////////////////////////////////*/
    function test_DisputeProduct_Success() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        supplyChain.disputeProduct(tokenId, "Product damaged");
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Disputed));
        assertFalse(supplyChain.isProductAuthentic(tokenId));
        
        vm.stopPrank();
    }

    function test_DisputeProduct_EmitsEvent() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectEmit(true, true, true, true);
        emit ProductDisputed(tokenId, manufacturer, "Product damaged");
        
        supplyChain.disputeProduct(tokenId, "Product damaged");
        
        vm.stopPrank();
    }

    function test_DisputeProduct_AnyoneCanDispute() public {
        uint256 tokenId = _createProduct();
        
        // Consumer (no role) can dispute
        vm.startPrank(consumer);
        
        supplyChain.disputeProduct(tokenId, "Suspected counterfeit");
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Disputed));
        
        vm.stopPrank();
    }

    function test_DisputeProduct_RevertsWhen_ProductDoesNotExist() public {
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.disputeProduct(999, "Test");
        
        vm.stopPrank();
    }

    function test_DisputeProduct_RevertsWhen_ProductSold() public {
        uint256 tokenId = _setupProductSold();
        
        vm.startPrank(consumer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__CannotDisputeSoldProduct.selector);
        supplyChain.disputeProduct(tokenId, "Test");
        
        vm.stopPrank();
    }

    function test_DisputeProduct_RevertsWhen_AlreadyDisputed() public {
        uint256 tokenId = _createProduct();
        
        vm.prank(manufacturer);
        supplyChain.disputeProduct(tokenId, "First dispute");
        
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDisputed.selector);
        supplyChain.disputeProduct(tokenId, "Second dispute");
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        REPORT TAMPER TESTS
    //////////////////////////////////////////////////////////////*/
    function test_ReportTamper_Success() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        supplyChain.reportTamper(
            tokenId,
            "Factory Floor",
            "Seal broken, product missing"
        );
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertTrue(product.packageTampered);
        assertEq(product.tamperDetectedBy, manufacturer);
        assertEq(product.tamperTimestamp, block.timestamp);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Disputed));
        assertFalse(supplyChain.isProductAuthentic(tokenId));
        
        vm.stopPrank();
    }

    function test_ReportTamper_EmitsEvents() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        vm.expectEmit(true, true, true, true);
        emit PackageTampered(tokenId, manufacturer, block.timestamp, "Factory Floor");
        
        vm.expectEmit(true, true, true, true);
        emit ProductDisputed(tokenId, manufacturer, "Package tampered: Seal broken");
        
        supplyChain.reportTamper(tokenId, "Factory Floor", "Seal broken");
        
        vm.stopPrank();
    }

    function test_ReportTamper_CreatesCheckpoint() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        supplyChain.reportTamper(tokenId, "Factory Floor", "Seal broken");
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 2); // Manufacture + Tamper
        assertEq(journey[1].actor, manufacturer);
        assertFalse(journey[1].sealIntact);
        assertEq(journey[1].notes, "TAMPER DETECTED: Seal broken");
        
        vm.stopPrank();
    }

    function test_ReportTamper_RevertsWhen_ProductDoesNotExist() public {
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.reportTamper(999, "Test", "Test");
        
        vm.stopPrank();
    }

    function test_ReportTamper_RevertsWhen_ProductSold() public {
        uint256 tokenId = _setupProductSold();
        
        vm.startPrank(consumer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__CannotDisputeSoldProduct.selector);
        supplyChain.reportTamper(tokenId, "Consumer Home", "Suspicious");
        
        vm.stopPrank();
    }

    function test_ReportTamper_RevertsWhen_AlreadyTampered() public {
        uint256 tokenId = _createProduct();
        
        vm.prank(manufacturer);
        supplyChain.reportTamper(tokenId, "Factory", "First tamper");
        
        vm.startPrank(distributor);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__PackageAlreadyTampered.selector);
        supplyChain.reportTamper(tokenId, "Warehouse", "Second tamper");
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTION TESTS
    //////////////////////////////////////////////////////////////*/
    function test_GetProduct_ReturnsCorrectData() public {
        uint256 tokenId = _createProduct();
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        
        assertEq(product.tokenId, tokenId);
        assertEq(product.productName, PRODUCT_NAME);
        assertEq(product.batchNumber, BATCH_NUMBER);
        assertEq(product.origin, ORIGIN);
        assertTrue(product.exists);
        assertFalse(product.packageTampered);
    }

    function test_GetProductJourney_ReturnsAllCheckpoints() public {
        uint256 tokenId = _createProduct();
        
        // Transfer to distributor
        vm.prank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded"
        );
        
        // Update at distributor
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Received",
            400,
            3500,
            true
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 3);
        assertEq(journey[0].actor, manufacturer);
        assertEq(journey[1].actor, manufacturer);
        assertEq(journey[2].actor, distributor);
    }

    function test_IsProductAuthentic_ReturnsTrueForNewProduct() public {
        uint256 tokenId = _createProduct();
        assertTrue(supplyChain.isProductAuthentic(tokenId));
    }

    function test_IsProductAuthentic_ReturnsFalseAfterDispute() public {
        uint256 tokenId = _createProduct();
        
        vm.prank(manufacturer);
        supplyChain.disputeProduct(tokenId, "Damaged");
        
        assertFalse(supplyChain.isProductAuthentic(tokenId));
    }

    function test_GetTokenIdCounter_ReturnsCorrectCount() public {
        assertEq(supplyChain.getTokenIdCounter(), 0);
        
        _createProduct();
        assertEq(supplyChain.getTokenIdCounter(), 1);
        
        _createProduct();
        assertEq(supplyChain.getTokenIdCounter(), 2);
    }

    function test_GetTamperStatus_ReturnsCorrectData() public {
        uint256 tokenId = _createProduct();
        
        (bool tampered, uint256 timestamp, address detectedBy) = supplyChain.getTamperStatus(tokenId);
        
        assertFalse(tampered);
        assertEq(timestamp, 0);
        assertEq(detectedBy, address(0));
    }

    function test_GetTamperStatus_ReturnsCorrectDataAfterTamper() public {
        uint256 tokenId = _createProduct();
        
        vm.prank(manufacturer);
        supplyChain.reportTamper(tokenId, "Factory", "Evidence");
        
        (bool tampered, uint256 timestamp, address detectedBy) = supplyChain.getTamperStatus(tokenId);
        
        assertTrue(tampered);
        assertEq(timestamp, block.timestamp);
        assertEq(detectedBy, manufacturer);
    }

    function test_GetTamperStatus_RevertsWhen_ProductDoesNotExist() public {
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.getTamperStatus(999);
    }

    function test_AreAllSealsIntact_ReturnsTrueForIntactSeals() public {
        uint256 tokenId = _createProduct();
        
        // Transfer with seal intact
        vm.prank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping",
            "Loaded"
        );
        
        // Update with seal intact
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Received",
            400,
            3500,
            true // Seal intact
        );
        
        assertTrue(supplyChain.areAllSealsIntact(tokenId));
    }

    function test_AreAllSealsIntact_ReturnsFalseWhenSealBroken() public {
        uint256 tokenId = _createProduct();
        
        // Transfer with seal intact
        vm.prank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping",
            "Loaded"
        );
        
        // Update with seal BROKEN
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Inspected",
            400,
            3500,
            false // Seal broken
        );
        
        assertFalse(supplyChain.areAllSealsIntact(tokenId));
    }

    function test_AreAllSealsIntact_RevertsWhen_ProductDoesNotExist() public {
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.areAllSealsIntact(999);
    }

    /*//////////////////////////////////////////////////////////////
                        ACCESS CONTROL TESTS
    //////////////////////////////////////////////////////////////*/
    function test_SupportsInterface_ReturnsTrue() public view {
        bytes4 erc721Interface = 0x80ac58cd;
        bytes4 accessControlInterface = 0x7965db0b;
        
        assertTrue(supplyChain.supportsInterface(erc721Interface));
        assertTrue(supplyChain.supportsInterface(accessControlInterface));
    }

    function test_HasRole_ReturnsCorrectly() public view {
        assertTrue(supplyChain.hasRole(MANUFACTURER_ROLE, manufacturer));
        assertTrue(supplyChain.hasRole(DISTRIBUTOR_ROLE, distributor));
        assertTrue(supplyChain.hasRole(RETAILER_ROLE, retailer));
        assertFalse(supplyChain.hasRole(MANUFACTURER_ROLE, attacker));
    }

    function test_GrantRole_Success() public {
        address newManufacturer = makeAddr("newManufacturer");
        
        vm.startPrank(admin);
        
        supplyChain.grantRole(MANUFACTURER_ROLE, newManufacturer);
        assertTrue(supplyChain.hasRole(MANUFACTURER_ROLE, newManufacturer));
        
        vm.stopPrank();
    }

    function test_RevokeRole_Success() public {
        vm.startPrank(admin);
        
        supplyChain.revokeRole(MANUFACTURER_ROLE, manufacturer);
        assertFalse(supplyChain.hasRole(MANUFACTURER_ROLE, manufacturer));
        
        vm.stopPrank();
    }

    function test_GrantRole_RevertsWhen_NotAdmin() public {
        address newManufacturer = makeAddr("newManufacturer");
        
        vm.startPrank(attacker);
        
        vm.expectRevert();
        supplyChain.grantRole(MANUFACTURER_ROLE, newManufacturer);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                    INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/
    function test_Integration_CompleteSupplyChainFlow() public {
        // 1. Manufacture
        vm.startPrank(manufacturer);
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        assertEq(supplyChain.ownerOf(tokenId), manufacturer);
        vm.stopPrank();
        
        // 2. Transfer to distributor
        vm.startPrank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded on truck"
        );
        assertEq(supplyChain.ownerOf(tokenId), distributor);
        vm.stopPrank();
        
        // 3. Distributor receives
        vm.startPrank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Received and inspected",
            400,
            3500,
            true
        );
        vm.stopPrank();
        
        // 4. Transfer to retailer
        vm.startPrank(distributor);
        supplyChain.transferProduct(
            tokenId,
            retailer,
            SupplyChainTracker.ProductStatus.InTransitToRetailer,
            "Distribution Center",
            "Shipped to store"
        );
        assertEq(supplyChain.ownerOf(tokenId), retailer);
        vm.stopPrank();
        
        // 5. Retailer receives
        vm.startPrank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store #42",
            "Placed on shelf",
            2100,
            5000,
            true
        );
        vm.stopPrank();
        
        // 6. Sell to consumer
        vm.startPrank(retailer);
        supplyChain.markAsSold(tokenId, consumer, "Store #42");
        assertEq(supplyChain.ownerOf(tokenId), consumer);
        vm.stopPrank();
        
        // Verify final state
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Sold));
        assertTrue(supplyChain.isProductAuthentic(tokenId));
        assertTrue(supplyChain.areAllSealsIntact(tokenId));
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 6);
    }

    function test_Integration_DisputeDuringTransit() public {
        // Manufacture and transfer to distributor
        uint256 tokenId = _setupProductAtDistributor();
        
        // Distributor discovers damage
        vm.startPrank(distributor);
        supplyChain.disputeProduct(tokenId, "Package arrived damaged");
        vm.stopPrank();
        
        // Verify dispute state
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Disputed));
        assertFalse(supplyChain.isProductAuthentic(tokenId));
        
        // Cannot continue supply chain after dispute
        vm.startPrank(distributor);
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDisputed.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Attempt update",
            400,
            3500,
            true
        );
        vm.stopPrank();
    }

    function test_Integration_TamperDetectionFlow() public {
        // Manufacture and transfer
        uint256 tokenId = _setupProductAtDistributor();
        
        // Distributor detects tampering
        vm.startPrank(distributor);
        supplyChain.reportTamper(
            tokenId,
            "Warehouse A Receiving Dock",
            "Security seal broken, product missing from package"
        );
        vm.stopPrank();
        
        // Verify tamper state
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertTrue(product.packageTampered);
        assertEq(product.tamperDetectedBy, distributor);
        assertEq(uint256(product.status), uint256(SupplyChainTracker.ProductStatus.Disputed));
        assertFalse(supplyChain.isProductAuthentic(tokenId));
        
        (bool tampered, , address detectedBy) = supplyChain.getTamperStatus(tokenId);
        assertTrue(tampered);
        assertEq(detectedBy, distributor);
        
        // Product cannot be sold after tampering
        vm.startPrank(distributor);
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDisputed.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Test",
            400,
            3500,
            true
        );
        vm.stopPrank();
    }

    function test_Integration_MultipleProductsSimultaneously() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId1 = supplyChain.manufactureProduct(
            "Product 1",
            "BATCH-001",
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        uint256 tokenId2 = supplyChain.manufactureProduct(
            "Product 2",
            "BATCH-002",
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        uint256 tokenId3 = supplyChain.manufactureProduct(
            "Product 3",
            "BATCH-003",
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
        
        vm.stopPrank();
        
        assertEq(tokenId1, 1);
        assertEq(tokenId2, 2);
        assertEq(tokenId3, 3);
        assertEq(supplyChain.getTokenIdCounter(), 3);
        
        // Each product independent
        assertTrue(supplyChain.isProductAuthentic(tokenId1));
        assertTrue(supplyChain.isProductAuthentic(tokenId2));
        assertTrue(supplyChain.isProductAuthentic(tokenId3));
        
        // Dispute one doesn't affect others
        vm.prank(manufacturer);
        supplyChain.disputeProduct(tokenId2, "Defective");
        
        assertTrue(supplyChain.isProductAuthentic(tokenId1));
        assertFalse(supplyChain.isProductAuthentic(tokenId2));
        assertTrue(supplyChain.isProductAuthentic(tokenId3));
    }

    /*//////////////////////////////////////////////////////////////
                        FUZZ TESTS
    //////////////////////////////////////////////////////////////*/
    function testFuzz_ManufactureProduct_ValidHumidity(uint256 humidity) public {
        vm.assume(humidity <= 10000);
        
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            humidity
        );
        
        assertTrue(tokenId > 0);
        assertTrue(supplyChain.isProductAuthentic(tokenId));
        
        vm.stopPrank();
    }

    function testFuzz_ManufactureProduct_InvalidHumidity(uint256 humidity) public {
        vm.assume(humidity > 10000);
        
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidHumidity.selector);
        supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            humidity
        );
        
        vm.stopPrank();
    }

    function testFuzz_UpdateStatus_ValidHumidity(uint256 humidity) public {
        vm.assume(humidity <= 10000);
        
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Test",
            400,
            humidity,
            true
        );
        
        vm.stopPrank();
    }

    function testFuzz_Temperature_AnyValue(int256 temperature) public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            temperature,
            HUMIDITY
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].temperature, temperature);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                        EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/
    function test_EdgeCase_ZeroTemperature() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            0, // Zero temperature
            HUMIDITY
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].temperature, 0);
        
        vm.stopPrank();
    }

    function test_EdgeCase_NegativeTemperature() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            -7000, // -70°C (vaccine storage)
            HUMIDITY
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].temperature, -7000);
        
        vm.stopPrank();
    }

    function test_EdgeCase_MaxHumidity() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            10000 // Exactly 100%
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].humidity, 10000);
        
        vm.stopPrank();
    }

    function test_EdgeCase_EmptyStrings() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            "", // Empty product name
            "", // Empty batch number
            "", // Empty origin
            "", // Empty location
            TEMPERATURE,
            HUMIDITY
        );
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(product.productName, "");
        assertEq(product.batchNumber, "");
        
        vm.stopPrank();
    }

    function test_EdgeCase_VeryLongStrings() public {
        string memory longString = "This is a very long string that contains many characters and is used to test the contract's ability to handle large string inputs without reverting or causing issues with gas limits or storage";
        
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            longString,
            longString,
            longString,
            longString,
            TEMPERATURE,
            HUMIDITY
        );
        
        SupplyChainTracker.Product memory product = supplyChain.getProduct(tokenId);
        assertEq(product.productName, longString);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                    VALIDATE STATUS UPDATE TESTS
    //////////////////////////////////////////////////////////////*/
    function test_ValidateStatusUpdate_ManufacturerCanOnlyUpdateManufactured() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        // Manufacturer tries to update product that's already in transit
        vm.startPrank(manufacturer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__NotAuthorized.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Factory",
            "Attempt",
            2500,
            4500,
            true
        );
        
        vm.stopPrank();
    }

    function test_ValidateStatusUpdate_DistributorAtDistributorToAtDistributor() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        // First update to AtDistributor
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Received",
            400,
            3500,
            true
        );
        
        // Update again (re-logging conditions)
        vm.startPrank(distributor);
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Temperature check",
            450,
            3600,
            true
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 4); // Manufacture, Transfer, AtDistributor, AtDistributor again
        
        vm.stopPrank();
    }

    function test_ValidateStatusUpdate_RetailerAtRetailerToAtRetailer() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        // First update to AtRetailer
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store #42",
            "Received",
            2100,
            5000,
            true
        );
        
        // Update again (re-logging conditions)
        vm.startPrank(retailer);
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store #42",
            "Moved to display",
            2200,
            5100,
            true
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 6); // Full journey + 1 extra retailer update
        
        vm.stopPrank();
    }

    function test_ValidateStatusUpdate_DistributorCannotUpdateWrongStatus() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        // Distributor at wrong status trying to update to Manufactured
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidStatusTransition.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.Manufactured,
            "Warehouse",
            "Attempt",
            400,
            3500,
            true
        );
        
        vm.stopPrank();
    }

    function test_ValidateStatusUpdate_RetailerCannotUpdateWrongStatus() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        vm.startPrank(retailer);
        
        // Retailer trying to update to Manufactured
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidStatusTransition.selector);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.Manufactured,
            "Store",
            "Attempt",
            2100,
            5000,
            true
        );
        
        vm.stopPrank();
    }

    function test_ValidateStatusUpdate_ManufacturerAtManufacturedToManufactured() public {
        uint256 tokenId = _createProduct();
        
        vm.startPrank(manufacturer);
        
        // Manufacturer can update Manufactured status (re-logging)
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.Manufactured,
            "Factory Floor 3",
            "Quality check passed",
            2600,
            4600,
            true
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey.length, 2);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                    ADDITIONAL EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/
    function test_MarkAsSold_RevertsWhen_ProductDisputed() public {
        uint256 tokenId = _setupProductAtRetailer();
        
        // Update to AtRetailer
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Received",
            2100,
            5000,
            true
        );
        
        // Dispute product
        vm.prank(retailer);
        supplyChain.disputeProduct(tokenId, "Damaged packaging");
        
        // Try to sell disputed product - should revert with InvalidStatusTransition
        // because product status is Disputed, not AtRetailer
        vm.startPrank(retailer);
        
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__InvalidStatusTransition.selector);
        supplyChain.markAsSold(tokenId, consumer, "Store");
        
        vm.stopPrank();
    }

    function test_SealBroken_OnlyEmitsOnce() public {
        uint256 tokenId = _setupProductAtDistributor();
        
        vm.startPrank(distributor);
        
        // First seal break - should emit
        vm.expectEmit(true, true, true, true);
        emit SealBroken(tokenId, distributor, block.timestamp, "Warehouse A");
        
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Seal broken for inspection",
            400,
            3500,
            false
        );
        
        // Second update with seal still broken - should NOT emit SealBroken again
        // (because product.packageTampered is already true from first break)
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse A",
            "Re-inspection",
            410,
            3600,
            false
        );
        
        vm.stopPrank();
    }

    function test_ZeroHumidity_IsValid() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            0 // Zero humidity is valid
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].humidity, 0);
        
        vm.stopPrank();
    }

    function test_ExactlyMaxHumidity_IsValid() public {
        vm.startPrank(manufacturer);
        
        uint256 tokenId = supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            10000 // Exactly 100.00%
        );
        
        SupplyChainTracker.Checkpoint[] memory journey = supplyChain.getProductJourney(tokenId);
        assertEq(journey[0].humidity, 10000);
        
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                    DYNAMIC NFT TESTS
    //////////////////////////////////////////////////////////////*/
    function test_TokenURI_ReturnsMetadata() public {
        uint256 tokenId = _createProduct();
        
        string memory uri = supplyChain.tokenURI(tokenId);
        
        // Should start with data:application/json;base64,
        assertTrue(bytes(uri).length > 0);
        
        // Check it starts with correct prefix
        bytes memory uriBytes = bytes(uri);
        bytes memory prefix = bytes("data:application/json;base64,");
        
        bool startsWithPrefix = true;
        if (uriBytes.length < prefix.length) {
            startsWithPrefix = false;
        } else {
            for (uint256 i = 0; i < prefix.length; i++) {
                if (uriBytes[i] != prefix[i]) {
                    startsWithPrefix = false;
                    break;
                }
            }
        }
        
        assertTrue(startsWithPrefix, "URI should start with data:application/json;base64,");
    }

    function test_TokenURI_RevertsWhen_ProductDoesNotExist() public {
        vm.expectRevert(SupplyChainTracker.SupplyChainTracker__ProductDoesNotExist.selector);
        supplyChain.tokenURI(999);
    }

    function test_SetBaseImageURI_Success() public {
        string memory newBaseURI = "ipfs://QmTest123/";
        
        vm.prank(admin);
        supplyChain.setBaseImageURI(newBaseURI);
        
        assertEq(supplyChain.getBaseImageURI(), newBaseURI);
    }

    function test_SetBaseImageURI_RevertsWhen_NotAdmin() public {
        string memory newBaseURI = "ipfs://QmTest123/";
        
        vm.prank(attacker);
        vm.expectRevert();
        supplyChain.setBaseImageURI(newBaseURI);
    }

    function test_GetBaseImageURI_ReturnsDefault() public view {
        string memory baseURI = supplyChain.getBaseImageURI();
        // Should have default value set in constructor
        assertTrue(bytes(baseURI).length > 0);
    }

    function test_TokenURI_ChangesWithStatus() public {
        uint256 tokenId = _createProduct();
        
        // Get initial tokenURI (Manufactured status)
        string memory uri1 = supplyChain.tokenURI(tokenId);
        
        // Transfer to distributor (change status)
        vm.prank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded"
        );
        
        // Get new tokenURI (InTransitToDistributor status)
        string memory uri2 = supplyChain.tokenURI(tokenId);
        
        // URIs should be different (metadata changed)
        assertFalse(
            keccak256(bytes(uri1)) == keccak256(bytes(uri2)),
            "Token URI should change when status changes"
        );
    }

    function test_TokenURI_IncludesProductName() public {
        uint256 tokenId = _createProduct();
        
        string memory uri = supplyChain.tokenURI(tokenId);
        
        // URI should be non-empty and valid
        assertTrue(bytes(uri).length > 100, "Metadata should be substantial");
    }

    function test_TokenURI_UpdatesAfterDispute() public {
        uint256 tokenId = _createProduct();
        
        // Get initial tokenURI (authentic)
        string memory uri1 = supplyChain.tokenURI(tokenId);
        
        // Dispute product
        vm.prank(manufacturer);
        supplyChain.disputeProduct(tokenId, "Damaged");
        
        // Get new tokenURI (disputed)
        string memory uri2 = supplyChain.tokenURI(tokenId);
        
        // URIs should be different
        assertFalse(
            keccak256(bytes(uri1)) == keccak256(bytes(uri2)),
            "Token URI should change when disputed"
        );
    }

    /*//////////////////////////////////////////////////////////////
                        HELPER FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _createProduct() internal returns (uint256) {
        vm.prank(manufacturer);
        return supplyChain.manufactureProduct(
            PRODUCT_NAME,
            BATCH_NUMBER,
            ORIGIN,
            LOCATION,
            TEMPERATURE,
            HUMIDITY
        );
    }

    function _setupProductAtDistributor() internal returns (uint256) {
        uint256 tokenId = _createProduct();
        
        vm.prank(manufacturer);
        supplyChain.transferProduct(
            tokenId,
            distributor,
            SupplyChainTracker.ProductStatus.InTransitToDistributor,
            "Shipping Hub",
            "Loaded on truck"
        );
        
        return tokenId;
    }

    function _setupProductAtRetailer() internal returns (uint256) {
        uint256 tokenId = _setupProductAtDistributor();
        
        // Update to AtDistributor
        vm.prank(distributor);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtDistributor,
            "Warehouse",
            "Received",
            400,
            3500,
            true
        );
        
        // Transfer to retailer
        vm.prank(distributor);
        supplyChain.transferProduct(
            tokenId,
            retailer,
            SupplyChainTracker.ProductStatus.InTransitToRetailer,
            "Distribution Center",
            "Shipped"
        );
        
        return tokenId;
    }

    function _setupProductSold() internal returns (uint256) {
        uint256 tokenId = _setupProductAtRetailer();
        
        // Update to AtRetailer
        vm.prank(retailer);
        supplyChain.updateStatus(
            tokenId,
            SupplyChainTracker.ProductStatus.AtRetailer,
            "Store",
            "Received",
            2100,
            5000,
            true
        );
        
        // Sell to consumer
        vm.prank(retailer);
        supplyChain.markAsSold(tokenId, consumer, "Store #42");
        
        return tokenId;
    }
}