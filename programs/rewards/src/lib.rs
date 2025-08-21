use anchor_lang::prelude::*;

declare_id!("7tEsRbETD81938geqEWeNWU5tnPo483DgjRahNTyQh8i");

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
