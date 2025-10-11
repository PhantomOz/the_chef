module the_chef::the_chef;

use sui::address;
use sui::vec_map::{Self, VecMap};
use sui::transfer;
use sui::tx_context::TxContext;
use sui::event;
use std::type_name::{Self, TypeName};
use sui::coin::{Self, Coin};



public struct Initialized has copy, drop {
    chef: ID,
    reward_token: address,
    start_block: u256
}

public struct PoolAdded has copy, drop {
    token_type: TypeName,
    pool_id: u64,
    alloc_point: u256,
    last_reward_block: u256
}

public struct PoolSet has copy, drop {
    token_type: TypeName,
    pool_id: u64,
    alloc_point: u256,
    last_reward_block: u256
}

public struct DevSet has copy, drop {
    old_dev: address,
    new_dev: address
}

public struct Deposit has copy, drop {
    user: address,
    pool_id: u64,
    amount: u64
}


public struct Withdraw has copy, drop {
    user: address,
    pool_id: u64,
    amount: u64
}

public struct EmergencyWithdraw has copy, drop {
    user: address,
    pool_id: u64,
    amount: u64
}


public struct StakedCoin<StakedToken: store> has key, store {
    id: UID,
    pool_id: u64,
    owner: address,
    coin: Coin<StakedToken>,
}


public struct UserInfo has copy, store {
    amount: u64,
    reward_debt: u64,
}

public struct PoolInfo has copy, store, drop {
    alloc_point: u256,
    last_reward_block: u256,
    acc_reward_per_share: u64,
}

public struct TheChefOwnerHat has key {
    id: UID,
}

public struct TheChef has key, store {
    id: UID,
    pool_info: vector<PoolInfo>,
    pool_token_types: VecMap<u64, TypeName>,
    user_info: VecMap<u64, VecMap<address, UserInfo>>,
    dev_address: address,
    total_alloc_point: u256,
    reward_per_token: u256,
}

const ALREADY_INIT:u64 = 0;
const E_WRONG_TOKEN_FOR_POOL:u64 = 1;
const E_NO_SUCH_POOL:u64 = 2;
const E_NOT_ENOUGH_TOKENS:u64 = 3;

const POINTS_MULTIPLIER:u64 = 1_000_000_000_000u64;


fun init(ctx: &mut TxContext) {

    transfer::transfer(TheChefOwnerHat {
        id: object::new(ctx)
    }, ctx.sender());

    
    transfer::share_object(TheChef {
        id: object::new(ctx),
        pool_info: vector[],
        pool_token_types: vec_map::empty(),
        user_info: vec_map::empty<u64, VecMap<address, UserInfo>>(),
        dev_address: ctx.sender(),
        total_alloc_point: 0u256,
        reward_per_token: 0u256,
    });
}


public fun deposit<StakedToken: store>(chef: &mut TheChef, pid: u64, token: Coin<StakedToken>, ctx: &mut TxContext) {
    let deposited_type = type_name::get<StakedToken>();

    let required_type = vec_map::get(&chef.pool_token_types, &pid);

    assert!(*required_type == deposited_type, E_WRONG_TOKEN_FOR_POOL);

    //@audit-info update pool

    let sender = ctx.sender();
    let amount_to_deposit = coin::value(&token);
    let pool_users = vec_map::get_mut(&mut chef.user_info, &pid);
    let pool = vector::borrow(&chef.pool_info, pid);

    if(vec_map::contains(pool_users, &sender)) {
        let user = vec_map::get_mut(pool_users, &sender);
        let pending = (user.amount * pool.acc_reward_per_share / POINTS_MULTIPLIER) - user.reward_debt;
        
        if(pending > 0u64) {
            //@audit-info transfer pending rewards
        };

        user.amount = user.amount + amount_to_deposit;
        user.reward_debt = (user.amount * pool.acc_reward_per_share) / POINTS_MULTIPLIER;
    } else {
        let user = UserInfo {
            amount: amount_to_deposit,
            reward_debt: (amount_to_deposit * pool.acc_reward_per_share) / POINTS_MULTIPLIER
        };
        vec_map::insert(pool_users, sender, user);
    };

    transfer::public_transfer(StakedCoin<StakedToken> {
        id: object::new(ctx),
        pool_id: pid,
        owner: sender,
        coin: token
    }, ctx.sender());

    event::emit(Deposit {
        user: sender,
        pool_id: pid,
        amount: amount_to_deposit
    });
}

