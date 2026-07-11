# Aave V3 Flash Loan Arbitrage Bot

A smart contract that executes a single-asset flash loan from Aave V3, routes an arbitrage trade between two decentralized exchanges (Uniswap V2 and SushiSwap), repays Aave with the required premium, and sends the remaining profit to the contract owner.

This project is built using Foundry and utilizes mainnet fork testing to verify execution against live liquidity pools.

## Architecture

The contract implements Aave V3's single-asset flash loan receiver pattern:
1. The owner calls `executeArbitrage` specifying the token to borrow, the amount, the intermediate token to trade against, and the minimum expected profit.
2. The contract triggers `pool.flashLoanSimple` which transfers the requested principal to our contract and invokes the callback `executeOperation`.
3. In the callback, the contract executes the trade:
   - Swaps the borrowed asset for the intermediate token on Uniswap V2.
   - Swaps the intermediate token back to the borrowed asset on SushiSwap.
4. The contract checks if the final amount covers the borrow principal plus the Aave V3 premium (0.05%).
5. The debt is approved for Aave to pull, and any remaining profit is kept in the contract.
6. The owner can withdraw the accumulated profits at any time.

## Requirements

- Foundry (Forge, Cast)
- An Ethereum Mainnet or Sepolia RPC node URL (for fork testing)

## Configuration

Duplicate the `.env.example` file (or create a `.env` file in the project root) and configure the variables:

```env
# Deployment configuration
PRIVATE_KEY=0x...
AAVE_POOL_ADDRESSES_PROVIDER=0x2f39d218133AFaB8F2B819B1066c7E434Ad94E9e
UNISWAP_V2_ROUTER=0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D
SUSHISWAP_V2_ROUTER=0xD9e1c1c155531f1F254e2EB2B3d43d4d4D4D4D4d4d

# RPC URL for mainnet fork tests
MAINNET_RPC_URL=https://ethereum-rpc.publicnode.com
```

## Running Tests

To test the contract realistically, we run fork tests using the state of Ethereum Mainnet. The test suite uses Forge's `deal` and `vm.mockCall` features to simulate a profitable swap return from the second router and verify the Aave repayment hook:

```bash
forge test --fork-url https://ethereum-rpc.publicnode.com -vvv
```

## Deployment

To deploy the contract to a network (such as Sepolia or Mainnet), run the deployment script:

```bash
forge script script/DeployArbitrage.s.sol:DeployArbitrage --rpc-url <your_rpc_url> --broadcast --verify
```
