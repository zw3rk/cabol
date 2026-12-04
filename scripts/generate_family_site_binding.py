#!/usr/bin/env python3
"""Rebuild docs/family-site/binding.html — six languages × several policies.

The family sources on this page are the m8 narrowing spellings, not the
residual-port family files. CABOL and Aiken samples are read from tracked
examples when they exist.
"""

from __future__ import annotations

import html as html_lib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "docs/family-site/binding.html"
E = html_lib.escape

# ---------------------------------------------------------------------------
# Highlighter (self-contained: the page has no runtime JS highlighter)
# ---------------------------------------------------------------------------

HL = {
    "pascard": {
        "line": ["#"],
        "block": [(r"\{", r"\}"), (r"\(\*", r"\*\)")],
        "kw": """program plutus purpose type record params begin end require
                 accept reject with do let of redeemer spending datum as""".split(),
    },
    "abas": {
        "line": ["'"],
        "block": [],
        "kw": """PLUTUS PURPOSE DATUM TYPE CONTEXT AS OF REDEEMER IGNORED
                 REQUIRE ACCEPT WITH END PROGRAM SELECT INTO SPENDING MINTING
                 KEYHASH TIME IN""".split(),
    },
    "clog": {
        "line": ["%"],
        "block": [],
        "kw": """plutus purpose residual_sc context script datum just spending
                 minting accept member signatories tx redeemer""".split(),
    },
    "karda": {
        "line": ["%", "/"],
        "block": [],
        "kw": """plutus require ctx tx in signed unlocked authorized flags
                 count enough true false spent one""".split(),
    },
    "cabol": {
        "line": [],
        "block": [],
        "kw": """IDENTIFICATION ENVIRONMENT DATA PROCEDURE DIVISION SECTION
                 LINKAGE CONFIGURATION WORKING-STORAGE CONTRACT-ID AUTHOR
                 DATE-WRITTEN SCRIPT-PURPOSE COMPILER-TARGET PIC COMP-5 USAGE
                 FILLER VALIDATE SIGNATURE OF TIME-RANGE IS AFTER ACCEPT END
                 SPENDING MINTING PERFORM VARYING FROM BY UNTIL IF ADD TO
                 REJECT BECAUSE LESS THAN NOT EQUAL CONTAINS OCCURS TIMES
                 VALUE MOVE ZERO INSPECT TALLYING FOR ANY ASSET CURRENT
                 POLICY-ID MINTING-POLICY-OF ON-CHAIN-IO REFERENCE-INPUT-CONTROL
                 SELECT ASSIGN UTXO-REFERENCE FIELD-INDEX SIGNATORIES INPUTS
                 MINT""".split(),
    },
    "aiken": {
        "line": ["//"],
        "block": [],
        "kw": """use type validator fn when is let and or pub const else fail
                 expect True False Int Data Option Some Spend""".split(),
    },
}


def highlight(code: str, lang: str) -> str:
    cfg = HL.get(lang)
    if cfg is None:
        return E(code)
    out: list[str] = []
    i, n = 0, len(code)
    kw = set(cfg["kw"])

    def emit(cls: str | None, text: str) -> None:
        out.append(f'<span class="{cls}">{E(text)}</span>' if cls else E(text))

    while i < n:
        rest = code[i:]
        matched = False
        for open_re, close_re in cfg["block"]:
            m = re.match(open_re, rest)
            if m:
                close = re.search(close_re, rest[m.end() :])
                stop = m.end() + (close.end() if close else len(rest))
                emit("c", rest[:stop])
                i += stop
                matched = True
                break
        if matched:
            continue
        if any(rest.startswith(p) for p in cfg["line"]):
            # Karda uses `/` as a trailing comment, like q. `+/` (plus-over)
            # is an operator and must not be eaten: only `/` at line start or
            # after whitespace is a comment.
            if lang == "karda" and rest.startswith("/") and i > 0 and code[i - 1] not in " \t\n":
                pass
            else:
                stop = rest.find("\n")
                stop = len(rest) if stop < 0 else stop
                emit("c", rest[:stop])
                i += stop
                continue
        if lang == "cabol" and (i == 0 or code[i - 1] == "\n"):
            m = re.match(r"( {0,6})\*[^\n]*", rest)
            if m:
                emit("c", m.group(0))
                i += m.end()
                continue
        if rest[0] == '"':
            m = re.match(r'"(?:[^"\\]|\\.)*"?', rest)
            emit("s", m.group(0))
            i += m.end()
            continue
        m = re.match(r"\b\d+\b", rest)
        if m:
            emit("n", m.group(0))
            i += m.end()
            continue
        m = re.match(r"[A-Za-z_][A-Za-z0-9_'\-]*", rest)
        if m:
            word = m.group(0)
            if word in kw:
                emit("k", word)
            elif word[:1].isupper():
                emit("t", word)
            else:
                emit(None, word)
            i += m.end()
            continue
        emit(None, rest[0])
        i += 1
    return "".join(out)


def numbered(code: str, lang: str) -> str:
    lines = []
    for line in code.split("\n"):
        lines.append(f'<span class="line">{highlight(line, lang) or "&nbsp;"}</span>')
    return "".join(lines)


def clean_cabol(text: str) -> str:
    lines = [l for l in text.split("\n") if not l.strip().startswith("*")]
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return "\n".join(l.rstrip() for l in lines)


