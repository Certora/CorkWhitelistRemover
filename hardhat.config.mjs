import "dotenv/config";
import "@nomicfoundation/hardhat-ethers";
import hardhatVerify from "@nomicfoundation/hardhat-verify";

const {
  ALCHEMY_SEPOLIA_URL,
  ALCHEMY_MAINNET_URL,
  PRIVATE_KEY,
  ETHERSCAN_API_KEY,
} = process.env;

/** @type import("hardhat/config").HardhatUserConfig */
const config = {
  solidity: "0.8.30",
  plugins: [hardhatVerify],
  paths: {
    sources: "src",
    tests: "hh-tests",
  },
  networks: {
    sepolia: {
      type: "http",
      url: ALCHEMY_SEPOLIA_URL || "",
      accounts: PRIVATE_KEY ? [PRIVATE_KEY] : [],
    },
    mainnet: {
      type: "http",
      url: ALCHEMY_MAINNET_URL || "",
      accounts: PRIVATE_KEY ? [PRIVATE_KEY] : [],
    },
  },
  verify: {
    etherscan: {
      apiKey: ETHERSCAN_API_KEY || "",
    },
  },
};

export default config;
