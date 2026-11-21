(* D-P (gap-closure 2026-10-03) — pascard output-datum / continuation
   reads (FAM-1 retirement, lane 88 r9).

   A locked output cast opens one continuation output's inline datum:

     Cont :=
       OutputDatum(ctx.TxInfo, <output>) as C;

   [C] is a declared in-file record (its field count is the arity the
   reads pin). Value-level: compile + evaluate against concrete
   ScriptContext Data whose TxInfo.outputs carry inline datums — the
   escrow-ladder vesting continuation (signer + deadline read from the
   continuation output's datum) accepts on matching state and rejects
   fail-closed on: a NoDatum or hash-only output, a datum with a short
   or long field list, a wrong-typed payload, an out-of-range output
   index, a non-Constr TxOut, and a datum tag read. The datum TAG reads
   through the [.Tag] projection on the bound output var (lane 88 r10
   twin of the older Tag read): a Tag-only read binds the empty record,
   so the gate is the older arity-zero one (any tag, zero fields).
   Tag-as-deadline and strict Tag cells below prove the twin at value
   level; cross-route agreement (default, -O1) plus the cost cap live
   in test_ep_output_datum.ml. Located diagnostics: wrong-typed
   accessor in a slot, bare require of a binding, negative output
   index, unknown context, output read as digest, quoted-beneficiary
   paid leg, mid-body accept, a Tag in a bytes slot. Reads inside case
   arms, paid/output compositions, and field-index spells are retired:
   arms are the locked composition site (FLAG).

   Message-fidelity note (as R-P): named reject strings ("pascard: …")
   are baked into the emitted term; the in-tree reference evaluator
   renders those policy rejects as the opaque "error term" and names only
   the failing UPLC primitive for decode failures (unConstrData /
   unIData / unBData / tailList). These tests therefore assert bare
   rejection where the evaluator is opaque and the primitive name where
   it is not.

   The older-route spellings that parse retire: they fail at the product
   route with located 1:1 PASC-SURFACE-RETIRED and no artifact (pinned
   by the [test_older_*_retired] cells); spellings that parse nowhere
   fail with their precise located diagnostic instead (r10 item 4,
   pinned by [assert_precise]). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast
module Diag = Cabol_backend.Diagnostic

(* Locked legs gate nominal 28-byte positions; short names fail closed. *)
let pkh_ben = String.make 28 'b'
let pkh_mix = String.make 28 's'

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

(* Retirement disarmed (lane 88 r10): [assert_retired] is retired with
   it — the ladder/strict/mix pins keep value assertions, the
   composition pins keep precise E025 refusals.

   r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostic (code + line + col) — never retired. *)
let assert_precise ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code code)
      errors
  in
  assert_bool
    (label ^ " must carry [" ^ code ^ "]: " ^ diagnostics_text
       out.Cabol_backend.Compile.diagnostics)
    (matching <> []);
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (label ^ ": no primary location")
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start)
    matching

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext builders                                     *)
(* ------------------------------------------------------------------ *)

(* Replace TxInfo.outputs (field 2) with caller-chosen TxOut Data. *)
let with_outputs (outputs : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      let txinfo' =
        match txinfo with
        | U.Constr (t, fields) ->
            U.Constr
              ( t,
                List.mapi
                  (fun i f -> if i = 2 then outputs else f)
                  fields )
        | d -> d
      in
      U.Constr (tag, [ txinfo'; redeemer; script_info ])
  | data -> data

type datum_shape =
  | No_datum
  | Inline of U.data
  | Hash_only of string

(* TxOut = Constr 0 [Address, Value, OutputDatum, Maybe ScriptRef];
   Address = Constr 0 [Constr 0 [B pkh]; Nothing]; Value = the chain-shaped
   Map form (Ada entry); Nothing = Constr 1 []. *)
let txout ~(address : string) ~(lovelace : int) ~(datum : datum_shape) :
    U.data =
  let output_datum =
    match datum with
    | No_datum -> U.Constr (Z.zero, [])
    | Hash_only h -> U.Constr (Z.of_int 1, [ U.B (Bytes.of_string h) ])
    | Inline d -> U.Constr (Z.of_int 2, [ d ])
  in
  let address =
    U.Constr
      ( Z.zero,
        [ U.Constr (Z.zero, [ U.B (Bytes.of_string address) ]);
          U.Constr (Z.of_int 1, []) ] )
  in
  let value =
    U.Map
      [ ( U.B (Bytes.of_string ""),
          U.Map [ (U.B (Bytes.of_string ""), U.I (Z.of_int lovelace)) ] ) ]
  in
  let no_script = U.Constr (Z.of_int 1, []) in
  U.Constr (Z.zero, [ address; value; output_datum; no_script ])

let outputs_list xs = U.DataList xs

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0) () :
    U.data =
  Fx.to_script_context_data ~signatories ~validity_lower
    (Fx.c01_accept_fixture ())

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let rejects_with artifact label data ~must_contain =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure message ->
      assert_bool
        (Printf.sprintf "%s: failure %S must mention %S" label message
           must_contain)
        (let m = String.lowercase_ascii message in
         let n = String.lowercase_ascii must_contain in
         let rec loop i =
           if i + String.length n > String.length m then false
           else if String.sub m i (String.length n) = n then true
           else loop (i + 1)
         in
         String.length n = 0 || loop 0)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let assert_single_error ~label ~code ~line ~col src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors = error_diagnostics out in
  assert_bool
    (label ^ ": must error: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (errors <> []);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") code d.Diag.code;
  match d.Diag.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": col") col loc.Diag.col_start
  | None -> assert_failure (label ^ ": no primary location")

(* ------------------------------------------------------------------ *)
(* Programs (locked)                                                   *)
(* ------------------------------------------------------------------ *)

(* Locked escrow-ladder vesting continuation: the signer and the next
   deadline both come from the continuation output's inline datum
   (Constr [B beneficiary; I deadline]). Two reads of output 0 —
   field 0 (PaymentKeyHash) and field 1 (integer) — pin the datum's
   exact arity at 2. *)
let ladder_source =
  {|program ContinuationLadder;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Cont = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  C: Cont;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  C :=
    OutputDatum(ctx.TxInfo, 0) as Cont;
  require(SignedBy(ctx.TxInfo, C.owner));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, C.deadline));
  accept
