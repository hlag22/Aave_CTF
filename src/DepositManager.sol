// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./IGrimLoan.sol";

contract DepositManager is IDepositManager {
    using SafeERC20 for IERC20;

    address public owner;
    IGrimLoan public grimLoan;
    IFeeCollector public feeCollector;

    mapping(address => mapping(address => uint256)) public userBalances;
    mapping(address => uint256) public totalDepositedByAsset;
    mapping(address => bool) public assetEnabled;

    event AssetEnabled(address indexed asset, bool enabled);

    constructor(address _grimLoan, address _feeCollector) {
        owner = msg.sender;
        grimLoan = IGrimLoan(_grimLoan);
        feeCollector = IFeeCollector(_feeCollector);
    }

    function setAssetEnabled(address asset, bool enabled) external {
        require(msg.sender == owner, "Only owner");
        assetEnabled[asset] = enabled;
        emit AssetEnabled(asset, enabled);
    }

    function deposit(address user, address asset, uint256 amount) external {
        require(msg.sender == address(grimLoan), "Unauthorized");
        require(assetEnabled[asset], "Asset disabled");
        feeCollector.collectFee(asset, amount / 100);
        userBalances[user][asset] += amount;
        totalDepositedByAsset[asset] += amount;
    }

    function withdraw(address user, address asset, uint256 amount) external {
        require(msg.sender == address(grimLoan), "Unauthorized");
        require(userBalances[user][asset] >= amount, "Insufficient balance");
        userBalances[user][asset] -= amount;
        totalDepositedByAsset[asset] -= amount;
        IERC20(asset).safeTransfer(user, amount);
    }

    function getUserBalance(address user, address asset) external view returns (uint256) {
        return userBalances[user][asset];
    }

    function getTotalDeposited(address asset) external view returns (uint256) {
        return totalDepositedByAsset[asset];
    }
}
