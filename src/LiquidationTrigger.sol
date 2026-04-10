// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./IGrimLoan.sol";

contract LiquidationTrigger is ILiquidationTrigger {
    address public owner;
    IRiskManager public riskManager;

    uint256 public constant LIQUIDATION_THRESHOLD = 1e18;

    event RiskManagerUpdated(address indexed newRiskManager);

    constructor(address _riskManager) {
        owner = msg.sender;
        riskManager = IRiskManager(_riskManager);
    }

    function setRiskManager(address _riskManager) external {
        require(msg.sender == owner, "Only owner");
        riskManager = IRiskManager(_riskManager);
        emit RiskManagerUpdated(_riskManager);
    }

    function checkLiquidation(address user) external view returns (bool) {
        uint256 healthFactor = riskManager.calculateHealthFactor(user);
        return healthFactor <= LIQUIDATION_THRESHOLD;
    }

    function canLiquidate(address user) external view returns (bool) {
        return checkLiquidation(user);
    }
}