end.|}

(* Locked strict fence (StartsAfter reading). *)
let strict_source =
  {|program StrictLadder;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Cont = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  C: Cont;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  C :=
    OutputDatum(ctx.TxInfo, 0) as Cont;
  require(StartsAfter(ctx.TxInfo.Validity, C.deadline));
  accept
end.|}

(* Locked Tag twin (lane 88 r10, item 2): the datum's Constr tag reads
   through the [.Tag] projection on the bound output var. A Tag-only
   read binds the empty record, so the gate pins arity 0 and no tag —
   exactly the older route's Tag gate. *)
let tag_gate_source =
  {|program TagGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BareDatum = record end;
var
  Spend: PlutusV3.SpendingScript;
  D: BareDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    OutputDatum(ctx.TxInfo, 0) as BareDatum;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, D.Tag));
  accept
end.|}

(* Locked strict Tag twin (StartsAfter reading): the tag must sit
   strictly below the validity lower bound. *)
let tag_strict_source =
  {|program StrictTagGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BareDatum = record end;
var
  Spend: PlutusV3.SpendingScript;
  D: BareDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    OutputDatum(ctx.TxInfo, 0) as BareDatum;
  require(StartsAfter(ctx.TxInfo.Validity, D.Tag));
  accept
end.|}

(* The older Tag-only spelling still retires (retirement stays armed
   until every capability has a twin): the twin above is the forward
   path, pinned by the agreement battery in test_ep_output_datum.ml. *)
let retired_tag_source =
  {|program TagGate;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).Tag);
  accept
end.|}

(* Locked spending-datum + output-read composition (the full
   vesting-ladder shape: the current datum's beneficiary signs, the
   continuation output's deadline sits inside the validity window). *)
let mix_source =
  {|program LadderMix;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  LadderDatum = record
    beneficiary: PaymentKeyHash;
    deadline: Integer;
  end;
  Cont = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  D: LadderDatum;
  C: Cont;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    Spend.Datum as LadderDatum;
  C :=
    OutputDatum(ctx.TxInfo, 0) as Cont;
  require(SignedBy(ctx.TxInfo, D.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, C.deadline));
  accept
end.|}

(* Locked arm composition: a redeemer field signer plus the
   continuation output deadline in one case arm (arms are the locked
   composition site for the retired flat redeemer/output mix). *)
let arm_mix_source =
  {|program ArmMix;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  Cont = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  C: Cont;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  C :=
    OutputDatum(ctx.TxInfo, 0) as Cont;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, s));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, C.deadline));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Locked located-diagnostic sources. *)
let int_in_bytes_slot_source =
  {|program WrongSlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (n: Integer):
      require(SignedBy(ctx.TxInfo, n));
      accept;
    constr 1:
      accept;
  end;
end.|}

let tag_in_bytes_slot_source =
  {|program TagInBytesSlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BareDatum = record end;
var
  Spend: PlutusV3.SpendingScript;
  D: BareDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    OutputDatum(ctx.TxInfo, 0) as BareDatum;
  require(SignedBy(ctx.TxInfo, D.Tag));
  accept
end.|}

let bare_require_source =
  {|program BareRead;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, 0) as C;
  require(Cont.deadline);
  accept
end.|}

let negative_output_index_source =
  {|program NegativeIndex;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, -1) as C;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, Cont.deadline));
  accept
end.|}

(* FAM-1 retirement FLAG: negative field indices have no locked
   spelling — record fields are named, not indexed. *)
let retired_negative_field_index_source =
  {|program NegativeField;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(-1));
  accept
end.|}

