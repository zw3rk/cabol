# Open-World Golden Specification — CU-005 English Auction & Paradigm Guardrail Matrix

This specification pairs the Cardano Foundation English Auction (`CU-005`)
contract—which previously forced a located refusal in Karda due to a fail-open
settlement gap under the closed-world surface—across all four lifted languages
over one identical Plutus V3 wire ABI, followed by a token-level guardrail
matrix that lints out cross-paradigm and SQL drift.

Companion charter: [`OPEN-WORLD-AUTHENTIC-LINEAGE.goal`](OPEN-WORLD-AUTHENTIC-LINEAGE.goal).

---

## 1. Canonical Plutus V3 Wire ABI (`CU-005` English Auction)

All four compilers must lower their native type declarations to this exact
`BuiltinData` encoding and pass the same `pluc` accept/reject wire battery:

- **`Bid`**: `Constr 0 [B bidder_pkh (28B), I amount]`
- **`OptBid`**: `Constr 0 [Bid]` (`SomeBid`) | `Constr 1 []` (`NoBid`)
- **`AuctionDatum`**: `Constr 0 [B seller (28B), B policy (28B), B token (0..32B), I min_bid, I deadline_ms, OptBid]`
- **`AuctionRedeemer`**: `Constr 0 [B bidder (28B), I bid_amount]` (`PlaceBid`) | `Constr 1 []` (`CloseAuction`)
- **`ScriptInfo`**: `Spending` (`Constr 1 [TxOutRef, Constr 0 [AuctionDatum]]`), resolving `own_script_hash` from the spent input in `txInfo.inputs` matching `TxOutRef`.

---

## 2. Side-by-Side Golden Implementations

### 2.1 PasCard (`.pascard`) — Wirthian Pascal

Uses standard Pascal `type` records, variant/sum constructors, `function`
helpers, SSA-lowered `var` accumulators (`:=`), and bounded `for ... in ... do`
loops—repealing `LD-P1`'s closed-world recognizer cap:

```pascal
program EnglishAuction;
uses PlutusV3;
plutus v3;

type
  TBid = record [constr 0]
    Bidder : TPubKeyHash;
    Amount : Lovelace;
  end;

  TOptBid = (
    SomeBid [constr 0] (Current : TBid),
    NoBid   [constr 1]
  );

  TAuctionDatum = record [constr 0]
    Seller   : TPubKeyHash;
    Policy   : TPolicyId;
    Token    : TAssetName;
    MinBid   : Lovelace;
    Deadline : TPosixTime;
    TopBid   : TOptBid;
  end;

  TAuctionAction = (
    PlaceBid     [constr 0] (Bidder : TPubKeyHash; BidAmt : Lovelace),
    CloseAuction [constr 1]
  );

function LovelacePaidTo(const Tx: TTxInfo; const Who: TPubKeyHash): Lovelace;
var
  Out   : TTxOut;
  Total : Lovelace;
begin
  Total := 0;
  for Out in Tx.Outputs do
    if Out.PaymentKey = SomeKey(Who) then
      Total := Total + Out.Lovelace;
  LovelacePaidTo := Total
end;

function AssetPaidTo(
  const Tx  : TTxInfo;
  const Who : TPubKeyHash;
  const Pol : TPolicyId;
  const Tok : TAssetName
): Integer;
var
  Out   : TTxOut;
  Total : Integer;
begin
  Total := 0;
  for Out in Tx.Outputs do
    if Out.PaymentKey = SomeKey(Who) then
      Total := Total + AssetOf(Out.Value, Pol, Tok);
  AssetPaidTo := Total
end;

params Ctx: TScriptContext;

var
  Spend     : TSpendingScript;
  OwnHash   : TScriptHash;
  Datum     : TAuctionDatum;
  Action    : TAuctionAction;
  Out       : TTxOut;
  ContCount : Integer;
  ContOut   : TTxOut;
  Expected  : TAuctionDatum;

begin
  Spend   := Ctx.ScriptInfo as TSpendingScript;
  OwnHash := OwnScriptHash(Ctx.TxInfo, Spend.TxOutRef);
  Datum   := Spend.Datum as TAuctionDatum;
  Action  := Ctx.Redeemer as TAuctionAction;

  case Action of
    PlaceBid(NewBidder, NewAmt):
      begin
        require(SignedBy(Ctx.TxInfo, NewBidder));
        require(EndsBefore(Ctx.TxInfo.Validity, Datum.Deadline));

        case Datum.TopBid of
          NoBid:
            require(NewAmt >= Datum.MinBid);
          SomeBid(Prev):
            begin
              require(NewAmt > Prev.Amount);
              require(LovelacePaidTo(Ctx.TxInfo, Prev.Bidder) >= Prev.Amount)
            end
        end;

        ContCount := 0;
        for Out in Ctx.TxInfo.Outputs do
          if Out.ScriptHash = SomeScript(OwnHash) then
          begin
            ContCount := ContCount + 1;
            ContOut   := Out
          end;

        require(ContCount = 1);
        require(ContOut.Lovelace >= NewAmt);
        require(AssetOf(ContOut.Value, Datum.Policy, Datum.Token) >= 1);

        Expected := Datum;
        Expected.TopBid := SomeBid(TBid(NewBidder, NewAmt));
        require((ContOut.InlineDatum as TAuctionDatum) = Expected);
        accept
      end;

    CloseAuction:
      begin
        require(StartsAtOrAfter(Ctx.TxInfo.Validity, Datum.Deadline));
        case Datum.TopBid of
          SomeBid(Win):
            begin
              require(SignedBy(Ctx.TxInfo, Datum.Seller) or SignedBy(Ctx.TxInfo, Win.Bidder));
              require(LovelacePaidTo(Ctx.TxInfo, Datum.Seller) >= Win.Amount);
              require(AssetPaidTo(Ctx.TxInfo, Win.Bidder, Datum.Policy, Datum.Token) >= 1)
            end;
          NoBid:
            begin
              require(SignedBy(Ctx.TxInfo, Datum.Seller));
              require(AssetPaidTo(Ctx.TxInfo, Datum.Seller, Datum.Policy, Datum.Token) >= 1)
            end
        end;
        accept
      end
  end
end.
```

