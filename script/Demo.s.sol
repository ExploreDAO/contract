// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {ERC721Holder} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";
import {NFTCollection} from "../contracts/NFTCollection.sol";

// Local simulation only. The script stands in for staff confirming each activity.
contract Demo {
    function run() external returns (uint256 stopsCollected) {
        NFTCollection collection = new NFTCollection("ExploreDAO", "EXPLORE", 100);
        address visitor = address(new DemoVisitor());
        DemoVenue cafe = new DemoVenue();
        DemoVenue studio = new DemoVenue();

        collection.setVenueIssuer("harbor-roast", address(cafe));
        collection.setVenueIssuer("clay-room", address(studio));
        cafe.stamp(collection, "harbor-roast", visitor, "https://example.org/first-pour.json");
        studio.stamp(collection, "clay-room", visitor, "https://example.org/first-pot.json");
        stopsCollected = collection.balanceOf(visitor);
        assert(stopsCollected == 2);
    }
}

contract DemoVenue {
    address private immutable operator = msg.sender;

    function stamp(NFTCollection collection, string calldata venueId, address visitor, string calldata uri) external {
        require(msg.sender == operator, "Staff only");
        collection.issue(venueId, visitor, uri);
    }
}

contract DemoVisitor is ERC721Holder {}
