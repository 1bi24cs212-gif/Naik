// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract NFTMarketplace is ERC721, Ownable, ReentrancyGuard {
    struct NFTListing {
        uint256 tokenId;
        address seller;
        uint256 price;
        bool isListed;
        uint256 royaltyPercentage;
    }

    mapping(uint256 => NFTListing) public listings;
    mapping(address => uint256) public royalties;
    uint256 private _tokenIdCounter;

    event NFTListed(uint256 indexed tokenId, address indexed seller, uint256 price, uint256 royaltyPercentage);
    event NFTSold(uint256 indexed tokenId, address indexed buyer, uint256 price);
    event RoyaltyPaid(address indexed recipient, uint256 amount);

    constructor() ERC721("NFTMarketplace", "NFTM") Ownable(msg.sender) {}

    function mintNFT(address to, string memory tokenURI) external onlyOwner returns (uint256) {
        _tokenIdCounter++;
        uint256 tokenId = _tokenIdCounter;
        _safeMint(to, tokenId);
        return tokenId;
    }

    function listNFT(uint256 tokenId, uint256 price, uint256 royaltyPercentage) external {
        require(ownerOf(tokenId) == msg.sender, "Not the owner");
        require(royaltyPercentage <= 1000, "Royalty too high"); // Max 10%
        
        listings[tokenId] = NFTListing(tokenId, msg.sender, price, true, royaltyPercentage);
        emit NFTListed(tokenId, msg.sender, price, royaltyPercentage);
    }

    function buyNFT(uint256 tokenId) external payable nonReentrant {
        NFTListing memory listing = listings[tokenId];
        require(listing.isListed, "NFT not listed");
        require(msg.value >= listing.price, "Insufficient payment");

        address seller = listing.seller;
        uint256 royaltyAmount = (msg.value * listing.royaltyPercentage) / 10000;
        uint256 sellerAmount = msg.value - royaltyAmount;

        // Transfer NFT
        _transfer(seller, msg.sender, tokenId);
        
        // Remove listing
        delete listings[tokenId];
        
        // Pay seller
        payable(seller).transfer(sellerAmount);
        
        // Pay royalty to contract owner
        if (royaltyAmount > 0) {
            royalties[owner()] += royaltyAmount;
            emit RoyaltyPaid(owner(), royaltyAmount);
        }

        emit NFTSold(tokenId, msg.sender, msg.value);
    }

    function withdrawRoyalties() external onlyOwner {
        uint256 amount = royalties[msg.sender];
        require(amount > 0, "No royalties to withdraw");
        royalties[msg.sender] = 0;
        payable(msg.sender).transfer(amount);
    }
}
