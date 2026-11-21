(* M26 (2026-09-12 defect campaign) — one canonical hex decoder, on the
   locked surface (the Sha256 digest position retired with the canonical
   route; hex validation now guards the locked PaymentKeyHash constructor).

   The [Sha256] digest check had three private [hex_bytes] copies
   (v2_teaching.ml, v2_teaching_core.ml, canonical_v2.ml), and the dune
   preprocess compiled the core's copy twice more inline — four compiled
   decoders. All copies are replaced by the substrate decoder
   [Cabol_common.Hex.decode] (M56; empty and odd-length input rejected).

   Tests (test law +/−/R):
   + m26_pos_valid_digest_still_compiles — a locked source whose
     [PaymentKeyHash('hex')] literal is valid 56-hex still compiles end
     to end (the same shared decoder the constructor now uses).
   − m26_neg_empty_and_odd_length_refuse — empty and odd-length key
     literals are refused with [PASC-EP-E002] naming the 56-digit law
     (the substrate contract; the old private copy silently accepted
     [Some ""] for empty input).
   R reg_M26_canonical_hex_call_site — the triple-copy shape is gone
     (census: v2_teaching.ml has no local decoder at all; the core and
     canonical_v2 define [hex_bytes] only as the alias to
     [Cabol_common.Hex.decode]) and the original valid-hex repro keeps
     passing on the locked constructor. *)

open OUnit2

module P = Cabol_pascard.Pascard
module Diag = Cabol_backend.Diagnostic

let key56 = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

(* Locked key shell: the constructor sits on line 8. *)
let pkh_source hex =
  Printf.sprintf
    {|program M26Key;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');

var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(SignedBy(ctx.TxInfo, ben));
  accept
end.
|} hex

let read_dep env =
  match Sys.getenv_opt env with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith (env ^ " set but missing: " ^ p)
  | None -> failwith (env ^ " unset — run via @test/pascard/runtest")

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let compiles source =
  match (P.compile_source source).Cabol_backend.Compile.artifacts with
  | Some _ -> true
  | None -> false

let refuses_pkh_hex ~label hex =
  let out = P.compile_source (pkh_source hex) in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error") 1 (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": code") "PASC-EP-E002" diag.Diag.code;
  assert_bool (label ^ ": names the 56-digit law")
    (let msg = diag.Diag.message in
     let sub = "exactly 56 hexadecimal digits" in
     let n = String.length sub and m = String.length msg in
     let rec go i =
       i + n <= m && (String.sub msg i n = sub || go (i + 1))
     in
     go 0);
  match diag.Diag.primary with
  | None -> assert_failure (label ^ ": E002 has no span")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") 8 loc.Diag.line_start

let test_m26_pos_valid_digest_still_compiles _ =
  assert_bool "valid 56-hex key literal compiles" (compiles (pkh_source key56))

let test_m26_neg_empty_and_odd_length_refuse _ =
  (* Empty key: the old private copy accepted [Some ""] (an empty
     identity); the locked constructor rejects it. *)
  refuses_pkh_hex ~label:"empty key" "";
  (* Odd-length keys: rejected by the 56-digit law. *)
  refuses_pkh_hex ~label:"odd key" "abc";
  refuses_pkh_hex ~label:"short key" "2bb80"

let test_reg_M26_canonical_hex_call_site _ =
  (* Census: the private 0x-based decoder implementation is gone from all
     three files; v2_teaching.ml has no local decoder at all, and the core
     + canonical_v2 define [hex_bytes] only as the canonical alias. *)
  let teaching = read_dep "PASCARD_M26_TEACHING_SRC" in
  let core = read_dep "PASCARD_M26_CORE_SRC" in
  let canonical = read_dep "PASCARD_M26_CANONICAL_SRC" in
  assert_bool "private 0x-based decoder implementation is gone"
    (not (contains ~sub:"int_of_string (\"0x\"" (teaching ^ core ^ canonical)));
  List.iter
    (fun (name, text) ->
      assert_bool
        (Printf.sprintf "%s defines hex_bytes as the canonical decoder" name)
        (contains ~sub:"let hex_bytes = Cabol_common.Hex.decode" text))
    [ ("v2_teaching.ml", teaching);
      ("v2_teaching_core.ml", core);
      ("canonical_v2.ml", canonical) ];
  (* Original repro kept passing: valid hex decodes on locked. *)
  assert_bool "valid key repro compiles" (compiles (pkh_source key56))

let () =
  run_test_tt_main
    ("test-m26-hex"
    >::: [
           "m26_pos_valid_digest_still_compiles"
           >:: test_m26_pos_valid_digest_still_compiles;
           "m26_neg_empty_and_odd_length_refuse"
           >:: test_m26_neg_empty_and_odd_length_refuse;
           "reg_M26_canonical_hex_call_site"
           >:: test_reg_M26_canonical_hex_call_site;
         ])
