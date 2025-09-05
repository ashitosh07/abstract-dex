// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IBridgeAdapter {
    struct XSwapParams {
        address tokenIn;
        uint256 amountIn;
        uint256 minAmountOut;
        uint256 dstChainId;
        address receiver;
        bytes extra;
    }

    event XSwapInitiated(
        bytes32 indexed messageId,
        address indexed user,
        address tokenIn,
        uint256 amountIn,
        uint256 dstChainId
    );

    event XSwapCompleted(
        bytes32 indexed messageId,
        address tokenOut,
        uint256 amountOut,
        address receiver
    );

    function xswap(XSwapParams calldata params) external payable returns (bytes32 messageId);
    
    function onMessage(bytes calldata payload, bytes calldata bridgeData) external;
    
    function router() external view returns (address);
    
    function estimateFee(uint256 dstChainId, bytes calldata extra) external view returns (uint256);
}