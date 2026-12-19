#pragma target cardano-uplc-v3
#include "ledger.uph"

typedef struct {
    pkh_t buyer;
    pkh_t seller;
    plutus_int_t price;
} EscrowDatum;

enum EscrowAction { Release = 0, Refund = 1 };

[[plutus::validator(spending)]]
bool escrow(const ScriptContext *ctx, const EscrowDatum *d, data_t redeemer) {
    /* Empty enum payloads are decoded as ordinary Plutus Data. */
    if (plutus_constr_fields(redeemer).len != 0) {
        return false;
    }
    switch (plutus_constr_tag(redeemer)) {
        case Release:
            return signed_by(ctx, d->buyer)
                && paid_lovelace(ctx, d->seller) >= d->price;
        case Refund:
            return signed_by(ctx, d->seller)
                && paid_lovelace(ctx, d->buyer) >= d->price;
        default:
            return false;
    }
}
