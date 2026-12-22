#pragma target cardano-uplc-v3
#include "ledger.uph"

/* The tagged unions match the shared shootout's sum-of-products ABI.
   Enum cases without a union member carry no Plutus Data fields. */
typedef struct {
    pkh_t bidder;
    plutus_int_t amount;
} Bid;

enum BidTag { SomeBid = 0, NoBid = 1 };
typedef struct {
    enum BidTag tag;
    union {
        struct { Bid current; } some_bid;
    } as;
} OptBid;

typedef struct {
    pkh_t seller;
    policy_id_t policy;
    bytes_t token;
    plutus_int_t min_bid;
    plutus_int_t deadline;
    OptBid top_bid;
} AuctionDatum;

enum ActionTag { PlaceBid = 0, CloseAuction = 1 };
typedef struct {
    enum ActionTag tag;
    union {
        struct { pkh_t bidder; plutus_int_t amount; } place_bid;
    } as;
} AuctionAction;

static bool correct_next(const AuctionDatum *next, const AuctionDatum *d,
                         pkh_t bidder, plutus_int_t amount) {
    if (next->seller != d->seller || next->policy != d->policy
            || next->token != d->token || next->min_bid != d->min_bid
            || next->deadline != d->deadline) {
        return false;
    }
    switch (next->top_bid.tag) {
        case SomeBid:
            return next->top_bid.as.some_bid.current.bidder == bidder
                && next->top_bid.as.some_bid.current.amount == amount;
        case NoBid:
            return false;
    }
    return false;
}

[[plutus::validator(spending)]]
bool auction(const ScriptContext *ctx, const AuctionDatum *d,
             const AuctionAction *action) {
    switch (action->tag) {
        case PlaceBid: {
            pkh_t bidder = action->as.place_bid.bidder;
            plutus_int_t amount = action->as.place_bid.amount;
            if (!signed_by(ctx, bidder) || !plutus_ends_before(ctx, d->deadline)) {
                return false;
            }
            switch (d->top_bid.tag) {
                case NoBid:
                    if (amount < d->min_bid) {
                        return false;
                    }
                    break;
                case SomeBid:
                    if (amount <= d->top_bid.as.some_bid.current.amount
                            || paid_lovelace(ctx, d->top_bid.as.some_bid.current.bidder)
                                < d->top_bid.as.some_bid.current.amount) {
                        return false;
                    }
                    break;
            }
            bytes28_t own_hash = plutus_own_script_hash(ctx);
            plutus_int_t continuing = 0;
            bool correct = false;
            for (size_t i = 0; i < ctx->tx.outputs.len; i++) {
                data_t output = ctx->tx.outputs.items[i];
                if (plutus_pays_script(output, own_hash)) {
                    continuing += 1;
                    AuctionDatum next = (AuctionDatum) plutus_inline_datum(output);
                    correct = plutus_output_lovelace(output) >= amount
                        && plutus_output_asset(output, d->policy, d->token) >= 1
                        && correct_next(next, d, bidder, amount);
                }
            }
            return continuing == 1 && correct;
        }
        case CloseAuction:
            if (!plutus_starts_at_or_after(ctx, d->deadline)) {
                return false;
            }
            switch (d->top_bid.tag) {
                case SomeBid:
                    return (signed_by(ctx, d->seller)
                            || signed_by(ctx, d->top_bid.as.some_bid.current.bidder))
                        && paid_lovelace(ctx, d->seller) >= d->top_bid.as.some_bid.current.amount
                        && paid_asset(ctx, d->top_bid.as.some_bid.current.bidder,
                                      d->policy, d->token) >= 1;
                case NoBid:
                    return signed_by(ctx, d->seller)
                        && paid_asset(ctx, d->seller, d->policy, d->token) >= 1;
            }
            return false;
    }
    return false;
}
