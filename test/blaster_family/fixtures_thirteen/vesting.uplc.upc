#pragma target cardano-uplc-v3
#include "ledger.uph"

/* Shootout ABI: Constr 0 [beneficiary, deadline]. */
typedef struct {
    pkh_t beneficiary;
    plutus_int_t deadline;
} VestingDatum;

[[plutus::validator(spending)]]
bool vesting(const ScriptContext *ctx, const VestingDatum *d, data_t redeemer) {
    /* This workload requires strictly after, including open-bound handling. */
    return signed_by(ctx, d->beneficiary)
        && plutus_starts_after(ctx, d->deadline);
}

#pragma blaster invariant "DeadlineNonnegative": d->deadline >= 0
