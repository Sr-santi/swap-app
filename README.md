# Swap App

A Solidity contract that wraps the Uniswap V2 router: swap tokens along a path computed off-chain, and add or remove USDT–DAI liquidity in one call.

## Contract

`src/SwapApp.sol`

| Function | Does |
|---|---|
| `swapTokens(amountIn, amountOutMin, path, to, deadline)` | Pulls `amountIn` of `path[0]` from the caller and swaps it with `swapExactTokensForTokens`. |
| `addLiquiditySendingUSDT(amountIn, amountOutMin, path, amountAMin, amountBMin, deadline)` | Swaps half of the USDT to DAI, then adds both halves as USDT–DAI liquidity; LP tokens go to the caller. |
| `removeLiquidity(liquidity, amountAMin, amountBMin, to, deadline)` | Burns the caller's USDT–DAI LP tokens and sends both tokens to `to`. |

Events: `TokensSwapped`, `LiquidityAdded`.

## Build and test

Needs [Foundry](https://book.getfoundry.sh/).

```sh
git clone --recurse-submodules https://github.com/Sr-santi/swap-app.git
cd swap-app
forge build
forge test --fork-url https://arb1.arbitrum.io/rpc
```

The tests run against an Arbitrum One fork (real Uniswap V2 router, factory, USDT and DAI). The test user is funded with `deal`, so all 4 tests pass on the latest block.

## Next

- Use more Uniswap interfaces and a general add-liquidity function for any pair.
- Integrate a path calculator for the best route.
- Support custom ERC-20 and ERC-721 tokens.