public fun withdraw<StakedToken: store>(chef: &mut TheChef, pid: u64, token_to_withdraw: StakedCoin<StakedToken>, ctx: &mut TxContext) {
    let sender = ctx.sender();
    assert!(token_to_withdraw.owner == sender, 0);

    let pool_users = vec_map::get_mut(&mut chef.user_info, &pid);
    let pool = vector::borrow(&chef.pool_info, pid);
    let user = vec_map::get_mut(pool_users, &sender);

    //@audit-info update pool

    let pending = (user.amount * pool.acc_reward_per_share / POINTS_MULTIPLIER) - user.reward_debt;

    if(pending > 0u64) {
        //@audit-info transfer pending rewards
    };

    let amount_to_withdraw = coin::value(&token_to_withdraw.coin);
    assert!(user.amount >= amount_to_withdraw, E_NOT_ENOUGH_TOKENS);

    user.amount = user.amount - amount_to_withdraw;
    user.reward_debt = (user.amount * pool.acc_reward_per_share) / POINTS_MULTIPLIER;

    let StakedCoin { id, pool_id: _, owner: _, coin } = token_to_withdraw;
    object::delete(id);

    transfer::public_transfer(coin, sender);

    event::emit(Withdraw {
        user: sender,
        pool_id: pid,
        amount: amount_to_withdraw
    });
}

public fun update_pool(_pid: u256) {}

// Withdraw without caring about rewards. EMERGENCY ONLY.
public fun emergency_withdraw<StakedToken: store>(chef: &mut TheChef, pid: u64, ctx: &mut TxContext) {
    let sender = ctx.sender();

    let pool_users = vec_map::get_mut(&mut chef.user_info, &pid);
    let user = vec_map::get_mut(pool_users, &sender);
    let amount_to_withdraw = user.amount;
    user.amount = 0u64;
    user.reward_debt = 0u64;

    //@audit-info transfer staked tokens back to user
    event::emit(EmergencyWithdraw {
        user: sender,
        pool_id: pid,
        amount: amount_to_withdraw
    });
}

public fun mass_update_pool() {}

///////////////////////////////////////////////////////////////////////////////////////
////////////////////////////// Owner's Functions /////////////////////////////////////
/// ///////////////////////////////////////////////////////////////////////////////// 

public fun add<StakedToken: store>(_hat: &TheChefOwnerHat, chef: &mut TheChef, alloc_point: u256, with_update: bool){
    if(with_update){
        mass_update_pool();
    };

    //@audit-info don't forget last reward time

    let staked_token_type = type_name::get<StakedToken>();

    chef.total_alloc_point = chef.total_alloc_point + alloc_point;

    let pool_info = PoolInfo {
        alloc_point,
        last_reward_block: 0u256,
        acc_reward_per_share: 0u64
    };

    chef.pool_info.push_back(pool_info);
    let pool_index = pool_length(chef) - 1;
    
    chef.pool_token_types.insert(pool_index, staked_token_type);

    event::emit(PoolAdded {
        token_type: staked_token_type,
        pool_id: pool_index,
        alloc_point,
        last_reward_block: 0u256
    });
}

public fun set(_hat: &TheChefOwnerHat, chef: &mut TheChef, pid: u64, alloc_point: u256, with_update: bool) {
    if(with_update){
        mass_update_pool();
    };

    let pool_info = chef.pool_info[pid];

    chef.total_alloc_point = (chef.total_alloc_point - pool_info.alloc_point) + alloc_point;

    chef.pool_info[pid].alloc_point = alloc_point;

    event::emit(PoolSet {
        token_type: *chef.pool_token_types.get(&pid),
        pool_id: pid,
        alloc_point,
        last_reward_block: 0u256
    });
}

public fun dev(_hat: &TheChefOwnerHat, chef: &mut TheChef, dev: address) {
    event::emit(DevSet {
        old_dev: chef.dev_address,
        new_dev: dev
    });

    chef.dev_address = dev;
}


///////////////////////////////////////////////////////////////////////////////////////
////////////////////////////// Getters Functions /////////////////////////////////////
/// ///////////////////////////////////////////////////////////////////////////////// 
public fun pending_reward(_pid: u256, _user: address) {}

public fun pool_length(chef: &TheChef): u64 {
    vector::length(&chef.pool_info)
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