// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {IERC721Receiver} from "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuardTransient} from "@openzeppelin/contracts/utils/ReentrancyGuardTransient.sol";
import {NFTCollection} from "../contracts/NFTCollection.sol";

interface Vm {
    function warp(uint256 time) external;
    function prank(address sender) external;
    function expectRevert(bytes4 selector) external;
    function expectRevert(bytes calldata reason) external;
}

abstract contract VisitFixture {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address internal constant CAFE = address(10001);
    address internal constant STUDIO = address(10002);
    address internal constant VISITOR = address(10003);
    string internal constant URI = "https://example.org/souvenir.json";
    NFTCollection internal collection;

    function setUp() public {
        collection = new NFTCollection("ExploreDAO", "EXPLORE", 2);
        collection.setVenueIssuer("harbor-roast", CAFE);
        collection.setVenueIssuer("clay-room", STUDIO);
    }

    function _optIn(string memory venue, address visitor, address issuer, string memory uri) internal {
        vm.prank(visitor);
        collection.consentToVisit(venue, issuer, uri, block.timestamp + 1 hours);
    }

    function _coffee(address visitor) internal {
        _optIn("harbor-roast", visitor, CAFE, URI);
    }
}

contract NFTCollectionTest is VisitFixture {
    function testDiscoverTwoBusinesses() public {
        _coffee(VISITOR);
        _optIn("clay-room", VISITOR, STUDIO, "ipfs://example");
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
        _coffee(visitor);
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
        collection.setMintingEnabled(false);
    }

    function testPauseRevokeAndRotateIssuer() public {
        collection.setMintingEnabled(false);
        vm.expectRevert(NFTCollection.IssuancePaused.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        collection.setMintingEnabled(true);
        collection.setVenueIssuer("harbor-roast", address(0));
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        collection.setVenueIssuer("harbor-roast", STUDIO);
        _optIn("harbor-roast", VISITOR, STUDIO, URI);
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
        string[13] memory uris = [
            "",
            "ipfs://",
            "https://",
            "http://example.org",
            "https://a b",
            "ipfs://x\n",
            "https://a@b.com/a",
            "https:///path",
            "https://a/../b",
            "ipfs://a#b",
            "https://a/?b",
            "https://a/.hidden",
            "https://a:8000"
        ];
        for (uint256 i; i < uris.length; ++i) {
            vm.expectRevert(NFTCollection.InvalidMetadata.selector);
            _coffeeWithURI(uris[i]);
        }
        vm.expectRevert(NFTCollection.InvalidMetadata.selector);
        _coffeeWithURI(string.concat("https://", string(new bytes(249))));
    }

    function _coffeeWithURI(string memory uri) private {
        _optIn("harbor-roast", VISITOR, CAFE, uri);
    }
}

contract BatchTest is VisitFixture, IERC721Receiver {
    function testBatchIsAtomic() public {
        _coffee(VISITOR);
        _coffee(STUDIO);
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
        _coffee(wallet);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721InvalidReceiver.selector, wallet));
        vm.prank(CAFE);
        collection.issue("harbor-roast", wallet, URI);
        assert(collection.getTotalMinted() == 0 && !collection.hasCollected("harbor-roast", wallet));
    }

    function testContractWalletSeesMetadataAndCannotReenter() public {
        collection.setVenueIssuer("art", address(this));
        _coffee(address(this));
        vm.prank(CAFE);
        collection.issue("harbor-roast", address(this), URI);
        assert(collection.getTotalMinted() == 1);
    }

    function onERC721Received(address, address, uint256 tokenId, bytes calldata) external returns (bytes4) {
        assert(msg.sender == address(collection));
        assert(keccak256(bytes(collection.tokenURI(tokenId))) == keccak256(bytes(URI)));
        assert(collection.hasCollected("harbor-roast", address(this)));
        vm.expectRevert(ReentrancyGuardTransient.ReentrancyGuardReentrantCall.selector);
        collection.issue("art", VISITOR, URI);
        return IERC721Receiver.onERC721Received.selector;
    }
}

