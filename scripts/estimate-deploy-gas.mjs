import { ethers } from "ethers";
import { readFile } from "fs/promises";
import { dirname, resolve } from "path";
import { fileURLToPath } from "url";
import "dotenv/config";

const network = (process.argv[2] || "sepolia").toLowerCase();
const owner = process.env.WHITELIST_REMOVER_OWNER;
const controller = process.env.CORK_CONTROLLER_ADDRESS;
const privateKey = process.env.PRIVATE_KEY;
const rpcUrl =
  network === "mainnet"
    ? process.env.ALCHEMY_MAINNET_URL
    : process.env.ALCHEMY_SEPOLIA_URL;

if (!owner || !controller) {
  throw new Error(
    "Set WHITELIST_REMOVER_OWNER and CORK_CONTROLLER_ADDRESS in your .env before estimating gas.",
  );
}

if (!privateKey) {
  throw new Error("Set PRIVATE_KEY in your .env before estimating gas.");
}

if (!rpcUrl) {
  throw new Error(
    `Set ${
      network === "mainnet" ? "ALCHEMY_MAINNET_URL" : "ALCHEMY_SEPOLIA_URL"
    } in your .env before estimating gas.`,
  );
}

const provider = new ethers.JsonRpcProvider(rpcUrl);
const signer = new ethers.Wallet(privateKey, provider);

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const artifactPath = resolve(
  __dirname,
  "../artifacts/src/WhitelistRemover.sol/WhitelistRemover.json",
);
const artifactRaw = await readFile(artifactPath, "utf8");
const artifact = JSON.parse(artifactRaw);

const factory = new ethers.ContractFactory(artifact.abi, artifact.bytecode, signer);
const txRequest = await factory.getDeployTransaction(owner, controller);
txRequest.from = await signer.getAddress();

const gasEstimate = await provider.estimateGas(txRequest);
const feeData = await provider.getFeeData();
const maxFeePerGas = feeData.maxFeePerGas ?? feeData.gasPrice;

console.log("Network:", network);
console.log("Gas estimate:", gasEstimate.toString());
console.log("Fee data (wei):", {
  maxFeePerGas: maxFeePerGas?.toString() || null,
  maxPriorityFeePerGas: feeData.maxPriorityFeePerGas?.toString() || null,
});

if (maxFeePerGas) {
  const upperBoundWei = gasEstimate * maxFeePerGas;
  const bufferedWei = (upperBoundWei * 12n) / 10n; // 20% buffer
  console.log("Upper-bound cost (gas * maxFeePerGas):", ethers.formatEther(upperBoundWei), "ETH");
  console.log("Buffered (20%):", ethers.formatEther(bufferedWei), "ETH");
} else {
  console.log("Could not compute total cost because maxFeePerGas/gasPrice was unavailable.");
}
