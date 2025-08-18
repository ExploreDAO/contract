// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

contract NFTCollection is ERC721, ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    using Strings for uint256;

    Counters.Counter private _tokenIds;
    
    uint256 public maxSupply;
    uint256 public mintPrice;
    bool public mintingEnabled;
    string public baseURI;
    
    mapping(address => uint256) public mintedPerAddress;
    uint256 public maxMintPerAddress;

    event NFTMinted(address indexed to, uint256 indexed tokenId, string tokenURI);
    event BaseURIUpdated(string newBaseURI);
    event MintingToggled(bool enabled);
    event MintPriceUpdated(uint256 newPrice);

    constructor(
        string memory _name,
        string memory _symbol,
        uint256 _maxSupply,
        uint256 _mintPrice,
        uint256 _maxMintPerAddress
    ) ERC721(_name, _symbol) {
        maxSupply = _maxSupply;
        mintPrice = _mintPrice;
        maxMintPerAddress = _maxMintPerAddress;
        mintingEnabled = true;
    }

    function mint(string memory _tokenURI) public payable returns (uint256) {
        require(mintingEnabled, "Minting is currently disabled");
        require(msg.value >= mintPrice, "Insufficient payment");
        require(_tokenIds.current() < maxSupply, "Max supply reached");
        require(mintedPerAddress[msg.sender] < maxMintPerAddress, "Max mint per address reached");

        _tokenIds.increment();
        uint256 newTokenId = _tokenIds.current();

        _safeMint(msg.sender, newTokenId);
        _setTokenURI(newTokenId, _tokenURI);
        
        mintedPerAddress[msg.sender]++;
        
        emit NFTMinted(msg.sender, newTokenId, _tokenURI);
        
        return newTokenId;
    }

    function mintBatch(
        string[] memory _tokenURIs
    ) public payable returns (uint256[] memory) {
        require(mintingEnabled, "Minting is currently disabled");
        require(msg.value >= mintPrice * _tokenURIs.length, "Insufficient payment");
        require(_tokenIds.current() + _tokenURIs.length <= maxSupply, "Max supply would be exceeded");
        require(mintedPerAddress[msg.sender] + _tokenURIs.length <= maxMintPerAddress, "Max mint per address would be exceeded");

        uint256[] memory newTokenIds = new uint256[](_tokenURIs.length);

        for (uint256 i = 0; i < _tokenURIs.length; i++) {
            _tokenIds.increment();
            uint256 newTokenId = _tokenIds.current();

            _safeMint(msg.sender, newTokenId);
            _setTokenURI(newTokenId, _tokenURIs[i]);
            
            newTokenIds[i] = newTokenId;
            emit NFTMinted(msg.sender, newTokenId, _tokenURIs[i]);
        }
        
        mintedPerAddress[msg.sender] += _tokenURIs.length;
        
        return newTokenIds;
    }

    function tokenURI(uint256 tokenId) public view virtual override(ERC721, ERC721URIStorage) returns (string memory) {
        require(_exists(tokenId), "ERC721Metadata: URI query for nonexistent token");
        
        string memory _tokenURI = super.tokenURI(tokenId);
        
        if (bytes(baseURI).length > 0) {
            return string(abi.encodePacked(baseURI, _tokenURI));
        }
        
        return _tokenURI;
    }

    function setBaseURI(string memory _newBaseURI) public onlyOwner {
        baseURI = _newBaseURI;
        emit BaseURIUpdated(_newBaseURI);
    }

    function toggleMinting() public onlyOwner {
        mintingEnabled = !mintingEnabled;
        emit MintingToggled(mintingEnabled);
    }

    function setMintPrice(uint256 _newPrice) public onlyOwner {
        mintPrice = _newPrice;
        emit MintPriceUpdated(_newPrice);
    }

    function setMaxMintPerAddress(uint256 _newMax) public onlyOwner {
        maxMintPerAddress = _newMax;
    }

    function withdraw() public onlyOwner {
        uint256 balance = address(this).balance;
        payable(owner()).transfer(balance);
    }

    function getTotalMinted() public view returns (uint256) {
        return _tokenIds.current();
    }

    function getRemainingSupply() public view returns (uint256) {
        return maxSupply - _tokenIds.current();
    }

    function _burn(uint256 tokenId) internal override(ERC721, ERC721URIStorage) {
        super._burn(tokenId);
    }

    function _beforeTokenTransfer(
        address from,
        address to,
        uint256 firstTokenId,
        uint256 batchSize
    ) internal override(ERC721, ERC721Storage) {
        super._beforeTokenTransfer(from, to, firstTokenId, batchSize);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721Storage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