### 2.2 AdaBasic (`.abas`) — Structured QuickBASIC / Classic VB

Uses uppercase structured BASIC blocks (`TYPE ... END TYPE`,
`CHOICE ... END CHOICE`, `FUNCTION ... END FUNCTION`,
`SELECT CASE ... END SELECT`, and body-lowering `FOR EACH ... NEXT`), with zero
VB.NET LINQ:

```vb
' English Auction (CU-005) — Structured BASIC (QuickBASIC / Classic VB)
CONTRACT EnglishAuction
TARGET Cardano.PlutusV3

TYPE Bid CONSTR 0
  Bidder AS PaymentKeyHash
  Amount AS Lovelace
END TYPE

CHOICE OptBid
  CASE SomeBid(Current AS Bid) CONSTR 0
  CASE NoBid                   CONSTR 1
END CHOICE

TYPE AuctionDatum CONSTR 0
  Seller   AS PaymentKeyHash
  Policy   AS PolicyId
  Token    AS AssetName
  MinBid   AS Lovelace
  Deadline AS PosixTime
  TopBid   AS OptBid
END TYPE

CHOICE AuctionAction
  CASE PlaceBid(Bidder AS PaymentKeyHash, BidAmt AS Lovelace) CONSTR 0
  CASE CloseAuction                                           CONSTR 1
END CHOICE

FUNCTION LovelacePaidTo(Outputs AS TxOutList, Who AS PaymentKeyHash) AS Lovelace
  DIM Total AS Lovelace = 0
  FOR EACH Out IN Outputs
    IF OUTPUT_PAYS_PKH(Out, Who) THEN
      Total = Total + Out.Lovelace
    END IF
  NEXT Out
  RETURN Total
END FUNCTION

FUNCTION AssetPaidTo(Outputs AS TxOutList, Who AS PaymentKeyHash, Pol AS PolicyId, Tok AS AssetName) AS Integer
  DIM Total AS Integer = 0
  FOR EACH Out IN Outputs
    IF OUTPUT_PAYS_PKH(Out, Who) THEN
      Total = Total + OUTPUT_ASSET(Out, Pol, Tok)
    END IF
  NEXT Out
  RETURN Total
END FUNCTION

VALIDATOR SpendAuction SPENDING CONTEXT Ctx
  DIM Datum   AS AuctionDatum  = Ctx.Datum
  DIM Action  AS AuctionAction = Ctx.Redeemer
  DIM OwnHash AS ScriptHash    = Ctx.OwnScriptHash

  SELECT CASE Action
    CASE PlaceBid(NewBidder, NewAmt)
      REQUIRE NewBidder IN Ctx.Signers
      REQUIRE VALIDITY_ENDS_BEFORE(Ctx.Validity, Datum.Deadline)

      SELECT CASE Datum.TopBid
        CASE NoBid
          REQUIRE NewAmt >= Datum.MinBid
        CASE SomeBid(Prev)
          REQUIRE NewAmt > Prev.Amount
          REQUIRE LovelacePaidTo(Ctx.Outputs, Prev.Bidder) >= Prev.Amount
      END SELECT

      DIM ContCount AS Integer = 0
      DIM ContOk    AS Boolean = FALSE
      DIM Expected  AS AuctionDatum = AuctionDatum( _
        Datum.Seller, Datum.Policy, Datum.Token, _
        Datum.MinBid, Datum.Deadline, SomeBid(Bid(NewBidder, NewAmt)))

      FOR EACH Out IN Ctx.Outputs
        IF OUTPUT_AT_SCRIPT(Out, OwnHash) THEN
          ContCount = ContCount + 1
          ContOk = (Out.Lovelace >= NewAmt) _
               AND (OUTPUT_ASSET(Out, Datum.Policy, Datum.Token) >= 1) _
               AND (OUTPUT_INLINE_DATUM(Out, AuctionDatum) = Expected)
        END IF
      NEXT Out

      REQUIRE ContCount = 1 AND ContOk
      ACCEPT

    CASE CloseAuction
      REQUIRE VALIDITY_STARTS_AT_OR_AFTER(Ctx.Validity, Datum.Deadline)
      SELECT CASE Datum.TopBid
        CASE SomeBid(Win)
          REQUIRE (Datum.Seller IN Ctx.Signers) OR (Win.Bidder IN Ctx.Signers)
          REQUIRE LovelacePaidTo(Ctx.Outputs, Datum.Seller) >= Win.Amount
          REQUIRE AssetPaidTo(Ctx.Outputs, Win.Bidder, Datum.Policy, Datum.Token) >= 1
        CASE NoBid
          REQUIRE Datum.Seller IN Ctx.Signers
          REQUIRE AssetPaidTo(Ctx.Outputs, Datum.Seller, Datum.Policy, Datum.Token) >= 1
      END SELECT
      ACCEPT
  END SELECT
END VALIDATOR
END CONTRACT
```