let unknown_context_source =
  {|program UnknownContext;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, 0) as C;
  require(StartsAtOrAfter(NotContext.TxInfo.Validity, Cont.deadline));
  accept
end.|}

let digest_slot_source =
  {|program DigestSlot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    payload: Bytes;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Pay: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Pay :=
    OutputDatum(ctx.TxInfo, 0) as D;
  require(Sha256(ctx.TxInfo, Pay.payload));
  accept
end.|}

(* FAM-1 retirement FLAG: reads under a case dispatch have no locked
   refusal — case arms are the locked composition site (capabilities 1,
   5, 8 and 10 all read inside arms). *)
let retired_case_placement_source =
  {|program CasePlaced;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.|}

let paid_mix_source =
  {|program PaidMix;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, 0) as C;
  case ctx.Redeemer of
    constr 0 (m: Integer):
      require(ValuePaidToAtLeast(ctx.TxInfo, 'a3b8c4d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5', m));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* FAM-1 retirement FLAG: the flat redeemer-field/output mix has no
   locked spelling — locked redeemer fields bind in case arms (the
   [arm_mix_source] composition above). *)
let retired_redeemer_mix_source =
  {|program RedeemerMix;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let mid_accept_source =
  {|program MidAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    deadline: Integer;
  end;
const
  ben: PaymentKeyHash = PaymentKeyHash('b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1');
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, 0) as C;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, Cont.deadline));
  accept;
  require(SignedBy(ctx.TxInfo, ben));
  accept
end.|}

(* Older-route spellings (retired). *)
let retired_ladder_source =
  {|program ContinuationLadder;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(1));
  accept
end.|}

let retired_strict_source =
  {|program StrictLadder;
params Context
purpose spending;
begin
  require Context.Validity.StartsAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let retired_mix_source =
  {|program LadderMix;
params Context
purpose spending;
type LadderDatum record beneficiary: PaymentKeyHash; deadline: Integer; end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let retired_int_in_bytes_slot_source =
  {|program WrongSlot;
params Context
purpose spending;
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let retired_bare_require_source =
  {|program BareRead;
params Context
purpose spending;
begin
  require Context.Tx.OutputDatum(0).Tag;
  accept
end.|}

let retired_negative_output_index_source =
  {|program NegativeIndex;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(-1).IntField(0));
  accept
end.|}

let retired_unknown_context_source =
  {|program UnknownContext;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(NotContext.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let retired_digest_slot_source =
  {|program DigestSlot;
params Context
purpose spending;
begin
  require Context.Redeemer.Sha256(Context.Tx.OutputDatum(0).BytesField(0));
  accept
end.|}

let retired_paid_mix_source =
  {|program PaidMix;
params Context
purpose spending;
begin
  require Context.Tx.ValuePaidToAtLeast("a3b8c4d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5", Context.Tx.OutputDatum(0).IntField(0));
  accept
end.|}

let retired_mid_accept_source =
  {|program MidAccept;
params Context
purpose spending;
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(0).IntField(0));
  accept;
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  accept
end.|}

(* ------------------------------------------------------------------ *)
(* Parse-positive on the locked surface (each accessor in use)        *)
(* ------------------------------------------------------------------ *)

let test_shell2_parses_and_compiles _ =
  ignore (compile_ok "ladder shell" ladder_source);
  ignore (compile_ok "strict shell" strict_source);
  ignore (compile_ok "mix shell" mix_source);
  ignore (compile_ok "arm mix shell" arm_mix_source);
  ignore (compile_ok "tag gate shell" tag_gate_source);
  ignore (compile_ok "strict tag gate shell" tag_strict_source)

(* ------------------------------------------------------------------ *)
(* Semantics: the escrow-ladder continuation                           *)
(* ------------------------------------------------------------------ *)

let ladder_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    (continuation_datum : U.data) : U.data =
  spending_ctx ~signatories ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10 ~datum:(Inline continuation_datum) ])

let test_ladder_accepts_matching_continuation _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* Datum [B key; I 5]; validity lower 5; key signs → accept. *)
  accept artifact "ladder matching"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5) ])))

let test_ladder_accepts_deadline_before_validity _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* StartsAtOrAfter: deadline 4 <= effective lower 5 → accept. *)
  accept artifact "ladder early deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 4) ])))

let test_ladder_rejects_wrong_signer _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "ladder wrong signer"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_mix); U.I (Z.of_int 5) ] )))

let test_ladder_rejects_deadline_after_validity _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* Deadline 9 beyond the validity lower 5 → reject. *)
  reject artifact "ladder late deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 9) ])))

(* Exact per-output arity (2 fields pinned by the reads): a one-field
   datum fails the tail walk before the gate; a three-field datum hits
   the named shape reject. *)
let test_ladder_rejects_short_datum _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* A one-field datum against the two-field record: the locked arity
     gate rejects (named reject term; the evaluator renders it opaquely). *)
  reject artifact "ladder short datum"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben) ])))

