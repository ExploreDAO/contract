// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {ERC721Holder} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";
import {NFTCollection} from "../contracts/NFTCollection.sol";

/// @notice Simulate a consenting visitor and three independent businesses without broadcasting.
contract Demo {
    function run() external returns (uint256 stopsCollected) {
        NFTCollection collection = new NFTCollection("ExploreDAO", "EXPLORE", 100);
        DemoVisitor visitor = new DemoVisitor();
        _visit(collection, visitor, "harbor-roast");
        _visit(collection, visitor, "clay-room");
        _visit(collection, visitor, "night-garden");
        stopsCollected = collection.balanceOf(address(visitor));
        assert(stopsCollected == 3);
    }

    function _visit(NFTCollection collection, DemoVisitor visitor, string memory id) private {
        DemoVenue venue = new DemoVenue();
        string memory uri = string.concat("https://exploredao.github.io/website/metadata/", id, ".json");
        collection.setVenueIssuer(id, address(venue));
        collection.setVenueLimit(id, 25);
        visitor.optIn(collection, id, address(venue), uri);
        uint256 tokenId = venue.stamp(collection, id, address(visitor), uri);
        assert(collection.ownerOf(tokenId) == address(visitor));
        assert(keccak256(bytes(collection.tokenURI(tokenId))) == keccak256(bytes(uri)));
    }
}

contract DemoVenue {
    address private immutable operator = msg.sender;

    function stamp(NFTCollection collection, string calldata venueId, address visitor, string calldata uri)
        external
        returns (uint256)
    {
        require(msg.sender == operator, "Staff only");
        return collection.issue(venueId, visitor, uri);
    }
}

contract DemoVisitor is ERC721Holder {
    address private immutable controller = msg.sender;

    function optIn(NFTCollection collection, string calldata id, address venue, string calldata uri) external {
        require(msg.sender == controller, "Visitor only");
        collection.consentToVisit(id, venue, uri, block.timestamp + 1 hours);
    }
}
