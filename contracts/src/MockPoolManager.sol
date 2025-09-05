// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IPoolManager} from "./interfaces/IPoolManager.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract MockPoolManager is IPoolManager {
    using SafeERC20 for IERC20;
    
    mapping(address => mapping(address => uint256)) public rates;
    
    constructor() {
        // Set some mock exchange rates (1:1 for simplicity)
        // In production, integrate with real AMM
    }
    
    function setRate(address tokenA, address tokenB, uint256 rate) external {
        rates[tokenA][tokenB] = rate;
        rates[tokenB][tokenA] = 1e18 * 1e18 / rate; // Inverse rate
    }
    
    function swapExactIn(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        address to
    ) external override returns (uint256 amountOut) {
        IERC20(tokenIn).safeTransferFrom(msg.sender, address(this), amountIn);
        
        uint256 rate = rates[tokenIn][tokenOut];
        if (rate == 0) rate = 1e18; // 1:1 default
        
        amountOut = (amountIn * rate) / 1e18;
        IERC20(tokenOut).safeTransfer(to, amountOut);
    }
    
    function quoteExactIn(
        address tokenIn,
        address tokenOut,
        uint256 amountIn
    ) external view override returns (uint256 amountOut) {
        uint256 rate = rates[tokenIn][tokenOut];
        if (rate == 0) rate = 1e18;
        return (amountIn * rate) / 1e18;
    }
}