let test_ladder_rejects_long_datum _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "ladder long datum"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5);
              U.I (Z.of_int 1) ] )))

(* Typed payloads: field 0 as bytes over an integer and field 1 as
   integer over bytes both fail closed on the typed decode. *)
let test_ladder_rejects_bytes_field_of_int_payload _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "bytes field of int payload"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.I (Z.of_int 7); U.I (Z.of_int 5) ])))
    ~must_contain:"unbdata"

let test_ladder_rejects_int_field_of_bytes_payload _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "integer field of bytes payload"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_ben); U.B (Bytes.of_string "x") ] )))
    ~must_contain:"unidata"

(* ------------------------------------------------------------------ *)
(* Fail-closed reads: missing / hash-only / malformed shapes           *)
(* ------------------------------------------------------------------ *)

let datum_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0) shape :
    U.data =
  spending_ctx ~signatories ~validity_lower ()
  |> with_outputs (outputs_list [ txout ~address:"out0" ~lovelace:10 ~datum:shape ])

let test_no_datum_output_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* A Nothing datum is a policy failure at the read, never a default. *)
  reject artifact "NoDatum output"
    (datum_ctx ~validity_lower:5 No_datum)

let test_hash_only_output_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  reject artifact "hash-only output"
    (datum_ctx ~validity_lower:5 (Hash_only "aabbccdd"))

let test_out_of_range_output_index_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* One output in the context; a mistyped inline datum fails closed
     at the locked arity gate (named reject term, opaque). *)
  reject artifact "output index out of range"
    (datum_ctx ~validity_lower:5 (Inline (U.Constr (Z.zero, [ U.I (Z.of_int 5) ]))))

let test_non_constr_txout_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  rejects_with artifact "non-Constr TxOut"
    (spending_ctx ~validity_lower:5 ()
    |> with_outputs (outputs_list [ U.B (Bytes.of_string "junk") ]))
    ~must_contain:"unconstrdata"

let test_non_inline_output_datum_tag_rejects _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  (* An OutputDatum of the wrong tag (here NoDatum-shaped Constr 9) is a
     named policy reject, not a decode. *)
  reject artifact "wrong OutputDatum tag"
    (spending_ctx ~validity_lower:5 ()
    |> with_outputs
         (outputs_list
            [ U.Constr
                ( Z.zero,
                  [ U.Constr
                      ( Z.zero,
                        [ U.Constr (Z.zero, [ U.B (Bytes.of_string "pkh") ]);
                          U.Constr (Z.of_int 1, []) ] );
                    U.Map [];
                    U.Constr (Z.of_int 9, [ U.I (Z.of_int 5) ]);
                    U.Constr (Z.of_int 1, []) ] ) ]))

(* ------------------------------------------------------------------ *)
(* Strict fence: StartsAfter                                           *)
(* ------------------------------------------------------------------ *)

let strict_ctx ?(validity_lower = 0) deadline : U.data =
  spending_ctx ~signatories:[] ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10
              ~datum:(Inline (U.Constr (Z.zero, [ deadline ]))) ])

let test_strict_accepts_and_rejects_boundary _ =
  let artifact = compile_ok "strict shell" strict_source in
  (* Strict: deadline < effective lower. lower 6 → 5 < 6 accept. *)
  accept artifact "strict before lower" (strict_ctx ~validity_lower:6 (U.I (Z.of_int 5)));
  (* Boundary equality rejects. *)
  reject artifact "strict at lower" (strict_ctx ~validity_lower:5 (U.I (Z.of_int 5)))

(* ------------------------------------------------------------------ *)
(* Tag twin: the datum's Constr tag as the deadline (lane 88 r10)      *)
(* ------------------------------------------------------------------ *)

let tag_ctx ?(signatories = []) ?(validity_lower = 0) datum : U.data =
  spending_ctx ~signatories ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10 ~datum:(Inline datum) ])

let test_tag_gate_accepts_at_boundary _ =
  let artifact = compile_ok "tag gate shell" tag_gate_source in
  (* Non-strict: tag 2 against effective lower 2 accepts. *)
  accept artifact "tag at lower"
    (tag_ctx ~validity_lower:2 (U.Constr (Z.of_int 2, [])))

let test_tag_gate_accepts_any_tag _ =
  let artifact = compile_ok "tag gate shell" tag_gate_source in
  (* The gate pins the arity, never the tag: tags 0 and 9 both read. *)
  accept artifact "tag 0 below lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.zero, [])));
  accept artifact "tag 9 at lower"
    (tag_ctx ~validity_lower:9 (U.Constr (Z.of_int 9, [])))

let test_tag_gate_rejects_above_lower _ =
  let artifact = compile_ok "tag gate shell" tag_gate_source in
  (* Tag 9 beyond the validity lower 5 rejects. *)
  reject artifact "tag above lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.of_int 9, [])))

