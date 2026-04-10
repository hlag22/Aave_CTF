// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@aave/core-v3/contracts/interfaces/IPool.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface IGrimLoan {
    event Deposited(address indexed user, address indexed asset, uint256 amount);
    event Borrowed(address indexed user, address indexed asset, uint256 amount);
    event Repaid(address indexed user, address indexed asset, uint256 amount);
    event Withdrawn(address indexed user, address indexed asset, uint256 amount);
    event Liquidated(address indexed user, address indexed debtAsset, address indexed collateralAsset, uint256 debtToCover);

    function deposit(address asset, uint256 amount) external;
    function borrow(address asset, uint256 amount) external;
    function repay(address asset, uint256 amount) external;
    function withdraw(address asset, uint256 amount) external;
    function flashLoan(address asset, uint256 amount, bytes calldata params) external;
    function getHealthFactor(address user) external view returns (uint256);
    function liquidate(address user, address debtAsset, address collateralAsset, uint256 debtToCover) external;
    function getAccountBalance(address user, address asset) external view returns (uint256);
    function isSupportedAsset(address asset) external view returns (bool);
}

interface IRiskManager {
    function calculateHealthFactor(address user) external view returns (uint256);
    function isLiquidatable(address user) external view returns (bool);
    function getCollateralCoverage(address user) external view returns (uint256);
    function isCollateralSufficient(address user) external view returns (bool);
}

interface ICollateralCalculator {
    function getCollateralValue(address user) external view returns (uint256);
    function getDebtValue(address user) external view returns (uint256);
    function getUserDebtByAsset(address user, address asset) external view returns (uint256);
    function getReserveDataForAsset(address asset) external view returns (
        address aTokenAddress,
        address variableDebtTokenAddress,
        address stableDebtTokenAddress,
        uint256 liquidityRate,
        uint256 variableBorrowRate,
        uint256 stableBorrowRate,
        uint256 decimals
    );
}

interface ILiquidationTrigger {
    function checkLiquidation(address user) external view returns (bool);
    function canLiquidate(address user) external view returns (bool);
}

interface IDepositManager {
    function deposit(address user, address asset, uint256 amount) external;
    function withdraw(address user, address asset, uint256 amount) external;
    function getUserBalance(address user, address asset) external view returns (uint256);
    function getTotalDeposited(address asset) external view returns (uint256);
}

interface IBorrowManager {
    function borrow(address user, address asset, uint256 amount) external;
    function repay(address user, address asset, uint256 amount) external;
    function getUserDebt(address user, address asset) external view returns (uint256);
    function getTotalBorrowed(address asset) external view returns (uint256);
}

interface IFeeCollector {
    function collectFee(address asset, uint256 amount) external;
    function distributeFees(address asset, address recipient, uint256 amount) external;
    function withdrawCollected(address asset, uint256 amount, address recipient) external;
}

interface IGrimLoanFlashReceiver {
    function executeOperation(
        address asset,
        uint256 amount,
        uint256 premium,
        address initiator,
        bytes calldata params
    ) external returns (bool);
}
