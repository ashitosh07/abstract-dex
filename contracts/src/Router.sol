// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IBridgeAdapter} from "./interfaces/IBridgeAdapter.sol";
import {IPoolManager} from "./interfaces/IPoolManager.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Router is ReentrancyGuard, Pausable, Ownable {
    using SafeERC20 for IERC20;

    IPoolManager public poolManager;
    mapping(address => bool) public bridgeAdapters;
    mapping(address => uint256) public dailyVolume;
    mapping(address => uint256) public lastVolumeReset;
    
    uint256 public constant MAX_DAILY_VOLUME = 1000000e18; // 1M tokens
    uint256 public constant VOLUME_RESET_PERIOD = 1 days;

    error InsufficientOutput();
    error UnauthorizedAdapter();
    error VolumeExceeded();
    error InvalidParams();

    event SwapLocal(
        address indexed user,
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOut
    );

    event SwapXChain(
        bytes32 indexed messageId,
        address indexed user,
        address tokenIn,
        uint256 amountIn,
        uint256 dstChainId,
        address adapter
    );

    constructor(address _poolManager) Ownable(msg.sender) {
        poolManager = IPoolManager(_poolManager);
    }

    function setPoolManager(address _poolManager) external onlyOwner {
        poolManager = IPoolManager(_poolManager);
    }

    function addBridgeAdapter(address adapter) external onlyOwner {
        bridgeAdapters[adapter] = true;
    }

    function removeBridgeAdapter(address adapter) external onlyOwner {
        bridgeAdapters[adapter] = false;
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    modifier checkVolume(address token, uint256 amount) {
        if (block.timestamp >= lastVolumeReset[token] + VOLUME_RESET_PERIOD) {
            dailyVolume[token] = 0;
            lastVolumeReset[token] = block.timestamp;
        }
        
        if (dailyVolume[token] + amount > MAX_DAILY_VOLUME) {
            revert VolumeExceeded();
        }
        
        dailyVolume[token] += amount;
        _;
    }

    function swapExactIn(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address to
    ) external nonReentrant whenNotPaused checkVolume(tokenIn, amountIn) returns (uint256 amountOut) {
        if (amountIn == 0 || to == address(0)) revert InvalidParams();

        IERC20(tokenIn).safeTransferFrom(msg.sender, address(this), amountIn);
        IERC20(tokenIn).forceApprove(address(poolManager), amountIn);
        
        amountOut = poolManager.swapExactIn(tokenIn, tokenOut, amountIn, to);
        
        if (amountOut < minAmountOut) revert InsufficientOutput();
        
        emit SwapLocal(msg.sender, tokenIn, tokenOut, amountIn, amountOut);
    }

    function xSwapExactIn(
        address adapter,
        address tokenIn,
        uint256 amountIn,
        uint256 minAmountOut,
        uint256 dstChainId,
        address receiver,
        bytes calldata extra
    ) external payable nonReentrant whenNotPaused checkVolume(tokenIn, amountIn) returns (bytes32 messageId) {
        if (!bridgeAdapters[adapter]) revert UnauthorizedAdapter();
        if (amountIn == 0 || receiver == address(0)) revert InvalidParams();

        IERC20(tokenIn).safeTransferFrom(msg.sender, address(this), amountIn);
        IERC20(tokenIn).forceApprove(adapter, amountIn);

        IBridgeAdapter.XSwapParams memory params = IBridgeAdapter.XSwapParams({
            tokenIn: tokenIn,
            amountIn: amountIn,
            minAmountOut: minAmountOut,
            dstChainId: dstChainId,
            receiver: receiver,
            extra: extra
        });

        messageId = IBridgeAdapter(adapter).xswap{value: msg.value}(params);
        
        emit SwapXChain(messageId, msg.sender, tokenIn, amountIn, dstChainId, adapter);
    }

    function onMessage(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address receiver
    ) external nonReentrant returns (uint256 amountOut) {
        if (!bridgeAdapters[msg.sender]) revert UnauthorizedAdapter();

        IERC20(tokenIn).forceApprove(address(poolManager), amountIn);
        amountOut = poolManager.swapExactIn(tokenIn, tokenOut, amountIn, receiver);
        
        if (amountOut < minAmountOut) revert InsufficientOutput();
    }

    function quoteExactIn(
        address tokenIn,
        address tokenOut,
        uint256 amountIn
    ) external view returns (uint256 amountOut) {
        return poolManager.quoteExactIn(tokenIn, tokenOut, amountIn);
    }

    function estimateXSwapFee(
        address adapter,
        uint256 dstChainId,
        bytes calldata extra
    ) external view returns (uint256 fee) {
        if (!bridgeAdapters[adapter]) revert UnauthorizedAdapter();
        return IBridgeAdapter(adapter).estimateFee(dstChainId, extra);
    }
}