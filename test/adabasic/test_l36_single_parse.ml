(* L36 — the legacy double-parse in [Surface.parse_and_compile], retired.

   The Legacy_program branch parsed the source twice: once for the
   cardano-policy projection and once more for the fallback compile. Lane
   99 r22 (B1, ruling option (a)): the whole branch retires — no older
   route ships in any entry point — so both former outcomes (a
   cardano-policy compile, a host-fold compile, a located ABAS-PARSE for
   a broken source) are now the one located ABAS-SURFACE-RETIRED refusal
   with no artifact. The pins below prove every legacy shape retires. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex decodes to 28 0xab bytes. *)
let policy_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

(* FAM-1 (lane 96): the flip is armed - a cardano-policy legacy source
   retires on the Surface facade with the located ABAS-SURFACE-RETIRED
   diagnostic naming the forward CONTRACT model. *)
let test_legacy_cardano_policy_route _ =
  let src =
    Printf.sprintf "PROGRAM Policy\nREQUIRE HAS_SIGNER \"%s\"\nACCEPT\n"
      policy_hex
  in
  let out = Surface.parse_and_compile src in
  (match out.artifacts with
  | Some _ -> assert_failure ("cardano-policy legacy route must retire, got artifacts")
  | None -> ());
  (match out.diagnostics with
  | { Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun code -> code) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Diagnostic.line_start;
      assert_bool
        "retirement names the forward model"
        (List.exists
           (fun (d : Diagnostic.t) ->
             let text = Diagnostic.to_string d in
             let needle = "vesting_fc01.abas" in
             let n = String.length needle in
             let rec loop i =
               i + n <= String.length text
               && (String.sub text i n = needle || loop (i + 1))
             in
             loop 0)
           out.diagnostics)
  | _ -> assert_failure "cardano-policy legacy route carried no diagnostic")
let test_legacy_host_fold_route _ =
  (* A plain host-fold legacy source retired with the whole branch: the
     [compile_program] fallback is deleted, so this refuses with the
     located ABAS-SURFACE-RETIRED diagnostic and no artifact. *)
  let src =
    "PROGRAM Hello\nDIM amount AS INT = 5\nREQUIRE amount > 0\nACCEPT\n"
  in
  let out = Surface.parse_and_compile src in
  assert_bool "host-fold legacy route must retire, got artifacts"
    (out.artifacts = None);
  assert_bool
    "host-fold legacy route refuses with ABAS-SURFACE-RETIRED"
    (List.exists
       (fun (d : Cabol_backend.Diagnostic.t) ->
         d.Cabol_backend.Diagnostic.code = "ABAS-SURFACE-RETIRED")
       out.diagnostics)

let reg_L36_single_parse_legacy_routes _ =
  test_legacy_cardano_policy_route ();
  test_legacy_host_fold_route ();
  (* A legacy source that fails the parse retires with the same located
     ABAS-SURFACE-RETIRED refusal (the parse-error arm is deleted with
     the branch). *)
  let out = Surface.parse_and_compile "PROGRAM Broken\nBOGUS LINE\n" in
  assert_bool "broken legacy source has no artifacts"
    (out.artifacts = None);
  assert_bool
    "broken legacy source refuses with ABAS-SURFACE-RETIRED"
    (List.exists (fun (d : Cabol_backend.Diagnostic.t) -> d.code = "ABAS-SURFACE-RETIRED") out.diagnostics)

let suite =
  "adabasic-l36-single-parse"
  >::: [
         "legacy cardano-policy route retires"
         >:: test_legacy_cardano_policy_route;
         "legacy host-fold route retires" >:: test_legacy_host_fold_route;
         "reg_L36_single_parse_legacy_routes"
         >:: reg_L36_single_parse_legacy_routes;
       ]

let () = run_test_tt_main suite
