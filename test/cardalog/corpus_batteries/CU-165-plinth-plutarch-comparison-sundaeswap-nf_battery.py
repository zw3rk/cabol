# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-165-plinth-plutarch-comparison-sundaeswap-nf):
#   unit: CU-165-plinth-plutarch-comparison-sundaeswap-nf
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Settings/Contracts/Settings.hs
#   fetched blob sha: d4e74e2f8e41bae2b4956cc9b1a9e6d13800f127 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b99020a6d45abd1c1330602d1822e06848607a8218dcfe4cc59db288d26a2e34 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane w3f open-world re-expression): mkSettingsValidator
# (Settings.hs:408-422) takes the boot UTxO reference and the ScriptContext.
# `:- param(boot_utxo, data)` is the bootUtxo TxOutRef (Settings.hs:382,
# 409), bound from the sidecar CU-165-plinth-plutarch-comparison-sundaeswap-nf.params.json
# (SUB-PARAM-1; deployment configuration, sha256 bound by the checker). The
# spending arm (Settings.hs:412-418) drives psettingsValidator (:294-323);
# the minting arm (:419-421) drives psettingsMintValidator (:382-402);
# every other purpose is perror (:422).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original Settings.hs; the
# data declarations live in the sibling Settings/Types/SettingsState.hs of the same
# commit, whose field order and constructor tags the original's pmatch sites
# at Settings.hs:207-214, 239-265 and 80-129 consume):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum PSettingsDatum = Constr 0 with 12 fields (settingsAdmin, metadataAdmin, treasuryAdmin, treasuryAddress, treasuryAllowance, authorizedScoopers, authorizedStakingKeys, baseFee, simpleFee, strategyFee, poolCreationFee, extensions) @ Settings.hs:207-214
#   redeemer PSettingsRedeemer = SettingsAdminUpdate Constr 0 | TreasuryAdminUpdate Constr 1 @ Settings.hs:319-322
#   owner PMultisigScript = Signature 0 | AllOf 1 | AnyOf 2 | AtLeast 3 | Before 4 | After 5 | ScriptWit 6 @ Settings.hs:90-129
# WIRE-DATUM: Constr(tags=0;arity=12) @ Settings.hs:207-214 | none @ Settings.hs:412-418
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Settings.hs:319-322 | Constr(tags=1;arity=0) @ Settings.hs:319-322 | Constr:2:0 (row 24 no third PSettingsRedeemer case) @ Settings.hs:316-323
#   row 1: Settings.hs:198-225 (SettingsAdminUpdate, settings-admin signs, nothing changed: both ACCEPT)
#   row 2: Settings.hs:218 (SettingsAdminUpdate, nobody signs: both REJECT)
#   row 3: Settings.hs:218 (SettingsAdminUpdate, only the treasury admin signs: both REJECT)
#   row 4: Settings.hs:219 (SettingsAdminUpdate changes the authorized staking keys: both REJECT)
#   row 5: Settings.hs:220 (SettingsAdminUpdate changes the treasury address: both REJECT)
#   row 6: Settings.hs:221 (SettingsAdminUpdate changes the treasury allowance: both REJECT)
#   row 7: Settings.hs:219-221 (SettingsAdminUpdate may change fees, scoopers, admins, extensions: both ACCEPT)
#   row 8: Settings.hs:231-288 (TreasuryAdminUpdate, treasury-admin signs, nothing changed: both ACCEPT)
#   row 9: Settings.hs:269 (TreasuryAdminUpdate, only the settings admin signs: both REJECT)
#   row 10: Settings.hs:274 (TreasuryAdminUpdate changes the base fee: both REJECT)
#   row 11: Settings.hs:273 (TreasuryAdminUpdate changes the authorized scoopers: both REJECT)
#   row 12: Settings.hs:278 (TreasuryAdminUpdate changes the extensions: both REJECT)
#   row 13: Settings.hs:270-272 (TreasuryAdminUpdate changes the settings admin: both REJECT)
#   row 14: Settings.hs:270-278 (TreasuryAdminUpdate may change staking keys, treasury address and allowance: both ACCEPT)
#   row 15: Settings.hs:299-313 (continuing output at another address: both REJECT)
#   row 16: Settings.hs:308 (continuing output loses a native token: both REJECT)
#   row 17: Settings.hs:308 (continuing output gains a native token: both REJECT)
#   row 18: Settings.hs:160-171 (lovelace may change, native value must not: both ACCEPT)
#   row 19: Settings.hs:309-310 (the transaction mints: both REJECT)
#   row 20: Settings.hs:174-179 (the continuing output is the first output only: both REJECT)
#   row 21: Settings.hs:152-158 (head output datum by hash, not inline: both REJECT)
#   row 22: Settings.hs:412-418 (spent datum absent: both REJECT)
#   row 23: Settings.hs:135-150 (own input not found: both REJECT)
#   row 24: Settings.hs:316-323 (unknown redeemer tag: both REJECT)
#   row 25: Settings.hs:174-179 (no outputs: both REJECT)
#   row 26: Settings.hs:107-116 (Before owner, closed upper 2000: both ACCEPT)
#   row 27: Settings.hs:112-115 (Before owner, closed upper 2001: both REJECT)
#   row 28: Settings.hs:112-115 (Before owner, open upper 2000: both REJECT)
#   row 29: Settings.hs:116 (Before owner, +inf upper: both REJECT)
#   row 30: Settings.hs:117-126 (After owner, closed lower 1000: both ACCEPT)
#   row 31: Settings.hs:123-125 (After owner, closed lower 999: both REJECT)
#   row 32: Settings.hs:123-125 (After owner, open lower 1001: both ACCEPT)
#   row 33: Settings.hs:126 (After owner, -inf lower: both REJECT)
#   row 34: Settings.hs:127-129 (ScriptWit owner, script withdrawal present: both ACCEPT)
#   row 35: Settings.hs:127-129 (ScriptWit owner, no withdrawals: both REJECT)
#   row 36: Settings.hs:70-78 (ScriptWit owner, key-credential withdrawal first then the script one: both ACCEPT)
#   row 37: Settings.hs:93-96 (AllOf[Signature S1] owner, S1 signs: source ACCEPTS, artifact rejects, disclosed fail-closed)
#   row 38: Settings.hs:97-100 (AnyOf[Signature S1] owner, S1 signs: source ACCEPTS, artifact rejects, disclosed fail-closed)
#   row 39: Settings.hs:101-106 (AtLeast 1 [Signature S1] owner, S1 signs: source ACCEPTS, artifact rejects, disclosed fail-closed)
#   row 40: Settings.hs:93-96 (AllOf[Signature S1] owner, nobody signs: both REJECT)
#   row 41: Settings.hs:44-50 (AllOf[] owner: source ACCEPTS the empty conjunction, artifact rejects, disclosed fail-closed)
#   row 42: Settings.hs:90-129 (unknown owner constructor tag 7: both REJECT)
#   row 43: Settings.hs:382-402 (mint: one settings token, boot spent, inline-datum settings output: both ACCEPT)
#   row 44: Settings.hs:387 (mint: wrong token name: both REJECT)
#   row 45: Settings.hs:348 (mint: quantity 2: both REJECT)
#   row 46: Settings.hs:389-396 (mint: boot UTxO not spent: both REJECT)
#   row 47: Settings.hs:397-398 (mint: no settings-script output: both REJECT)
#   row 48: Settings.hs:370-374 (mint: first settings output carries a datum hash: both REJECT)
#   row 49: Settings.hs:366-377 (mint: only the FIRST settings output is read, a later inline one does not rescue: both REJECT)
#   row 50: Settings.hs:366-377 (mint: key-credential and foreign-script outputs are skipped: both ACCEPT)
#   row 51: Settings.hs:329-358 (mint: a second policy minted: both REJECT)
#   row 52: Settings.hs:329-358 (mint: a second token under the policy: both REJECT)
#   row 53: Settings.hs:370-374 (mint: settings output without a datum: both REJECT)
#   row 54: Settings.hs:408-422 (rewarding purpose is perror: both REJECT)
#!/usr/bin/env python3
"""Battery CU-165-plinth-plutarch-comparison-sundaeswap-nf (PARTIAL).

Oracle: pinned src/Settings/Contracts/Settings.hs @ e2153266. The artifact
renders both purposes: spending (psettingsValidator: own-input lookup,
first-output address/value/no-mint conjuncts, SettingsAdminUpdate /
TreasuryAdminUpdate field-freeze legs, Signature/Before/After/ScriptWit
owner leaves) and minting (psettingsMintValidator). AllOf/AnyOf/AtLeast
owner trees reject fail-closed (disclosed rows 37-39, 41); no row differs
otherwise. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-165-plinth-plutarch-comparison-sundaeswap-nf"
TAG = "cu165"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

S1 = bytes.fromhex("11" * 28)
S2 = bytes.fromhex("22" * 28)
SX = bytes.fromhex("99" * 28)
TXID = bytes.fromhex("33" * 32)
BOOT = bytes.fromhex("aa" * 32)   # sidecar boot_utxo = (BOOT, 0)
POLICY = bytes.fromhex("55" * 28)  # own minting policy
SELF_H = bytes.fromhex("66" * 28)  # settings spending script hash
FOREIGN_H = bytes.fromhex("67" * 28)
TOKP = bytes.fromhex("77" * 28)
TOKN = b"tok"
DATUM_HASH = bytes([0x77]) * 32


def sc_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def pk_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


ADDR = sc_addr(SELF_H)
OTHER_ADDR = sc_addr(FOREIGN_H)


def value(lovelace=5_000_000, toks=((TOKP, TOKN, 10),)):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    by = {}
    for p, n, q in toks:
        by.setdefault(p, []).append((n, q))
    for p in sorted(by):
        pairs.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(by[p])))))
    return C.Map(tuple(pairs))


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


# MultisigScript builders (SettingsState.hs tags 0..6).
def m_sig(k):
    return C.Constr(0, (C.b(k),))


def m_allof(xs):
    return C.Constr(1, (C.List(tuple(xs)),))


def m_anyof(xs):
    return C.Constr(2, (C.List(tuple(xs)),))


def m_atleast(n, xs):
    return C.Constr(3, (C.i(n), C.List(tuple(xs))))


def m_before(t):
    return C.Constr(4, (C.i(t),))


def m_after(t):
    return C.Constr(5, (C.i(t),))


def m_wit(h):
    return C.Constr(6, (C.b(h),))


def sdatum(settings_admin=None, treasury_admin=None, **over):
    f = dict(
        settings_admin=m_sig(S1) if settings_admin is None else settings_admin,
        metadata_admin=pk_addr(S1),
        treasury_admin=m_sig(S2) if treasury_admin is None else treasury_admin,
        treasury_addr=pk_addr(S2),
        allowance=C.Constr(0, (C.i(10), C.i(100))),
        scoopers=C.Constr(1, ()),
        staking=C.List((C.Constr(0, (C.b(S1),)),)),
        base=C.i(1000), simple=C.i(2000), strategy=C.i(3000), poolfee=C.i(4000),
        ext=C.i(0),
    )
    f.update(over)
    return C.Constr(0, tuple(f[k] for k in (
        "settings_admin", "metadata_admin", "treasury_admin", "treasury_addr",
        "allowance", "scoopers", "staking", "base", "simple", "strategy",
        "poolfee", "ext")))


D0 = sdatum()


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, val, datum):
    return C.Constr(0, (addr, val, datum, C.nothing()))


def tin(txid, idx, out):
    return C.Constr(0, (C.tx_out_ref(txid, idx), out))


def mint_map(entries):
    by = {}
    for p, n, q in entries:
        by.setdefault(p, []).append((n, q))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in by[p]))) for p in by))


REDS = {0: C.Constr(0, ()), 1: C.Constr(1, ()), 2: C.Constr(2, ())}


def spend(red=0, din=None, dout=None, signers=(S1,), validity=None, mint=None,
          withdrawals=None, out_addr=None, out_val=None, out_datum=None,
          before_out=(), no_outputs=False, own_ref=(TXID, 0), in_ref=(TXID, 0),
          info_datum=True):
    din = D0 if din is None else din
    dout = din if dout is None else dout
    own_in = tin(in_ref[0], in_ref[1], txout(ADDR, value(), inline(din)))
    head = txout(ADDR if out_addr is None else out_addr,
                 value(5_000_000) if out_val is None else out_val,
                 inline(dout) if out_datum is None else out_datum)
    outs = [] if no_outputs else list(before_out) + [head]
    info = C.tx_info(inputs=[own_in], outputs=outs, signatories=list(signers),
                     validity=rng() if validity is None else validity,
                     mint=mint, withdrawals=withdrawals)
    si = C.spending_script_info(own_ref[0], own_ref[1], din if info_datum else None)
    return C.script_context(info, REDS[red], si), (din if info_datum else None), REDS[red]


def mctx(mint=None, inputs=None, outputs=None, purpose=None):
    mint = mint_map([(POLICY, b"settings", 1)]) if mint is None else mint
    inputs = [tin(BOOT, 0, txout(pk_addr(S1), value(), C.Constr(0, ())))] if inputs is None else inputs
    good_out = txout(sc_addr(POLICY), value(2_000_000, ()), inline(C.i(0)))
    outputs = [good_out] if outputs is None else outputs
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mint, signatories=[])
    si = purpose if purpose is not None else C.minting_script_info(POLICY)
    return C.script_context(info, C.Constr(0, ()), si), None, C.Constr(0, ())


rows = []


def R(cite, desc, name, triple, orig, art=None):
    data, dt, rd = triple
    rows.append((cite, desc, name, data, dt, rd, orig, art if art is not None else orig))


# ---- SettingsAdminUpdate ----
R("Settings.hs:198-225", "ok", "settings ok", spend(0), "accept")
R("Settings.hs:218", "nobody signs", "settings nobody", spend(0, signers=()), "reject")
R("Settings.hs:218", "only treasury admin signs", "settings wrong signer", spend(0, signers=(S2,)), "reject")
R("Settings.hs:219", "staking keys changed", "settings staking", spend(0, dout=sdatum(staking=C.List(()))), "reject")
R("Settings.hs:220", "treasury address changed", "settings tr addr", spend(0, dout=sdatum(treasury_addr=pk_addr(SX))), "reject")
R("Settings.hs:221", "allowance changed", "settings allowance", spend(0, dout=sdatum(allowance=C.Constr(0, (C.i(11), C.i(100))))), "reject")
R("Settings.hs:219-221", "fees etc. free", "settings free fields",
  spend(0, dout=sdatum(base=C.i(1), scoopers=C.Constr(0, (C.List((C.b(S2),)),)), ext=C.i(9),
                       treasury_admin=m_sig(SX))), "accept")
# ---- TreasuryAdminUpdate ----
R("Settings.hs:231-288", "ok", "treasury ok", spend(1, signers=(S2,)), "accept")
R("Settings.hs:269", "only settings admin signs", "treasury wrong signer", spend(1, signers=(S1,)), "reject")
R("Settings.hs:274", "base fee changed", "treasury base fee", spend(1, signers=(S2,), dout=sdatum(base=C.i(1))), "reject")
R("Settings.hs:273", "scoopers changed", "treasury scoopers", spend(1, signers=(S2,), dout=sdatum(scoopers=C.Constr(0, (C.List(()),)))), "reject")
R("Settings.hs:278", "extensions changed", "treasury ext", spend(1, signers=(S2,), dout=sdatum(ext=C.i(5))), "reject")
R("Settings.hs:270-272", "settings admin changed", "treasury settings admin", spend(1, signers=(S2,), dout=sdatum(settings_admin=m_sig(SX))), "reject")
R("Settings.hs:270-278", "free fields", "treasury free fields",
  spend(1, signers=(S2,), dout=sdatum(staking=C.List(()), treasury_addr=pk_addr(SX),
                                      allowance=C.Constr(0, (C.i(1), C.i(1))))), "accept")
# ---- shared spend conjuncts ----
R("Settings.hs:299-313", "output address", "out other address", spend(0, out_addr=OTHER_ADDR), "reject")
R("Settings.hs:308", "token lost", "out token lost", spend(0, out_val=value(5_000_000, ((TOKP, TOKN, 9),))), "reject")
R("Settings.hs:308", "token gained", "out token gained",
  spend(0, out_val=value(5_000_000, ((TOKP, TOKN, 10), (TOKP, b"zz", 1)))), "reject")
R("Settings.hs:160-171", "lovelace free", "out lovelace free", spend(0, out_val=value(9_000_000)), "accept")
R("Settings.hs:309-310", "mint non-empty", "mint nonempty",
  spend(0, mint=mint_map([(TOKP, b"m", 1)])), "reject")
R("Settings.hs:174-179", "first output only", "out not first",
  spend(0, before_out=(txout(pk_addr(S1), value(2_000_000, ()), C.Constr(0, ())),)), "reject")
R("Settings.hs:152-158", "datum hash", "out datum hash", spend(0, out_datum=C.Constr(1, (C.b(DATUM_HASH),))), "reject")
R("Settings.hs:412-418", "datum absent", "no spent datum", spend(0, info_datum=False), "reject")
R("Settings.hs:135-150", "own input missing", "own input missing", spend(0, in_ref=(TXID, 1)), "reject")
R("Settings.hs:316-323", "unknown redeemer", "redeemer tag 2", spend(2), "reject")
R("Settings.hs:174-179", "no outputs", "no outputs", spend(0, no_outputs=True), "reject")
# ---- owner leaves ----
R("Settings.hs:107-116", "before closed 2000", "before closed",
  spend(0, din=sdatum(settings_admin=m_before(2000)), validity=rng(None, True, 2000, True), signers=()), "accept")
R("Settings.hs:112-115", "before closed 2001", "before late",
  spend(0, din=sdatum(settings_admin=m_before(2000)), validity=rng(None, True, 2001, True), signers=()), "reject")
R("Settings.hs:112-115", "before open 2000", "before open",
  spend(0, din=sdatum(settings_admin=m_before(2000)), validity=rng(None, True, 2000, False), signers=()), "reject")
R("Settings.hs:116", "before +inf", "before posinf",
  spend(0, din=sdatum(settings_admin=m_before(2000)), validity=rng(None, True, None, True), signers=()), "reject")
R("Settings.hs:117-126", "after closed 1000", "after closed",
  spend(0, din=sdatum(settings_admin=m_after(1000)), validity=rng(1000, True, None), signers=()), "accept")
R("Settings.hs:123-125", "after closed 999", "after early",
  spend(0, din=sdatum(settings_admin=m_after(1000)), validity=rng(999, True, None), signers=()), "reject")
R("Settings.hs:123-125", "after open 1001", "after open",
  spend(0, din=sdatum(settings_admin=m_after(1000)), validity=rng(1001, False, None), signers=()), "accept")
R("Settings.hs:126", "after -inf", "after neginf",
  spend(0, din=sdatum(settings_admin=m_after(1000)), validity=rng(None, True, None), signers=()), "reject")
WD = C.Map(((C.Constr(1, (C.b(SELF_H),)), C.i(0)),))
WD_KEY_FIRST = C.Map(((C.Constr(0, (C.b(S1),)), C.i(0)), (C.Constr(1, (C.b(SELF_H),)), C.i(0))))
R("Settings.hs:127-129", "wit present", "wit present",
  spend(0, din=sdatum(settings_admin=m_wit(SELF_H)), withdrawals=WD, signers=()), "accept")
R("Settings.hs:127-129", "wit absent", "wit absent",
  spend(0, din=sdatum(settings_admin=m_wit(SELF_H)), signers=()), "reject")
R("Settings.hs:70-78", "wit after key withdrawal", "wit key first",
  spend(0, din=sdatum(settings_admin=m_wit(SELF_H)), withdrawals=WD_KEY_FIRST, signers=()), "accept")
R("Settings.hs:93-96", "allof sig", "composite allof",
  spend(0, din=sdatum(settings_admin=m_allof([m_sig(S1)]))), "accept", "reject")
R("Settings.hs:97-100", "anyof sig", "composite anyof",
  spend(0, din=sdatum(settings_admin=m_anyof([m_sig(S1)]))), "accept", "reject")
R("Settings.hs:101-106", "atleast sig", "composite atleast",
  spend(0, din=sdatum(settings_admin=m_atleast(1, [m_sig(S1)]))), "accept", "reject")
R("Settings.hs:93-96", "allof nobody", "composite allof nobody",
  spend(0, din=sdatum(settings_admin=m_allof([m_sig(S1)])), signers=()), "reject")
R("Settings.hs:44-50", "allof empty", "composite allof empty",
  spend(0, din=sdatum(settings_admin=m_allof([])), signers=()), "accept", "reject")
R("Settings.hs:90-129", "tag 7", "owner tag 7",
  spend(0, din=sdatum(settings_admin=C.Constr(7, ())), signers=()), "reject")
# ---- minting ----
R("Settings.hs:382-402", "mint ok", "mint ok", mctx(), "accept")
R("Settings.hs:387", "wrong name", "mint wrong name", mctx(mint=mint_map([(POLICY, b"other", 1)])), "reject")
R("Settings.hs:348", "qty 2", "mint qty 2", mctx(mint=mint_map([(POLICY, b"settings", 2)])), "reject")
R("Settings.hs:389-396", "boot not spent", "mint no boot",
  mctx(inputs=[tin(BOOT, 1, txout(pk_addr(S1), value(), C.Constr(0, ())))]), "reject")
R("Settings.hs:397-398", "no output", "mint no output", mctx(outputs=[]), "reject")
R("Settings.hs:370-374", "hash datum", "mint hash datum",
  mctx(outputs=[txout(sc_addr(POLICY), value(2_000_000, ()), C.Constr(1, (C.b(DATUM_HASH),)))]), "reject")
R("Settings.hs:366-377", "first only", "mint first only",
  mctx(outputs=[txout(sc_addr(POLICY), value(2_000_000, ()), C.Constr(1, (C.b(DATUM_HASH),))),
                txout(sc_addr(POLICY), value(2_000_000, ()), inline(C.i(0)))]), "reject")
R("Settings.hs:366-377", "skips", "mint skips others",
  mctx(outputs=[txout(pk_addr(S1), value(2_000_000, ()), C.Constr(0, ())),
                txout(sc_addr(FOREIGN_H), value(2_000_000, ()), C.Constr(0, ())),
                txout(sc_addr(POLICY), value(2_000_000, ()), inline(C.i(0)))]), "accept")
R("Settings.hs:329-358", "second policy", "mint second policy",
  mctx(mint=mint_map([(POLICY, b"settings", 1), (bytes.fromhex("56" * 28), b"x", 1)])), "reject")
R("Settings.hs:329-358", "second token", "mint second token",
  mctx(mint=mint_map([(POLICY, b"settings", 1), (POLICY, b"settingt", 1)])), "reject")
R("Settings.hs:370-374", "no datum", "mint no datum",
  mctx(outputs=[txout(sc_addr(POLICY), value(2_000_000, ()), C.Constr(0, ()))]), "reject")
R("Settings.hs:408-422", "rewarding", "rewarding purpose", mctx(purpose=C.rewarding_script_info()), "reject")

cases = [(n, d, dt, rd, v, a) for (_c, _d, n, d, dt, rd, v, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
