import { HardhatUserConfig } from "hardhat/config";
import { vars } from "hardhat/config";

import "@nomicfoundation/hardhat-toolbox";
import "dotenv/config";

const PRIVATE_KEY = vars.get("PRIVATE_KEY", "");

const config: HardhatUserConfig = {
  solidity: {
    compilers: [
      {
        version: "0.8.20",
        settings: {
          optimizer: {
            enabled: true,
            runs: 2000,
          },
        },
      },
    ],
  },
  defaultNetwork: "hardhat",
  ignition: {
    blockPollingInterval: 1_000,
    timeBeforeBumpingFees: 3 * 60 * 1_000,
    maxFeeBumps: 4,
    requiredConfirmations: 1,
  },
  networks: {
    hardhat: {},
    arbisepo: {
      url: process.env.URL_ARBISEPO,
      accounts: [PRIVATE_KEY],
    },
    cycletestnet: {
      url: process.env.URL_CYCLE_TESTNET,
      accounts: [PRIVATE_KEY],
    },
    sepolia: {
      url: process.env.URL_SEPOLIA,
      accounts: [PRIVATE_KEY],
    },
  },
};

export default config;
