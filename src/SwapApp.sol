// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IV2Router02} from "./interfaces/IV2Router02.sol";
import {IFactory} from "./interfaces/IFactory.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

// TODO: add custom ERC-20, NFTs, fees, and more functionalities in the SwapApp
// Additional to this, testing everything againts a forked mainnet is a good idea
// Integrate this with a path calculator to get the best path for the swap
contract SwapApp {
    using SafeERC20 for IERC20;
    address public V2Router02Address;
    address public UniswapV2FactoryAddress;
    address public USDT;
    address public DAI;
    event TokensSwapped(address _tokenIn, address _tokenOut, uint256 _amountIn, uint256 _mountOut);
    event LiquidityAdded(address _tokenA, address _tokenB, uint256 _LPTokenAmount);

    constructor(address _V2Router02Address, address _UniswapV2FactoryAddress, address _USDT, address _DAI) {
        V2Router02Address = _V2Router02Address;
        UniswapV2FactoryAddress = _UniswapV2FactoryAddress;
        USDT = _USDT;
        DAI = _DAI;
    }

    // Note: path is calculated off-chain
    function _swapTokens(
        uint256 _amountIn, 
        uint256 _amountOutMin, 
        address[] memory _path, 
        address _to,
        uint256 _deadline) internal returns (uint256[] memory amounts) {
        IERC20(_path[0]).safeTransferFrom(msg.sender, address(this), _amountIn);
        IERC20(_path[0]).approve(V2Router02Address, _amountIn);
        amounts = IV2Router02(V2Router02Address).swapExactTokensForTokens(
            _amountIn,
            _amountOutMin,
            _path,
            _to,
            _deadline
        );

        emit TokensSwapped(_path[0], _path[_path.length - 1], _amountIn, amounts[amounts.length - 1]);
    }

    function swapTokens(
        uint256 _amountIn, 
        uint256 _amountOutMin, 
        address[] calldata _path, 
        address _to,
        uint256 _deadline) external returns (uint256[] memory amounts) {
        return _swapTokens(_amountIn, _amountOutMin, _path, _to, _deadline);
    }

    //  TODO: add a more general liquidity adding function
    // Note: improve this test function
    function addLiquiditySendingUSDT(
        uint256 _amountIn,
        uint256 _amountOutMin,
        address[] memory _path,
        uint256 _amountAMin,
        uint256 _amountBMin,
        uint256 _deadline
    ) external returns (uint256) {
        // Swap tokens
        // IERC20(USDT).safeTransferFrom(msg.sender, address(this), _amountUSDT);
        IERC20(USDT).safeTransferFrom(msg.sender, address(this), _amountIn/2);

        uint256[] memory amounts = _swapTokens(
            _amountIn/2,
            _amountOutMin,
            _path,
            address(this),
            _deadline
        );
        uint256 amountDAI = amounts[amounts.length - 1];
        // Add liquidity
        // IERC20(DAI).safeTransfer(address(this), amountDAI);
        IERC20(DAI).approve(V2Router02Address, amountDAI);
        IERC20(USDT).approve(V2Router02Address, _amountIn/2);
        (,, uint256 _LPTokenAmount) = IV2Router02(V2Router02Address).addLiquidity(
            USDT,
            DAI,
            _amountIn/2,
            amountDAI,
            _amountAMin,
            _amountBMin,
            msg.sender,
            _deadline
        );


        emit LiquidityAdded(USDT, DAI, _LPTokenAmount);
        return _LPTokenAmount;
    }

    function removeLiquidity(
        // address _tokenA,
        // address _tokenB,
        uint _liquidity,
        uint _amountAMin,
        uint _amountBMin,
        address _to,
        uint _deadline
    ) external {

        address lpTokenAddress = IFactory(UniswapV2FactoryAddress).getPair(USDT, DAI);
        require(lpTokenAddress != address(0), "Pair not found");
        IERC20(lpTokenAddress).transferFrom(msg.sender, address(this), _liquidity);
        IERC20(lpTokenAddress).approve(V2Router02Address, _liquidity);
        (uint256 _amountA, uint256 _amountB) = IV2Router02(V2Router02Address).removeLiquidity(
            USDT,
            DAI,
            _liquidity,
            _amountAMin,
            _amountBMin,
            _to,
            _deadline
        );
        
    }
}