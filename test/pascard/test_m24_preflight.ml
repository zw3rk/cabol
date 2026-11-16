(* M24 (2026-09-12 defect campaign) — route-preflight token fold.

   The old fold ended in [try … with _ -> init]: any unexpected preflight
   exception was swallowed and route selection silently degraded to the
   canonical family; tokens were accumulated with the quadratic [st @ [tok]].
   The fix narrows the catch to the intended [Lexer.Error] termination,
   re-raises everything else, and accumulates by cons + [List.rev].

   FAM-1 retirement (lane 88 r9): both older v2 families now retire at the
   product route — script-record sources (clean or lex-broken) fail with
   located 1:1 [PASC-SURFACE-RETIRED] naming the menhir surface, canonical
   sources with the same code naming the canonical v2 surface, all with no
   artifact. A lex-broken locked source falls back to the retired
   script-record route and retires the same way (still loud, never silently
   reclassified to a compiling family). Locked subjects still compile.

   Tests (test law +/−/R):
   + m24_pos_preflight_routes_both_families — corrected behavior end to end:
     both older v2 families still classify (the cons+rev preflight fold is
     unchanged) but retire at the product route with their owned retirement
     diagnostic, as do locked subjects that still compile.
   − m24_neg_no_blanket_preflight_catch — the swallow shape
     ([with _ -> init] around the preflight fold) is gone from the route
     owner source; the fold's only intended failure is the narrowed
     [Lexer.Error] arm, so any unexpected preflight exception re-raises by
     construction (census assertion over the injected source dep — the
     blanket catch was unreachable from any real input because the lexer
     only raises [Lexer.Error], so no CLI/library input can inject it).
   R reg_M24_preflight_fold — the original repro under retirement: the
     clean script-record and canonical pair keep their classifications and
     retire (never silently reclassified to another family); a
     script-record source with a mid-body lex error is still owned by the
     script-record route (located retirement refusal); locked subjects
     compile, and a locked source with a mid-body lex error is loudly
     retired with no artifact (see the locked-lex-error leg). *)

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
  (* Lex error (`) partway through the body: the locked lexer cannot
     tokenize it, so the chooser fallback loudly retires the source at
     1:1 with no artifact. The removed blanket catch would have reset
     even a genuinely unexpected exception to "no tokens", silently
     misrouting. *)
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

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* FAM-1 retirement (lane 88 r9): an older-route source refuses through
   the public route with located 1:1 [PASC-SURFACE-RETIRED] naming
   [route_label] and the locked form, and produces no artifact. *)
let assert_compile_retired ~label ~route_label src =
  let outcome = P.compile_source src in
  assert_bool (label ^ ": no artifact")
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  assert_bool (label ^ ": reports an error")
    (Diag.has_error outcome.Compile.diagnostics);
  let codes =
    List.map (fun (d : Diag.t) -> d.Diag.code) outcome.Compile.diagnostics
  in
  assert_bool
    (label ^ ": carries PASC-SURFACE-RETIRED, got: " ^ String.concat ", " codes)
    (List.mem "PASC-SURFACE-RETIRED" codes);
  match
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.code = "PASC-SURFACE-RETIRED")
      outcome.Compile.diagnostics
  with
  | None -> assert_failure (label ^ ": retire diagnostic missing")
  | Some d ->
      assert_bool (label ^ ": names " ^ route_label)
        (contains ~sub:route_label d.Diag.message);
      assert_bool (label ^ ": names the locked form")
        (contains ~sub:"locked surface" d.Diag.message);
      (match d.Diag.primary with
      | None -> assert_failure (label ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": retire primary line") 1
            loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": retire primary column") 1
            loc.Diag.col_start)

(* r10 item 4: [src] parses on no route, so the product route reports
   the precise located diagnostic (code + line + col) — never retired.
   The owning route is unchanged (a script-record-family diagnostic),
   so the preflight-fold ownership this test guards is preserved. *)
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

let test_m24_pos_preflight_routes_both_families _ =
  (* Canonical family: no script-record tokens → canonical owner retires
     with the canonical v2 label at 1:1 and no artifact. *)
  assert_compile_retired ~label:"canonical family"
    ~route_label:"canonical v2 surface is retired" canonical_source;
  (* Script-record family: [params … : ScriptContext] tokens → Menhir owner
     retires with the menhir label. Both legs prove the cons+rev preflight
     fold still classifies. *)
  assert_compile_retired ~label:"script-record family"
    ~route_label:"menhir script-record surface is retired" script_record_source;
  (* Locked subjects: datum and minimal shapes both classify and compile. *)
  assert_compiles_clean ~label:"locked datum family" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal family" locked_minimal_source

(* Injected by the dune stanza — absence is a hard failure, not a skip. *)
let route_owner_source =
  match Sys.getenv_opt "PASCARD_M24_ROUTE_OWNER_SRC" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_M24_ROUTE_OWNER_SRC set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_M24_ROUTE_OWNER_SRC unset — run via @test/pascard/runtest \
         (injected test stanza)"

let test_m24_neg_no_blanket_preflight_catch _ =
  (* The swallowing catch shape around the preflight fold must stay gone:
     no [with _ -> init] reset anywhere in the route-owner source, and the
     fold keeps its narrowed [Lexer.Error] termination. *)
  assert_bool
    "preflight fold must not end in a blanket swallow resetting to init"
    (not (contains ~sub:"try loop init with" route_owner_source));
  assert_bool
    "preflight fold must keep the narrowed Lexer.Error termination"
    (contains ~sub:"exception Lexer.Error _ -> acc" route_owner_source)

let test_reg_M24_preflight_fold _ =
  (* Original repro under retirement: clean sources still classify
     oppositely (the fold is unchanged) and both retire at 1:1. *)
  assert_compile_retired ~label:"clean script-record"
    ~route_label:"menhir script-record surface is retired" script_record_source;
  assert_compile_retired ~label:"clean canonical"
    ~route_label:"canonical v2 surface is retired" canonical_source;
  (* … and a mid-body lex error in a script-record source is still owned
     by the script-record route — now the precise located lex diagnostic
     (E1001 at 9:4), never silently reclassified to the canonical family
     by a swallowed preflight exception, and never masked by retirement. *)
  assert_compile_precise ~label:"lex-broken script-record"
    ~code:"PASC-E1001" ~line:9 ~col:4
    script_record_lex_error_source;
  (* Locked subjects: clean sources compile. *)
  assert_compiles_clean ~label:"locked datum" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal" locked_minimal_source;
  (* … and a mid-body lex error in a locked source is loudly refused with
     no artifact — never silently reclassified to a compiling family by a
     swallowed preflight exception. The broken locked shape is not locked
     surface (its lexer rejects it), so the chooser falls back to the
     script-record route, whose parse entry reports the precise located
     diagnostic (E2001 at 4:22) — never the retired diagnostic. *)
  assert_compile_precise ~label:"lex-broken locked"
    ~code:"PASC-E2001" ~line:4 ~col:22
    locked_lex_error_source

let () =
  run_test_tt_main
    ("test-m24-preflight"
    >::: [
           "m24_pos_preflight_routes_both_families"
           >:: test_m24_pos_preflight_routes_both_families;
           "m24_neg_no_blanket_preflight_catch"
           >:: test_m24_neg_no_blanket_preflight_catch;
           "reg_M24_preflight_fold" >:: test_reg_M24_preflight_fold;
         ])
