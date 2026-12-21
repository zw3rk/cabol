#pragma target cardano-uplc-v3
#include "ledger.uph"

typedef struct {
    pkh_t buyer;
    pkh_t seller;
    plutus_int_t price;
} EscrowDatum;

enum EscrowActionTag { Release = 0, Refund = 1 };
typedef struct {
    enum EscrowActionTag tag;
    union {
        struct { } release;
        struct { } refund;
    } as;
} EscrowAction;

[[plutus::validator(spending)]]
bool escrow(const ScriptContext *ctx, const EscrowDatum *d, const EscrowAction *action) {
    switch (action->tag) {
        case Release:
            return signed_by(ctx, d->buyer)
                && paid_lovelace(ctx, d->seller) >= d->price;
        case Refund:
            return signed_by(ctx, d->seller)
                && paid_lovelace(ctx, d->buyer) >= d->price;
    }
    return false;
}
