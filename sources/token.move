module the_chef::token;

use std::option;
use sui::coin::{Self, Coin, TreasuryCap};
use sui::transfer;
use sui::tx_context::{Self, TxContext};

public struct USDC has drop {}

fun init(witness: USDC, ctx: &TxContext) {
    let (treasury_cap, metadata) = coin::create_currency(
        witness,
        6,                       
        b"USDC",                     
        b"A USD Stablecoin",
        b"A token for TheChef staking protocol.",
        option::none(),                
        ctx
    );

    
    transfer::public_transfer(treasury_cap, ctx.sender());

    transfer::freeze_object(metadata);
}


public fun mint(
    treasury_cap: &mut TreasuryCap<USDC>,
    amount: u64,
    recipient: address,
    ctx: &mut TxContext
) {
    let new_coin = coin::mint(treasury_cap, amount, ctx);
    transfer::public_transfer(new_coin, recipient);
}

public fun burn(
    treasury_cap: &mut TreasuryCap<USDC>,
    coin_to_burn: Coin<USDC>
) {
    coin::burn(treasury_cap, coin_to_burn);
}