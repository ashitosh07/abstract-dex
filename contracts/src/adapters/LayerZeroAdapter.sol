// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IBridgeAdapter} from "../interfaces/IBridgeAdapter.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

interface ILayerZeroEndpoint {
    function send(
        uint16 _dstChainId,
        bytes calldata _destination,
        bytes calldata _payload,
        address payable _refundAddress,
        address _zroPaymentAddress,
        bytes calldata _adapterParams
    ) external payable;

    function estimateFees(
        uint16 _dstChainId,
        address _userApplication,
        bytes calldata _payload,
        bool _payInZRO,
        bytes calldata _adapterParam
    ) external view returns (uint nativeFee, uint zroFee);
}

contract LayerZeroAdapter is IBridgeAdapter, Ownable {
    using SafeERC20 for IERC20;

    ILayerZeroEndpoint public immutable lzEndpoint;
    address public router;
    mapping(uint256 => uint16) public chainIdToLzChainId;
    mapping(uint16 => address) public trustedRemotes;

    error UnauthorizedCaller();
    error InvalidChainId();

    constructor(address _lzEndpoint, address _router) Ownable(msg.sender) {
        lzEndpoint = ILayerZeroEndpoint(_lzEndpoint);
        router = _router;
    }

    function setRouter(address _router) external onlyOwner {
        router = _router;
    }

    function setChainIdMapping(uint256 chainId, uint16 lzChainId) external onlyOwner {
        chainIdToLzChainId[chainId] = lzChainId;
    }

    function setTrustedRemote(uint16 lzChainId, address remoteAdapter) external onlyOwner {
        trustedRemotes[lzChainId] = remoteAdapter;
    }

    function xswap(XSwapParams calldata params) external payable override returns (bytes32 messageId) {
        if (msg.sender != router) revert UnauthorizedCaller();

        uint16 dstLzChainId = chainIdToLzChainId[params.dstChainId];
        if (dstLzChainId == 0) revert InvalidChainId();

        IERC20(params.tokenIn).safeTransferFrom(msg.sender, address(this), params.amountIn);

        bytes memory payload = abi.encode(
            params.tokenIn,
            params.amountIn,
            params.minAmountOut,
            params.receiver,
            params.extra
        );

        bytes memory destination = abi.encodePacked(trustedRemotes[dstLzChainId], address(this));
        
        lzEndpoint.send{value: msg.value}(
            dstLzChainId,
            destination,
            payload,
            payable(msg.sender),
            address(0),
            bytes("")
        );

        messageId = keccak256(abi.encodePacked(block.timestamp, block.number, payload));
        
        emit XSwapInitiated(messageId, msg.sender, params.tokenIn, params.amountIn, params.dstChainId);
    }

    function onMessage(bytes calldata payload, bytes calldata) external override {
        revert("Use lzReceive");
    }

    function estimateFee(uint256 dstChainId, bytes calldata extra) external view override returns (uint256) {
        uint16 dstLzChainId = chainIdToLzChainId[dstChainId];
        if (dstLzChainId == 0) revert InvalidChainId();

        bytes memory payload = abi.encode(address(0), 0, 0, address(0), extra);
        
        (uint256 nativeFee,) = lzEndpoint.estimateFees(
            dstLzChainId,
            address(this),
            payload,
            false,
            bytes("")
        );
        
        return nativeFee;
    }
}