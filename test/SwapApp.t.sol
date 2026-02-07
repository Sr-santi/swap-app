// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// use command to test suing a fork:
// We can't create mocks
// forge test -vvvv --fork-url https://arb1.arbitrum.io/rpc --mt <name>
// forge coverage --fork-url https://arb1.arbitrum.io/rpc

import {Test} from "forge-std/Test.sol";
import {SwapApp} from "../src/SwapApp.sol";
import {IFactory} from "../src/interfaces/IFactory.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// Note: We need to know which addresses we should use for the test
// the ERC-20 contract addresses, the correct router address, a user with enough funds, etc
// Note: use more uniswap interfaces to test the swap app
contract SwapAppTest is Test {
    SwapApp public app;
    // ref: https://docs.uniswap.org/contracts/v2/reference/smart-contracts/v2-deployments
    address uniswapV25SwapRouterAddress = 0x4752ba5DBc23f44D87826276BF6Fd6b1C372aD24; // arbitrum V2Router02
    address uniswapV25FactoryAddress = 0xf1D7CC64Fb4452F05c498126312eBE29f30Fbcf9; // arbitrum V2Factory

    address user = 0xF977814e90dA44bFA03b6295A0616a897441aceC; // address "binance: Hot Wallet 20" with some USDT in Arbitrum
    address USDT = 0xFd086bC7CD5C481DCC9C85ebE478A1C0b69FCbb9; // Arbitrum USDT
    address DAI = 0xDA10009cBd5D07dd0CeCc66161FC93D7c9000da1; // Arbitrum DAI

    function setUp() public {
        app = new SwapApp(uniswapV25SwapRouterAddress, uniswapV25FactoryAddress, USDT, DAI);
    }

    function test_checkRouterAddress() public view {
        assertEq(app.V2Router02Address(), uniswapV25SwapRouterAddress);
    }

    function test_swapTokens() public {
        vm.startPrank(user);
        uint256 amountIn = 5 * 1e6; // The number of decimal for USDT is 6, this is 5 USDT
        uint256 amountOutMin = 49 * 1e17; // 4.9 DAI, considering the # of decimals for DAI is 18
        uint256 deadline = block.timestamp + 5 minutes;
        address[] memory path = new address[](2);
        path[0] = USDT;
        path[1] = DAI;

        uint256 usdtBalanceBefore = IERC20(USDT).balanceOf(user);
        uint256 daiBalanceBefore = IERC20(DAI).balanceOf(user);

        IERC20(USDT).approve(address(app), amountIn);

        uint256[] memory amounts = app.swapTokens(amountIn, amountOutMin, path, user, deadline);

        uint256 usdtBalanceAfter = IERC20(USDT).balanceOf(user);
        uint256 daiBalanceAfter = IERC20(DAI).balanceOf(user);

        assertEq(usdtBalanceAfter, usdtBalanceBefore - amountIn);
        assertEq(daiBalanceAfter, daiBalanceBefore + amounts[amounts.length - 1]);
        vm.stopPrank();
    }

    function test_addLiquiditySendingUSDT() public {
        vm.startPrank(user);
        uint256 amountIn = 5 * 1e6; // The number of decimal for USDT is 6, this is 5 USDT
        uint256 amountOutMin = 2 * 1e17; // 4.9 DAI, considering the # of decimals for DAI is 18
        uint256 deadline = block.timestamp + 5 minutes;
        address[] memory path = new address[](2);
        path[0] = USDT;
        path[1] = DAI;
        uint256 amountAMin = 0;
        uint256 amountBMin = 0;

        IERC20(USDT).approve(address(app), amountIn);
        // Note: for now, the amountAMin and amountBMin are 0, because we don't have a better reference here
        app.addLiquiditySendingUSDT(
            amountIn,
            amountOutMin,
            path,
            amountAMin,
            amountBMin,
            deadline
        );

        vm.stopPrank();
    }

    function test_removeLiquidity() public {
        vm.startPrank(user);
        uint256 amountIn = 5 * 1e6; // The number of decimal for USDT is 6, this is 5 USDT
        uint256 amountOutMin = 2 * 1e17; // 4.9 DAI, considering the # of decimals for DAI is 18
        uint256 deadline = block.timestamp + 5 minutes;
        address[] memory path = new address[](2);
        path[0] = USDT;
        path[1] = DAI;
        uint256 amountAMin = 0;
        uint256 amountBMin = 0;

        uint256 usdtBalanceBefore = IERC20(USDT).balanceOf(user);
        uint256 daiBalanceBefore = IERC20(DAI).balanceOf(user);

        IERC20(USDT).approve(address(app), amountIn);
        // Note: for now, the amountAMin and amountBMin are 0, because we don't have a better reference here
        uint256 _LPTokenAmount = app.addLiquiditySendingUSDT(
            amountIn,
            amountOutMin,
            path,
            amountAMin,
            amountBMin,
            deadline
        );

        address lpTokenAddress = IFactory(uniswapV25FactoryAddress).getPair(USDT, DAI);
        // require(lpTokenAddress != address(0), "Pair not found");
        IERC20(lpTokenAddress).approve(address(app), _LPTokenAmount);
        app.removeLiquidity(
            _LPTokenAmount,
            amountAMin,
            amountBMin,
            user,
            deadline
        );
        uint256 usdtBalanceAfter = IERC20(USDT).balanceOf(user);
        uint256 daiBalanceAfter = IERC20(DAI).balanceOf(user);
        // Note: we allow a 1% difference between the before and after balances
        assertApproxEqRel(usdtBalanceAfter, usdtBalanceBefore, 1e16);
        assertApproxEqRel(daiBalanceAfter, daiBalanceBefore, 1e16);

        vm.stopPrank();
    }
}