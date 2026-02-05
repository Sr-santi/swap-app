// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IV2Router02} from "./interfaces/IV2Router02.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

// TODO: add custom ERC-20, NFTs, fees, and more functionalities in the SwapApp
// Additional to this, testing everything againts a forked mainnet is a good idea
// Integrate this with a path calculator to get the best path for the swap
contract SwapApp {
    using SafeERC20 for IERC20;
    address public V2Router02Address;
    
    event TokensSwapped(address _tokenIn, address _tokenOut, uint256 _amountIn, uint256 _mountOut);

    constructor(address _V2Router02Address) {
        V2Router02Address = _V2Router02Address;
    }

    // Note: path is calculated off-chain
    function swapTokens(uint256 _amountIn, uint256 _amountOutMin, address[] calldata _path, uint256 _deadline) external returns (uint256[] memory amounts) {
        IERC20(_path[0]).safeTransferFrom(msg.sender, address(this), _amountIn);
        IERC20(_path[0]).approve(V2Router02Address, _amountIn);
        amounts = IV2Router02(V2Router02Address).swapExactTokensForTokens(
            _amountIn,
            _amountOutMin,
            _path,
            msg.sender,
            _deadline
        );

        emit TokensSwapped(_path[0], _path[_path.length - 1], _amountIn, amounts[amounts.length - 1]);
    }
}