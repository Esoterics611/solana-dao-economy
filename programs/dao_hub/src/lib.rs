use anchor_lang::prelude::*;

declare_id!("9sWQiFpaF17jaYuJUatKrHW6AdYYmaL6YgGeb2AbxWkW");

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
