#pragma target cardano-uplc-v3
#include "ledger.uph"

/* Treasury split (SPADA shootout ABI parity): Datum Constr 0
   [pot, feeTarget, seller]; Release Constr 0 [feeBps] pays the
   seller >= pot - (pot * feeBps) / 10000 (C integer division
   truncates toward zero; feeBps range-guarded 0..10000); Refund
   Constr 1 [deadline] needs the seller AND fee-target signatures
   with validity strictly after the deadline. */

typedef struct {
    plutus_int_t pot;
    pkh_t fee_target;
    pkh_t seller;
} TreasuryDatum;

enum TreasuryActionTag { Release = 0, Refund = 1 };
typedef struct {
    enum TreasuryActionTag tag;
    union {
        struct { plutus_int_t fee_bps; } release;
        struct { plutus_int_t deadline; } refund;
    } as;
} TreasuryAction;

[[plutus::validator(spending)]]
bool treasury_split(const ScriptContext *ctx, const TreasuryDatum *d,
                    const TreasuryAction *action) {
    if (!signed_by(ctx, d->seller)) {
        return false;
    }
    switch (action->tag) {
        case Release: {
            plutus_int_t fee_bps = action->as.release.fee_bps;
            if (fee_bps < 0 || fee_bps > 10000) {
                return false;
            }
            return paid_lovelace(ctx, d->seller)
                >= d->pot - ((d->pot * fee_bps) / 10000);
        }
        case Refund:
            return signed_by(ctx, d->fee_target)
                && plutus_starts_at_or_after(ctx, action->as.refund.deadline + 1);
    }
    return false;
}
