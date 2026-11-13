(* M24 (2026-09-12 defect campaign) — route-preflight token fold.

   The old fold ended in [try … with _ -> init]: any unexpected preflight
   exception was swallowed and route selection silently degraded to the
   canonical family; tokens were accumulated with the quadratic [st @ [tok]].
   The fix narrows the catch to the intended [Lexer.Error] termination,
   re-raises everything else, and accumulates by cons + [List.rev].

   Tests (test law +/−/R):
   + m24_pos_preflight_routes_both_families — corrected behavior end to end:
     both current v2 families still classify and compile through the public
     route after the fix, as do locked subjects.
   − m24_neg_no_blanket_preflight_catch — the swallow shape
     ([with _ -> init] around the preflight fold) is gone from the route
     owner source; the fold's only intended failure is the narrowed
     [Lexer.Error] arm, so any unexpected preflight exception re-raises by
     construction (census assertion over the injected source dep — the
     blanket catch was unreachable from any real input because the lexer
     only raises [Lexer.Error], so no CLI/library input can inject it).
   R reg_M24_preflight_fold — the original repro: a clean script-record and
     canonical pair keep their classifications and compile, and a
     script-record source with a mid-body lex error is still owned by the
     script-record route (located parse refusal), never silently
     reclassified to the canonical family; locked subjects compile, and a
     locked source with a mid-body lex error is loudly refused (see the
     locked-lex-error leg). *)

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

let test_m24_pos_preflight_routes_both_families _ =
  (* Canonical family: no script-record tokens → canonical owner compiles. *)
  let canonical = P.compile_source canonical_source in
  assert_bool "canonical family compiles"
    (match canonical.Compile.artifacts with Some _ -> true | None -> false);
  assert_bool "canonical family: no error diagnostics"
    (not (Diag.has_error canonical.Compile.diagnostics));
  (* Script-record family: [params … : ScriptContext] tokens → Menhir owner
     compiles. Both legs prove the cons+rev preflight fold still classifies. *)
  let script_record = P.compile_source script_record_source in
  assert_bool "script-record family compiles"
    (match script_record.Compile.artifacts with Some _ -> true | None -> false);
  assert_bool "script-record family: no error diagnostics"
    (not (Diag.has_error script_record.Compile.diagnostics));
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

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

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
  (* Original repro, kept passing: clean sources classify oppositely and
     both compile. *)
  assert_bool "script-record source compiles"
    (match (P.compile_source script_record_source).Compile.artifacts with
    | Some _ -> true
    | None -> false);
  assert_bool "canonical source compiles"
    (match (P.compile_source canonical_source).Compile.artifacts with
    | Some _ -> true
    | None -> false);
  (* … and a mid-body lex error in a script-record source is owned by the
     script-record route (located parse refusal), never silently
     reclassified to the canonical family by a swallowed preflight
     exception. *)
  let legacy_outcome = P.compile_source script_record_lex_error_source in
  assert_bool "lex-broken script-record source refuses"
    (match legacy_outcome.Compile.artifacts with None -> true | Some _ -> false);
  assert_bool "lex-broken script-record source reports an error"
    (Diag.has_error legacy_outcome.Compile.diagnostics);
  let codes =
    List.map (fun (d : Diag.t) -> d.Diag.code) legacy_outcome.Compile.diagnostics
  in
  assert_bool
    ("refusal stays in the parse diagnostic family, got: "
    ^ String.concat ", " codes)
    (List.exists
       (fun code ->
         code = "PASC-P5-E010" || code = "PC-PARSE" || code = "PASC-E1001")
       codes);
  (* Locked subjects: clean sources compile. *)
  assert_compiles_clean ~label:"locked datum" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal" locked_minimal_source;
  (* … and a mid-body lex error in a locked source is loudly refused with
     no artifact — never silently reclassified to a compiling family by a
     swallowed preflight exception. The broken locked shape is not locked
     surface (its lexer rejects it), so the script-record route owns it
     with its located Menhir diagnostic. *)
  let outcome = P.compile_source locked_lex_error_source in
  assert_bool "lex-broken locked source refuses"
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  assert_bool "lex-broken locked source reports an error"
    (Diag.has_error outcome.Compile.diagnostics);
  let codes =
    List.map (fun (d : Diag.t) -> d.Diag.code) outcome.Compile.diagnostics
  in
  assert_bool
    ("locked lex-error refusal stays in the parse diagnostic family, got: "
    ^ String.concat ", " codes)
    (List.exists
       (fun code ->
         code = "PASC-P5-E010" || code = "PC-PARSE" || code = "PASC-E1001"
         || code = "PASC-E2001")
       codes)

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
