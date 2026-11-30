(* R19 deletion census (lane 99 r19, ADDENDUM 12(7); replaces the M31
   split census). The older-route lowering is deleted behind the
   unconditional ABAS-SURFACE-RETIRED refusal: residual_sc_narrowing.ml,
   residual_sc_record.ml and residual_sc_datum_binds.ml are gone, the
   legs compilers are gone, and the facade owns the refusal shells.

   {ul
   {- {b +} the facade still retires every older route end to end (the
      existing retirement suite is the witness; the library-level check
      below re-checks one route per sub-surface);}
   {- {b −} n/a — the deletion introduces no new refusal (noted in the
      work-order report);}
   {- {b R} [reg_R19_deletion_census] pins the post-deletion layout:
      the three lowering modules are absent, the legs compilers are
      gone, the detectors live in the facade, and the shared scanner
      budget still holds.}) *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

let legs =
  match Sys.getenv_opt "ADABASIC_R19_LEGS" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_R19_LEGS not set by dune"

let facade =
  match Sys.getenv_opt "ADABASIC_R19_FACADE" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_R19_FACADE not set by dune"

let sibling name = Filename.concat (Filename.dirname facade) name

let read path = In_channel.with_open_text path In_channel.input_all

let line_count path = List.length (String.split_on_char '\n' (read path))

let definition_count path name =
  let opening = "let " ^ name in
  String.split_on_char '\n' (read path)
  |> List.filter (fun line ->
         let trimmed = String.trim line in
         String.starts_with ~prefix:opening trimmed)
  |> List.length

let contains path needle =
  let text = read path in
  let n = String.length needle in
  let rec loop i =
    if i + n > String.length text then false
    else if String.sub text i n = needle then true
    else loop (i + 1)
  in
  loop 0

(* The facade still retires every older route with the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model —
   no artifact on any route. *)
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

(** R: reg_R19_deletion_census — the older-route lowering is gone. *)
let reg_R19_deletion_census _ =
  (* The three lowering modules are absent from the tree. *)
  List.iter
    (fun name ->
      assert_bool
        (name ^ " is deleted (older-route lowering is gone)")
        (not (Sys.file_exists (sibling name))))
    [ "residual_sc_narrowing.ml"; "residual_sc_record.ml";
      "residual_sc_datum_binds.ml" ];
  (* The shared scanner and the facade remain. *)
  List.iter
    (fun path ->
      assert_bool (path ^ " exists (refusal shell in place)")
        (Sys.file_exists path))
    [ legs; facade ];
  (* The legs compilers are gone from the shared scanner ... *)
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "%s: %s is deleted with the older route" legs name)
        (not (contains legs ("let " ^ name))))
    [ "compile_legs_with"; "compile_legs "; "compile_redeemer_with";
      "compile_redeemer "; "compile_datum_deadline_with";
      "compile_datum_deadline "; "compile_datum_bound_with";
      "compile_datum_bound "; "compile_mint_with"; "compile_mint ";
      "compile_count_with"; "compile_count ";
      "compile_signer_count_ge_with"; "compile_signer_count_ge ";
      "route_narrowing_source"; "route_record_source"; "retirement_enabled";
      "Datum_binds" ];
  (* ... while the classifier, the single [ci_equal] home and the shared
     backend counter (used by the other languages, not AdaBasic) remain.
     Lane 99 r22 (B1): the FC03 unique-count lowering is deleted with the
     retired Surface Legacy_program arm — its only src caller was the
     deleted [Surface.compile_cardano_policy_with]. *)
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "%s: %s stays (classifier use)" legs name)
        (contains legs ("let " ^ name)))
    [ "parse_legs_lines" ];
  (* ... and the detectors moved verbatim into the facade. *)
  List.iter
    (fun name ->
      assert_bool
        (Printf.sprintf "%s: %s moved into the facade" facade name)
        (contains facade ("let " ^ name)))
    [ "is_narrowing_candidate"; "is_record_candidate" ];
  assert_equal ~msg:"ci_equal defined exactly once across the split" 1
    (definition_count legs "ci_equal" + definition_count facade "ci_equal");
  (* Size budgets: the scanner keeps the M31 budget; the facade owns the
     refusal shells now, so its budget covers the moved detectors. *)
  assert_bool
    (Printf.sprintf "%s: %d lines exceeds the 1400-line size budget" legs
       (line_count legs))
    (line_count legs <= 1400);
  assert_bool
    (Printf.sprintf "%s: %d lines exceeds the 200-line facade budget" facade
       (line_count facade))
    (line_count facade <= 200)

let suite =
  "adabasic-r19-deletion-census"
  >::: [
         "facade routes every sub-surface after the deletion"
         >:: test_facade_routes_every_sub_surface;
         "reg_R19_deletion_census" >:: reg_R19_deletion_census;
       ]

let () = run_test_tt_main suite
