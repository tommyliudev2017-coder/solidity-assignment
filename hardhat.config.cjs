require("@nomicfoundation/hardhat-toolbox");
const { extendEnvironment } = require("hardhat/config");
const { BackwardsCompatibilityProviderAdapter } = require("hardhat/internal/core/providers/backwards-compatibility");
const Web3 = require("web3");

extendEnvironment((hre) => {
  const provider = new BackwardsCompatibilityProviderAdapter(hre.network.provider);
  const web3 = new Web3(provider);

  hre.web3 = web3;
  global.web3 = web3;
});

/** @type {import("hardhat/config").HardhatUserConfig} */
const config = {
  solidity: {
    version: "0.7.0",
    settings: {
      optimizer: { enabled: true, runs: 200 }
    }
  },
  networks: {
    hardhat: {
      chainId: 5777,
      gas: 8000000,
      gasPrice: 1,
      hardfork: "istanbul",
      accounts: {
        accountsBalance: "1000000000000000"
      }
    },
    test: {
      url: "http://127.0.0.1:8545",
      gas: 8000000,
      chainId: 5777
    }
  },
  paths: {
    sources: "contracts",
    tests: "test",
    cache: "cache",
    artifacts: "artifacts"
  },
};

module.exports = config;