module the_chef::the_chef;

use sui::address;
use sui::vec_map::{Self, VecMap};
use sui::transfer;
use sui::tx_context::TxContext;
use sui::event;


public struct Initialized has copy, drop {
    chef: ID,
    reward_token: address,
    start_block: u256
}


public struct UserInfo has copy, store {
    amount: u256,
    reward_debt: u256,
}

public struct PoolInfo has copy, store {
    token: address,
    alloc_point: u256,
    last_reward_block: u256,
    acc_reward_per_share: u256,
}

public struct TheChefOwnerHat has key {
    id: UID,
}

public struct TheChef has key, store {
    id: UID,
    pool_info: vector<PoolInfo>,
    user_info: VecMap<u64, VecMap<address, UserInfo>>,
    reward_token: address,
    dev_address: address,
    total_alloc_point: u256,
    start_block: u256,
    reward_per_token: u256,
    bonus_end_block: u256,
}

const ALREADY_INIT:u64 = 0;


fun init(ctx: &mut TxContext) {
    transfer::transfer(TheChefOwnerHat {
        id: object::new(ctx)
    }, ctx.sender());

    // Shares the Shop object.
    transfer::share_object(TheChef {
        id: object::new(ctx),
        pool_info: vector[],
        user_info: vec_map::empty<u64, VecMap<address, UserInfo>>(),
        reward_token: address::from_u256(0u256),
        dev_address: ctx.sender(),
        total_alloc_point: 0u256,
        start_block: 0u256,
        reward_per_token: 0u256,
        bonus_end_block: 0u256,
    });
}

//@audit-info also perform sanity checks for the start block 
public fun initialize(_hat: &TheChefOwnerHat, chef: &mut TheChef, reward_token: address, start_block: u256, bonus_end_block: u256, ctx: &mut TxContext): bool {
    assert!(chef.reward_token == address::from_u256(0u256), ALREADY_INIT);

    chef.reward_token = reward_token;
    chef.start_block = start_block;
    chef.bonus_end_block = bonus_end_block;

     event::emit(Initialized {
        chef: object::id(chef),
        reward_token: chef.reward_token,
        start_block: chef.start_block
    });

    true
}

public fun deposit(chef: &mut TheChef, token: &mut coin pid: u256, amount: u256, ctx: &mut TxContext) {
    
}

public fun withdraw(_pid: u256, _amount: u256) {}

public fun update_pool(_pid: u256) {}

// Withdraw without caring about rewards. EMERGENCY ONLY.
public fun emergency_withdraw(_pid: u256) {}

///////////////////////////////////////////////////////////////////////////////////////
////////////////////////////// Owner's Functions /////////////////////////////////////
/// ///////////////////////////////////////////////////////////////////////////////// 

public fun add(alloc_point: u256, lp_token: address, with_update: bool){}
public fun set(_pid: u256, alloc_point: u256, with_update: bool){}
public fun dev(_dev: address) {}


///////////////////////////////////////////////////////////////////////////////////////
////////////////////////////// Getters Functions /////////////////////////////////////
/// ///////////////////////////////////////////////////////////////////////////////// 
public fun pending_reward(_pid: u256, _user: address) {}
public fun pool_length(): u256 {
    0
}


// Stake Functionality:

// Users can stake a specified fungible token (e.g., an example SUI-based token).

// Track user stakes and total staked amounts.

// Unstake Functionality:

// Users can withdraw their staked tokens.

// Ensure proper accounting and prevent re-entrancy or double withdrawals.

// Reward Mechanism:

// Distribute rewards based on stake amount and staking duration.

// Rewards can be in the same token or another specified token.

// Option for compounding rewards (optional).

// Admin/Owner Controls:

// Set reward rate or reward pool.

// Withdraw unallocated rewards.

// Pause/unpause contract (for upgrades or emergencies).
// Deadline is 10th of October WAT
// If you have an issues dont wait till 9th of october before you start mentioning it