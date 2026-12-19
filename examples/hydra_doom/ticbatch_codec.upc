#pragma target cardano-uplc-v3
#include "ledger.uph"

/* Hydra DOOM L2 TicBatch codec and checkpoint verifier (uplC,
   ISO C99/C11, Plutus V3 REWARDING withdraw-0 validator).

   Wire ABI (hydra_doom_schema.json):
     TicCmd           Constr 0 [player_slot, forwardmove, sidemove,
                                angleturn, buttons]        (all Integer)
     TicBatchRedeemer Constr 0 [start_gametic, tic_count,
                                cmds: List<TicCmd>, new_mem_hash]

   A batch is well-formed iff 1 <= tic_count <= 35, cmds is
   non-empty, start_gametic >= 0 and new_mem_hash is exactly
   32 bytes (the blake2b checkpoint digest). Per-command move
   legality is the CardaLog referee's policy; this codec checks
   the batch envelope that carries the checkpoint. */
#pragma blaster invariant "NonnegativeStart": r->start_gametic >= 0

typedef struct {
    plutus_int_t player_slot;
    plutus_int_t forwardmove;
    plutus_int_t sidemove;
    plutus_int_t angleturn;
    plutus_int_t buttons;
} TicCmd;

typedef struct {
    plutus_int_t start_gametic;
    plutus_int_t tic_count;
    list_t(TicCmd) cmds;
    bytes_t new_mem_hash;
} TicBatchRedeemer;

[[plutus::validator(rewarding)]]
bool ticbatch_codec(const ScriptContext *ctx, const TicBatchRedeemer *r) {
    if (r->start_gametic < 0) {
        return false;
    }
    if (r->tic_count < 1 || r->tic_count > 35) {
        return false;
    }
    if (r->cmds.len == 0) {
        return false;
    }
    if (r->new_mem_hash.len != 32) {
        return false;
    }
    if (ctx->tx.withdrawals.len < 1) {
        return false;
    }
    return true;
}