### 2.3 CardaLog (`.clog`) — Edinburgh / ISO Prolog

Uses declarative Horn clauses, user-declared functors (`:- data`), structural
unification (`=`) for continuing-datum verification, and index-keyed
`tx_output(Tx, Idx, Out)` so identical payouts are never deduplicated as sets:

```prolog
% English Auction (CU-005) — Edinburgh Prolog with static modes & stratification
:- module(english_auction, [spend/1]).
:- use_module(cardano_plutus_v3).

:- data bid/2           = [bid(pkh, integer) -> constr(0)].
:- data opt_bid/0       = [some_bid(bid) -> constr(0), no_bid -> constr(1)].
:- data auction_datum/6 = [
     auction(pkh, policy_id, asset_name, integer, posix_time, opt_bid) -> constr(0)
   ].
:- data auction_action/0 = [
     place_bid(pkh, integer) -> constr(0),
     close_auction           -> constr(1)
   ].

:- mode(spend(in), semidet).
spend(script_context(Tx, Redeemer, spending_script(OwnRef, just(RawDatum)))) :-
    decode_data(RawDatum, Datum),
    decode_data(Redeemer, Action),
    own_script_hash(Tx, OwnRef, OwnHash),
    valid_transition(Tx, OwnHash, Datum, Action).

% Arm 1: Place a higher bid before deadline, refunding any previous bidder
valid_transition(
    Tx, OwnHash,
    auction(Seller, Pol, Tok, MinBid, Deadline, PrevOpt),
    place_bid(Bidder, NewAmt)
) :-
    tx_signed_by(Tx, Bidder),
    validity_ends_before(Tx, Deadline),
    clears_previous_bid(Tx, MinBid, PrevOpt, NewAmt),
    count_all(Idx, (tx_output(Tx, Idx, Out), out_script_hash(Out, OwnHash)), 1),
    tx_output(Tx, _ContIdx, ContOut),
    out_script_hash(ContOut, OwnHash),
    out_lovelace(ContOut, ContAda), ContAda >= NewAmt,
    out_asset(ContOut, Pol, Tok, NftQty), NftQty >= 1,
    out_inline_datum(ContOut, NextRaw),
    decode_data(NextRaw, NextDatum),
    NextDatum = auction(Seller, Pol, Tok, MinBid, Deadline, some_bid(bid(Bidder, NewAmt))).

% Arm 2: Settle auction at or after deadline
valid_transition(
    Tx, _OwnHash,
    auction(Seller, Pol, Tok, _MinBid, Deadline, TopBid),
    close_auction
) :-
    validity_starts_at_or_after(Tx, Deadline),
    valid_settlement(Tx, Seller, Pol, Tok, TopBid).

clears_previous_bid(_Tx, MinBid, no_bid, NewAmt) :-
    NewAmt >= MinBid.
clears_previous_bid(Tx, _MinBid, some_bid(bid(PrevBidder, PrevAmt)), NewAmt) :-
    NewAmt > PrevAmt,
    lovelace_paid_to(Tx, PrevBidder, Refunded),
    Refunded >= PrevAmt.

valid_settlement(Tx, Seller, Pol, Tok, some_bid(bid(Winner, WinAmt))) :-
    authorized_closer(Tx, Seller, Winner),
    lovelace_paid_to(Tx, Seller, PaidSeller), PaidSeller >= WinAmt,
    asset_paid_to(Tx, Winner, Pol, Tok, NftOut), NftOut >= 1.
valid_settlement(Tx, Seller, Pol, Tok, no_bid) :-
    tx_signed_by(Tx, Seller),
    asset_paid_to(Tx, Seller, Pol, Tok, NftOut), NftOut >= 1.

authorized_closer(Tx, Seller, _Winner) :- tx_signed_by(Tx, Seller).
authorized_closer(Tx, _Seller, Winner) :- tx_signed_by(Tx, Winner).

% Index Idx stays in the generator tuple so identical UTXOs both contribute
lovelace_paid_to(Tx, Who, Total) :-
    sum_all(Ada, (tx_output(Tx, _Idx, Out), out_pkh(Out, Who), out_lovelace(Out, Ada)), Total).

asset_paid_to(Tx, Who, Pol, Tok, Total) :-
    sum_all(Qty, (tx_output(Tx, _Idx, Out), out_pkh(Out, Who), out_asset(Out, Pol, Tok, Qty)), Total).
```

