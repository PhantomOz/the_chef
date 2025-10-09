module the_chef::reward_token;

use std::option;
use sui::coin::{Self, Coin, TreasuryCap};
use sui::transfer;
use sui::tx_context::{Self, TxContext};

public struct CHEF has drop {}

fun init(witness: CHEF, ctx: &TxContext) {
    let (treasury_cap, metadata) = coin::create_currency(
        witness,
        18,                       
        b"CHEF",                     
        b"The Chef Reward Token",
        b"A reward token for TheChef staking protocol.",
        option::none(),                
        ctx
    );

    
    transfer::public_transfer(treasury_cap, ctx.sender());

    transfer::freeze_object(metadata);
}


public fun mint(
    treasury_cap: &mut TreasuryCap<CHEF>,
    amount: u64,
    recipient: address,
    ctx: &mut TxContext
) {
    let new_coin = coin::mint(treasury_cap, amount, ctx);
    transfer::public_transfer(new_coin, recipient);
}

public fun burn(
    treasury_cap: &mut TreasuryCap<CHEF>,
    coin_to_burn: Coin<CHEF>
) {
    coin::burn(treasury_cap, coin_to_burn);
}