def clean_aiken(text: str) -> str:
    lines, seen = [], False
    for l in text.split("\n"):
        if not seen:
            if l.strip().startswith("//"):
                continue
            if not l.strip():
                # DEF-G-11: leading blank lines must not end the
                # comment-stripping prefix — keep skipping until real content.
                continue
            seen = True
        lines.append(l)
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    return "\n".join(l.rstrip() for l in lines)


def read_repo(rel: str) -> str:
    return (ROOT / rel).read_text()


# ---------------------------------------------------------------------------
# Languages
# ---------------------------------------------------------------------------

LANGS = [
    {
        "key": "cabol",
        "name": "CABOL",
        "tier": "cabol",
        "hl": "cabol",
        "note": "The parent language. LINKAGE names the datum, redeemer and script context as typed records — V3 still passes one argument; the records are how COBOL reads it.",
    },
    {
        "key": "pascard",
        "name": "PasCard",
        "tier": "family",
        "hl": "pascard",
        "note": "Pascal's <code>with</code> already opens a record into scope; <code>as</code> adds the proof obligation. Nested <code>with</code> is nested narrowing.",
    },
    {
        "key": "adabasic",
        "name": "AdaBasic",
        "tier": "family",
        "hl": "abas",
        "note": "A <code>WITH … END WITH</code> block bounds the scope. Literals are quoted, so a bare name that resolves to nothing is an error rather than a key.",
    },
    {
        "key": "cardalog",
        "name": "CardaLog",
        "tier": "family",
        "hl": "clog",
        "note": "No cast keyword: unification already is narrowing. A context that does not match the term simply fails. Variables <em>are</em> the fields.",
    },
    {
        "key": "karda",
        "name": "Karda",
        "tier": "family",
        "hl": "karda",
        "note": "<code>$</code> is q's cast: bind it, then path. <code>s: Spending $ ctx`script</code> then <code>d: VestingDatum $ s`datum</code>. No implicit field opening — that is Pascal <code>with</code>, not k.",
    },
    {
        "key": "aiken",
        "name": "Aiken",
        "tier": "aiken",
        "hl": "aiken",
        "note": "An outside reference. Aiken presents purpose-shaped parameters and compiles them to the single V3 argument. <code>expect Some(datum)</code> is the same Maybe-narrowing.",
    },
]

# ---------------------------------------------------------------------------
# Contracts × languages (pedagogical family sources; tracked CABOL/Aiken)
# ---------------------------------------------------------------------------

ALWAYS_PASCARD = """\
program AlwaysAccept;
begin
  accept
end."""
ALWAYS_ABAS = "PROGRAM AlwaysAccept\nACCEPT"
ALWAYS_CLOG = "% The script succeeds. Nothing else is required.\naccept."
ALWAYS_KARDA = 'require["always accept"] true'
ALWAYS_AIKEN = clean_aiken(read_repo("comparison/aiken-project/validators/always_accept.ak"))
ALWAYS_CABOL = clean_cabol(read_repo("examples/family/contracts/FC00-always-accept/cabol/ref.cabol"))

GIFT_PASCARD = """\
program Gift;
plutus v3
type GiftDatum record beneficiary:PubKeyHash
params ctx: ScriptContext
begin
  with ctx.script as Spending do
    with datum as GiftDatum do
    begin
      require ctx.tx.SignedBy(beneficiary);
      accept
    end
end."""

GIFT_ABAS = """\
PLUTUS V3
TYPE GiftDatum beneficiary AS KEYHASH
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  WITH DATUM AS GiftDatum
    REQUIRE beneficiary IN CTX.TX.SIGNATORIES
    ACCEPT
  END WITH
END WITH"""

GIFT_CLOG = """\
plutus(v3).
context(Ctx).

accept :-
  script(Ctx, spending(_Ref, just(D))),
  datum(D, gift_datum(Beneficiary)),
  tx(Ctx, Tx),
  signatories(Tx, Signers),
  member(Beneficiary, Signers)."""

GIFT_KARDA = """\
plutus: v3
ctx: ScriptContext
GiftDatum: [beneficiary: PaymentKeyHash]

s: Spending $ ctx`script
d: GiftDatum $ s`datum

signed: d`beneficiary in ctx`tx`signatories
require["the beneficiary must sign"] signed"""

GIFT_AIKEN = """\
use aiken/collection/list
use cardano/transaction.{OutputReference, Transaction}

pub type GiftDatum {
  beneficiary: ByteArray,
}

validator gift {
  spend(
    datum_opt: Option<GiftDatum>,
    _redeemer: Data,
    _input: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt
    list.has(self.extra_signatories, datum`beneficiary)
  }
}"""

GIFT_CABOL = clean_cabol(read_repo("examples/opshin/gift.cabol"))

VESTING_PASCARD = """\
program Vesting;
plutus v3
type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
params ctx: ScriptContext
begin
  with ctx.script as Spending do
    with datum as VestingDatum do
    begin
      require ctx.tx.SignedBy(beneficiary);
      require ctx.tx.Validity.StartsAtOrAfter(deadline);
      accept
    end
end."""

VESTING_ABAS = """\
PLUTUS V3
TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  WITH DATUM AS VestingDatum
    REQUIRE beneficiary IN CTX.TX.SIGNATORIES
    REQUIRE CTX.TX.VALIDITY.FROM >= deadline
    ACCEPT
  END WITH
END WITH"""

VESTING_CLOG = """\
plutus(v3).
context(Ctx).

accept :-
  script(Ctx, spending(_Ref, just(D))),
  datum(D, vesting_datum(Beneficiary, Deadline)),
  tx(Ctx, Tx),
  signatories(Tx, Signers),
  member(Beneficiary, Signers),
  validity_from(Tx, From),
  From >= Deadline."""

