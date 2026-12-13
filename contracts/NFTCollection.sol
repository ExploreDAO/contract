// SPDX-License-Identifier: MIT
pragma solidity 0.8.39;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721Utils} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Utils.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Ownable2Step} from "@openzeppelin/contracts/access/Ownable2Step.sol";
import {ReentrancyGuardTransient} from "@openzeppelin/contracts/utils/ReentrancyGuardTransient.sol";

/// @notice A venue verifies participation off-chain. A visitor opts in to that venue's exact design.
/// @dev Requires a Cancun-compatible chain. Public station IDs grant no authority to mint.
contract NFTCollection is ERC721, Ownable2Step, ReentrancyGuardTransient {
    error InvalidSupply();
    error InvalidVenue();
    error InvalidMetadata();
    error InvalidVisitor();
    error UnauthorizedIssuer();
    error AlreadyCollected();
    error IssuancePaused();
    error SoldOut();
    error InvalidBatchSize();
    error InvalidDeadline();
    error MissingConsent();
    error OwnerRequired();

    event VenueIssuerUpdated(string venueId, address indexed issuer, uint256 revision);
    event VenueLimitUpdated(string venueId, uint256 limit);
    event VisitConsent(
        string venueId, address indexed visitor, address indexed issuer, bytes32 uriHash, uint256 deadline
    );
    event ConsentCancelled(string venueId, address indexed visitor);
    event VisitIssued(string venueId, address indexed issuer, address indexed visitor, uint256 indexed tokenId);
    event MintingEnabled(bool enabled);

    struct Consent {
        bytes32 uriHash;
        uint256 revision;
        uint256 deadline;
    }

    uint256 public immutable maxSupply;
    bool public mintingEnabled = true;
    uint256 private totalMinted;
    mapping(string venueId => address) public venueIssuer;
    mapping(string venueId => uint256) public issuerRevision;
    mapping(string venueId => uint256) public venueLimit;
    mapping(string venueId => uint256) public venueMinted;
    mapping(string venueId => mapping(address visitor => Consent)) public consents;
    mapping(string venueId => mapping(address visitor => bool)) public hasCollected;
    mapping(uint256 tokenId => string) public venueOf;
    mapping(uint256 tokenId => string) private metadata;
    mapping(address visitor => uint256) public mintedPerAddress;

    constructor(string memory name_, string memory symbol_, uint256 supply) ERC721(name_, symbol_) Ownable(msg.sender) {
        if (supply == 0) revert InvalidSupply();
        maxSupply = supply;
    }

    /// @notice Set zero to revoke. Every change invalidates outstanding consent, including a rotation back.
    function setVenueIssuer(string calldata venueId, address issuer) external onlyOwner nonReentrant {
        bytes calldata id = bytes(venueId);
        if (id.length == 0 || id.length > 32) revert InvalidVenue();
        bool afterDash = true;
        for (uint256 i; i < id.length; ++i) {
            bytes1 c = id[i];
            if (c == "-") {
                if (afterDash) revert InvalidVenue();
                afterDash = true;
            } else {
                if (!_alphanumeric(c)) revert InvalidVenue();
                afterDash = false;
            }
        }
        if (afterDash) revert InvalidVenue();
        if (issuerRevision[venueId] == 0) venueLimit[venueId] = maxSupply;
        venueIssuer[venueId] = issuer;
        emit VenueIssuerUpdated(venueId, issuer, ++issuerRevision[venueId]);
    }

    /// @notice Limit a business's lifetime issuance. The global cap also applies.
    function setVenueLimit(string calldata venueId, uint256 limit) external onlyOwner nonReentrant {
        if (issuerRevision[venueId] == 0) revert InvalidVenue();
        if (limit < venueMinted[venueId] || limit > maxSupply) revert InvalidSupply();
        venueLimit[venueId] = limit;
        emit VenueLimitUpdated(venueId, limit);
    }

    /// @notice Consent is public, specific to the current issuer and exact URI, and valid for up to one day.
    function consentToVisit(string calldata venueId, address issuer, string calldata metadataURI, uint256 deadline)
        external
        nonReentrant
    {
        _checkIssuer(venueId, issuer);
        _checkAvailability(venueId, msg.sender);
        // Deadlines use chain time. A visitor should allow for inclusion delay.
        // forge-lint: disable-next-line(block-timestamp)
        if (deadline <= block.timestamp || deadline > block.timestamp + 1 days) revert InvalidDeadline();
        _validateMetadata(bytes(metadataURI));
        bytes32 uriHash = keccak256(bytes(metadataURI));
        consents[venueId][msg.sender] = Consent(uriHash, issuerRevision[venueId], deadline);
        emit VisitConsent(venueId, msg.sender, issuer, uriHash, deadline);
    }

    /// @notice A visitor can cancel even while issuance is paused or the venue has been revoked.
    function cancelConsent(string calldata venueId) external {
        if (consents[venueId][msg.sender].deadline == 0) revert MissingConsent();
        delete consents[venueId][msg.sender];
        emit ConsentCancelled(venueId, msg.sender);
    }

    function issue(string calldata venueId, address visitor, string calldata metadataURI)
        external
        nonReentrant
        returns (uint256)
    {
        _checkIssuer(venueId, msg.sender);
        return _issue(venueId, visitor, metadataURI);
    }

    /// @notice Each visitor must independently opt in to this design. Any failure reverts the entire batch.
    function issueBatch(string calldata venueId, address[] calldata visitors, string calldata metadataURI)
        external
        nonReentrant
    {
        if (visitors.length == 0 || visitors.length > 20) revert InvalidBatchSize();
        _checkIssuer(venueId, msg.sender);
        for (uint256 i; i < visitors.length; ++i) {
            _issue(venueId, visitors[i], metadataURI);
        }
    }

    function _checkIssuer(string calldata venueId, address issuer) private view {
        if (!mintingEnabled) revert IssuancePaused();
        if (issuer == address(0) || venueIssuer[venueId] != issuer) revert UnauthorizedIssuer();
    }

    function _checkAvailability(string calldata venueId, address visitor) private view {
        if (visitor == address(0)) revert InvalidVisitor();
        if (hasCollected[venueId][visitor]) revert AlreadyCollected();
        if (totalMinted == maxSupply || venueMinted[venueId] == venueLimit[venueId]) revert SoldOut();
    }

    function _issue(string calldata venueId, address visitor, string calldata metadataURI)
        private
        returns (uint256 tokenId)
    {
        _checkAvailability(venueId, visitor);
        Consent storage consent = consents[venueId][visitor];
        // The deadline is exclusive, measured against chain time.
        // forge-lint: disable-next-line(block-timestamp)
        if (consent.deadline <= block.timestamp) revert MissingConsent();
        if (consent.revision != issuerRevision[venueId] || consent.uriHash != keccak256(bytes(metadataURI))) {
            revert MissingConsent();
        }

        delete consents[venueId][visitor];
        tokenId = ++totalMinted;
        hasCollected[venueId][visitor] = true;
        ++mintedPerAddress[visitor];
        ++venueMinted[venueId];
        venueOf[tokenId] = venueId;
        metadata[tokenId] = metadataURI;
        // Finish the consent, mint and metadata state before notifying a contract wallet.
        _mint(visitor, tokenId);
        emit VisitIssued(venueId, msg.sender, visitor, tokenId);
        ERC721Utils.checkOnERC721Received(msg.sender, address(0), visitor, tokenId, "");
    }

    /// @dev Each URI is set exactly once. No metadata update interface or owner override.
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        return metadata[tokenId];
    }

    function setMintingEnabled(bool enabled) external onlyOwner nonReentrant {
        mintingEnabled = enabled;
        emit MintingEnabled(enabled);
    }

    /// @notice Keep an administrator available for pause and issuer revocation. Use two-step transfers.
    function renounceOwnership() public pure override {
        revert OwnerRequired();
    }

    function getTotalMinted() external view returns (uint256) {
        return totalMinted;
    }

    function getRemainingSupply() external view returns (uint256) {
        return maxSupply - totalMinted;
    }

    function _alphanumeric(bytes1 c) private pure returns (bool) {
        return c >= "a" && c <= "z" || c >= "0" && c <= "9";
    }

    // Deliberately small URI subset. Validate metadata content and destination separately off-chain.
    function _validateMetadata(bytes calldata uri) private pure {
        if (uri.length < 8 || uri.length > 256) revert InvalidMetadata();
        uint256 start;
        if (bytes7(uri[:7]) == "ipfs://") start = 7;
        else if (uri.length > 8 && bytes8(uri[:8]) == "https://") start = 8;
        else revert InvalidMetadata();

        bool path;
        for (uint256 i = start; i < uri.length; ++i) {
            bytes1 c = uri[i];
            if (_alphanumeric(c) || c >= "A" && c <= "Z") continue;
            if (i == start || i + 1 == uri.length && !path) revert InvalidMetadata();
            if (c == "/") {
                if (uri[i - 1] == "-" || uri[i - 1] == "." || uri[i - 1] == "/") revert InvalidMetadata();
                path = true;
            } else if (c == ".") {
                if (uri[i - 1] == "." || uri[i - 1] == "/" || uri[i - 1] == "-") revert InvalidMetadata();
            } else if (c == "-") {
                if (uri[i - 1] == ".") revert InvalidMetadata();
            } else if (!(path && c == "_")) {
                revert InvalidMetadata();
            }
        }
    }
}
