(* M24 (2026-09-12 defect campaign) — route-preflight token fold.

   The old fold ended in [try … with _ -> init]: any unexpected preflight
   exception was swallowed and route selection silently degraded to the
   canonical family; tokens were accumulated with the quadratic [st @ [tok]].
   The fix narrows the catch to the intended [Lexer.Error] termination,
   re-raises everything else, and accumulates by cons + [List.rev].

   Lane 88 r22: the token-fold router is deleted — only the locked
   surface ships. Every non-locked source retires at the product route
   (no artifact, the single located retirement diagnostic); locked
   subjects still compile. A lex-broken locked source stays on the locked
   route (lane 88 r16: the marker decision never depends on the whole
   file lexing) and is loudly refused with the locked lexer's precise
   located diagnostic (still loud, never silently reclassified to a
   compiling family).

   Tests (test law +/R):
   + m24_pos_locked_route_only_dispatch — the locked-route-only dispatch:
     both older v2 families retire at the product route while locked
     subjects still classify and compile.
   R reg_M24_preflight_fold — the original repro under retirement: clean
     older sources retire (never silently reclassified to another
     family); an older source with a mid-body lex error retires too;
     locked subjects compile, and a locked source with a mid-body lex
     error stays locked and is loudly refused with no artifact (see the
     locked-lex-error leg).
   (Deleted lane 88 r22: m24_neg_no_blanket_preflight_catch pinned the
   deleted preflight fold's catch shape — the whole fold is gone with
   the router, so there is no catcher left to census.) *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

let script_record_source =
  {|program M24ScriptRecord;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  accept
end.|}

let script_record_lex_error_source =
  (* Lex error (`) partway through the body: the preflight fold must stop at
     the intended [Lexer.Error] with the tokens seen so far — the [params …
     : ScriptContext] header already classifies the source — and the refusal
     stays a parse-family diagnostic. The removed blanket catch would have
     reset even a genuinely unexpected exception to "no tokens" (canonical
     family), silently misrouting. *)
  {|program M24ScriptRecordLexError;
plutus v3
purpose spending
type GiftDatum record beneficiary:PubKeyHash
params Context: ScriptContext of GiftDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  `
end.|}

let canonical_source =
  {|program M24Canonical;
params Context
const ben: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}

let locked_datum_source =
  {|program M24LockedDatum;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

type
  D = record
    beneficiary: PaymentKeyHash;
  end;

var
  SpendScript: PlutusV3.SpendingScript;
  Dd: D;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  Dd :=
    SpendScript.Datum as D;

  require(SignedBy(ctx.TxInfo, Dd.beneficiary));
  accept
end.|}

let locked_lex_error_source =
  (* Lex error (`) partway through the body: the locked markers around
     it keep the source on the locked route (lane 88 r16), so the locked
     compiler loudly refuses it with no artifact. The removed blanket
     catch would have reset even a genuinely unexpected exception to
     "no tokens", silently misrouting. *)
  {|program M24LockedLexError;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  `
  accept
end.|}

let locked_minimal_source =
  {|program M24LockedMinimal;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  accept
end.|}

let assert_compiles_clean ~label src =
  let out = P.compile_source src in
  assert_bool (label ^ " compiles")
    (match out.Compile.artifacts with Some _ -> true | None -> false);
  assert_bool (label ^ ": no error diagnostics")
    (not (Diag.has_error out.Compile.diagnostics))

(* Lane 88 r22: a non-locked source refuses at [P.compile_source]
   with exactly the single located retirement diagnostic and no
   artifact. *)
let assert_source_retires ~label src =
  let outcome = P.compile_source src in
  assert_bool (label ^ ": no artifact")
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Diag.code

(* The locked route keeps its precise located diagnostics; the owning
   route is unchanged, so the locked legs below still pin code + line
   + col. *)
let assert_compile_precise ~label ~code ~line ~col src =
  let outcome = P.compile_source src in
  assert_bool (label ^ ": no artifact")
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  assert_bool (label ^ ": reports an error")
    (Diag.has_error outcome.Compile.diagnostics);
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code code)
      outcome.Compile.diagnostics
  in
  (match matching with
  | [] ->
      assert_failure
        (label ^ ": missing " ^ code ^ " among "
        ^ String.concat "; "
            (List.map Diag.to_string outcome.Compile.diagnostics))
  | _ -> ());
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (label ^ ": diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": column") col loc.Diag.col_start)
    matching

let test_m24_pos_locked_route_only_dispatch _ =
  (* Lane 88 r22: the token-fold router is deleted — both older v2
     families retire at the product route (never silently reclassified
     to a compiling family). *)
  assert_source_retires ~label:"canonical family" canonical_source;
  assert_source_retires ~label:"script-record family" script_record_source;
  (* Locked subjects: datum and minimal shapes still classify and compile. *)
  assert_compiles_clean ~label:"locked datum family" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal family" locked_minimal_source

let test_reg_M24_preflight_fold _ =
  (* Lane 88 r22: clean older sources retire (never silently
     reclassified to another family). *)
  assert_source_retires ~label:"clean script-record" script_record_source;
  assert_source_retires ~label:"clean canonical" canonical_source;
  (* … and a mid-body lex error in an older source retires too — never
     silently reclassified to a compiling family by the deleted fold. *)
  assert_source_retires ~label:"lex-broken script-record"
    script_record_lex_error_source;
  (* Locked subjects: clean sources compile. *)
  assert_compiles_clean ~label:"locked datum" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal" locked_minimal_source;
  (* … and a mid-body lex error in a locked source stays locked and is
     loudly refused with no artifact — never silently reclassified to a
     compiling family by a swallowed preflight exception. Lane 88 r16
     (controller ruling 2026-11-21, option B): the marker decision never
     depends on the whole file lexing, so the locked compiler reports its
     own precise located lex diagnostic (E001 at the offending character)
     — never the retired diagnostic, and no longer the older route's
     parse diagnostic. *)
  assert_compile_precise ~label:"lex-broken locked"
    ~code:"PASC-EP-E001" ~line:13 ~col:3
    locked_lex_error_source

let () =
  run_test_tt_main
    ("test-m24-preflight"
    >::: [
           "m24_pos_locked_route_only_dispatch"
           >:: test_m24_pos_locked_route_only_dispatch;
           "reg_M24_preflight_fold" >:: test_reg_M24_preflight_fold;
         ])
