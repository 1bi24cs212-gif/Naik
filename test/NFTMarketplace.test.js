const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("NFTMarketplace", function () {
  let nftMarketplace;
  let owner;
  let addr1;
  let addr2;

  beforeEach(async function () {
    [owner, addr1, addr2] = await ethers.getSigners();
    
    const NFTMarketplace = await ethers.getContractFactory("NFTMarketplace");
    nftMarketplace = await NFTMarketplace.deploy();
    await nftMarketplace.deployed();
  });

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      expect(await nftMarketplace.owner()).to.equal(owner.address);
    });

    it("Should have the correct name and symbol", async function () {
      expect(await nftMarketplace.name()).to.equal("NFTMarketplace");
      expect(await nftMarketplace.symbol()).to.equal("NFTM");
    });
  });

  describe("NFT Minting", function () {
    it("Should allow owner to mint NFTs", async function () {
      const tokenId = await nftMarketplace.mintNFT(addr1.address, "https://example.com/1");
      expect(tokenId).to.equal(1);
      expect(await nftMarketplace.ownerOf(1)).to.equal(addr1.address);
    });

    it("Should not allow non-owner to mint NFTs", async function () {
      await expect(
        nftMarketplace.connect(addr1).mintNFT(addr2.address, "https://example.com/1")
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("NFT Listing", function () {
    beforeEach(async function () {
      await nftMarketplace.mintNFT(addr1.address, "https://example.com/1");
    });

    it("Should allow owner to list NFT", async function () {
      await nftMarketplace.connect(addr1).listNFT(1, ethers.utils.parseEther("1"), 250); // 2.5% royalty
      
      const listing = await nftMarketplace.listings(1);
      expect(listing.price).to.equal(ethers.utils.parseEther("1"));
      expect(listing.royaltyPercentage).to.equal(250);
      expect(listing.isListed).to.be.true;
    });

    it("Should not allow non-owner to list NFT", async function () {
      await expect(
        nftMarketplace.connect(addr2).listNFT(1, ethers.utils.parseEther("1"), 250)
      ).to.be.revertedWith("Not the owner");
    });
  });
});