VESTING_KARDA = """\
plutus: v3
ctx: ScriptContext
VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]

s: Spending $ ctx`script
d: VestingDatum $ s`datum

signed:   d`beneficiary in ctx`tx`signatories
unlocked: ctx`tx`validity`from >= d`deadline
require["vesting claim failed"] signed & unlocked"""

VESTING_AIKEN = clean_aiken(read_repo("comparison/aiken-project/validators/vesting.ak"))
VESTING_CABOL = clean_cabol(read_repo("examples/aiken/vesting.cabol"))

HELLO_PASCARD = """\
program HelloOwner;
plutus v3
type OwnerDatum record owner:PubKeyHash
params ctx: ScriptContext
begin
  with ctx.script as Spending do
    with datum as OwnerDatum do
      with ctx.redeemer as Bytes do
      begin
        require ctx.tx.SignedBy(owner);
        require ctx.redeemer.Equals("Hello, World!");
        accept
      end
end."""

HELLO_ABAS = """\
PLUTUS V3
TYPE OwnerDatum owner AS KEYHASH
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  WITH DATUM AS OwnerDatum
    WITH CTX.REDEEMER AS BYTES
      REQUIRE owner IN CTX.TX.SIGNATORIES
      REQUIRE CTX.REDEEMER = "Hello, World!"
      ACCEPT
    END WITH
  END WITH
END WITH"""

HELLO_CLOG = """\
plutus(v3).
context(Ctx).

accept :-
  script(Ctx, spending(_Ref, just(D))),
  datum(D, hello_datum(Owner)),
  redeemer(Ctx, "Hello, World!"),
  tx(Ctx, Tx),
  signatories(Tx, Signers),
  member(Owner, Signers)."""

HELLO_KARDA = """\
plutus: v3
ctx: ScriptContext
OwnerDatum: [owner: PaymentKeyHash]

s: Spending $ ctx`script
d: OwnerDatum $ s`datum

signed: d`owner in ctx`tx`signatories
hello:  ctx`redeemer = "Hello, World!"
require["hello owner"] signed & hello"""

HELLO_AIKEN = """\
use aiken/collection/list
use cardano/transaction.{OutputReference, Transaction}

pub type OwnerDatum {
  owner: ByteArray,
}

validator hello_owner {
  spend(
    datum_opt: Option<OwnerDatum>,
    redeemer: ByteArray,
    _input: OutputReference,
    self: Transaction,
  ) {
    expect Some(datum) = datum_opt
    and {
      redeemer == "Hello, World!",
      list.has(self.extra_signatories, datum.owner),
    }
  }
}"""

HELLO_CABOL = clean_cabol(read_repo("examples/aiken/hello_world.cabol"))

MULTI_PASCARD = """\
program Multisig;
plutus v3
type MultisigDatum record a1:PubKeyHash a2:PubKeyHash a3:PubKeyHash
params ctx: ScriptContext
begin
  with ctx.script as Spending do
    with datum as MultisigDatum do
    begin
      require ctx.tx.SignerCountAtLeast(2, a1, a2, a3);
      accept
    end
end."""

MULTI_ABAS = """\
PLUTUS V3
TYPE MultisigDatum a1 AS KEYHASH, a2 AS KEYHASH, a3 AS KEYHASH
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  WITH DATUM AS MultisigDatum
    REQUIRE 2 OF a1, a2, a3 IN CTX.TX.SIGNATORIES
    ACCEPT
  END WITH
END WITH"""

MULTI_CLOG = """\
plutus(v3).
context(Ctx).

authorized(a1).
authorized(a2).
authorized(a3).

present(Signers, S) :-
  authorized(S),
  member(S, Signers).

accept :-
  script(Ctx, spending(_Ref, _)),
  tx(Ctx, Tx),
  signatories(Tx, Signers),
  count(present(Signers, _), N),
  2 <= N."""

MULTI_KARDA = """\
plutus: v3
ctx: ScriptContext
MultisigDatum: [a1: PaymentKeyHash; a2: PaymentKeyHash; a3: PaymentKeyHash]

s: Spending $ ctx`script
d: MultisigDatum $ s`datum

authorized: (d`a1; d`a2; d`a3)
signed: authorized in ctx`tx`signatories
enough: (+/ int' signed) >= 2
require["at least two of the three authorized signers"] enough"""

MULTI_AIKEN = clean_aiken(read_repo("comparison/aiken-project/validators/multisig.ak"))
MULTI_CABOL = clean_cabol(read_repo("examples/aiken/multisig.cabol"))

MINT_PASCARD = """\
program OneShotMint;
plutus v3
params ctx: ScriptContext
begin
  with ctx.script as Minting do
  begin
    require ctx.tx.SpendsRef(authTx, 0);
    require ctx.tx.MintsOne;
    accept
  end
end."""

MINT_ABAS = """\
PLUTUS V3
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS MINTING
  REQUIRE CTX.TX SPENDS authTx, 0
  REQUIRE CTX.TX MINTS ONE
  ACCEPT
END WITH"""

MINT_CLOG = """\
plutus(v3).
context(Ctx).

accept :-
  script(Ctx, minting(Policy)),
  tx(Ctx, Tx),
  spent(Tx, auth_tx, 1),
  mints_one(Tx, Policy)."""