let test_tag_gate_rejects_fielded_datum _ =
  let artifact = compile_ok "tag gate shell" tag_gate_source in
  (* The arity-zero gate: a one-field datum rejects, whatever its tag. *)
  reject artifact "tag read of fielded datum"
    (tag_ctx ~validity_lower:7 (U.Constr (Z.of_int 7, [ U.I (Z.of_int 1) ])))

let test_tag_gate_rejects_missing_and_hash_only _ =
  let artifact = compile_ok "tag gate shell" tag_gate_source in
  (* A missing or hash-only datum is a policy failure at the read. *)
  reject artifact "tag read of NoDatum output"
    (datum_ctx ~validity_lower:5 No_datum);
  reject artifact "tag read of hash-only output"
    (datum_ctx ~validity_lower:5 (Hash_only "aabbccdd"))

let test_strict_tag_accepts_and_rejects_boundary _ =
  let artifact = compile_ok "strict tag gate shell" tag_strict_source in
  (* Strict: tag < effective lower. lower 5 → 4 < 5 accepts. *)
  accept artifact "strict tag before lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.of_int 4, [])));
  (* Boundary equality rejects. *)
  reject artifact "strict tag at lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.of_int 5, [])))

(* ------------------------------------------------------------------ *)
(* Locked arm composition: redeemer field signer + output deadline     *)
(* ------------------------------------------------------------------ *)

let arm_ctx ~signatories ~validity_lower deadline : U.data =
  let base =
    spending_ctx ~signatories ~validity_lower ()
    |> with_outputs
         (outputs_list
            [ txout ~address:"out0" ~lovelace:10
                ~datum:(Inline (U.Constr (Z.zero, [ U.I (Z.of_int deadline) ]))) ])
  in
  match base with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr
        (tag, [ txinfo; U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben) ]);
                script_info ])
  | data -> data

let test_arm_mix_accepts_and_rejects _ =
  let artifact = compile_ok "arm mix shell" arm_mix_source in
  accept artifact "arm matching"
    (arm_ctx ~signatories:[ pkh_ben ] ~validity_lower:5 5);
  reject artifact "arm wrong signer"
    (arm_ctx ~signatories:[ pkh_mix ] ~validity_lower:5 5);
  reject artifact "arm late continuation deadline"
    (arm_ctx ~signatories:[ pkh_ben ] ~validity_lower:5 9)

(* ------------------------------------------------------------------ *)
(* Output-datum closure over an Integer field                           *)
(* ------------------------------------------------------------------ *)

let closure_ctx ?(validity_lower = 0) deadline : U.data =
  (* The ladder also gates on the datum signer; the battery signs so the
     closure decides. *)
  spending_ctx ~signatories:[ pkh_ben ] ~validity_lower ()
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10
              ~datum:
                (Inline
                   (U.Constr
                      (Z.zero,
                        [ U.B (Bytes.of_string pkh_ben);
                          U.I (Z.of_int deadline) ]))) ])

let test_output_datum_closure_shape _ =
  let artifact = compile_ok "ladder shell" ladder_source in
  let idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  let base = closure_ctx ~validity_lower:1000 1000 in
  let with_closure closure =
    match base with
    | U.Constr (sc_tag, txinfo :: rest) -> (
        match txinfo with
        | U.Constr (ti_tag, fields) ->
            let fields =
              List.mapi
                (fun i field ->
                  if i <> idx then field
                  else
                    match field with
                    | U.Constr (iv_tag, [ lower; upper ]) -> (
                        match lower with
                        | U.Constr (b_tag, ext :: _) ->
                            U.Constr
                              ( iv_tag,
                                [ U.Constr (b_tag, [ ext; closure ]); upper ]
                              )
                        | _ -> assert_failure "lower bound shape")
                    | _ -> assert_failure "interval shape")
                fields
            in
            U.Constr (sc_tag, U.Constr (ti_tag, fields) :: rest)
        | _ -> assert_failure "txinfo shape")
    | _ -> assert_failure "context shape"
  in
  let error_term label data =
    match Eval.evaluate_validator_with_data artifact data with
    | Eval.Failure "error term" -> ()
    | other ->
        assert_failure
          (label ^ ": expected the error term; got "
          ^ Eval.string_of_outcome other)
  in
  accept artifact "open Bool" (with_closure (U.Constr (Z.zero, [])));
  accept artifact "closed Bool" (with_closure (U.Constr (Z.one, [])));
  error_term "open Constr 0 [I 5]"
    (with_closure (U.Constr (Z.zero, [ U.I (Z.of_int 5) ])));
  error_term "closed Constr 1 [I 5]"
    (with_closure (U.Constr (Z.one, [ U.I (Z.of_int 5) ])));
  (* An integer closure faults in the Constr decode (named primitive),
     still fail closed. *)
  rejects_with artifact "integer closure"
    (with_closure (U.I (Z.of_int 0)))
    ~must_contain:"unconstrdata"

(* ------------------------------------------------------------------ *)
(* Spending-datum operands compose with the output read                *)
(* ------------------------------------------------------------------ *)

