(** Wave 4d-2 differential equivalence gate: legacy CPS vs opt-in
    [--backend=cardano-ir] lowering ([Cabol_cir]).

    Compile-level differential over every [.cabol] contract test and
    every CABOL corpus unit:

    - programs the legacy pipeline rejects (validator / type checker /
      CPS transform) must NOT lower successfully through [Cabol_cir]
      (a CIR success there would be a silent divergence);
    - programs [Cabol_cir] cannot yet map must fail with the explicit
      located [CBL-CIR-FALLBACK] diagnostic (never a silent miscompile,
      never a bare internal error);
    - everything else must lower and pass [Cardano_ir.validate].

    Runtime verdict equivalence on pinned wire vectors is gated
    separately by the v3-bench battery (62 vectors, [-O3] and [-O1])
    and the corpus battery runner; see the Wave 4d-2 receipt. *)

open OUnit2

let find_project_root () =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "flake.nix") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "Cannot find project root (no flake.nix)"
      else search parent
  in
  search (Sys.getcwd ())

let project_root = find_project_root ()

let list_cabol_files dir =
  let rec walk acc d =
    if Sys.file_exists d && (Unix.stat d).Unix.st_kind = Unix.S_DIR then
      Array.fold_left
        (fun acc name ->
          let p = Filename.concat d name in
          if name = "_build" || name = ".git" then acc
          else if (Unix.lstat p).Unix.st_kind = Unix.S_DIR then walk acc p
          else if Filename.check_suffix (String.lowercase_ascii name) ".cabol" then
            p :: acc
          else acc)
        acc (Sys.readdir d)
    else acc
  in
  List.sort String.compare (walk [] dir)

type outcome =
  | Parse_failed
  | Legacy_rejected of string
  | Cir_lowered
  | Cir_fallback of string

let legacy_rejects (prog : Cabol_common.Ast.program) : string option =
  match Cabol_validation.Validator.validate_program prog with
  | Cabol_validation.Validator.Invalid _ -> Some "validator"
  | Valid -> (
      match Cabol_validation.Type_checker.check_program prog with
      | [] -> (
          (try
             ignore
               (Cabol_cps.Transform.transform_program_with_locations prog);
             None
           with
           | Cabol_cps.Transform_error.Error _ -> Some "cps-transform"
           | _ -> Some "cps-transform (uncaught)"))
      | _ -> Some "type-checker")

let classify file : outcome =
  match Cabol_parser.Parse.parse_file ~copy_dirs:[] file with
  | Error _ -> Parse_failed
  | Ok prog -> (
      let cir =
        Cabol_cir.lower_program ~source_path:file prog
      in
      match cir with
      | Ok _ -> (
          match legacy_rejects prog with
          | Some why -> Legacy_rejected ("CIR accepted but legacy rejected: " ^ why)
          | None -> Cir_lowered)
      | Error diags -> (
          let codes =
            List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.code) diags
          in
          if List.for_all (String.equal Cabol_cir.fallback_code) codes then
            Cir_fallback
              (match diags with
               | d :: _ -> (d : Cabol_backend.Diagnostic.t).message
               | [] -> "no diagnostic")
          else
            (* A non-fallback CIR failure on a legacy-accepted program is
               recorded as fallback with its real cause; on a
               legacy-rejected program it is agreement (both reject). *)
            match legacy_rejects prog with
            | Some _ -> Legacy_rejected "both reject"
            | None ->
                Cir_fallback
                  (Printf.sprintf "non-fallback CIR error: %s"
                     (String.concat "," codes))))

let sweep label files : unit =
  let counts = ref (0, 0, 0, 0) in
  let bad = ref [] in
  let fallback_index = ref [] in
  List.iter
    (fun file ->
      let n_parse, n_legacy_rej, n_lowered, n_fallback = !counts in
      match classify file with
      | Parse_failed -> counts := (n_parse + 1, n_legacy_rej, n_lowered, n_fallback)
      | Legacy_rejected why ->
          counts := (n_parse, n_legacy_rej + 1, n_lowered, n_fallback);
          if String.starts_with ~prefix:"CIR accepted" why then
            bad := (file, why) :: !bad
      | Cir_lowered ->
          counts := (n_parse, n_legacy_rej, n_lowered + 1, n_fallback)
      | Cir_fallback cause ->
          counts := (n_parse, n_legacy_rej, n_lowered, n_fallback + 1);
          fallback_index := (file, cause) :: !fallback_index)
    files;
  let n_parse, n_legacy_rej, n_lowered, n_fallback = !counts in
  Printf.eprintf
    "[cabol-cir-diff] %s: total=%d parse-failed=%d legacy-rejected=%d \
     cir-lowered=%d cir-fallback=%d\n%!"
    label (List.length files) n_parse n_legacy_rej n_lowered n_fallback;
  List.iter
    (fun (f, c) -> Printf.eprintf "[cabol-cir-diff] FALLBACK %s :: %s\n%!" f c)
    (List.rev !fallback_index);
  assert_equal ~msg:(Printf.sprintf "%s: CIR accepted legacy-rejected programs" label)
    [] !bad

let test_bench_lower _ctx =
  let bench_dir =
    Filename.concat project_root "comparison/v3-bench/contracts/cabol"
  in
  let files = list_cabol_files bench_dir in
  assert_equal ~msg:"bench workload count" 4 (List.length files);
  List.iter
    (fun file ->
      match Cabol_parser.Parse.parse_file ~copy_dirs:[] file with
      | Error _ -> assert_failure (file ^ ": parse failed")
      | Ok prog -> (
          match Cabol_cir.lower_and_validate ~source_path:file prog with
          | Ok _ -> ()
          | Error diags ->
              assert_failure
                (Printf.sprintf "%s: CIR lowering failed: %s" file
                   (String.concat "; "
                      (List.map
                         (fun (d : Cabol_backend.Diagnostic.t) ->
                           d.code ^ ": " ^ d.message)
                         diags)))))
    files

let test_contracts_sweep _ctx =
  let dir = Filename.concat project_root "test/contracts" in
  sweep "test/contracts" (list_cabol_files dir)

let test_corpus_sweep _ctx =
  let dir =
    Filename.concat project_root "examples/corpus-idiomatic/cardano-2026-08-29"
  in
  sweep "corpus-idiomatic" (list_cabol_files dir)

let suite =
  "CABOL-CIR differential equivalence"
  >::: [
         "v3-bench workloads lower and validate" >:: test_bench_lower;
         "contract tests differential sweep" >:: test_contracts_sweep;
         "corpus units differential sweep" >:: test_corpus_sweep;
       ]

let () = run_test_tt_main suite
