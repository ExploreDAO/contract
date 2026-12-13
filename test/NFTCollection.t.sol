// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {IERC721Receiver} from "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {NFTCollection} from "../contracts/NFTCollection.sol";

interface Vm {
    function prank(address sender) external;
    function expectRevert(bytes4 selector) external;
    function expectRevert(bytes calldata reason) external;
}

contract NFTCollectionTest is IERC721Receiver {
    Vm private constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address private constant CAFE = address(10001);
    address private constant STUDIO = address(10002);
    address private constant VISITOR = address(10003);
    string private constant URI = "https://example.org/souvenir.json";
    NFTCollection private collection;

    function setUp() public {
        collection = new NFTCollection("ExploreDAO", "EXPLORE", 2);
        collection.setVenueIssuer("harbor-roast", CAFE);
        collection.setVenueIssuer("clay-room", STUDIO);
    }

    function testDiscoverTwoBusinesses() public {
        vm.prank(CAFE);
        uint256 first = collection.issue("harbor-roast", VISITOR, URI);
        vm.prank(STUDIO);
        uint256 second = collection.issue("clay-room", VISITOR, "ipfs://example");
        assert(first == 1 && second == 2);
        assert(collection.ownerOf(first) == VISITOR && collection.ownerOf(second) == VISITOR);
        assert(keccak256(bytes(collection.venueOf(first))) == keccak256("harbor-roast"));
        assert(keccak256(bytes(collection.tokenURI(first))) == keccak256(bytes(URI)));
        assert(collection.getRemainingSupply() == 0 && collection.mintedPerAddress(VISITOR) == 2);
        vm.expectRevert(NFTCollection.SoldOut.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", STUDIO, URI);
    }

    function testFuzzDuplicateAfterTransfer(address visitor) public {
        if (visitor == address(0) || visitor.code.length != 0) return;
        vm.prank(CAFE);
        uint256 id = collection.issue("harbor-roast", visitor, URI);
        vm.prank(visitor);
        collection.transferFrom(visitor, STUDIO, id);
        assert(collection.ownerOf(id) == STUDIO && collection.hasCollected("harbor-roast", visitor));
        vm.expectRevert(NFTCollection.AlreadyCollected.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", visitor, URI);
    }

    function testOwnerCannotIssueForBusiness() public {
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        collection.issue("harbor-roast", VISITOR, URI);
    }

    function testCrossVenueAndUnregisteredClaimsFail() public {
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        vm.prank(STUDIO);
        collection.issue("harbor-roast", VISITOR, URI);
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        vm.prank(CAFE);
        collection.issue("new-place", VISITOR, URI);
    }

    function testOnlyOwnerCanAdminister() public {
        bytes memory reason = abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, CAFE);
        vm.expectRevert(reason);
        vm.prank(CAFE);
        collection.setVenueIssuer("clay-room", CAFE);
        vm.expectRevert(reason);
        vm.prank(CAFE);
        collection.toggleMinting();
    }

    function testPauseRevokeAndRotateIssuer() public {
        collection.toggleMinting();
        vm.expectRevert(NFTCollection.IssuancePaused.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        collection.toggleMinting();
        collection.setVenueIssuer("harbor-roast", address(0));
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        collection.setVenueIssuer("harbor-roast", STUDIO);
        vm.prank(STUDIO);
        collection.issue("harbor-roast", VISITOR, URI);
        assert(collection.balanceOf(VISITOR) == 1);
    }

    function testInvalidVenues() public {
        string[7] memory ids = ["", "-a", "a-", "a--b", "Cafe", "a b", "123456789012345678901234567890123"];
        for (uint256 i; i < ids.length; ++i) {
            vm.expectRevert(NFTCollection.InvalidVenue.selector);
            collection.setVenueIssuer(ids[i], CAFE);
        }
        collection.setVenueIssuer("12345678901234567890123456789012", CAFE);
    }

    function testInvalidInputs() public {
        vm.expectRevert(NFTCollection.InvalidSupply.selector);
        new NFTCollection("Explore", "EXP", 0);
        vm.expectRevert(NFTCollection.InvalidVisitor.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", address(0), URI);
        string[6] memory uris = ["", "ipfs://", "https://", "http://example.org", "https://a b", "ipfs://x\n"];
        for (uint256 i; i < uris.length; ++i) {
            vm.expectRevert(NFTCollection.InvalidMetadata.selector);
            vm.prank(CAFE);
            collection.issue("harbor-roast", VISITOR, uris[i]);
        }
        vm.expectRevert(NFTCollection.InvalidMetadata.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, string.concat("https://", string(new bytes(249))));
    }

    function testBatchIsAtomic() public {
        address[] memory group = new address[](2);
        group[0] = VISITOR;
        group[1] = VISITOR;
        vm.expectRevert(NFTCollection.AlreadyCollected.selector);
        vm.prank(CAFE);
        collection.issueBatch("harbor-roast", group, URI);
        assert(!collection.hasCollected("harbor-roast", VISITOR) && collection.getTotalMinted() == 0);
        group[1] = STUDIO;
        vm.prank(CAFE);
        collection.issueBatch("harbor-roast", group, URI);
        assert(collection.ownerOf(1) == VISITOR && collection.ownerOf(2) == STUDIO);
    }

    function testBatchBoundsAndAuthorization() public {
        vm.expectRevert(NFTCollection.InvalidBatchSize.selector);
        vm.prank(CAFE);
        collection.issueBatch("harbor-roast", new address[](0), URI);
        vm.expectRevert(NFTCollection.InvalidBatchSize.selector);
        vm.prank(CAFE);
        collection.issueBatch("harbor-roast", new address[](21), URI);
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        vm.prank(VISITOR);
        collection.issueBatch("harbor-roast", new address[](1), URI);
    }

    function testRejectingWalletRollsBack() public {
        address wallet = address(collection);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, wallet));
        vm.prank(CAFE);
        collection.issue("harbor-roast", wallet, URI);
        assert(collection.getTotalMinted() == 0 && !collection.hasCollected("harbor-roast", wallet));
    }

    function testContractWalletSeesMetadataAndCannotReenter() public {
        collection.setVenueIssuer("art", address(this));
        vm.prank(CAFE);
        collection.issue("harbor-roast", address(this), URI);
        assert(collection.getTotalMinted() == 1);
    }

    function onERC721Received(address, address, uint256 tokenId, bytes calldata) external returns (bytes4) {
        assert(msg.sender == address(collection));
        assert(keccak256(bytes(collection.tokenURI(tokenId))) == keccak256(bytes(URI)));
        assert(collection.hasCollected("harbor-roast", address(this)));
        vm.expectRevert(ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        collection.issue("art", VISITOR, URI);
        return IERC721Receiver.onERC721Received.selector;
    }
}
