#pragma target cardano-uplc-v3
#include "ledger.uph"

/* Byte literals use C escapes; these are exactly 28 bytes of 0x0a. */
const pkh_t owner = "\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a\x0a";

[[plutus::validator(minting)]]
bool minting(const ScriptContext *ctx, data_t redeemer) {
    plutus_int_t count = 0;
    plutus_int_t matched = 0;
    for (size_t i = 0; i < ctx->tx.mint.len; i++) {
        if (ctx->tx.mint.items[i].policy == ctx->own_policy_id) {
            count += 1;
            if (ctx->tx.mint.items[i].token == "TKN"
                    && ctx->tx.mint.items[i].quantity == 1) {
                matched += 1;
            }
        }
    }
    return signed_by(ctx, owner) && count == 1 && matched == 1;
}
