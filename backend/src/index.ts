import * as anchor from "@coral-xyz/anchor";
import { Connection, Keypair, clusterApiUrl } from "@solana/web3.js";

async function main() {
  const url = process.env.SOLANA_URL || clusterApiUrl("devnet");
  const conn = new Connection(url, "confirmed");
  console.log("Ping", (await conn.getEpochInfo()).absoluteSlot);

  try {
    const wallet = anchor.Wallet.local();
    const provider = new anchor.AnchorProvider(conn, wallet, { commitment: "confirmed" });
    anchor.setProvider(provider);
    console.log("Backend up. Wallet:", wallet.publicKey.toBase58());
  } catch {
    console.log("Backend up. No local wallet available.");
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
