(* M28 (2026-09-12 defect campaign) — internal faults keep a distinct code.

   The v2 bridge's exception handlers converted escaping
   [Failure]/[Invalid_argument] into [PASC-P5-E010] pinned at EOF,
   laundering a compiler-internal fault into "a syntax error at the end
   of the user's program". The handler now reports the stable internal
   code [PASC-INTERNAL-E900] and keeps the exception message; the
   [Lexer.Error] arm (the real lex-fault path) still reports
   [PASC-P5-E010] at the true lex position.

   Tests (test law +/−/R):
   + m28_pos_parse_errors_stay_e010_true_location — real parse and lex
     faults still surface as [PASC-P5-E010] located at the true source
     position via the public [Surface_bridge.of_v2_string]; a locked
     syntax error surfaces as the locked [PASC-EP-E002] (never
     EOF-pinned). FAM-1 retirement (lane 88 r9): the canonical compile
     route no longer reports [PASC-P5-E010] for genuine syntax errors —
     canonical-shaped sources retire with located 1:1
     [PASC-SURFACE-RETIRED] naming the canonical v2 surface and no
     artifact.
   − m28_neg_internal_code_not_laundered — the exception handler no
     longer reports internal faults under [PASC-P5-E010]; the handler
     carries the distinct internal code (census over the injected bridge
     source — no public input can raise [Failure]/[Invalid_argument]
     inside the bridge today, so the fault class cannot be injected
     end to end; the census pins the laundering arm as gone).
   R reg_M28_internal_errors — the original repro shape: broken sources
     through the public bridge keep located (never EOF-pinned) parse
     diagnostics, and the canonical route keeps reporting [PASC-P5-E010]
     for genuine syntax errors. *)

open OUnit2

module B = Cabol_pascard.Surface_bridge
module S = Cabol_pascard.Surface_ast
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

(* Injected by the dune stanza — absence is a hard failure, not a skip. *)
let bridge_source =
  match Sys.getenv_opt "PASCARD_M28_BRIDGE_SRC" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_M28_BRIDGE_SRC set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_M28_BRIDGE_SRC unset — run via @test/pascard/runtest \
         (injected test stanza)"

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* Expected diagnostics from the public bridge: (code, line) of the single
   located diagnostic. *)
let bridge_diagnostic source =
  match B.of_v2_string source with
  | Ok _ -> assert_failure "expected the broken source to be refused"
  | Error (B.Diagnostics (d :: _)) -> d
  | Error (B.Diagnostics []) -> assert_failure "empty diagnostic list"
  | Error (B.Parse_error { filename; message }) ->
      assert_failure
        (Printf.sprintf "unexpected unlocated Parse_error: %s: %s" filename
           message)

let test_m28_pos_parse_errors_stay_e010_true_location _ =
  (* Genuine syntax error: E010 at the true token position (the require on
     line 5 misses its ';'; the parser faults at `accept`, line 6 — EOF
     pinning would report line 8). *)
  let d = bridge_diagnostic syntax_error_source in
  assert_equal ~msg:"syntax error keeps E010" ~printer:(fun s -> s)
    "PASC-P5-E010" d.S.code;
  assert_bool
    (Printf.sprintf
       "syntax error located inside the program body (line %d, expected 6)"
       d.S.primary.S.start_pos.S.line)
    (d.S.primary.S.start_pos.S.line = 6);
  (* Lex fault: E010 at the true lex position (the stray ` on line 5;
     EOF pinning would report line 7). *)
  let d2 = bridge_diagnostic lex_error_source in
  assert_equal ~msg:"lex error keeps E010" ~printer:(fun s -> s)
    "PASC-P5-E010" d2.S.code;
  assert_equal ~msg:"lex error at true line" ~printer:string_of_int 5
    d2.S.primary.S.start_pos.S.line;
  (* FAM-1 retirement (lane 88 r9): the canonical compile route retires
     the broken canonical-shaped source — located 1:1
     [PASC-SURFACE-RETIRED] naming the canonical v2 surface, no artifact —
     instead of the old located [PASC-P5-E010]. *)
  let outcome = P.compile_source syntax_error_source in
  assert_bool "canonical route refuses the broken source"
    (match outcome.Cabol_backend.Compile.artifacts with
    | None -> true
    | Some _ -> false);
  let retired =
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.code = "PASC-SURFACE-RETIRED")
      outcome.Cabol_backend.Compile.diagnostics
  in
  (match retired with
  | None -> assert_failure "canonical route lost the retirement diagnostic"
  | Some d ->
      let line, col =
        match d.Diag.primary with
        | Some loc -> (loc.Diag.line_start, loc.Diag.col_start)
        | None -> (0, 0)
      in
      assert_equal ~msg:"retirement located at 1:1"
        ~printer:(fun (l, c) -> Printf.sprintf "%d:%d" l c)
        (1, 1) (line, col);
      let msg = d.Diag.message in
      let has sub =
        let n = String.length sub and m = String.length msg in
        let rec go i =
          if i + n > m then false
          else if String.sub msg i n = sub then true
          else go (i + 1)
        in
        go 0
      in
      assert_bool "retirement names the canonical v2 surface"
        (has "canonical v2 surface is retired");
      assert_bool "retirement names the locked form" (has "locked surface"));
  assert_bool "canonical route never reports the old E010"
    (not
       (List.exists
          (fun (d : Diag.t) -> d.Diag.code = "PASC-P5-E010")
          outcome.Cabol_backend.Compile.diagnostics));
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

let test_m28_neg_internal_code_not_laundered _ =
  (* The laundering arm is gone: no Failure/Invalid_argument handler may
     report under the parse-error code. *)
  assert_bool
    "internal faults must not be laundered into PASC-P5-E010"
    (not
       (contains ~sub:"Invalid_argument message ->" bridge_source
       && contains ~sub:"~code:\"PASC-P5-E010\"" bridge_source
       && not (contains ~sub:"PASC-INTERNAL-E900" bridge_source)));
  (* The distinct internal code exists and is used by the handler. *)
  assert_bool "internal error code is defined"
    (contains ~sub:"PASC-INTERNAL-E900" bridge_source);
  assert_bool
    "the internal handler reports under the internal code"
    (contains
       ~sub:"~code:internal_error_code"
       bridge_source)

let test_reg_M28_internal_errors _ =
  (* Original repro shape kept passing: broken sources keep located parse
     diagnostics — never EOF-pinned, never unlocated. *)
  List.iter
    (fun (label, source) ->
      let d = bridge_diagnostic source in
      assert_equal
        ~msg:(label ^ ": parse diagnostic code")
        ~printer:(fun s -> s) "PASC-P5-E010" d.S.code;
      assert_bool
        (label ^ Printf.sprintf ": diagnostic located (line %d)" d.S.primary.S.start_pos.S.line)
        (d.S.primary.S.start_pos.S.line >= 1 && d.S.primary.S.start_pos.S.line <= 8))
    [ ("syntax error", syntax_error_source); ("lex error", lex_error_source)]

let () =
  run_test_tt_main
    ("test-m28-internal-errors"
    >::: [
           "m28_pos_parse_errors_stay_e010_true_location"
           >:: test_m28_pos_parse_errors_stay_e010_true_location;
           "m28_neg_internal_code_not_laundered"
           >:: test_m28_neg_internal_code_not_laundered;
           "reg_M28_internal_errors" >:: test_reg_M28_internal_errors;
         ])