MINT_KARDA = """\
plutus: v3
ctx: ScriptContext

s: Minting $ ctx`script

by_txid:  ctx.tx`inputs`txid = "auth-tx"
by_index: ctx.tx`inputs`index = 1
spent:    |/ by_txid & by_index
one:      (+/ ctx.tx`mint`quantity) = 1
require["one-shot mint"] spent & one"""

MINT_AIKEN = clean_aiken(read_repo("comparison/aiken-project/validators/nft_minting.ak"))
MINT_CABOL = clean_cabol(read_repo("examples/aiken/nft_minting.cabol"))

CONTRACTS = [
    {
        "key": "always",
        "name": "Always accept",
        "policy": "The script succeeds. It names no fields of the argument, so it does not narrow.",
        "sources": {
            "cabol": ALWAYS_CABOL,
            "pascard": ALWAYS_PASCARD,
            "adabasic": ALWAYS_ABAS,
            "cardalog": ALWAYS_CLOG,
            "karda": ALWAYS_KARDA,
            "aiken": ALWAYS_AIKEN,
        },
    },
    {
        "key": "gift",
        "name": "Gift",
        "policy": "The beneficiary named by the datum has signed. One field, one path.",
        "sources": {
            "cabol": GIFT_CABOL,
            "pascard": GIFT_PASCARD,
            "adabasic": GIFT_ABAS,
            "cardalog": GIFT_CLOG,
            "karda": GIFT_KARDA,
            "aiken": GIFT_AIKEN,
        },
    },
    {
        "key": "vesting",
        "name": "Vesting",
        "policy": "The beneficiary named by the datum has signed, and the validity lower bound has reached the datum's deadline.",
        "sources": {
            "cabol": VESTING_CABOL,
            "pascard": VESTING_PASCARD,
            "adabasic": VESTING_ABAS,
            "cardalog": VESTING_CLOG,
            "karda": VESTING_KARDA,
            "aiken": VESTING_AIKEN,
        },
    },
    {
        "key": "hello",
        "name": "Hello owner",
        "policy": "The owner named by the datum has signed, and the redeemer is the bytes Hello, World!",
        "sources": {
            "cabol": HELLO_CABOL,
            "pascard": HELLO_PASCARD,
            "adabasic": HELLO_ABAS,
            "cardalog": HELLO_CLOG,
            "karda": HELLO_KARDA,
            "aiken": HELLO_AIKEN,
        },
    },
    {
        "key": "multisig",
        "name": "Multisig",
        "policy": "At least two of three authorized keys have signed. CardaLog keeps the keys as facts; the others read them from the datum.",
        "sources": {
            "cabol": MULTI_CABOL,
            "pascard": MULTI_PASCARD,
            "adabasic": MULTI_ABAS,
            "cardalog": MULTI_CLOG,
            "karda": MULTI_KARDA,
            "aiken": MULTI_AIKEN,
        },
    },
    {
        "key": "mint",
        "name": "One-shot mint",
        "policy": "Minting purpose. The authority UTxO is spent, and this policy mints exactly one token.",
        "sources": {
            "cabol": MINT_CABOL,
            "pascard": MINT_PASCARD,
            "adabasic": MINT_ABAS,
            "cardalog": MINT_CLOG,
            "karda": MINT_KARDA,
            "aiken": MINT_AIKEN,
        },
    },
]


