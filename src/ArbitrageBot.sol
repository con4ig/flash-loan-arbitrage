// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20, IPool, IPoolAddressesProvider, IUniswapV2Router} from "./Interfaces.sol";

contract ArbitrageBot {
    address public owner;
    IPoolAddressesProvider public immutable poolAddressesProvider;
    IPool public immutable pool;
    IUniswapV2Router public immutable uniswapRouter;
    IUniswapV2Router public immutable sushiswapRouter;

    event ArbitrageExecuted(
        address indexed asset,
        uint256 amount,
        uint256 debt,
        uint256 amountOut,
        uint256 profit
    );

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call");
        _;
    }

    constructor(
        address _poolAddressesProvider,
        address _uniswapRouter,
        address _sushiswapRouter
    ) {
        owner = msg.sender;
        poolAddressesProvider = IPoolAddressesProvider(_poolAddressesProvider);
        pool = IPool(IPoolAddressesProvider(_poolAddressesProvider).getPool());
        uniswapRouter = IUniswapV2Router(_uniswapRouter);
        sushiswapRouter = IUniswapV2Router(_sushiswapRouter);
    }

    function executeArbitrage(
        address asset,
        uint256 amount,
        address intermediateToken,
        uint256 minProfit
    ) external onlyOwner {
        bytes memory params = abi.encode(intermediateToken, minProfit);
        pool.flashLoanSimple(
            address(this),
            asset,
            amount,
            params,
            0
        );
    }

    function executeOperation(
        address asset,
        uint256 amount,
        uint256 premium,
        address initiator,
        bytes calldata params
    ) external returns (bool) {
        require(msg.sender == address(pool), "Only Pool can call");
        require(initiator == address(this), "Only this contract can initiate");

        (address intermediateToken, uint256 minProfit) = abi.decode(params, (address, uint256));

        uint256 balanceBefore = IERC20(asset).balanceOf(address(this));
        require(balanceBefore >= amount, "Insufficient balance of borrowed asset");

        // ponytail: Currently limited to 2-hop trades (asset -> intermediate -> asset).
        // Production bots require dynamic routing path support to find arbitrary arbitrage routes.
        // 1. Swap borrowed asset -> intermediate token on Uniswap
        uint256 intermediateAmount = _swap(uniswapRouter, asset, intermediateToken, amount);

        // 2. Swap intermediate token -> asset on SushiSwap
        uint256 finalAssetAmount = _swap(sushiswapRouter, intermediateToken, asset, intermediateAmount);

        // 3. Verify profit
        uint256 totalDebt = amount + premium;
        require(finalAssetAmount > totalDebt, "Arbitrage not profitable");
        
        uint256 profit = finalAssetAmount - totalDebt;
        require(profit >= minProfit, "Profit is less than minProfit");

        // 4. Approve Aave to pull the debt
        IERC20(asset).approve(address(pool), totalDebt);

        emit ArbitrageExecuted(asset, amount, totalDebt, finalAssetAmount, profit);

        return true;
    }

    function _swap(
        IUniswapV2Router router,
        address tokenIn,
        address tokenOut,
        uint256 amountIn
    ) internal returns (uint256) {
        IERC20(tokenIn).approve(address(router), amountIn);

        address[] memory path = new address[](2);
        path[0] = tokenIn;
        path[1] = tokenOut;

        // ponytail: Set minAmountOut to 0 for simplicity.
        // Production code requires calculating expected minAmountOut with slippage protection.
        uint256[] memory amounts = router.swapExactTokensForTokens(
            amountIn,
            0, // Min amount out (set to 0 for simplicity)
            path,
            address(this),
            block.timestamp
        );

        return amounts[1];
    }

    function withdraw(address token) external onlyOwner {
        uint256 balance = IERC20(token).balanceOf(address(this));
        require(balance > 0, "No balance to withdraw");
        IERC20(token).transfer(owner, balance);
    }

    function ADDRESSES_PROVIDER() external view returns (address) {
        return address(poolAddressesProvider);
    }

    function POOL() external view returns (address) {
        return address(pool);
    }

    receive() external payable {}
}
