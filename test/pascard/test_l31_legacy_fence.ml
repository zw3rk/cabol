(* L31 (2026-09-12 defect campaign) — honest fence for the legacy
   lovelace-leq / require-value-leq productions.

   The [LOVELACE_LEQ] / [REQUIRE_VALUE_LEQ] grammar productions
   unconditionally accept compile-time-constant comparisons — dead weight
   on-chain. They are fenced: reachable only from the retired
   line-oriented PROGRAM surface, which the product route refuses up front
   with the single [PASC-SURFACE-RETIRED] (lane 88 r22: every non-locked
   source retires, legacy folded in); the fence invariant is now
   documented in-code at the productions (parser.mly).

   Tests (test law +/−/R):
   + l31_pos_fenced_uses_still_work — the sealed legacy parser still
     parses the fenced fixture (require_chain.pascard, via
     [Pascard_legacy_regression]) and the host-AST teaching fixtures still
     compile: the teaching routes are unaffected.
   − l31_neg_product_route_refuses_loudly — the same legacy source pushed
     through the product route is refused with the named retirement
     diagnostic, never silently accepted.
   R reg_L31_fence_pinned — the fence is pinned from both sides: the
     legacy parse repro keeps passing, the product-route refusal keeps
     refusing, and the in-code fence invariant exists in parser.mly. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard
module HA = Pascard_legacy_regression.Ast
module HP = Pascard_legacy_regression.Host_ir_compile

let retire_code = "PASC-SURFACE-RETIRED"

let legacy_lovelace_source =
  {|program L31LovelaceProbe
params ctx
lovelace-leq 5 10
accept|}

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fixture_path name =
  Filename.concat
    (Filename.concat project_root "test/pascard/fixtures")
    name

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* Injected by the dune stanza — absence is a hard failure, not a skip. *)
let parser_mly =
  match Sys.getenv_opt "PASCARD_L31_PARSER_MLY" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_L31_PARSER_MLY set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_L31_PARSER_MLY unset — run via @test/pascard/runtest \
         (injected test stanza)"

let test_l31_pos_fenced_uses_still_work _ =
  (* Host-AST teaching fixtures (the fence interior) still compile. *)
  let out = HP.compile_program (Pascard_fixtures.lovelace_leq_ok ()) in
  assert_bool "lovelace_leq_ok teaching fixture still compiles"
    (match out.Compile.artifacts with Some _ -> true | None -> false);
  (* The sealed legacy parser still parses the fenced fixture. *)
  match Pascard_legacy_regression.Parse.of_file (fixture_path "require_chain.pascard") with
  | Error msg -> assert_failure ("fenced fixture legacy parse: " ^ msg)
  | Ok p -> assert_equal ~msg:"fenced fixture name" ~printer:(fun s -> s)
              "RequireChain" p.HA.name

let test_l31_neg_product_route_refuses_loudly _ =
  let outcome = P.compile_source legacy_lovelace_source in
  (match outcome.Compile.artifacts with
  | None -> ()
  | Some _ -> assert_failure "legacy lovelace-leq source must be refused");
  let codes =
    List.map (fun (d : Diag.t) -> d.Diag.code) outcome.Compile.diagnostics
  in
  assert_bool
    ("product route refuses with the retirement diagnostic, got: "
    ^ String.concat ", " codes)
    (List.mem retire_code codes)

let test_reg_L31_fence_pinned _ =
  (* Fence interior: legacy parse repro kept passing. *)
  (match Pascard_legacy_regression.Parse.of_file (fixture_path "require_chain.pascard") with
  | Ok _ -> () | Error msg -> assert_failure ("fence interior broke: " ^ msg));
  (* Fence exterior: the product route still refuses. *)
  (match (P.compile_source legacy_lovelace_source).Compile.artifacts with
  | None -> () | Some _ -> assert_failure "fence exterior broke");
  (* In-code invariant exists at the productions. *)
  assert_bool
    "parser.mly documents the L31 fence at the legacy productions"
    (contains ~sub:"L31 FENCE" parser_mly)

let () =
  run_test_tt_main
    ("test-l31-legacy-fence"
    >::: [
           "l31_pos_fenced_uses_still_work" >:: test_l31_pos_fenced_uses_still_work;
           "l31_neg_product_route_refuses_loudly"
           >:: test_l31_neg_product_route_refuses_loudly;
           "reg_L31_fence_pinned" >:: test_reg_L31_fence_pinned;
         ])
