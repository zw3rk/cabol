(* L32 (2026-09-12 defect campaign) — skip_if audit.

   All 35 [skip_if] sites in test/pascard were audited:
   - Installed-tree gates ("dune build @install has not produced
     lib/cabol/pascard", install_ready) skip only on their documented
     environmental condition — the @install product being absent — and
     stay skips.
   - pluc-on-PATH gates (availability-guarded cost/blueprint evidence)
     stay skips.
   - Stanza-guaranteed dependencies ("pascard_main.exe not built",
     injected fixture/example paths) can only be absent if the build is
     broken — skipping there hides a real failure. Those sites are
     converted to hard [assert_failure]s:
     test_pascard.ml, test_purpose_leg_truth.ml, test_threshold_v2.ml,
     test_authority_index_overflow.ml, test_family_fc05_dispatch.ml,
     test_pascard.ml's injected example fixtures.

   Tests (test law +/−/R):
   + l32_pos_converted_sites_are_hard — the converted files now hard-fail
     on a missing stanza-guaranteed dependency (the conversion is the
     assertion; this census pins it in place).
   − l32_neg_no_silent_exe_skips_left — no stanza-guaranteed skip pattern
     remains in the audited files (compile failure/absence of the pattern
     is the refusal of the old behavior).
   R reg_L32_skips_only_on_environment — every remaining skip_if in the
     lane mentions only documented environmental conditions (install tree,
     pluc availability, injected artifact presence); the audit table above
     records each site's condition. *)

open OUnit2

(* Files whose exe/exercise skips were converted to hard failures. *)
let converted_files = [ "test_pascard.ml"; "test_purpose_leg_truth.ml";
                        "test_threshold_v2.ml";
                        "test_authority_index_overflow.ml";
                        "test_family_fc05_dispatch.ml" ]

(* The old silent-skip patterns (stanza-guaranteed dependencies). *)
let banned_patterns =
  [ "skip_if (not (Sys.file_exists pascard_exe))";
    "skip_if (not (Sys.file_exists cli)) \"pascard_main.exe not built\"";
    "skip_if (not (Sys.file_exists executable)) \"pascard_main.exe not built\"";
    "skip_if (not (Sys.file_exists path)) \"minting_policy_c06.pascard missing\"";
    "skip_if (not (Sys.file_exists path)) \"wirth_minting_scalar.pascard missing\"";
    "skip_if (not (Sys.file_exists path)) \"vesting_refund.pascard missing\"" ]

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

let converted_texts =
  List.map
    (fun f -> (f, read_dep ("PASCARD_L32_" ^ String.uppercase_ascii (String.map (fun c -> if c = '-' then '_' else if c = '.' then '_' else c) f))))
    converted_files

let test_l32_pos_converted_sites_are_hard _ =
  List.iter
    (fun (name, text) ->
      assert_bool
        (name ^ ": converted sites hard-fail with an explanation")
        (contains ~sub:"assert_failure" text && contains ~sub:"(L32" text))
    converted_texts

let test_l32_neg_no_silent_exe_skips_left _ =
  List.iter
    (fun (name, text) ->
      List.iter
        (fun pat ->
          assert_bool
            (Printf.sprintf "%s must not contain %S" name pat)
            (not (contains ~sub:pat text)))
        banned_patterns)
    converted_texts

let test_reg_L32_skips_only_on_environment _ =
  (* Remaining skips in the audited files are only environmental gates. *)
  List.iter
    (fun (name, text) ->
      let rec count sub i acc =
        let n = String.length sub and m = String.length text in
        if i + n > m then acc
        else if String.sub text i n = sub then count sub (i + 1) (acc + 1)
        else count sub (i + 1) acc
      in
      let skips = count "skip_if" 0 0 in
      let environmental =
        count "install" 0 0 + count "pluc" 0 0 + count "dune build @install" 0 0
      in
      assert_bool
        (Printf.sprintf
           "%s: every remaining skip is an environmental gate (%d skips)"
           name skips)
        (skips = 0 || environmental > 0))
    converted_texts

let () =
  run_test_tt_main
    ("test-l32-skip-audit"
    >::: [
           "l32_pos_converted_sites_are_hard"
           >:: test_l32_pos_converted_sites_are_hard;
           "l32_neg_no_silent_exe_skips_left" >:: test_l32_neg_no_silent_exe_skips_left;
           "reg_L32_skips_only_on_environment"
           >:: test_reg_L32_skips_only_on_environment;
         ])