let mix_datum = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_mix); U.I Z.zero ])

let mix_base_ctx ~signatories ~validity_lower deadline =
  let spending =
    Fx.to_script_context_data ~signatories ~validity_lower
      (Fx.Spending
         {
           tx_id = "dp-ladder-mix";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = pkh_mix;
         })
  in
  let with_datum = function
    | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
        let script_info =
          U.Constr
            (Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
              [ U.Constr (Z.zero, [ U.B (Bytes.of_string "mix-tx"); U.I Z.zero ]);
                U.Constr
                  (Z.of_int Cabol_common.Plutus_v3.Maybe.just_tag, [ mix_datum ])
              ])
        in
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | data -> data
  in
  spending |> with_datum
  |> with_outputs
       (outputs_list
          [ txout ~address:"out0" ~lovelace:10
              ~datum:(Inline (U.Constr (Z.zero, [ U.I (Z.of_int deadline) ]))) ])

let test_mix_accepts_and_rejects _ =
  let artifact = compile_ok "mix shell" mix_source in
  (* The spending datum carries beneficiary pkh_mix; the continuation
     output's deadline 5 sits at the validity lower 5. *)
  accept artifact "mix matching"
    (mix_base_ctx ~signatories:[ pkh_mix ] ~validity_lower:5 5);
  reject artifact "mix wrong signer"
    (mix_base_ctx ~signatories:[ pkh_ben ] ~validity_lower:5 5);
  reject artifact "mix late continuation deadline"
    (mix_base_ctx ~signatories:[ pkh_mix ] ~validity_lower:5 9)

(* ------------------------------------------------------------------ *)
(* Located diagnostics (positions probed on this tree)                 *)
(* ------------------------------------------------------------------ *)

let test_int_accessor_in_bytes_slot_located _ =
  assert_single_error
    ~label:"Integer field in bytes slot" ~code:"PASC-EP-E008" ~line:12 ~col:36
    int_in_bytes_slot_source

let test_tag_in_bytes_slot_located _ =
  assert_single_error
    ~label:"Tag in bytes slot" ~code:"PASC-EP-E008" ~line:15 ~col:32
    tag_in_bytes_slot_source

let test_bare_require_of_read_located _ =
  assert_single_error
    ~label:"bare require of a binding" ~code:"PASC-EP-E008" ~line:17 ~col:3
    bare_require_source

let test_negative_output_index_located _ =
  assert_single_error
    ~label:"negative output index" ~code:"PASC-EP-E002" ~line:17 ~col:3
    negative_output_index_source

let test_negative_field_index_located _ =
  (* FAM-1 retirement FLAG (see above): no locked indices. r10 item 4:
     parses nowhere → precise E010 (was retired in r9). *)
  assert_precise ~label:"older negative field index" ~code:"PASC-P5-E010"
    ~line:5 ~col:70 retired_negative_field_index_source

let test_unknown_context_located _ =
  assert_single_error
    ~label:"unknown context" ~code:"PASC-EP-E008" ~line:17 ~col:27
    unknown_context_source

let test_digest_slot_located _ =
  assert_single_error
    ~label:"output read as digest" ~code:"PASC-EP-E008" ~line:17 ~col:30
    digest_slot_source

let test_case_placement_located _ =
  (* FAM-1 retirement FLAG (see above): no locked refusal. r10: the
     older route keeps the precise E025 (was retired in r9). *)
  assert_precise ~label:"older read under case dispatch" ~code:"PASC-P5-E025"
    ~line:8 ~col:5 retired_case_placement_source

let test_paid_mix_located _ =
  assert_single_error
    ~label:"paid leg with a quoted beneficiary" ~code:"PASC-P5-E005"
    ~line:19 ~col:7 paid_mix_source

let test_redeemer_mix_located _ =
  (* FAM-1 retirement FLAG (see above): the locked arm composes. r10:
     the older flat mix keeps the precise E025 (was retired in r9). *)
  assert_precise ~label:"older flat redeemer/output mix" ~code:"PASC-P5-E025"
    ~line:5 ~col:3 retired_redeemer_mix_source

(* A mid-body accept is refused (PASC-EP-E007): the policy already ended. *)
let test_mid_accept_located _ =
  assert_single_error
    ~label:"accept before the final statement" ~code:"PASC-EP-E007"
    ~line:21 ~col:3 mid_accept_source

(* ------------------------------------------------------------------ *)
(* Additive-only spot: the evidenced Sha256 family is unchanged         *)
(* ------------------------------------------------------------------ *)

let sha256_prior_source =
  Printf.sprintf
    {|program PriorSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.|}
    "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let secret_preimage = "secret"

(* The locked R2 hashlock reads a bytes redeemer, so the test
   substitutes it (as R-P's with_redeemer). *)
let with_redeemer (redeemer : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let test_sha256_prior_semantics_unchanged _ =
  let artifact = compile_ok "prior Sha256" sha256_prior_source in
  accept artifact "prior sha256 preimage"
    (with_redeemer (U.B (Bytes.of_string secret_preimage)) (spending_ctx ()));
  reject artifact "prior sha256 non-preimage"
    (with_redeemer (U.B (Bytes.of_string "nope")) (spending_ctx ()))

(* ------------------------------------------------------------------ *)
(* FAM-1 retirement pins                                               *)
(* ------------------------------------------------------------------ *)

(* Restored (disarmed): the older ladder compiles at the product route
   again. Value assertions mirror the locked ladder cells. *)
let test_older_ladder_retired _ =
  let artifact = compile_ok "older ladder shell" retired_ladder_source in
  accept artifact "older ladder matching"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 5) ])));
  accept artifact "older ladder early deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 4) ])));
  reject artifact "older ladder wrong signer"
    (ladder_ctx ~validity_lower:5
       (U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string pkh_mix); U.I (Z.of_int 5) ] )));
  reject artifact "older ladder late deadline"
    (ladder_ctx ~validity_lower:5
       (U.Constr (Z.zero, [ U.B (Bytes.of_string pkh_ben); U.I (Z.of_int 9) ])));
  reject artifact "older ladder NoDatum output"
    (datum_ctx ~validity_lower:5 No_datum);
  reject artifact "older ladder hash-only output"
    (datum_ctx ~validity_lower:5 (Hash_only "aabbccdd"))

