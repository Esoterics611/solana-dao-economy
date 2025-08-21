import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";
import { assert } from "chai";

describe("dao_hub", () => {
  anchor.setProvider(anchor.AnchorProvider.local());
  const provider = anchor.getProvider() as anchor.AnchorProvider;
  const wallet = provider.wallet as anchor.Wallet;

  const program = anchor.workspace.DaoHub as Program;

  const [configPda] = anchor.web3.PublicKey.findProgramAddressSync(
    [Buffer.from("dao-config")],
    program.programId
  );

  it("initialize", async () => {
    const treasury = anchor.web3.Keypair.generate().publicKey;

    const tx = await program.methods
      .initialize(wallet.publicKey)
      .accounts({
        config: configPda,
        treasury,
        payer: wallet.publicKey,
        systemProgram: anchor.web3.SystemProgram.programId,
      })
      .rpc();

    assert.ok(tx.length > 0);
  });
});
