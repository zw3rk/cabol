# WORK ORDER — Lane X-R/adabasic (rewarding purpose first)

Stage W3 (P3, the goal §9 backlog's non-spending item; goal §2 X-R:
"rewarding first (withdrawals view + rewarding boundary)"). Worktree
`/Users/angerman/Projects/zw3rk/cabol-xr-adabasic-gap01`, branch
`family/xr-adabasic-gap01`; branch point = the post-Q-R HEAD (controller record).
Common laws: `work-orders/COMMON-LAWS.md` (binding — read it first).

## Mission

Give adabasic a sanctioned **rewarding** boundary: a policy for the
REWARDING script purpose that reads the reward recipient (the stake
credential the reward is paid to — the withdrawals view) and enforces a
policy over it. Second (only after rewarding is complete and green):
complete minting where your language's surface still has a partial
boundary (cabol has the MINTING-INFO boundary already; pascard has the
FC04 shell; the others have none — add only what your style guide's
register names as missing, per the census).

The census background (GAP-ANALYSIS §1): withdrawals/rewarding views =
224 limitation-bullet hits; every oracle-reward and staking row records
these legs as untranslatable purpose gaps. This lane retires the class's
rewarding half.

## Ground truth (read before designing)

1. Your language's style-guide section
   (`sections/adabasic.md`) — the locked register's purpose rows and the
   W2 stage additions (what already exists: the QR route-landing forms).
2. The substrate's purpose model: Plutus V3 ScriptInfo —
   RewardingScript = Constr 2 [Credential] (src/cps/transform.ml's
   Rewarding arm binds CURRENT-STAKE-CRED; your language's residual
   machinery reaches it through the S-02 family validations or your own
   residual builder, mirroring how SPENDING binds CURRENT-SPENDING-UTXO).
3. A withdrawals semantics note: a reward is claimed by a transaction
   whose withdrawing list carries the stake credential; the policy view
   is "the credential being rewarded" — identity-from-context only
   (FAM-2), never a literal.

## Design constraints (controller-set)

1. **Carrier**: follow your language's sanctioned purpose-boundary idiom
   exactly — cabol: a `REWARDING.` purpose declaration or the
   tagged-LINKAGE equivalent your route now accepts (QR landed the
   tagged boundary; the CALL/VALIDATE spellings are the surface);
   pascard: the PAS-15(13) row you flip (a `rewarding` purpose form on
   the locked shells); adabasic: the purpose-constrained context line
   (`REWARDING CONTEXT Ctx` mirroring `SPENDING CONTEXT`); karda: a
   `rewardingValidator`-class extension of the locked module form (the
   QR locked_surface owns the four-part form — extend it additively);
   cardalog: a reserved relation family for the rewarding purpose head.
2. **Minimum surface**: read the reward credential (typed); equality
   against a datum-declared credential; a pubkey/stake-key predicate
   if your W1/W2 identity forms generalize; withdrawals-side: presence
   or count probes if your language's value views extend naturally
   (census: the withdrawals VIEW is the 224-hit class). Rewarding
   policies on the staking side may also need the lovelace quantity —
   reuse your value probes.
3. **Fail-closed**: wrong-purpose or malformed ScriptInfo rejects
   located; the rewarding boundary never fabricates identity.
4. **Additive-only** (the standard law, no QR exception): existing
   programs' behavior byte-stable; the sweep must HOLD everything your
   language already parses (the QR flips are banked — do not regress
   them; run route_sweep --langs adabasic and compare against
   sweep-qr-final-reverification.jsonl).

## ACL (write only)

- `src/adabasic/`, `test/adabasic/`, and your report
  `lode/language-family/gap-closure-2026-10-03/lanes/XRadabasic-REPORT.md`

## Definition of done

Per COMMON-LAWS plus: (a) check/parse-positive tests for the rewarding
boundary incl. a value-level accept/reject on concrete V3 ScriptContext
fixtures (rewarding + spending fixtures both — the wrong-purpose case
rejects); (b) located diagnostics for malformed purpose shapes; (c) the
sweep-delta check above; (d) REGISTER PROPOSAL amending your section's
purpose rows. Do NOT edit register files.
