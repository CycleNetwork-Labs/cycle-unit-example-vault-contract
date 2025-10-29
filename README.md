# Cycle Unit Example Vault Contract

## 1. Write Your Own Vault?

To integrate with Cycle Unit SDK, custom vault contracts must implement the following interfaces:
```solidity
function deposit(
    address user,
    address token,
    uint256 amount
) external payable;
```

## 2. How to Use?

### 2.1 Constants

```typescript
const MAINNET_NETWORK_ID_ETHEREUM = 0n;
const MAINNET_NETWORK_ID_CYCLE = 1n;
const MAINNET_NETWORK_ID_BSC = 2n;
const MAINNET_NETWORK_ID_ARB = 3n;

const MAINNET_TOKEN_ID_ETH = 1n;
const MAINNET_TOKEN_ID_USDT = 2n;
const MAINNET_TOKEN_ID_USDC = 3n;
const MAINNET_TOKEN_ID_USD1 = 4n; // Currently not deployed on Arbitrum

const MAINNET_CYCLEASSET_ETHEREUM = "0x2ce5c9199C2867152F358698EA412a041D58fB83";
const MAINNET_CYCLEASSET_CYCLE = "0x381c3a22e065af948C32d30DfBb822f0d6137C76";
const MAINNET_CYCLEASSET_BSC = "0x079c8c5F5F281091b6bfa5f107E2693964cC0064";
const MAINNET_CYCLEASSET_ARB = "0xD2D357fe9AedAed5936f50B78f2E7Eda94eC7b7b";
```

### 2.2 Deposit ETH from Ethereum to Arbitrum

```typescript
import { ethers } from "hardhat";
import * as ICycleAsset from "../artifacts/contracts/interfaces/ICycleAsset.sol/ICycleAsset.json";

const iface = new ethers.Interface([
  "function deposit(address user, address token, uint256 amount) payable",
]);

const CYCLE_NATIVE_ADDRESS = ethers.ZeroAddress;

const MAINNET_NETWORK_ID_ARB = 3n;
const MAINNET_TOKEN_ID_ETH = 1n;
const MAINNET_CYCLEASSET_ETHEREUM =
  "0x2ce5c9199C2867152F358698EA412a041D58fB83";

async function main() {
  const userPrivateKey = "YOUR_PRIVATE_KEY";
  const ethNativeDecimals = 18;
  const arbVault = "0x3AA9Fbca94eD5E7c137fE3FfAa5919FE378855a3";

  const user = new ethers.Wallet(userPrivateKey, ethers.provider);
  const cycleAsset = await ethers.getContractAtFromArtifact(
    ICycleAsset,
    MAINNET_CYCLEASSET_ETHEREUM,
    user
  );

  // Format amount - this step is mandatory
  const depositAmount = await cycleAsset.formatAmount(
    MAINNET_TOKEN_ID_ETH,
    ethers.parseUnits("0.01", ethNativeDecimals)
  );

  // Encode call data
  const depositNativeCallData = iface.encodeFunctionData("deposit", [
    user.address,
    CYCLE_NATIVE_ADDRESS,
    depositAmount,
  ]);

  // Estimate execution fee
  const fee = await cycleAsset.estimateBridgeToken(
    MAINNET_NETWORK_ID_ARB,
    ethers.ZeroAddress, // Currently unused, fill with zero address
    0n, // Currently unused, fill with 0
    0n, // Currently unused, fill with 0
    depositNativeCallData,
    0n // Currently unused, fill with 0
  );

  // Send transaction to ETH
  await cycleAsset.bridgeToken(
    MAINNET_NETWORK_ID_ARB,
    arbVault,
    MAINNET_TOKEN_ID_ETH,
    depositAmount,
    depositNativeCallData,
    fee.totalFee,
    { value: fee.totalFee + depositAmount }
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
```

### 2.3 Deposit USDT from Ethereum to Arbitrum

```typescript
import { ethers } from "hardhat";
import * as ICycleAsset from "../artifacts/contracts/interfaces/ICycleAsset.sol/ICycleAsset.json";

const iface = new ethers.Interface([
  "function deposit(address user, address token, uint256 amount) payable",
]);

const MAINNET_NETWORK_ID_ARB = 3n;
const MAINNET_TOKEN_ID_USDT = 2n;
const MAINNET_CYCLEASSET_ETHEREUM =
  "0x2ce5c9199C2867152F358698EA412a041D58fB83";

async function main() {
  const userPrivateKey = "YOUR_PRIVATE_KEY";
  const ethereumUSDTDecimals = 6;
  const arbUSDTDecimals = 6;
  const arbUSDTAddress = "0xFd086bC7CD5C481DCC9C85ebE478A1C0b69FCbb9";
  const arbVault = "0x3AA9Fbca94eD5E7c137fE3FfAa5919FE378855a3";

  const user = new ethers.Wallet(userPrivateKey, ethers.provider);
  const cycleAsset = await ethers.getContractAtFromArtifact(
    ICycleAsset,
    MAINNET_CYCLEASSET_ETHEREUM,
    user
  );

  // Format amount - this step is mandatory
  const depositAmount = await cycleAsset.formatAmount(
    MAINNET_TOKEN_ID_USDT,
    ethers.parseUnits("100", arbUSDTDecimals)
  );
  
  const bridgeAmount = ethers.parseUnits(ethers.formatUnits(depositAmount, arbUSDTDecimals), ethereumUSDTDecimals);

  // Encode call data
  const depositUSDTCallData = iface.encodeFunctionData("deposit", [
    user.address,
    arbUSDTAddress,
    depositAmount,
  ]);

  // Estimate execution fee
  const fee = await cycleAsset.estimateBridgeToken(
    MAINNET_NETWORK_ID_ARB,
    ethers.ZeroAddress, // Currently unused, fill with zero address
    0n, // Currently unused, fill with 0
    0n, // Currently unused, fill with 0
    depositUSDTCallData,
    0n // Currently unused, fill with 0
  );

  // Send transaction to ETH
  await cycleAsset.bridgeToken(
    MAINNET_NETWORK_ID_ARB,
    arbVault,
    MAINNET_TOKEN_ID_USDT,
    bridgeAmount,
    depositUSDTCallData,
    fee.totalFee,
    { value: fee.totalFee }
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
```