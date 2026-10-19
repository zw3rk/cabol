(* PV11 F2: Bool case cardinality against the real pluc.

   The reference evaluator used to require exactly two branches for a
   Bool scrutinee, but pluc accepts [case False] with ONE branch
   (taking branch 0). The rule, probed against pluc 0.2.0, is: [False]
   with 1 or 2 branches takes branch 0; [True] needs 2 branches and
   takes branch 1; 0 or more than 2 branches fail for either value.

   This suite runs all eight (Bool value x branch count) combinations
   through [Pluc_process.run_contained] and checks values agree with
   the reference rule; for the three successful shapes it also checks
   pluc's own CPU/memory agree, so the newly accepted [False]/1-branch
   shape costs exactly what the 2-branch shapes cost.
   Skipped when pluc is not on PATH. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* [(lam ignored (case (con bool b) [10; 20; ...]))], printed with the
   production pretty-printer (the same bytes pluc parses elsewhere). *)
let program_text b n =
  let branches =
    List.init n (fun i -> U.Constant (U.Integer (Z.of_int ((i + 1) * 10))))
  in
  let term =
    U.Lambda (U.Name ("ignored", 0), U.Case (U.Constant (U.Bool b), branches))
  in
  Format.asprintf "%a@."
    Cabol_uplc.Uplc_pp.pp_program
    (U.mk_program ~version:(1, 1, 0) term)

type pluc_outcome =
  | Success of string * int * int
      (** trimmed result line, cpu, memory *)
  | Failure

(* Run one combination through the real pluc with [--costs-stdout]. *)
let evaluate ~label b n =
  let arg = Pluc.data_constant (U.I Z.zero) in
  match
    Pluc.with_temp_files ~prefix:"pluc_case_arity_" (fun input _output ->
        match Pluc.try_write_text input (program_text b n) with
        | Error message -> Error message
        | Ok () ->
            let argv =
              Array.of_list
                ("pluc" :: Pluc.argv_costs_stdout ~arg ~input)
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> (
      match result.Pluc.status with
      | Pluc.Exited 0 -> (
          let lines =
            String.split_on_char '\n'
              (String.trim (Bytes.to_string result.Pluc.stdout))
          in
          match lines with
          | value :: costs :: _ -> (
              try
                Scanf.sscanf costs "({cpu: %d | mem: %d})" (fun cpu mem ->
                    Success (value, cpu, mem))
              with _ ->
                assert_failure
                  (label ^ ": cannot parse pluc costs line: " ^ costs))
          | _ ->
              assert_failure (label ^ ": unexpected pluc stdout shape"))
      | Pluc.Exited _ -> Failure
      | Pluc.Signaled signal ->
          assert_failure (Printf.sprintf "%s: pluc signaled %d" label signal))

let integer_result n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

let label b n = Printf.sprintf "case %b with %d branch(es)" b n

(* (value, branch count, expected integer result or None for failure). *)
let combinations =
  [
    (false, 0, None);
    (false, 1, Some 10);
    (false, 2, Some 10);
    (false, 3, None);
    (true, 0, None);
    (true, 1, None);
    (true, 2, Some 20);
    (true, 3, None);
  ]

let test_values_agree_with_reference_rule _ctx =
  if pluc_on_path () then
    List.iter
      (fun (b, n, expected) ->
        match (evaluate ~label:(label b n) b n, expected) with
        | Success (got, _, _), Some want ->
            assert_equal ~msg:(label b n ^ ": pluc value")
              ~printer:(fun s -> s)
              (integer_result want) got
        | Failure, None -> ()
        | Success (got, _, _), None ->
            assert_failure
              (label b n ^ ": pluc must fail; got " ^ got)
        | Failure, Some want ->
            assert_failure
              (label b n
              ^ Printf.sprintf ": pluc must succeed with %d" want))
      combinations
  else skip_if true "pluc not on PATH"

let test_successful_shapes_cost_the_same _ctx =
  if pluc_on_path () then (
    let costs =
      List.filter_map
        (fun (b, n, expected) ->
          match (evaluate ~label:(label b n) b n, expected) with
          | Success (_, cpu, mem), Some _ -> Some ((b, n), (cpu, mem))
          | Failure, None -> None
          | Success (got, _, _), None ->
              assert_failure (label b n ^ ": pluc must fail; got " ^ got)
          | Failure, Some want ->
              assert_failure
                (label b n
                ^ Printf.sprintf ": pluc must succeed with %d" want))
        combinations
    in
    match costs with
    | [ (_, reference); _; _ ] ->
        List.iter
          (fun ((b, n), (cpu, mem)) ->
            assert_equal ~msg:(label b n ^ ": cpu equals reference shape")
              (fst reference) cpu;
            assert_equal ~msg:(label b n ^ ": memory equals reference shape")
              (snd reference) mem)
          costs
    | _ ->
        assert_failure
          (Printf.sprintf "expected exactly 3 successful shapes, got %d"
             (List.length costs)))
  else skip_if true "pluc not on PATH"

let suite =
  "pluc Bool case arity (F2 cross-check)" >::: [
    "both Bool values with 0, 1, 2, 3 branches agree on values"
    >:: test_values_agree_with_reference_rule;
    "the three successful shapes cost the same in pluc"
    >:: test_successful_shapes_cost_the_same;
  ]

let () = run_test_tt_main suite
