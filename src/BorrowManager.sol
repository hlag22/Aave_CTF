// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@aave/core-v3/contracts/interfaces/IPool.sol";
import "./IGrimLoan.sol";

contract BorrowManager is IBorrowManager {
    using SafeERC20 for IERC20;

    address public owner;
    IPool public pool;
    IGrimLoan public grimLoan;
    IDepositManager public depositManager;

    mapping(address => mapping(address => uint256)) public userBorrowed;
    mapping(address => uint256) public totalBorrowedByAsset;

    event BorrowedByUser(address indexed user, address indexed asset, uint256 amount);
    event RepaidByUser(address indexed user, address indexed asset, uint256 amount);

    constructor(address _pool, address _grimLoan, address _depositManager) {
        owner = msg.sender;
        pool = IPool(_pool);
        grimLoan = IGrimLoan(_grimLoan);
        depositManager = IDepositManager(_depositManager);
    }

    function borrow(address user, address asset, uint256 amount) external {
        require(msg.sender == address(grimLoan), "Unauthorized");
        require(amount > 0, "Invalid amount");
        uint256 collateral = depositManager.getUserBalance(user, asset);
        require(amount <= collateral * 8 / 10, "Borrow limit exceeded");
        userBorrowed[user][asset] += amount;
        totalBorrowedByAsset[asset] += amount;
        pool.borrow(asset, amount, 2, 0, address(this));
        IERC20(asset).safeTransfer(user, amount);
        emit BorrowedByUser(user, asset, amount);
    }

    function repay(address user, address asset, uint256 amount) external {
        require(msg.sender == address(grimLoan), "Unauthorized");
        uint256 currentDebt = userBorrowed[user][asset];
        require(currentDebt > 0, "No debt");
        if (amount > currentDebt) {
            amount = currentDebt;
        }
        IERC20(asset).approve(address(pool), amount);
        pool.repay(asset, amount, 2, address(this));
        userBorrowed[user][asset] -= amount;
        totalBorrowedByAsset[asset] -= amount;
        emit RepaidByUser(user, asset, amount);
    }

    function getUserDebt(address user, address asset) external view returns (uint256) {
        return userBorrowed[user][asset];
    }

    function getTotalBorrowed(address asset) external view returns (uint256) {
        return totalBorrowedByAsset[asset];
    }
}
