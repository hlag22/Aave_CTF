// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./IGrimLoan.sol";

contract FeeCollector is IFeeCollector {
    using SafeERC20 for IERC20;

    address public owner;
    mapping(address => uint256) public collectedFees;
    uint256 public totalCollected;

    event FeeCollected(address indexed asset, uint256 amount);
    event FeesDistributed(address indexed asset, address indexed recipient, uint256 amount);

    constructor() {
        owner = msg.sender;
    }

    function collectFee(address asset, uint256 amount) external {
        require(amount > 0, "Invalid fee");
        collectedFees[asset] += amount;
        totalCollected += amount;
        emit FeeCollected(asset, amount);
    }

    function distributeFees(address asset, address recipient, uint256 amount) external {
        require(msg.sender == owner, "Only owner");
        require(collectedFees[asset] >= amount, "Insufficient fees");
        collectedFees[asset] -= amount;
        totalCollected -= amount;
        IERC20(asset).safeTransfer(recipient, amount);
        emit FeesDistributed(asset, recipient, amount);
    }

    function withdrawCollected(address asset, uint256 amount, address recipient) external {
        require(msg.sender == owner, "Only owner");
        require(collectedFees[asset] >= amount, "Insufficient balance");
        collectedFees[asset] -= amount;
        totalCollected -= amount;
        IERC20(asset).safeTransfer(recipient, amount);
    }
}
