(* M26 (2026-09-12 defect campaign) — one canonical hex decoder.

   The [Sha256] digest check had three private [hex_bytes] copies
   (v2_teaching.ml, v2_teaching_core.ml, canonical_v2.ml), and the dune
   preprocess compiled the core's copy twice more inline — four compiled
   decoders. All copies are replaced by the substrate decoder
   [Cabol_common.Hex.decode] (M56; empty and odd-length input rejected).

   Tests (test law +/−/R):
   + m26_pos_valid_digest_still_compiles — a v2 source whose
     [Context.Redeemer.Sha256] literal is valid hex still compiles end to
     end through the canonical route (the same call site the teaching legs
     now share).
   − m26_neg_empty_and_odd_length_refuse — empty and odd-length digest
     literals are refused with a diagnostic (the substrate contract; the
     old private copy silently accepted [Some ""] for empty input).
   R reg_M26_canonical_hex_call_site — the triple-copy shape is gone
     (census: v2_teaching.ml has no local decoder at all; the core and
     canonical_v2 define [hex_bytes] only as the alias to
     [Cabol_common.Hex.decode]) and the original valid-digest repro keeps
     passing. *)

open OUnit2

module P = Cabol_pascard.Pascard

let digest = "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let sha256_source digest =
  Printf.sprintf
    {|program M26AnyLock;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|} digest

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

let refuses_with_diagnostic source =
  let outcome = P.compile_source source in
  match outcome.Cabol_backend.Compile.artifacts with
  | None ->
      assert_bool "refusal carries a diagnostic"
        (Cabol_backend.Diagnostic.has_error
           outcome.Cabol_backend.Compile.diagnostics)
  | Some _ -> assert_failure "expected the malformed digest to be refused"

let test_m26_pos_valid_digest_still_compiles _ =
  assert_bool "valid 64-hex Sha256 literal compiles"
    (compiles (sha256_source digest))

let test_m26_neg_empty_and_odd_length_refuse _ =
  (* Empty digest: the old private copy accepted [Some ""] (an empty
     identity); the canonical decoder rejects it. *)
  refuses_with_diagnostic (sha256_source "");
  (* Odd-length digest: rejected by the canonical contract. *)
  refuses_with_diagnostic (sha256_source "abc");
  refuses_with_diagnostic (sha256_source "2bb80")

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
  (* Original repro kept passing: valid digests decode. *)
  assert_bool "valid digest repro compiles" (compiles (sha256_source digest))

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
