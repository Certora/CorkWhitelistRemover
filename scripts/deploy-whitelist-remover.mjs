import { ethers } from "ethers";
import { readFile } from "fs/promises";
import { fileURLToPath } from "url";
import { dirname, resolve } from "path";
import "dotenv/config";

const network = (process.argv[2] || "sepolia").toLowerCase();
const owner = process.env.WHITELIST_REMOVER_OWNER;
const controller = process.env.CORK_CONTROLLER_ADDRESS;
const rpcUrl =
  network === "mainnet"
    ? process.env.ALCHEMY_MAINNET_URL
    : process.env.ALCHEMY_SEPOLIA_URL;
const privateKey = process.env.PRIVATE_KEY;

if (!owner || !controller) {
  throw new Error("Set WHITELIST_REMOVER_OWNER and CORK_CONTROLLER_ADDRESS in your .env before deploying.");
}

if (!rpcUrl || !privateKey) {
  throw new Error(
    `Set ${
      network === "mainnet" ? "ALCHEMY_MAINNET_URL" : "ALCHEMY_SEPOLIA_URL"
    } and PRIVATE_KEY in your .env before deploying.`,
  );
}

const provider = new ethers.JsonRpcProvider(rpcUrl);
const signer = new ethers.Wallet(privateKey, provider);

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const artifactPath = resolve(__dirname, "../artifacts/src/WhitelistRemover.sol/WhitelistRemover.json");
const artifactRaw = await readFile(artifactPath, "utf8");
const artifact = JSON.parse(artifactRaw);

const factory = new ethers.ContractFactory(artifact.abi, artifact.bytecode, signer);
const contract = await factory.deploy(owner, controller);
await contract.waitForDeployment();

const deployedAddress = await contract.getAddress();
console.log(`WhitelistRemover deployed to: ${deployedAddress} on ${network}`);
console.log("Constructor args:", { owner, controller });
