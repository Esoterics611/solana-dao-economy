import * as anchor from "@coral-xyz/anchor";
import { Program } from "@coral-xyz/anchor";
import { assert } from "chai";

describe("rewards", () => {
  anchor.setProvider(anchor.AnchorProvider.local());
  const program = anchor.workspace.Rewards as Program;

  const member = anchor.web3.Keypair.generate().publicKey;
  const [memberPda] = anchor.web3.PublicKey.findProgramAddressSync(
    [Buffer.from("member"), member.toBuffer()],
    program.programId
  );

  it("initialize_member + add_points", async () => {
    await program.methods
      .initializeMember(member)
      .accounts({
        memberRewards: memberPda,
        payer: (program.provider as any).wallet.publicKey,
        systemProgram: anchor.web3.SystemProgram.programId,
      })
      .rpc();

    await program.methods
      .addPoints(new anchor.BN(5))
      .accounts({ memberRewards: memberPda })
      .rpc();

    const acc = await program.account.memberRewards.fetch(memberPda);
    assert.equal(acc.points.toNumber(), 5);
  });
});
