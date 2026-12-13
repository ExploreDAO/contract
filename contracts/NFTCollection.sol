// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {ERC721Utils} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Utils.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @notice Businesses attest visits off-chain and issue one souvenir per wallet per venue.
contract NFTCollection is ERC721URIStorage, Ownable2Step, ReentrancyGuard {
    error InvalidSupply();
    error InvalidVenue();
    error InvalidMetadata();
    error InvalidVisitor();
    error UnauthorizedIssuer();
    error AlreadyCollected();
    error IssuancePaused();
    error SoldOut();
    error InvalidBatchSize();

    event VenueIssuerUpdated(string venueId, address indexed issuer);
    event VisitIssued(string venueId, address indexed issuer, address indexed visitor, uint256 indexed tokenId);
    event MintingToggled(bool enabled);

    uint256 public immutable maxSupply;
    bool public mintingEnabled = true;
    uint256 private totalMinted;
    mapping(string venueId => address) public venueIssuer;
    mapping(string venueId => mapping(address visitor => bool)) public hasCollected;
    mapping(uint256 tokenId => string) public venueOf;
    mapping(address visitor => uint256) public mintedPerAddress;

    constructor(string memory name_, string memory symbol_, uint256 supply) ERC721(name_, symbol_) Ownable(msg.sender) {
        if (supply == 0) revert InvalidSupply();
        maxSupply = supply;
    }

    /// @dev Set issuer to address(0) to revoke a business without resetting its claim history.
    function setVenueIssuer(string calldata venueId, address issuer) external onlyOwner {
        bytes calldata id = bytes(venueId);
        if (id.length == 0 || id.length > 32) revert InvalidVenue();
        bool afterDash = true;
        for (uint256 i; i < id.length; ++i) {
            bytes1 c = id[i];
            if (c == "-") {
                if (afterDash) revert InvalidVenue();
                afterDash = true;
            } else {
                if (!(c >= "a" && c <= "z" || c >= "0" && c <= "9")) revert InvalidVenue();
                afterDash = false;
            }
        }
        if (afterDash) revert InvalidVenue();
        venueIssuer[venueId] = issuer;
        emit VenueIssuerUpdated(venueId, issuer);
    }

    function issue(string calldata venueId, address visitor, string calldata metadataURI)
        external
        nonReentrant
        returns (uint256)
    {
        _checkIssue(venueId, metadataURI);
        return _issue(venueId, visitor, metadataURI);
    }

    /// @notice Issue one shared design to a group. Any failed visit reverts the whole group.
    function issueBatch(string calldata venueId, address[] calldata visitors, string calldata metadataURI)
        external
        nonReentrant
    {
        if (visitors.length == 0 || visitors.length > 20) revert InvalidBatchSize();
        _checkIssue(venueId, metadataURI);
        for (uint256 i; i < visitors.length; ++i) {
            _issue(venueId, visitors[i], metadataURI);
        }
    }

    function _checkIssue(string calldata venueId, string calldata metadataURI) private view {
        if (!mintingEnabled) revert IssuancePaused();
        if (venueIssuer[venueId] != msg.sender) revert UnauthorizedIssuer();
        bytes calldata uri = bytes(metadataURI);
        if (uri.length < 8 || uri.length > 256) revert InvalidMetadata();
        if (bytes7(uri[:7]) != "ipfs://" && (uri.length < 9 || bytes8(uri[:8]) != "https://")) {
            revert InvalidMetadata();
        }
        for (uint256 i; i < uri.length; ++i) {
            if (uri[i] <= 0x20 || uri[i] >= 0x7f) revert InvalidMetadata();
        }
    }

    function _issue(string calldata venueId, address visitor, string calldata metadataURI)
        private
        returns (uint256 tokenId)
    {
        if (visitor == address(0)) revert InvalidVisitor();
        if (hasCollected[venueId][visitor]) revert AlreadyCollected();
        if (totalMinted == maxSupply) revert SoldOut();

        tokenId = ++totalMinted;
        hasCollected[venueId][visitor] = true;
        ++mintedPerAddress[visitor];
        venueOf[tokenId] = venueId;
        // Complete the metadata and claim record before invoking a contract wallet.
        _mint(visitor, tokenId);
        _setTokenURI(tokenId, metadataURI);
        emit VisitIssued(venueId, msg.sender, visitor, tokenId);
        ERC721Utils.checkOnERC721Received(msg.sender, address(0), visitor, tokenId, "");
    }

    function toggleMinting() external onlyOwner {
        mintingEnabled = !mintingEnabled;
        emit MintingToggled(mintingEnabled);
    }

    function getTotalMinted() external view returns (uint256) {
        return totalMinted;
    }

    function getRemainingSupply() external view returns (uint256) {
        return maxSupply - totalMinted;
    }
}
