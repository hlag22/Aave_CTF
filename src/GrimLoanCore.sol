// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@aave/core-v3/contracts/interfaces/IPool.sol";
import "@aave/core-v3/contracts/interfaces/IPoolAddressesProvider.sol";
import "./IGrimLoan.sol";

contract GrimLoanCore is IGrimLoan, ReentrancyGuard {
    using SafeERC20 for IERC20;

    address public admin;
    IPool public immutable pool;
    IPoolAddressesProvider public immutable addressesProvider;

    IRiskManager public riskManager;
    ICollateralCalculator public collateralCalculator;
    ILiquidationTrigger public liquidationTrigger;
    IDepositManager public depositManager;
    IBorrowManager public borrowManager;
    IFeeCollector public feeCollector;
    IGrimLoanFlashReceiver public flashReceiver;

    mapping(address => bool) private supportedAssets;

    event ManagerAddressesUpdated(address indexed depositManager, address indexed borrowManager, address flashReceiver);
    event AssetSupportUpdated(address indexed asset, bool supported);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    constructor(
        address _addressesProvider,
        address _riskManager,
        address _collateralCalculator,
        address _liquidationTrigger,
        address _depositManager,
        address _borrowManager,
        address _feeCollector,
        address _flashReceiver
    ) {
        admin = msg.sender;
        addressesProvider = IPoolAddressesProvider(_addressesProvider);
        pool = IPool(addressesProvider.getPool());
        riskManager = IRiskManager(_riskManager);
        collateralCalculator = ICollateralCalculator(_collateralCalculator);
        liquidationTrigger = ILiquidationTrigger(_liquidationTrigger);
        depositManager = IDepositManager(_depositManager);
        borrowManager = IBorrowManager(_borrowManager);
        feeCollector = IFeeCollector(_feeCollector);
        flashReceiver = IGrimLoanFlashReceiver(_flashReceiver);
    }

    function setManagerAddresses(
        address _depositManager,
        address _borrowManager,
        address _flashReceiver
    ) external onlyAdmin {
        depositManager = IDepositManager(_depositManager);
        borrowManager = IBorrowManager(_borrowManager);
        flashReceiver = IGrimLoanFlashReceiver(_flashReceiver);
        emit ManagerAddressesUpdated(_depositManager, _borrowManager, _flashReceiver);
    }

    function setAssetSupported(address asset, bool supported) external onlyAdmin {
        supportedAssets[asset] = supported;
        emit AssetSupportUpdated(asset, supported);
    }

    function deposit(address asset, uint256 amount) external nonReentrant {
        require(supportedAssets[asset], "Asset not supported");
        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);
        IERC20(asset).approve(address(pool), amount);
        pool.supply(asset, amount, address(this), 0);
        depositManager.deposit(msg.sender, asset, amount);
        emit Deposited(msg.sender, asset, amount);
    }

    function borrow(address asset, uint256 amount) external nonReentrant {
        require(supportedAssets[asset], "Asset not supported");
        borrowManager.borrow(msg.sender, asset, amount);
        emit Borrowed(msg.sender, asset, amount);
    }

    function repay(address asset, uint256 amount) external nonReentrant {
        require(supportedAssets[asset], "Asset not supported");
        IERC20(asset).safeTransferFrom(msg.sender, address(this), amount);
        borrowManager.repay(msg.sender, asset, amount);
        emit Repaid(msg.sender, asset, amount);
    }

    function withdraw(address asset, uint256 amount) external nonReentrant {
        require(supportedAssets[asset], "Asset not supported");
        require(riskManager.calculateHealthFactor(msg.sender) >= 1e18, "Insufficient health factor");
        depositManager.withdraw(msg.sender, asset, amount);
        pool.withdraw(asset, amount, address(this));
        IERC20(asset).safeTransfer(msg.sender, amount);
        emit Withdrawn(msg.sender, asset, amount);
    }

    function flashLoan(address asset, uint256 amount, bytes calldata params) external nonReentrant {
        require(supportedAssets[asset], "Asset not supported");
        pool.flashLoan(address(flashReceiver), asset, amount, params);
    }

    function getHealthFactor(address user) external view returns (uint256) {
        return riskManager.calculateHealthFactor(user);
    }

    function getAccountBalance(address user, address asset) external view returns (uint256) {
        return depositManager.getUserBalance(user, asset);
    }

    function isSupportedAsset(address asset) external view returns (bool) {
        return supportedAssets[asset];
    }

    function getLoanSummary(address user, address asset) external view returns (
        uint256 deposited,
        uint256 borrowed,
        uint256 healthFactor
    ) {
        deposited = depositManager.getUserBalance(user, asset);
        borrowed = borrowManager.getUserDebt(user, asset);
        healthFactor = riskManager.calculateHealthFactor(user);
    }

    function liquidate(address user, address debtAsset, address collateralAsset, uint256 debtToCover) external nonReentrant {
        require(liquidationTrigger.checkLiquidation(user), "Position not liquidatable");
        pool.liquidationCall(collateralAsset, debtAsset, user, debtToCover, false);
        emit Liquidated(user, debtAsset, collateralAsset, debtToCover);
    }
}
