(* M28 (2026-09-12 defect campaign) — internal faults keep a distinct code.

   Lane 88 r22 pass-2: the retired bridge route is gone — the bridge
   error-shape legs ([Surface_bridge.of_v2_string] E010 pins at the true
   position, the [PASC-INTERNAL-E900] source census, the reg repro) went
   with it. What stays: every broken non-locked source refuses at the
   product route with ONE located 1:1 [PASC-SURFACE-RETIRED] and no
   artifact; a locked syntax error still surfaces as the located locked
   [PASC-EP-E002] (never EOF-pinned). *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module P = Cabol_pascard.Pascard

let syntax_error_source =
  {|program M28Pos;
params Context
const ben: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
begin
  require Context.Tx.SignedBy(ben)
  accept
end.|}

let lex_error_source =
  {|program M28Lex;
params Context
begin
  require Context.Tx.SignedBy("aa");
  `
end.|}

(* Lane 88 r22 pass-2: [src] is a retired-route source. It must refuse
   at [Pascard.compile_source] with exactly the single located 1:1
   retirement diagnostic and no artifact. *)
let assert_source_retires ~label src =
  let outcome =
    try P.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" diag.Diag.code;
  (match diag.Diag.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": primary column") ~printer:string_of_int 1
        loc.Diag.col_start)

let test_m28_broken_sources_retire _ =
  (* Lane 88 r22: the broken non-locked sources retire at the product
     route — the precise E010 bridge pins (syntax error at 6:3, lex fault
     at line 5) went with the retired route. *)
  assert_source_retires ~label:"syntax error retires" syntax_error_source;
  assert_source_retires ~label:"lex error retires" lex_error_source

let test_m28_locked_typo _ =
  (* A locked syntax error surfaces as the locked parse error, located. *)
  let locked_typo =
    {|program M28LockedTypo;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  acceptt
end.|}
  in
  let locked_out = P.compile_source locked_typo in
  assert_bool "locked route refuses the typo source"
    (match locked_out.Cabol_backend.Compile.artifacts with
    | None -> true
    | Some _ -> false);
  let e002 =
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.code = "PASC-EP-E002")
      locked_out.Cabol_backend.Compile.diagnostics
  in
  match e002 with
  | None -> assert_failure "locked route lost the located E002"
  | Some d -> (
      match d.Diag.primary with
      | None -> assert_failure "locked E002 has no span"
      | Some loc ->
          assert_bool
            (Printf.sprintf "locked E002 located (line %d, never EOF-pinned)"
               loc.Diag.line_start)
            (loc.Diag.line_start >= 1 && loc.Diag.line_start <= 14))

let () =
  run_test_tt_main
    ("test-m28-internal-errors"
    >::: [
           "broken non-locked sources retire at the product route"
           >:: test_m28_broken_sources_retire;
           "locked syntax error stays located E002"
           >:: test_m28_locked_typo;
         ])
