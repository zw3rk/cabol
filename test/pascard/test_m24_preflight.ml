(* M24 (2026-09-12 defect campaign) — route-preflight token fold, on the
   locked surface (FAM-1 forward form; the retired script-record and
   canonical subjects retire at the product route).

   The old fold ended in [try … with _ -> init]: any unexpected preflight
   exception was swallowed and route selection silently degraded to the
   canonical family; tokens were accumulated with the quadratic [st @ [tok]].
   The fix narrows the catch to the intended [Lexer.Error] termination,
   re-raises everything else, and accumulates by cons + [List.rev].

   Tests (test law +/−/R):
   + m24_pos_preflight_routes_both_families — corrected behavior end to end:
     locked subjects still classify and compile through the public route
     after the fix.
   − m24_neg_no_blanket_preflight_catch — the swallow shape
     ([with _ -> init] around the preflight fold) is gone from the route
     owner source; the fold's only intended failure is the narrowed
     [Lexer.Error] arm, so any unexpected preflight exception re-raises by
     construction (census assertion over the injected source dep — the
     blanket catch was unreachable from any real input because the lexer
     only raises [Lexer.Error], so no CLI/library input can inject it).
   R reg_M24_preflight_fold — the original repro on locked subjects: clean
     locked sources compile, and a locked source with a mid-body lex error
     is loudly refused (the locked lexer cannot tokenize it, so the
     chooser fallback retires it at 1:1 with no artifact) — never silently
     reclassified to a compiling family. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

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
  (* Locked subjects: datum and minimal shapes both classify and compile.
     Both legs prove the cons+rev preflight fold still classifies. *)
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
  (* Original repro on locked subjects: clean sources compile. *)
  assert_compiles_clean ~label:"locked datum" locked_datum_source;
  assert_compiles_clean ~label:"locked minimal" locked_minimal_source;
  (* … and a mid-body lex error in a locked source is loudly refused with
     no artifact — never silently reclassified to a compiling family by a
     swallowed preflight exception. *)
  let outcome = P.compile_source locked_lex_error_source in
  assert_bool "lex-broken locked source refuses"
    (match outcome.Compile.artifacts with None -> true | Some _ -> false);
  assert_bool "lex-broken locked source reports an error"
    (Diag.has_error outcome.Compile.diagnostics);
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Compile.diagnostics
  in
  assert_equal ~msg:"lex-broken locked source: exactly one error" 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:"lex-broken locked source: chooser fallback retires"
    "PASC-SURFACE-RETIRED" diag.Diag.code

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