CSS = r"""
:root {
  --paper:#f2f4f3; --panel:#ffffff; --sunk:#e7ebe9; --ink:#141a19;
  --muted:#566360; --faint:#85918e; --rule:#c2ccc9; --hairline:#dbe2df;
  --gutter:#aab4b0;
  --family:#4a5b72; --cabol:#0f6b5c; --aiken:#6b4a8a;
  --warn:#8f5410; --warn-bg:#f4ece0;
  --c-com:#8a948f; --c-kw:#2f5c8f; --c-str:#3f6b4a; --c-num:#8a5a2b; --c-typ:#6b4a8a;
}
@media (prefers-color-scheme: dark) {
  :root:not([data-theme="light"]) {
    --paper:#111614; --panel:#181f1d; --sunk:#0e1312; --ink:#e1e9e6;
    --muted:#97a5a1; --faint:#6a7874; --rule:#2f3a37; --hairline:#232c2a;
    --gutter:#4e5a56;
    --family:#96a8c2; --cabol:#5fc0ab; --aiken:#b394d6;
    --warn:#d8a763; --warn-bg:#241d12;
    --c-com:#6f7a76; --c-kw:#8ab0dd; --c-str:#86bf98; --c-num:#d3a45c; --c-typ:#b394d6;
  }
}
:root[data-theme="dark"] {
  --paper:#111614; --panel:#181f1d; --sunk:#0e1312; --ink:#e1e9e6;
  --muted:#97a5a1; --faint:#6a7874; --rule:#2f3a37; --hairline:#232c2a;
  --gutter:#4e5a56;
  --family:#96a8c2; --cabol:#5fc0ab; --aiken:#b394d6;
  --warn:#d8a763; --warn-bg:#241d12;
  --c-com:#6f7a76; --c-kw:#8ab0dd; --c-str:#86bf98; --c-num:#d3a45c; --c-typ:#b394d6;
}
* { box-sizing:border-box; }
body { margin:0; background:var(--paper); color:var(--ink); font-size:16px; line-height:1.62;
  font-family:ui-sans-serif,-apple-system,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;
  -webkit-font-smoothing:antialiased; }
.wrap { max-width:1100px; margin:0 auto; padding:0 clamp(16px,4vw,56px); }
.column { max-width:66ch; }
.mono,th,.label,.tab,.pane-name,.pane-meta,.provenance,footer,td.name,td.num,th.num {
  font-family:ui-monospace,SFMono-Regular,"SF Mono",Menlo,Consolas,monospace; }
.masthead { padding:clamp(48px,8vw,92px) 0 0; }
.eyebrow { font-size:11px; letter-spacing:.14em; text-transform:uppercase; color:var(--faint);
  margin:0 0 20px; font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace; }
h1 { font-family:Georgia,"Iowan Old Style","Times New Roman",ui-serif,serif; font-weight:400;
  font-size:clamp(34px,5.2vw,54px); line-height:1.08; letter-spacing:-.015em;
  text-wrap:balance; margin:0 0 24px; }
.standfirst { font-family:Georgia,"Iowan Old Style","Times New Roman",ui-serif,serif;
  font-size:clamp(17px,2vw,21px); line-height:1.55; color:var(--muted); margin:0 0 34px; max-width:62ch; }
.masthead-rule { border:0; border-top:1px solid var(--rule); margin:0 0 12px; }
.provenance { display:flex; flex-wrap:wrap; gap:8px 28px; padding-bottom:40px; font-size:11.5px; color:var(--faint); }
.provenance b { color:var(--muted); font-weight:500; }
section { padding:clamp(38px,5vw,62px) 0; border-top:1px solid var(--hairline); }
h2 { font-family:Georgia,"Iowan Old Style","Times New Roman",ui-serif,serif; font-weight:400;
  font-size:clamp(24px,3vw,32px); line-height:1.2; letter-spacing:-.01em; margin:0 0 18px; text-wrap:balance; }
h3 { font-family:Georgia,"Iowan Old Style","Times New Roman",ui-serif,serif; font-weight:400;
  font-size:19px; margin:0 0 10px; }
p { margin:0 0 18px; } p:last-child { margin-bottom:0; }
a { color:inherit; }
:focus-visible { outline:2px solid var(--cabol); outline-offset:2px; }
.label { font-size:10.5px; letter-spacing:.12em; text-transform:uppercase; color:var(--faint); }

:not(pre) > code { font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;
  font-size:.88em; background:var(--sunk); padding:.12em .36em; border-radius:2px; }

.pair { margin-top:8px; }
.tabs { display:flex; flex-wrap:wrap; gap:0; }
.tabs.contracts { border-bottom:1px solid var(--hairline); }
.tabs.languages { border-bottom:1px solid var(--rule); }
.tab { appearance:none; background:none; border:0; border-bottom:2px solid transparent;
  padding:11px 16px; font-size:12px; letter-spacing:.09em; text-transform:uppercase;
  color:var(--faint); cursor:pointer; margin-bottom:-1px; }
.tab:hover { color:var(--ink); }
.tab[aria-selected="true"] { color:var(--accent,var(--ink)); border-bottom-color:var(--accent,var(--ink)); }
.tabpanel { padding-top:22px; }
.tabpanel[hidden] { display:none; }
.policy { color:var(--muted); margin:18px 0 0; max-width:66ch; }

.argcard { border:1px solid var(--hairline); border-left:3px solid var(--accent);
  background:var(--panel); padding:15px 20px; }
.argcard p { font-size:14px; color:var(--muted); margin:0; }
.pane { background:var(--panel); border:1px solid var(--hairline);
  border-left:3px solid var(--accent); margin-top:16px; }
.pane-head { display:flex; align-items:baseline; justify-content:space-between; gap:10px;
  padding:10px 14px 8px; border-bottom:1px solid var(--hairline); }
.pane-name { font-size:11px; letter-spacing:.09em; text-transform:uppercase; color:var(--accent); }
.pane-meta { font-size:10.5px; color:var(--faint); font-variant-numeric:tabular-nums; }

pre { margin:0; padding:14px 16px; overflow-x:auto; background:none;
  font-family:ui-monospace,SFMono-Regular,"SF Mono",Menlo,Consolas,monospace;
  font-size:12.4px; line-height:1.72; tab-size:2; counter-reset:line; }
pre code { background:none; padding:0; font:inherit; }
.line { counter-increment:line; display:block; white-space:pre; }
.line::before { content:counter(line); display:inline-block; width:2.4em; margin-right:1.15em;
  text-align:right; color:var(--gutter); font-variant-numeric:tabular-nums;
  -webkit-user-select:none; user-select:none; }
.c { color:var(--c-com); font-style:italic; }
.k { color:var(--c-kw); font-weight:600; }
.s { color:var(--c-str); }
.n { color:var(--c-num); }
.t { color:var(--c-typ); }

.callout { border:1px solid var(--rule); border-left:3px solid var(--warn); background:var(--warn-bg);
  padding:18px 22px; margin:26px 0 0; max-width:78ch; }
.callout .label { color:var(--warn); margin-bottom:8px; }
.callout p { font-size:14.5px; color:var(--ink); margin:0; }
.callout p + p { margin-top:12px; }
.shape { border:1px solid var(--rule); background:var(--panel); padding:18px 22px; margin-top:24px;
  font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace; font-size:12.6px;
  line-height:1.75; overflow-x:auto; white-space:pre; }
.shape b { color:var(--cabol); font-weight:600; }
.shape i { color:var(--faint); font-style:normal; }
.compare { display:grid; grid-template-columns:1fr 1fr; gap:18px; margin-top:24px; }
@media (max-width:720px) { .compare { grid-template-columns:1fr; } }
.compare .shape { margin-top:0; }
.compare h4 { font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace; font-size:11px;
  letter-spacing:.12em; text-transform:uppercase; color:var(--faint); font-weight:500; margin:0 0 10px; }
.table-scroll { overflow-x:auto; margin-top:24px; }
table { border-collapse:collapse; width:100%; min-width:560px; font-size:13.5px; }
th,td { text-align:left; padding:10px 14px; border-bottom:1px solid var(--hairline); vertical-align:baseline; }
thead th { font-size:10.5px; letter-spacing:.12em; text-transform:uppercase; color:var(--faint);
  font-weight:500; border-bottom:1px solid var(--rule); }
td.num,th.num { font-variant-numeric:tabular-nums; text-align:right; white-space:nowrap; }
td.name { white-space:nowrap; }
tbody tr:last-child td { border-bottom:0; }
.notes { display:grid; grid-template-columns:repeat(auto-fit,minmax(290px,1fr)); gap:26px; margin-top:24px; }
.note h4 { font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace; font-size:11px;
  letter-spacing:.12em; text-transform:uppercase; color:var(--faint); font-weight:500; margin:0 0 10px; }
.note p { font-size:14px; color:var(--muted); }
footer { border-top:1px solid var(--rule); padding:26px 0 56px; font-size:11.5px; color:var(--faint); }
@media (prefers-reduced-motion:reduce) { * { transition:none !important; animation:none !important; } }
"""

