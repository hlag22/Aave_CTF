// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@aave/core-v3/contracts/interfaces/IPoolAddressesProvider.sol";
import "./GrimLoanCore.sol";
import "./RiskManager.sol";
import "./CollateralCalculator.sol";
import "./LiquidationTrigger.sol";
import "./DepositManager.sol";
import "./BorrowManager.sol";
import "./FeeCollector.sol";
import "./GrimLoanFlashReceiver.sol";

contract GrimLoanFactory {
    address public addressesProvider;
    address[] public deployedGrimLoans;

    event GrimLoanDeployed(address indexed loan, address indexed deployer);

    constructor(address _addressesProvider) {
        addressesProvider = _addressesProvider;
    }

    function deployGrimLoan(address[] calldata supportedAssets) external returns (address) {
        IPoolAddressesProvider provider = IPoolAddressesProvider(addressesProvider);
        address poolAddress = provider.getPool();

        FeeCollector feeCollector = new FeeCollector();
        CollateralCalculator collateralCalculator = new CollateralCalculator(poolAddress);
        RiskManager riskManager = new RiskManager(address(collateralCalculator));
        LiquidationTrigger liquidationTrigger = new LiquidationTrigger(address(riskManager));

        GrimLoanCore grimLoan = new GrimLoanCore(
            addressesProvider,
            address(riskManager),
            address(collateralCalculator),
            address(liquidationTrigger),
            address(0),
            address(0),
            address(feeCollector),
            address(0)
        );

        DepositManager depositManager = new DepositManager(address(grimLoan), address(feeCollector));
        BorrowManager borrowManager = new BorrowManager(poolAddress, address(grimLoan), address(depositManager));
        GrimLoanFlashReceiver flashReceiver = new GrimLoanFlashReceiver(poolAddress, address(grimLoan));

        grimLoan.setManagerAddresses(address(depositManager), address(borrowManager), address(flashReceiver));

        for (uint256 i = 0; i < supportedAssets.length; i++) {
            grimLoan.setAssetSupported(supportedAssets[i], true);
        }

        deployedGrimLoans.push(address(grimLoan));
        emit GrimLoanDeployed(address(grimLoan), msg.sender);
        return address(grimLoan);
    }

    function getDeployedCount() external view returns (uint256) {
        return deployedGrimLoans.length;
    }
}