let test_older_strict_retired _ =
  let artifact = compile_ok "older strict shell" retired_strict_source in
  accept artifact "older strict before lower"
    (strict_ctx ~validity_lower:6 (U.I (Z.of_int 5)));
  reject artifact "older strict at lower"
    (strict_ctx ~validity_lower:5 (U.I (Z.of_int 5)))

(* Restored (Fable r9 BL-1, disarmed): the older Tag-only spelling
   compiles at the product route again. Value assertions mirror the
   locked [.Tag] twin cells: the gate pins the arity (zero fields),
   never the tag. *)
let test_older_tag_retired _ =
  let artifact = compile_ok "older Tag gate shell" retired_tag_source in
  (* Non-strict: tag 2 against effective lower 2 accepts. *)
  accept artifact "older tag at lower"
    (tag_ctx ~validity_lower:2 (U.Constr (Z.of_int 2, [])));
  (* The gate pins the arity, never the tag: tags 0 and 9 both read. *)
  accept artifact "older tag 0 below lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.zero, [])));
  accept artifact "older tag 9 at lower"
    (tag_ctx ~validity_lower:9 (U.Constr (Z.of_int 9, [])));
  (* Tag 9 beyond the validity lower 5 rejects. *)
  reject artifact "older tag above lower"
    (tag_ctx ~validity_lower:5 (U.Constr (Z.of_int 9, [])));
  (* The arity-zero gate: a one-field datum rejects, whatever its tag. *)
  reject artifact "older tag read of fielded datum"
    (tag_ctx ~validity_lower:7 (U.Constr (Z.of_int 7, [ U.I (Z.of_int 1) ])));
  (* A missing or hash-only datum rejects at the read. *)
  reject artifact "older tag read of NoDatum output"
    (datum_ctx ~validity_lower:5 No_datum);
  reject artifact "older tag read of hash-only output"
    (datum_ctx ~validity_lower:5 (Hash_only "aabbccdd"))