JS = r"""
(function () {
  var root = document.querySelector("[data-pair]");
  if (!root) return;
  var cTabs = Array.prototype.slice.call(root.querySelectorAll('[data-axis="contract"] [role="tab"]'));
  var lTabs = Array.prototype.slice.call(root.querySelectorAll('[data-axis="language"] [role="tab"]'));
  var panels = Array.prototype.slice.call(root.querySelectorAll("[data-panel]"));
  var policy = document.getElementById("policy-blurb");
  var policies = {};
  cTabs.forEach(function (t) { policies[t.getAttribute("data-key")] = t.getAttribute("data-policy"); });
  var contract = cTabs[0].getAttribute("data-key");
  var language = lTabs[0].getAttribute("data-key");

  function mark(tabs, key) {
    tabs.forEach(function (t) {
      var on = t.getAttribute("data-key") === key;
      t.setAttribute("aria-selected", on ? "true" : "false");
      t.tabIndex = on ? 0 : -1;
    });
  }
  function show() {
    mark(cTabs, contract);
    mark(lTabs, language);
    if (policy) policy.textContent = policies[contract] || "";
    panels.forEach(function (p) {
      p.hidden = !(p.getAttribute("data-contract") === contract &&
                   p.getAttribute("data-language") === language);
    });
  }
  function bind(tabs, which) {
    tabs.forEach(function (t, i) {
      t.addEventListener("click", function () {
        if (which === "c") contract = t.getAttribute("data-key");
        else language = t.getAttribute("data-key");
        show();
      });
      t.addEventListener("keydown", function (e) {
        var d = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
        if (!d) return;
        e.preventDefault();
        var n = (i + d + tabs.length) % tabs.length;
        tabs[n].focus();
        tabs[n].click();
      });
    });
  }
  bind(cTabs, "c");
  bind(lTabs, "l");
  show();
})();
"""


