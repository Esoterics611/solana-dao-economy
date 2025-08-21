#!/usr/bin/env bash
set -euo pipefail

# Ensure we are at repo root
test -d .git || { echo "Run this from your repo root (where .git exists)."; exit 1; }

mkdir -p programs/dao_hub/src programs/rewards/src \
         backend/src/modules backend/src/services \
         web/app scripts tests

# ---- Root files ----
cat > Anchor.toml <<'EOF'
[workspace]
members = [
  "programs/dao_hub",
  "programs/rewards"
]

[features]
seeds = true
skip-lint = false

[provider]
cluster = "Localnet"
wallet = "~/.config/solana/id.json"

[programs.localnet]
dao_hub = "Daohub1111111111111111111111111111111111111"
rewards = "Rew4rd1111111111111111111111111111111111111"

[scripts]
test = "ts-mocha -p tsconfig.json -t 1000000 tests/**/*.ts"

[test.validator]
EOF

cat > Cargo.toml <<'EOF'
[workspace]
resolver = "2"
members = [
  "programs/dao_hub",
  "programs/rewards"
]

[workspace.package]
edition = "2021"

[workspace.dependencies]
anchor-lang = "0.30.1"
EOF

cat > .gitignore <<'EOF'
# Rust/Anchor
target/
**/target/
**/*.log
.DS_Store
Cargo.lock

# Solana/Anchor artifacts
**/idl/
**/.anchor/
**/dist/
.solana/
*.so
**/keys/*.json

# Node/TS
node_modules/
package-lock.json
yarn.lock
pnpm-lock.yaml
.nyc_output
coverage/

# Next/Web
.next/
out/
.env
.env.*
EOF

cat > package.json <<'EOF'
{
  "name": "solana-dao-economy",
  "private": true,
  "scripts": {
    "build": "anchor build",
    "deploy": "anchor deploy",
    "test": "anchor test",
    "localnet": "bash scripts/localnet.sh",
    "lint": "echo \"add linters later\""
  },
  "devDependencies": {
    "@coral-xyz/anchor": "^0.30.1",
    "ts-node": "^10.9.2",
    "typescript": "^5.4.5",
    "ts-mocha": "^10.0.0",
    "chai": "^4.4.1"
  },
  "dependencies": {
    "@solana/web3.js": "^1.95.3"
  }
}
EOF

cat > tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2021",
    "module": "commonjs",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "resolveJsonModule": true,
    "outDir": "dist",
    "types": ["mocha", "node"]
  },
  "include": ["tests", "backend/src"]
}
EOF

# ---- dao_hub program ----
cat > programs/dao_hub/Cargo.toml <<'EOF'
[package]
name = "dao_hub"
version = "0.1.0"
edition = "2021"

[lib]
crate-type = ["cdylib", "lib"]
name = "dao_hub"

[dependencies]
anchor-lang = { workspace = true }
EOF

cat > programs/dao_hub/src/lib.rs <<'EOF'
use anchor_lang::prelude::*;

declare_id!("Daohub1111111111111111111111111111111111111");

#[program]
pub mod dao_hub {
    use super::*;

    /// One-time initializer: creates the DAO config PDA with authority and treasury bump.
    pub fn initialize(ctx: Context<Initialize>, authority: Pubkey) -> Result<()> {
        let cfg = &mut ctx.accounts.config;
        cfg.authority = authority;
        cfg.treasury = ctx.accounts.treasury.key();
        Ok(())
    }

    /// Simple authority handover.
    pub fn set_authority(ctx: Context<SetAuthority>, new_authority: Pubkey) -> Result<()> {
        require_keys_eq!(ctx.accounts.config.authority, ctx.accounts.authority.key(), DaoError::Unauthorized);
        ctx.accounts.config.authority = new_authority;
        Ok(())
    }
}

#[derive(Accounts)]
pub struct Initialize<'info> {
    #[account(
        init,
        payer = payer,
        space = 8 + DaoConfig::SPACE,
        seeds = [b"dao-config"],
        bump
    )]
    pub config: Account<'info, DaoConfig>,

    /// CHECK: treasury PDA can be created/derived off-chain or just a system account here.
    pub treasury: UncheckedAccount<'info>,

    #[account(mut)]
    pub payer: Signer<'info>,

    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct SetAuthority<'info> {
    #[account(mut, seeds=[b"dao-config"], bump)]
    pub config: Account<'info, DaoConfig>,
    pub authority: Signer<'info>,
}

#[account]
pub struct DaoConfig {
    pub authority: Pubkey,
    pub treasury: Pubkey,
}
impl DaoConfig {
    pub const SPACE: usize = 32 + 32; // authority + treasury
}

#[error_code]
pub enum DaoError {
    #[msg("Unauthorized")]
    Unauthorized,
}
EOF

# ---- rewards program ----
cat > programs/rewards/Cargo.toml <<'EOF'
[package]
name = "rewards"
version = "0.1.0"
edition = "2021"

[lib]
crate-type = ["cdylib", "lib"]
name = "rewards"

[dependencies]
anchor-lang = { workspace = true }
EOF

cat > programs/rewards/src/lib.rs <<'EOF'
use anchor_lang::prelude::*;

declare_id!("Rew4rd1111111111111111111111111111111111111");

#[program]
pub mod rewards {
    use super::*;

    /// Minimal reward counter per member (demo).
    pub fn initialize_member(ctx: Context<InitializeMember>, member: Pubkey) -> Result<()> {
        let acc = &mut ctx.accounts.member_rewards;
        acc.member = member;
        acc.points = 0;
        Ok(())
    }

    pub fn add_points(ctx: Context<AddPoints>, amount: u64) -> Result<()> {
        let acc = &mut ctx.accounts.member_rewards;
        acc.points = acc.points.saturating_add(amount);
        Ok(())
    }
}

#[derive(Accounts)]
#[instruction(member: Pubkey)]
pub struct InitializeMember<'info> {
    #[account(
        init,
        payer = payer,
        space = 8 + MemberRewards::SPACE,
        seeds = [b"member", member.as_ref()],
        bump
    )]
    pub member_rewards: Account<'info, MemberRewards>,
    #[account(mut)]
    pub payer: Signer<'info>,
    pub system_program: Program<'info, System>,
}

#[derive(Accounts)]
pub struct AddPoints<'info> {
    #[account(mut, seeds=[b"member", member_rewards.member.as_ref()], bump)]
    pub member_rewards: Account<'info, MemberRewards>,
}

#[account]
pub struct MemberRewards {
    pub member: Pubkey,
    pub points: u64,
}
impl MemberRewards {
    pub const SPACE: usize = 32 + 8;
}
EOF

# ---- tests ----
cat > tests/dao_hub.ts <<'EOF'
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
EOF

cat > tests/rewards.ts <<'EOF'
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
EOF

# ---- scripts ----
cat > scripts/localnet.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

command -v solana >/dev/null || { echo "solana CLI not found"; exit 1; }

pkill -f solana-test-validator || true
sleep 1

solana-test-validator --reset --quiet &
SPID=$!

sleep 2
solana airdrop 10 >/dev/null 2>&1 || true

echo "Building..."
anchor build

echo "Deploying..."
anchor deploy

echo "Running tests..."
anchor test

kill $SPID
wait $SPID 2>/dev/null || true
EOF
chmod +x scripts/localnet.sh

# ---- backend ----
cat > backend/package.json <<'EOF'
{
  "name": "dao-backend",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "ts-node src/index.ts"
  },
  "dependencies": {
    "@coral-xyz/anchor": "^0.30.1",
    "@solana/web3.js": "^1.95.3"
  },
  "devDependencies": {
    "ts-node": "^10.9.2",
    "typescript": "^5.4.5"
  }
}
EOF

cat > backend/tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2021",
    "module": "es2020",
    "moduleResolution": "bundler",
    "strict": true,
    "esModuleInterop": true,
    "outDir": "dist",
    "skipLibCheck": true
  },
  "include": ["src"]
}
EOF

cat > backend/src/index.ts <<'EOF'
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
EOF

echo "Files created."
SH

chmod +x bootstrap.sh
echo "Run:  ./bootstrap.sh"