contract ConsentTest is VisitFixture {
    function testVisitorMayReplaceOnlyTheirOwnConsent() public {
        _coffee(VISITOR);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.cancelConsent("harbor-roast");
        string memory revised = "https://exploredao.github.io/website/metadata/harbor-roast.json";
        _optIn("harbor-roast", VISITOR, CAFE, revised);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, revised);
        assert(keccak256(bytes(collection.tokenURI(1))) == keccak256(bytes(revised)));
    }

    function testLimitsAndSupplyBeforeConsent() public {
        vm.expectRevert(NFTCollection.InvalidVenue.selector);
        collection.setVenueLimit("unknown", 1);
        vm.expectRevert(NFTCollection.InvalidSupply.selector);
        collection.setVenueLimit("harbor-roast", 3);
        collection.setVenueLimit("harbor-roast", 0);
        vm.expectRevert(NFTCollection.SoldOut.selector);
        _coffee(VISITOR);
        _optIn("clay-room", VISITOR, STUDIO, URI);
        vm.prank(STUDIO);
        collection.issue("clay-room", VISITOR, URI);
        assert(collection.venueMinted("clay-room") == 1 && collection.getRemainingSupply() == 1);
    }

    function testMetadataAuthorityAndPathBoundaries() public {
        string[3] memory invalid = ["https://a-/path", "https://a.-b/file.json", "https://a/path//file"];
        for (uint256 i; i < invalid.length; ++i) {
            vm.expectRevert(NFTCollection.InvalidMetadata.selector);
            _optIn("harbor-roast", VISITOR, CAFE, invalid[i]);
        }
        _optIn("harbor-roast", VISITOR, CAFE, "https://sample-host.org/art/First_pour.json");
    }

    function testConsentIsVisitorVenueAndMetadataSpecific() public {
        _coffee(VISITOR);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", STUDIO, URI);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(STUDIO);
        collection.issue("clay-room", VISITOR, URI);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, "ipfs://other");
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        (bytes32 hash, uint256 revision, uint256 deadline) = collection.consents("harbor-roast", VISITOR);
        assert(hash == 0 && revision == 0 && deadline == 0);
        vm.expectRevert(NFTCollection.AlreadyCollected.selector);
        _coffee(VISITOR);
    }

    function testReinstatementDoesNotRestoreConsent() public {
        _coffee(VISITOR);
        collection.setVenueIssuer("harbor-roast", address(0));
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        _coffee(VISITOR);
        collection.setVenueIssuer("harbor-roast", CAFE);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        _coffee(VISITOR);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
    }

    function testInvalidConsentCannotBeRegistered() public {
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        _optIn("harbor-roast", VISITOR, STUDIO, URI);
        vm.expectRevert(NFTCollection.UnauthorizedIssuer.selector);
        _optIn("unknown", VISITOR, address(0), URI);
        vm.expectRevert(NFTCollection.InvalidDeadline.selector);
        collection.consentToVisit("harbor-roast", CAFE, URI, block.timestamp);
        vm.expectRevert(NFTCollection.InvalidDeadline.selector);
        collection.consentToVisit("harbor-roast", CAFE, URI, block.timestamp + 1 days + 1);
    }

    function testCancelDuringPause() public {
        _coffee(VISITOR);
        collection.setMintingEnabled(false);
        collection.setMintingEnabled(false);
        vm.expectRevert(NFTCollection.IssuancePaused.selector);
        _coffee(VISITOR);
        vm.prank(VISITOR);
        collection.cancelConsent("harbor-roast");
        collection.setMintingEnabled(true);
        vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
    }

    function testFuzzExpiryBoundary(uint32 secondsAhead, bool beforeDeadline) public {
        uint256 deadline = block.timestamp + 1 + secondsAhead % 1 days;
        vm.prank(VISITOR);
        collection.consentToVisit("harbor-roast", CAFE, URI, deadline);
        vm.warp(beforeDeadline ? deadline - 1 : deadline);
        if (!beforeDeadline) vm.expectRevert(NFTCollection.MissingConsent.selector);
        vm.prank(CAFE);
        collection.issue("harbor-roast", VISITOR, URI);
        assert(collection.hasCollected("harbor-roast", VISITOR) == beforeDeadline);
    }

    function testFuzzLimitRollsBackBatchAndDoesNotConsumeGrants(uint8 rawLimit) public {
        uint256 limit = rawLimit % 3;
        _coffee(VISITOR);
        _coffee(STUDIO);
        collection.setVenueLimit("harbor-roast", limit);
        address[] memory visitors = new address[](2);
        visitors[0] = VISITOR;
        visitors[1] = STUDIO;
        if (limit < 2) vm.expectRevert(NFTCollection.SoldOut.selector);
        vm.prank(CAFE);
        collection.issueBatch("harbor-roast", visitors, URI);
        if (limit < 2) {
            assert(collection.getTotalMinted() == 0 && collection.venueMinted("harbor-roast") == 0);
            collection.setVenueLimit("harbor-roast", 2);
            vm.prank(CAFE);
            collection.issueBatch("harbor-roast", visitors, URI);
        }
        assert(collection.getTotalMinted() == 2 && collection.venueMinted("harbor-roast") == 2);
        assert(collection.getRemainingSupply() == 0);
        vm.expectRevert(NFTCollection.InvalidSupply.selector);
        collection.setVenueLimit("harbor-roast", 1);
    }
}

