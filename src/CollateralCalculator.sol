// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@aave/core-v3/contracts/interfaces/IPool.sol";
import "@aave/core-v3/contracts/interfaces/IAToken.sol";
import "@aave/core-v3/contracts/interfaces/IStableDebtToken.sol";
import "@aave/core-v3/contracts/interfaces/IVariableDebtToken.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import "./IGrimLoan.sol";

contract CollateralCalculator is ICollateralCalculator {
    IPool public pool;

    constructor(address _pool) {
        pool = IPool(_pool);
    }

    function getCollateralValue(address user) external view returns (uint256) {
        (uint256 totalCollateralBase,,,,,,,,) = pool.getUserAccountData(user);
        return totalCollateralBase;
    }

    function getDebtValue(address user) external view returns (uint256) {
        address[] memory assets = pool.getReservesList();
        uint256 totalDebt = 0;
        for (uint256 i = 0; i < assets.length; i++) {
            address asset = assets[i];
            (, , address variableDebtTokenAddress, address stableDebtTokenAddress, , , , , , ) = pool.getReserveData(asset);
            uint256 variableDebt = IVariableDebtToken(variableDebtTokenAddress).balanceOf(user);
            uint256 stableDebt = IStableDebtToken(stableDebtTokenAddress).balanceOf(user);
            uint256 underlyingDecimals = IERC20Metadata(asset).decimals();
            uint256 aggregateDebt = variableDebt + stableDebt;
            uint256 debtInUnderlying = aggregateDebt / (10 ** (18 - underlyingDecimals));
            totalDebt += debtInUnderlying * 1e8;
        }
        return totalDebt;
    }

    function getUserDebtByAsset(address user, address asset) external view returns (uint256) {
        (, , address variableDebtTokenAddress, address stableDebtTokenAddress, , , , , , ) = pool.getReserveData(asset);
        uint256 variableDebt = IVariableDebtToken(variableDebtTokenAddress).balanceOf(user);
        uint256 stableDebt = IStableDebtToken(stableDebtTokenAddress).balanceOf(user);
        uint256 underlyingDecimals = IERC20Metadata(asset).decimals();
        uint256 aggregateDebt = variableDebt + stableDebt;
        return aggregateDebt / (10 ** (18 - underlyingDecimals));
    }

    function getReserveDataForAsset(address asset) external view returns (
        address aTokenAddress,
        address variableDebtTokenAddress,
        address stableDebtTokenAddress,
        uint256 liquidityRate,
        uint256 variableBorrowRate,
        uint256 stableBorrowRate,
        uint256 decimals
    ) {
        ( , , , liquidityRate, variableBorrowRate, stableBorrowRate, , aTokenAddress, stableDebtTokenAddress, variableDebtTokenAddress, , ) = pool.getReserveData(asset);
        decimals = IERC20Metadata(asset).decimals();
    }
}
