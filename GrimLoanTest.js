const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("GrimLoan module deployment", function () {
  let deployer;
  let user1;
  let user2;
  let feeCollector;
  let depositManager;
  let borrowManager;
  let collateralCalculator;
  let riskManager;
  let liquidationTrigger;
  let factory;
  const DUMMY_POOL = ethers.constants.AddressZero;
  const DUMMY_PROVIDER = ethers.constants.AddressZero;
  const DUMMY_ASSET = ethers.Wallet.createRandom().address;

  beforeEach(async function () {
    [deployer, user1, user2] = await ethers.getSigners();

    const FeeCollector = await ethers.getContractFactory("FeeCollector");
    feeCollector = await FeeCollector.deploy();
    await feeCollector.deployed();

    const DepositManager = await ethers.getContractFactory("DepositManager");
    depositManager = await DepositManager.deploy(ethers.constants.AddressZero, feeCollector.address);
    await depositManager.deployed();

    const BorrowManager = await ethers.getContractFactory("BorrowManager");
    borrowManager = await BorrowManager.deploy(DUMMY_POOL, ethers.constants.AddressZero, depositManager.address);
    await borrowManager.deployed();

    const CollateralCalculator = await ethers.getContractFactory("CollateralCalculator");
    collateralCalculator = await CollateralCalculator.deploy(DUMMY_POOL);
    await collateralCalculator.deployed();

    const RiskManager = await ethers.getContractFactory("RiskManager");
    riskManager = await RiskManager.deploy(collateralCalculator.address);
    await riskManager.deployed();

    const LiquidationTrigger = await ethers.getContractFactory("LiquidationTrigger");
    liquidationTrigger = await LiquidationTrigger.deploy(riskManager.address);
    await liquidationTrigger.deployed();

    const GrimLoanFactory = await ethers.getContractFactory("GrimLoanFactory");
    factory = await GrimLoanFactory.deploy(DUMMY_PROVIDER);
    await factory.deployed();
  });

  it("deploys all core components", async function () {
    expect(await feeCollector.owner()).to.equal(deployer.address);
    expect(await depositManager.owner()).to.equal(deployer.address);
    expect(await liquidationTrigger.owner()).to.equal(deployer.address);
    expect(await riskManager.isCollateralSufficient(deployer.address)).to.equal(true);
  });

  it("tracks collected fees correctly", async function () {
    await feeCollector.collectFee(DUMMY_ASSET, 500);
    expect(await feeCollector.collectedFees(DUMMY_ASSET)).to.equal(500);
    await expect(feeCollector.distributeFees(DUMMY_ASSET, user1.address, 200)).to.be.revertedWith("Only owner");
  });

  it("supports asset enablement in deposit manager", async function () {
    await depositManager.setAssetEnabled(DUMMY_ASSET, true);
    expect(await depositManager.assetEnabled(DUMMY_ASSET)).to.equal(true);
    expect(await depositManager.getTotalDeposited(DUMMY_ASSET)).to.equal(0);
  });

  it("initializes borrow accounting with zero exposure", async function () {
    expect(await borrowManager.getTotalBorrowed(DUMMY_ASSET)).to.equal(0);
    expect(await borrowManager.getUserDebt(user1.address, DUMMY_ASSET)).to.equal(0);
  });

  it("initial factory state is empty", async function () {
    expect(await factory.getDeployedCount()).to.equal(0);
  });
});