contract StandardsTest is VisitFixture {
    function testStandardInterfacesAndUnknownToken() public {
        assert(collection.supportsInterface(0x01ffc9a7)); // ERC-165
        assert(collection.supportsInterface(0x80ac58cd)); // ERC-721
        assert(collection.supportsInterface(0x5b5e139f)); // ERC-721 metadata
        assert(!collection.supportsInterface(0xffffffff));
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721NonexistentToken.selector, 1));
        collection.tokenURI(1);
    }

    function testApprovedTransferDuringIssuancePause() public {
        _coffee(VISITOR);
        vm.prank(CAFE);
        uint256 id = collection.issue("harbor-roast", VISITOR, URI);
        collection.setMintingEnabled(false);
        vm.prank(VISITOR);
        collection.approve(STUDIO, id);
        vm.prank(STUDIO);
        collection.safeTransferFrom(VISITOR, CAFE, id);
        assert(collection.ownerOf(id) == CAFE && collection.getApproved(id) == address(0));
        assert(collection.hasCollected("harbor-roast", VISITOR) && !collection.hasCollected("harbor-roast", CAFE));
        assert(collection.mintedPerAddress(CAFE) == 0 && collection.balanceOf(CAFE) == 1);
        assert(keccak256(bytes(collection.tokenURI(id))) == keccak256(bytes(URI)));
    }

    function testTwoStepOwnerTransferAndIssuerLimit() public {
        vm.expectRevert(NFTCollection.OwnerRequired.selector);
        collection.renounceOwnership();
        collection.transferOwnership(STUDIO);
        assert(collection.pendingOwner() == STUDIO && collection.owner() == address(this));
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, STUDIO));
        vm.prank(STUDIO);
        collection.setVenueLimit("harbor-roast", 1);
        vm.prank(STUDIO);
        collection.acceptOwnership();
        vm.prank(STUDIO);
        collection.setVenueLimit("harbor-roast", 1);
        vm.prank(STUDIO);
        collection.setVenueIssuer("harbor-roast", STUDIO);
        assert(collection.owner() == STUDIO && collection.venueLimit("harbor-roast") == 1);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, address(this)));
        collection.setMintingEnabled(false);
    }
}
