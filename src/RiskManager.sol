// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./IGrimLoan.sol";

contract RiskManager is IRiskManager {
    ICollateralCalculator public collateralCalculator;

    uint256 public constant LIQUIDATION_THRESHOLD = 1e18;

    constructor(address _collateralCalculator) {
        collateralCalculator = ICollateralCalculator(_collateralCalculator);
    }

    function calculateHealthFactor(address user) external view returns (uint256) {
        uint256 collateralValue = collateralCalculator.getCollateralValue(user);
        uint256 debtValue = collateralCalculator.getDebtValue(user);

        if (debtValue == 0) return type(uint256).max;

        return (collateralValue * 1e18) / debtValue;
    }

    function getCollateralCoverage(address user) external view returns (uint256) {
        uint256 collateralValue = collateralCalculator.getCollateralValue(user);
        uint256 debtValue = collateralCalculator.getDebtValue(user);
        if (debtValue == 0) return type(uint256).max;
        return (collateralValue * 1e18) / debtValue;
    }

    function isCollateralSufficient(address user) external view returns (bool) {
        return calculateHealthFactor(user) >= LIQUIDATION_THRESHOLD;
    }

    function isLiquidatable(address user) external view returns (bool) {
        return calculateHealthFactor(user) < LIQUIDATION_THRESHOLD;
    }
}