### 2.4 Karda (`.karda`) — Pure Arthur Whitney K3/K4 (Zero SQL, Zero `q`)

Eliminates every English SQL/`q` verb (`where`, `select`, `from`, `in`, `first`,
`count`). Transactions are Struct-of-Arrays (SoA) column vectors; filtering uses
K monadic `&` (indices-of-ones) + `@` (index) or mask dot-products `+/ col * mask`;
membership uses dyadic `?` (find) against `#` (count); deep equality uses `~`
(match):

```k
/ English Auction (CU-005) — Pure K3/K4 vector algebra (no SQL, no q verbs)
imports:`PlutusV3;

/ User Data codecs: ! builds field->type K dicts; constr/variant map Constr tags
Bid:    PlutusV3.constr[0; `bidder`amt ! (`pkh;`int)];
OptBid: PlutusV3.variant[`SomeBid`NoBid ! (
          PlutusV3.constr[0; `bid ! ,Bid];
          PlutusV3.constr[1; ()!()])];
Datum:  PlutusV3.constr[0;
          `seller`pol`tok`minBid`deadline`top ! (`pkh;`bytes28;`bytes;`int;`int;OptBid)];
Action: PlutusV3.variant[`PlaceBid`Close ! (
          PlutusV3.constr[0; `bidder`amt ! (`pkh;`int)];
          PlutusV3.constr[1; ()!()])];

/ Pure K vector helpers:
/   x ? y   -> index of y in x (#x when absent)
/   +/ v*m  -> single-pass masked sum reduction
hasSig:  {[tx;who] (tx.sigs ? who) < #tx.sigs};
paidAda: {[tx;who] +/ tx.out.lovelace * tx.out.pkh = who};
paidTok: {[tx;who;pol;tok] +/ (tx.out.asset . (pol;tok)) * tx.out.pkh = who};

auctionLogic: {[tx;d;act;own]
  $[act.tag ~ `PlaceBid;
    [ nb: act.bidder;
      na: act.amt;
      prevOk: $[d.top.tag ~ `NoBid;
                na >= d.minBid;
                (na > d.top.bid.amt) & (paidAda[tx; d.top.bid.bidder] >= d.top.bid.amt)];

      / & returns indices where script hash matches own; # is count; * is first
      cidx: & tx.out.script = own;
      contOk: $[1 = #cidx;
        [ ci: *cidx;
          nextDat: d , (`top ! ,(`SomeBid; `bid ! ,(`bidder`amt ! (nb;na))));
          (tx.out.lovelace @ ci) >= na
            & ((tx.out.asset . (d.pol;d.tok)) @ ci) >= 1
            & nextDat ~ Datum $ tx.out.datum @ ci ];
        0b];

      hasSig[tx;nb] & (tx.valid.before < d.deadline) & prevOk & contOk ];

    / Close arm (act.tag ~ `Close)
    (tx.valid.from >= d.deadline) &
      $[d.top.tag ~ `SomeBid;
        [ w: d.top.bid;
          (hasSig[tx;d.seller] | hasSig[tx;w.bidder])
            & (paidAda[tx;d.seller] >= w.amt)
            & (paidTok[tx;w.bidder;d.pol;d.tok] >= 1) ];
        hasSig[tx;d.seller] & (paidTok[tx;d.seller;d.pol;d.tok] >= 1)]]
 };

validator: PlutusV3.spending[Datum; Action; auctionLogic];
PlutusV3.export[`validator; validator];
```

---

## 3. Paradigm Guardrail Matrix (Parser / Linter Rules for Worker Lanes)

Add these positive/negative token checks to each frontend's parser regression
suite so future LLM lanes fail immediately if they drift across paradigms:

| Operation / Concept | PasCard (Pascal) | AdaBasic (BASIC) | CardaLog (Prolog) | Karda (Pure K3/K4) |
|---|---|---|---|---|
| **User Product Type** | `type T = record ... end;` | `TYPE T ... END TYPE` | `:- data t/N = [f(...) -> constr(K)].` | `PlutusV3.constr[K; k ! t]` |
| **Sum Dispatch** | `case x of C(a): ... end` | `SELECT CASE x` / `CASE C(a)` | Multi-clause `p(c(A)) :- ...` | ``$[x.tag ~ `C; ...; ...]`` |
| **Filter Indices** | `for x in xs do if p then ...` | `FOR EACH x IN xs` + `IF p` | `(tx_output(Tx, I, O), p(O))` | `& mask` (`xs @ & mask`) |
| **Filtered Sum** | `Total := Total + Out.Lovelace` | `Total = Total + Out.Lovelace` | `sum_all(V, Goal, Total)` | `+/ vals * mask` |
| **Membership** | `SignedBy(Tx, k)` / `k in S` | `k IN Ctx.Signers` | `tx_signed_by(Tx, K)` | `(tx.sigs ? k) < #tx.sigs` |
| **Deep Equality** | `a = b` / `a <> b` | `a = b` / `a <> b` | `A = B` (unify) / `A =:= B` (arith) | `a ~ b` (match) / `a = b` (atomic) |
| **Hard-Refused Drift Tokens** | `==`, `!=`, `&&`, `\|\|`, `{ }`, `require-tx-*` | `FROM`, `WHERE`, `SELECT` (outside `SELECT CASE`), `JOIN`, `GOTO` | `FACT`, `RULE`, `THRESHOLD`, `!` (cut), `assertz`, `while` | `SELECT`, `FROM`, `WHERE`, `BY`, `GROUP`, `JOIN`, `TABLE`, `ROW`, `SCHEMA`, `IN` |
