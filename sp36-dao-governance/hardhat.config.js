require("@nomicfoundation/hardhat-toolbox");
const { subtask } = require("hardhat/config");
const { TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD } = require("hardhat/builtin-tasks/task-names");

// Offline machines (lab network, no access to binaries.soliditylang.org):
// run with LOCAL_SOLC=1 to use the solcjs build from node_modules instead.
if (process.env.LOCAL_SOLC === "1") {
  subtask(TASK_COMPILE_SOLIDITY_GET_SOLC_BUILD, async (args, hre, runSuper) => {
    if (args.solcVersion !== "0.8.24") return runSuper();
    return {
      compilerPath: require.resolve("solc/soljson.js"),
      isSolcJs: true,
      version: args.solcVersion,
      longVersion: "0.8.24+commit.e11b9ed9",
    };
  });
}

// The QBFT testbed (SP37) genesis may not enable Shanghai, so we compile for
// "paris" to avoid the PUSH0 opcode. Change this once SP37 confirms the fork.
module.exports = {
  solidity: {
    version: "0.8.24",
    settings: {
      evmVersion: "paris",
      optimizer: { enabled: true, runs: 200 },
    },
  },
  paths: {
    sources: "./contracts",
    tests: "./test",
  },
  networks: {
    // Filled in at W3 when the shared testbed is up.
    testbed: {
      url: process.env.TESTBED_RPC || "http://127.0.0.1:8545",
      accounts: process.env.TESTBED_KEY ? [process.env.TESTBED_KEY] : [],
    },
  },
};