def build() -> str:
    o: list[str] = []
    o.append("<!DOCTYPE html>")
    o.append('<html lang="en">')
    o.append("<head>")
    o.append('<meta charset="UTF-8">')
    o.append('<meta name="viewport" content="width=device-width, initial-scale=1.0">')
    o.append("<title>Binding the Script Arguments</title>")
    o.append(f"<style>{CSS}</style>")
    o.append("</head>")
    o.append("<body>")
    o.append('<div class="wrap">')
    o.append("""
<header class="masthead">
  <div class="column">
    <p class="eyebrow">CABOL language family · the V3 script argument</p>
    <h1>Binding the script arguments</h1>
    <p class="standfirst">Plutus V3 hands a script one value. Here is the same
    argument, read in six languages, across several policies — four of which
    reach it by narrowing: one operation that proves a constructor and rejects
    otherwise.</p>
  </div>
  <hr class="masthead-rule">
  <div class="provenance">
    <span><b>Languages</b> 6</span>
    <span><b>Policies</b> 6</span>
    <span><b>Size metric</b> flat bytes via pluc, vesting only</span>
    <span><b>Measured</b> 2026-08-20</span>
  </div>
</header>""")

    o.append('<section><div class="column">')
    o.append("<h2>What the script is called with</h2>")
    o.append("""<p>One argument. The redeemer is its second field; the datum is three levels
below, inside the Spending variant of ScriptInfo, wrapped in a <code>Maybe</code>, with the
TxOutRef as its actual sibling. A surface that declares a datum and a redeemer side by side
is modelling V1 and V2, where they really were separate arguments.</p>""")
    o.append("</div>")
    o.append("""<div class="shape">ctx : <b>ScriptContext</b>
├── ctx.tx        <i>TxInfo — inputs, outputs, mint, validity, signatories, …</i>
├── ctx.redeemer  <i>Data</i>
└── ctx.script    <i>ScriptInfo — a six-way sum</i>
      <b>Spending</b>    <i>ref : TxOutRef,  datum : Maybe D</i>
      <b>Minting</b>     <i>policy : CurrencySymbol</i>
      <b>Rewarding</b>   <i>credential</i>
      <b>Certifying</b>  <i>index, certificate</i>
      <b>Voting</b>      <i>voter</i>
      <b>Proposing</b>   <i>index, procedure</i></div>""")
    o.append("""<div class="column" style="margin-top:26px">
<p>Narrowing <code>ctx.script</code> to a variant is what states the script's purpose, and
the gate follows from it rather than from a separate declaration that could disagree. The
same operation appears again one level down, because <code>Maybe Datum</code> is a sum too:
proving it is present is how a program says it requires a datum, and a context carrying
<code>Nothing</code> is rejected by that proof rather than by luck.</p>
<p>So there is no <code>purpose</code> declaration, no <code>datum</code> declaration, and
no marker for an argument you are not using — with one argument there is nothing to leave
unbound. Each language spells the narrowing its own way.</p></div>""")
    o.append("</section>")

    # k/q $
    o.append('<section id="karda-cast"><div class="column">')
    o.append("<h2>Karda’s <code>$</code>, and stock k/q</h2>")
    o.append("""<p>In k and in q, dyadic <code>$</code> is <b>cast</b>. The left operand
names a type; the right operand is the value; the result is that value at the new type.
You almost always bind it.</p>
<p>q writes the type three equivalent ways — a letter, a type number, or a symbol:</p>""")
    o.append("</div>")
    o.append("""<div class="shape">q)"i"$3.3          / 3i     char name of the type
q)`int$3.3         / 3i     symbol name
q)6h$3.3           / 3i     type number
q)i:`int$3.3       / bind the result; nothing is in scope until you do

q)$[x&gt;0;x;0]        / a different overload: cond, not cast
q)"J"$"42"         / tok: parse a string, uppercase letter
q)`$"abc"          / symbol from string</div>""")
    o.append("""<div class="column" style="margin-top:26px">
<p>k is the same family. Monadic <code>$x</code> is string; dyadic <code>t$x</code> is
cast. Neither form opens fields. A dictionary is still indexed after the cast:</p>""")
    o.append("</div>")
    o.append("""<div class="shape">d:`a`b!1 2
d`a                / 1     lookup; `a is not a bare name
d.a                / 1     q's later dot form; still a path</div>""")
    o.append("""<div class="column" style="margin-top:26px">
<p>The only stock q construct that injects names without writing an assignment is
q-sql, and it is not <code>$</code>:</p>""")
    o.append("</div>")
    o.append("""<div class="shape">t:([]a:1 2; b:3 4)
select a+b from t  / a and b are in scope <i>inside the query</i></div>""")
    o.append("""<div class="column" style="margin-top:26px">
<p>Karda follows that. <code>$</code> is a cast you bind; fields stay behind a
path. Pascal <code>with</code> (and AdaBasic <code>WITH</code>) is the right
bargain for those two languages and a bad fit here.</p></div>""")
    o.append('<div class="compare">')
    o.append("""<div><h4>Karda — cast, then path</h4>
<div class="shape">s: Spending $ ctx`script
d: VestingDatum $ s`datum
signed: d`beneficiary in ctx`tx`signatories
unlocked: ctx`tx`validity`from >= d`deadline
require["vesting claim failed"] signed &amp; unlocked</div></div>""")
    o.append("""<div><h4>PasCard — with, fields in scope</h4>
<div class="shape">with ctx.script as Spending do
  with datum as VestingDatum do
  begin
    require ctx.tx.SignedBy(beneficiary);
    require ctx.tx.Validity.StartsAtOrAfter(deadline);
    accept
  end</div></div>""")
    o.append("</div>")
    o.append("""<div class="column" style="margin-top:26px">
<p>`` ` `` is k's lookup. <code>.</code> is apply-at-depth and special names
(<code>.z</code>, <code>.Q</code>), not a second field operator. A bare
<code>Spending $ ctx`script</code> is a located error: bind the result.</p>
<p>Failed casts in q usually yield a null (<code>"I"$"x"</code> is
<code>0Ni</code>). Karda cannot do that on chain: a ScriptInfo that is not
Spending must reject. So the operator is spelled like cast and fails like a
pattern match.</p></div>""")
    o.append("</section>")

    # pair tabs
    o.append('<section><div class="column">')
    o.append("<h2>The same argument, six policies</h2>")
    o.append("""<p>Pick a contract, then a language. Always-accept names nothing on the
argument. Gift opens one datum field. Vesting opens two. Hello also reads the
redeemer. Multisig counts. One-shot mint narrows to <code>Minting</code> instead.</p>""")
    o.append("</div>")
    o.append('<div class="pair" data-pair>')
    o.append('<div class="tabs contracts" role="tablist" aria-label="Contract" data-axis="contract">')
    for i, C in enumerate(CONTRACTS):
        sel = "true" if i == 0 else "false"
        o.append(
            f'<button class="tab" role="tab" data-key="{C["key"]}" data-policy="{E(C["policy"])}" '
            f'aria-selected="{sel}" style="--accent:var(--ink)">{E(C["name"])}</button>'
        )
    o.append("</div>")
    o.append('<div class="tabs languages" role="tablist" aria-label="Language" data-axis="language">')
    for i, L in enumerate(LANGS):
        sel = "true" if i == 0 else "false"
        o.append(
            f'<button class="tab" role="tab" data-key="{L["key"]}" '
            f'aria-selected="{sel}" style="--accent:var(--{L["tier"]})">{E(L["name"])}</button>'
        )
    o.append("</div>")
    o.append(f'<p class="policy" id="policy-blurb">{E(CONTRACTS[0]["policy"])}</p>')
    for i, C in enumerate(CONTRACTS):
        for j, L in enumerate(LANGS):
            hidden = "" if (i == 0 and j == 0) else " hidden"
            src = C["sources"][L["key"]]
            o.append(
                f'<div class="tabpanel" role="tabpanel" data-panel '
                f'data-contract="{C["key"]}" data-language="{L["key"]}" '
                f'style="--accent:var(--{L["tier"]})"{hidden}>'
            )
            o.append(f'<div class="argcard"><p>{L["note"]}</p></div>')
            o.append(
                f'<div class="pane"><div class="pane-head">'
                f'<span class="pane-name">{E(C["name"])} · {E(L["name"])}</span>'
                f'<span class="pane-meta">source as written</span></div>'
                f"<pre><code>{numbered(src, L['hl'])}</code></pre></div>"
            )
            o.append("</div>")
    o.append("</div></section>")

    # costs — vesting only, still honest
    o.append('<section><div class="column">')
    o.append("<h2>What vesting costs</h2>")
    o.append("""<p>Measured on the vesting policy only. All four sibling surfaces compile
that contract to the same <b>999 flat bytes</b> — they share one backend, so the
notation differs and the lowering does not. CABOL and Aiken sit a little under,
at 832 and 845.</p>""")
    o.append("</div>")
    o.append('<div class="table-scroll"><table>')
    o.append(
        "<thead><tr><th>Language</th><th>Reaches the datum by</th>"
        '<th class="num">Flat bytes</th><th class="num">CPU</th>'
        '<th class="num">Memory</th></tr></thead><tbody>'
    )
    rows = [
        ("CABOL", "cabol", "a LINKAGE record", "832", "—", "—"),
        ("PasCard", "family", "narrowing ctx.script, then the Maybe", "999", "20,676,004", "58,165"),
        ("AdaBasic", "family", "narrowing ctx.script, then the Maybe", "999", "20,676,004", "58,165"),
        ("CardaLog", "family", "narrowing ctx.script, then the Maybe", "999", "20,676,004", "58,165"),
        ("Karda", "family", "narrowing ctx`script, then the Maybe", "999", "20,676,004", "58,165"),
        ("Aiken", "aiken", "a function parameter", "845", "—", "—"),
    ]
    for name, tier, how, flat, cpu, mem in rows:
        o.append(
            f'<tr><td class="name" style="color:var(--{tier})">{E(name)}</td>'
            f"<td>{E(how)}</td><td class=\"num\">{flat}</td>"
            f'<td class="num">{cpu}</td><td class="num">{mem}</td></tr>'
        )
    o.append("</tbody></table></div>")
    o.append("""<div class="column" style="margin-top:22px">
<p>Sizes are the flat encoding via pluc — what goes on chain. Textual UPLC byte
counts are not comparable across these emitters and are not used anywhere on this
page.</p>
<p>The other five policies are shown as source. Their artifacts are not quoted
here: several family spellings are still landing, and a size that cannot be
reproduced from the bytes on the page would be decoration.</p></div>""")
    o.append("""<div class="callout"><div class="label">Why two cells are empty</div>
<p>Not an omission. <b>CABOL</b> refuses the shared vesting fixture: its contract
reads a different ScriptContext layout, so the shared context fails at
<code>unConstrData</code> rather than producing a cost.</p>
<p><b>Aiken</b> cannot be evaluated by this tool: pluc rejects its artifact with
"cannot force polymorphic builtin that already has arguments". The flat size is
still comparable, because encoding is not evaluation.</p></div>""")
    o.append("</section>")

    o.append('<section><div class="column"><h2>Notes</h2></div><div class="notes">')
    o.append("""<div class="note"><h4>Agreement is worth less than it looks</h4>
<p>The four siblings share one backend, so they are not four independent
implementations. A test vector they all pass is still mostly one lowering
exercised four times.</p></div>""")
    o.append("""<div class="note"><h4>The ledger types are not the author's</h4>
<p>ScriptContext, Spending, PubKeyHash and the rest are fixed by the Plutus
version. VestingDatum is the opposite: the datum's shape was chosen by whoever
locked the UTxO, so the source states it, and the narrowing is a claim about
untyped Data checked at run time.</p></div>""")
    o.append("""<div class="note"><h4>A name that resolves to nothing is an error</h4>
<p>Narrowing opens fields directly into scope, which makes bare names common.
So an unresolved name is never quietly read as a literal — a rule added after
a compiler bug baked a case-folded key into an artifact.</p></div>""")
    o.append("""<div class="note"><h4>$ does not open scope in k, or here</h4>
<p>Stock <code>$</code> returns a value. Names enter k/q scope by assignment
(<code>a:1</code>) or, in q only, inside a select. Karda does the same:
<code>s: Spending $ ctx`script</code>, then <code>s`datum</code>. Pascal
<code>with</code> stays in PasCard.</p></div>""")
    o.append("</div></section>")
    o.append("<footer>Sources as written · vesting flat sizes measured with pluc 0.1.0 · CABOL · 2026-08-21</footer>")
    o.append("</div>")
    o.append(f"<script>{JS}</script>")
    o.append("</body></html>")
    return "\n".join(o)


def main() -> None:
    DEST.write_text(build() + "\n")
    print(f"wrote {DEST.relative_to(ROOT)} ({DEST.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
