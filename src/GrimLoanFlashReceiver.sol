// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@aave/core-v3/contracts/interfaces/IPool.sol";
import "./IGrimLoan.sol";

contract GrimLoanFlashReceiver is IGrimLoanFlashReceiver {
    using SafeERC20 for IERC20;

    IPool public immutable pool;
    IGrimLoan public grimLoan;

    constructor(address _pool, address _grimLoan) {
        pool = IPool(_pool);
        grimLoan = IGrimLoan(_grimLoan);
    }

    function executeOperation(
        address asset,
        uint256 amount,
        uint256 premium,
        address initiator,
        bytes calldata params
    ) external returns (bool) {
        require(msg.sender == address(pool), "Caller must be pool");

        (uint256 actionType, address actionAsset, uint256 actionAmount) = abi.decode(params, (uint256, address, uint256));

        if (actionType == 1) {
            grimLoan.deposit(actionAsset, actionAmount);
        } else if (actionType == 2) {
            grimLoan.borrow(actionAsset, actionAmount);
        } else if (actionType == 3) {
            grimLoan.repay(actionAsset, actionAmount);
        }

        uint256 totalDebt = amount + premium;
        IERC20(asset).approve(address(pool), totalDebt);

        return true;
    }
}