(* Restored (disarmed): the older datum/output mix compiles at the
   product route again. Value assertions mirror the locked mix cells:
   the spending datum carries beneficiary pkh_mix; the continuation
   output's deadline 5 sits at the validity lower 5. *)
let test_older_mix_retired _ =
  let artifact = compile_ok "older mix shell" retired_mix_source in
  accept artifact "older mix matching"
    (mix_base_ctx ~signatories:[ pkh_mix ] ~validity_lower:5 5);
  reject artifact "older mix wrong signer"
    (mix_base_ctx ~signatories:[ pkh_ben ] ~validity_lower:5 5);
  reject artifact "older mix late continuation deadline"
    (mix_base_ctx ~signatories:[ pkh_mix ] ~validity_lower:5 9)

(* r10 item 4: these spellings parse on no route, so the product
   route reports their precise located diagnostics (were retired in r9). *)
let test_older_int_in_bytes_slot_retired _ =
  assert_precise ~label:"older IntField in bytes slot" ~code:"PASC-P5-E005"
    ~line:5 ~col:31 retired_int_in_bytes_slot_source

let test_older_bare_require_retired _ =
  assert_precise ~label:"older bare require" ~code:"PASC-P5-E010" ~line:5
    ~col:22 retired_bare_require_source

let test_older_negative_output_index_retired _ =
  assert_precise ~label:"older negative output index" ~code:"PASC-P5-E010"
    ~line:5 ~col:55 retired_negative_output_index_source

let test_older_unknown_context_retired _ =
  assert_precise ~label:"older unknown context" ~code:"PASC-P5-E002" ~line:5
    ~col:44 retired_unknown_context_source

let test_older_digest_slot_retired _ =
  assert_precise ~label:"older digest slot" ~code:"PASC-P5-E010" ~line:5
    ~col:35 retired_digest_slot_source

let test_older_paid_mix_retired _ =
  (* r10: output-datum reads still lower as one pascard-side residual,
     so a paid leg cannot compose with them — precise E025 (was retired
     in r9). *)
  assert_precise ~label:"older paid mix" ~code:"PASC-P5-E025" ~line:5
    ~col:3 retired_paid_mix_source

let test_older_mid_accept_retired _ =
  (* r10 item 4: parses nowhere (mid accept is E012) → precise. *)
  assert_precise ~label:"older mid accept" ~code:"PASC-P5-E012" ~line:7
    ~col:3 retired_mid_accept_source

let () =
  run_test_tt_main
    ("D-P output-datum reads"
    >::: [
          "shell2 parses and compiles each accessor"
          >:: test_shell2_parses_and_compiles;
          "ladder accepts matching continuation"
          >:: test_ladder_accepts_matching_continuation;
          "ladder accepts deadline before validity"
          >:: test_ladder_accepts_deadline_before_validity;
          "ladder rejects wrong signer" >:: test_ladder_rejects_wrong_signer;
          "ladder rejects deadline after validity"
          >:: test_ladder_rejects_deadline_after_validity;
          "short datum rejects fail-closed (tailList)"
          >:: test_ladder_rejects_short_datum;
          "long datum rejects fail-closed (arity gate)"
          >:: test_ladder_rejects_long_datum;
          "bytes field of int payload rejects on unBData"
          >:: test_ladder_rejects_bytes_field_of_int_payload;
          "integer field of bytes payload rejects on unIData"
          >:: test_ladder_rejects_int_field_of_bytes_payload;
          "NoDatum output rejects" >:: test_no_datum_output_rejects;
          "hash-only output rejects" >:: test_hash_only_output_rejects;
          "out-of-range output index rejects"
          >:: test_out_of_range_output_index_rejects;
          "non-Constr TxOut rejects" >:: test_non_constr_txout_rejects;
          "wrong OutputDatum tag rejects"
          >:: test_non_inline_output_datum_tag_rejects;
          "strict StartsAfter accept/reject boundary"
          >:: test_strict_accepts_and_rejects_boundary;
          "tag gate accepts at the boundary"
          >:: test_tag_gate_accepts_at_boundary;
          "tag gate accepts any tag" >:: test_tag_gate_accepts_any_tag;
          "tag gate rejects above the lower"
          >:: test_tag_gate_rejects_above_lower;
          "tag gate rejects a fielded datum"
          >:: test_tag_gate_rejects_fielded_datum;
          "tag gate rejects missing and hash-only datums"
          >:: test_tag_gate_rejects_missing_and_hash_only;
          "strict tag gate accept/reject boundary"
          >:: test_strict_tag_accepts_and_rejects_boundary;
          "arm mix: redeemer field signer + output deadline"
          >:: test_arm_mix_accepts_and_rejects;
          "output datum closure is a bool"
          >:: test_output_datum_closure_shape;
          "mix: spending datum + output read accept/reject"
          >:: test_mix_accepts_and_rejects;
          "Integer field in bytes slot is located"
          >:: test_int_accessor_in_bytes_slot_located;
          "Tag in bytes slot is located" >:: test_tag_in_bytes_slot_located;
          "bare require of a binding is located"
          >:: test_bare_require_of_read_located;
          "negative output index is located"
          >:: test_negative_output_index_located;
          "negative field index retired (no locked indices)"
          >:: test_negative_field_index_located;
          "unknown context is located" >:: test_unknown_context_located;
          "output read as digest is located" >:: test_digest_slot_located;
          "read under case dispatch retired (arms compose)"
          >:: test_case_placement_located;
          "paid leg with quoted beneficiary is located"
          >:: test_paid_mix_located;
          "flat redeemer/output mix retired (arm composes)"
          >:: test_redeemer_mix_located;
          "mid accept is located" >:: test_mid_accept_located;
          "prior Sha256 semantics unchanged"
          >:: test_sha256_prior_semantics_unchanged;
          "older ladder retired" >:: test_older_ladder_retired;
          "older strict ladder retired" >:: test_older_strict_retired;
          "older Tag gate value (restored, twin above)"
          >:: test_older_tag_retired;
          "older ladder mix retired" >:: test_older_mix_retired;
          "older IntField in bytes slot retired"
          >:: test_older_int_in_bytes_slot_retired;
          "older bare require retired" >:: test_older_bare_require_retired;
          "older negative output index retired"
          >:: test_older_negative_output_index_retired;
          "older unknown context retired"
          >:: test_older_unknown_context_retired;
          "older digest slot retired" >:: test_older_digest_slot_retired;
          "older paid mix retired" >:: test_older_paid_mix_retired;
          "older mid accept retired" >:: test_older_mid_accept_retired;
        ])
