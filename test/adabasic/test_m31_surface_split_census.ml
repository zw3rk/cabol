(* M31 — residual_sc_surface.ml split census.

   The old residual_sc_surface.ml was a 3,679-line monolith (largest
   functions 701/607/410 lines) with the case-insensitive [ci_equal] helper
   defined four times. M31 split it into one module per sub-surface behind
   a re-exporting facade and deduplicated [ci_equal] to a single
   definition, behavior-neutrally: every test holds without edits to its
   assertions.

   {ul
   {- {b +} the split layout builds and the facade still routes every
      sub-surface end to end (the existing suite is the witness; the
      library-level retirement below re-checks one route per sub-surface
      now that FAM-1 (lane 96) is armed);}
   {- {b −} n/a — the refactor introduces no new refusal (noted in the
      work-order report);}
   {- {b R} [reg_M31_split_census] pins the module census: exactly the four
      split modules, each inside the size budget, with [ci_equal] defined
      exactly once.}) *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let legs =
  match Sys.getenv_opt "ADABASIC_M31_LEGS" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M31_LEGS not set by dune"

let record =
  match Sys.getenv_opt "ADABASIC_M31_RECORD" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M31_RECORD not set by dune"

let narrowing =
  match Sys.getenv_opt "ADABASIC_M31_NARROWING" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M31_NARROWING not set by dune"

let facade =
  match Sys.getenv_opt "ADABASIC_M31_FACADE" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_M31_FACADE not set by dune"

let read path = In_channel.with_open_text path In_channel.input_all

let line_count path = List.length (String.split_on_char '\n' (read path))

let definition_count path name =
  let opening = "let " ^ name in
  String.split_on_char '\n' (read path)
  |> List.filter (fun line ->
         let trimmed = String.trim line in
         String.starts_with ~prefix:opening trimmed)
  |> List.length

(* Size budget: the split exists to end the 3,679-line monolith, so no
   sub-surface module may regrow past it. 1400 lines is headroom above the
   largest current part (Residual_sc_legs, 1,323 lines incl. its comment
   header). *)
let size_budget = 1400

(** FAM-1 (lane 96): the flip is armed — one retirement per sub-surface
    through the facade names: legacy residual-SC legs, the record route
    and the narrowing route (fixtures reuse the shapes pinned by
    test_ox_b05_cps_spans, test_a4k_scriptcontext_record and
    test_a4l_narrowing). Each retires with the located
    ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model —
    no artifact on any route. The legs key discipline (FAM-2 bare-label
    refusal) is subsumed by the retirement. *)
let test_facade_routes_every_sub_surface _ =
  let assert_retired ~route = function
    | Some out when out.Compile.artifacts = None -> (
        match out.Compile.diagnostics with
        | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
            assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
            assert_equal ~msg:"retirement is located at the head"
              ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.line_start;
            assert_bool
              (route ^ " names the forward model")
              (List.exists
                 (fun (d : Cabol_backend.Diagnostic.t) ->
                   let text = Cabol_backend.Diagnostic.to_string d in
                   let needle = "vesting_fc01.abas" in
                   let n = String.length needle in
                   let rec loop i =
                     i + n <= String.length text
                     && (String.sub text i n = needle || loop (i + 1))
                   in
                   loop 0)
                 out.Compile.diagnostics)
        | _ ->
            assert_failure (route ^ " route: retirement carried no diagnostic"))
    | Some out ->
        assert_failure
          (route ^ " route: retired route produced artifacts ("
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)
         ^ ")")
    | None -> assert_failure (route ^ " route: try_compile returned None")
  in
  (* Legacy residual-SC legs route (lane 89 B4, FAM-2: exact 56-hex
     key; the "ab" hex decodes to 28 0xab bytes). *)
  assert_retired ~route:"legs"
    (Residual_sc_surface.try_compile
       (Printf.sprintf "REQUIRE HAS_SIGNER %s\nACCEPT\n"
          (String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b'))));
  (* Record route (PLUTUS / PURPOSE / DATUM TYPE / CONTEXT / REDEEMER). *)
  let record_src =
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n"
  in
  assert_retired ~route:"record"
    (Residual_sc_surface.try_compile record_src);
  (* Narrowing route (CONTEXT + WITH). *)
  let narrowing_src =
    "PLUTUS V3\n\
     TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH DATUM AS VestingDatum\n\
     \032   REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
     \032   REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n"
  in
  assert_retired ~route:"narrowing"
    (Residual_sc_surface.try_compile narrowing_src)

(** R: reg_M31_split_census — the module census pinning the split layout. *)
let reg_M31_split_census _ =
  let parts = [ legs; record; narrowing ] in
  List.iter
    (fun path ->
      assert_bool
        (path ^ " exists (split layout in place)") (Sys.file_exists path))
    (facade :: parts);
  List.iter
    (fun path ->
      let lines = line_count path in
      assert_bool
        (Printf.sprintf "%s: %d lines exceeds the %d-line size budget" path
           lines size_budget)
        (lines <= size_budget))
    parts;
  (* The facade is a thin re-export, not a regrown monolith. *)
  assert_bool
    (Printf.sprintf "facade %s regrew past 120 lines" facade)
    (line_count facade <= 120);
  (* ci_equal is defined exactly once across the whole sub-surface family. *)
  let defs =
    List.fold_left (fun acc path -> acc + definition_count path "ci_equal") 0
      (facade :: parts)
  in
  assert_equal ~msg:"ci_equal defined exactly once across the split" 1 defs;
  (* The facade is a thin re-export, so the 3,679-line monolith cannot have
     survived behind the new names. *)
  assert_bool
    (Printf.sprintf
       "facade %s is a thin re-export (%d lines), not the old monolith"
       facade (line_count facade))
    (line_count facade <= 120)

let suite =
  "adabasic-m31-surface-split-census"
  >::: [
         "facade routes every sub-surface after the split"
         >:: test_facade_routes_every_sub_surface;
         "reg_M31_split_census" >:: reg_M31_split_census;
       ]

let () = run_test_tt_main suite
