(** Wave 4d-2 differential equivalence gate: legacy CPS vs opt-in
    [--backend=cardano-ir] lowering ([Cabol_cir]).

    Compile-level differential over every [.cabol] contract test and
    every CABOL corpus unit, parsed exactly as the CLI parses them
    (``-I copybooks`` relative to the project root; see [copy_dirs]):

    - programs the legacy pipeline rejects (validator / type checker /
      CPS transform) must NOT lower successfully through [Cabol_cir]
      (a CIR success there would be a silent divergence);
    - programs [Cabol_cir] cannot yet map must fail with the explicit
      located [CBL-CIR-FALLBACK] diagnostic ONLY (never a silent
      miscompile, never a bare internal error): a diagnostic list is a
      fallback iff it is nonempty, every code is [fallback_code], and
      no message wraps an internal validation failure. Anything else
      is a distinct [Cir_other_error] outcome and fails the sweep;
    - all legacy-accepted corpus units must now lower, including units
      with no runtime battery. The wider contract tests may still refuse
      unsupported constructs explicitly;
    - everything else must lower and pass [Cardano_ir.validate]
      (a lowered-but-invalid program fails the sweep);
    - a parse failure fails the sweep: with the CLI copybook path the
      swept trees parse, and a parse failure here is a harness or
      parser regression, not coverage;
    - an empty or missing sweep directory fails the sweep (a vacuous
      pass is not evidence).

    This gate is compile-level only. Runtime verdict equivalence of
    the two generated validators on real inputs (deployment params,
    pinned pluc, both optimization levels, recorded CABOL oracle) is
    gated executably by [scripts/test/test_cabol_cir_parity.py], which
    returns nonzero on any divergence. *)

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

(** Mirror the CLI invocation ``-I copybooks`` run from the project
    root (review #10: with [copy_dirs:\[\]] the two COPY-using contract
    files failed to parse and were silently counted, not compiled). *)
let copy_dirs = [ Filename.concat project_root "copybooks" ]

let list_cabol_files label dir =
  if not (Sys.file_exists dir) then
    assert_failure (Printf.sprintf "%s: directory missing: %s" label dir);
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
  let files = List.sort String.compare (walk [] dir) in
  assert_bool
    (Printf.sprintf "%s: sweep directory has no .cabol files: %s" label dir)
    (files <> []);
  files

type outcome =
  | Parse_failed of string
  | Cir_accepted_legacy_rejected of string
  | Both_reject of string
  | Cir_lowered_validated
  | Cir_fallback of string
  | Cir_other_error of string
  | Cir_lowered_invalid of string

(** A diagnostic list counts as an explicit fallback only structurally:
    nonempty, every code is the fallback code, and no message wraps an
    internal lowering-validation failure (the [Cabol_cir] wrapper text
    "lowered IR failed Cardano_ir validation (... CIR-E-...)"). *)
let is_explicit_fallback (diags : Cabol_backend.Diagnostic.t list) : bool =
  match diags with
  | [] -> false
  | _ ->
      List.for_all
        (fun (d : Cabol_backend.Diagnostic.t) ->
          String.equal d.code Cabol_cir.fallback_code
          && not
               (String.starts_with
                  ~prefix:"CBL-CIR-FALLBACK: lowered IR failed" d.message))
        diags

let diag_summary (diags : Cabol_backend.Diagnostic.t list) : string =
  match diags with
  | [] -> "<no diagnostic>"
  | d :: _ ->
      Printf.sprintf "%s: %s" (d : Cabol_backend.Diagnostic.t).code
        (d : Cabol_backend.Diagnostic.t).message

(** Pure classification of a CIR result against the legacy verdict.
    Kept separate from IO so the negative cases are unit-testable
    without a corpus (see [test_classification]). *)
let classify_cir legacy_rejected cir =
  match cir with
  | Ok () -> (
      match legacy_rejected with
      | Some why ->
          Cir_accepted_legacy_rejected
            ("CIR accepted but legacy rejected: " ^ why)
      | None -> Cir_lowered_validated)
  | Error diags ->
      if is_explicit_fallback diags then
        (match legacy_rejected with
         | Some _ -> Both_reject (diag_summary diags)
         | None -> Cir_fallback (diag_summary diags))
      else
        (match legacy_rejected with
         | Some _ -> Both_reject ("non-fallback CIR error: " ^ diag_summary diags)
         | None ->
             Cir_other_error
               (Printf.sprintf "non-fallback CIR error: %s" (diag_summary diags)))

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
  match Cabol_parser.Parse.parse_file ~copy_dirs file with
  | Error _ -> Parse_failed "parse failed (see CLI with -I copybooks)"
  | Ok prog -> (
      let legacy = legacy_rejects prog in
      match Cabol_cir.lower_program ~source_path:file prog with
      | Ok ir -> (
          match Cabol_backend.Cardano_ir.validate ir with
          | Ok () -> classify_cir legacy (Ok ())
          | Error diags ->
              Cir_lowered_invalid
                (Printf.sprintf "lowered IR failed validation: %s"
                   (diag_summary diags)))
      | Error diags -> classify_cir legacy (Error diags))

let sweep ?(require_lowered = false) label files : unit =
  let counts = ref (0, 0, 0, 0, 0, 0, 0) in
  let bad = ref [] in
  let fallback_index = ref [] in
  let both_reject_index = ref [] in
  List.iter
    (fun file ->
      let ( n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
            n_invalid ) =
        !counts
      in
      let bad_outcome why =
        counts :=
          (match why with
           | Parse_failed _ ->
               (n_parse + 1, n_accepted, n_both_rej, n_lowered, n_fallback,
                n_other, n_invalid)
           | Cir_accepted_legacy_rejected _ ->
               (n_parse, n_accepted + 1, n_both_rej, n_lowered, n_fallback,
                n_other, n_invalid)
           | Cir_other_error _ ->
               (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback,
                n_other + 1, n_invalid)
           | Cir_lowered_invalid _ ->
               (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
                n_invalid + 1)
           | _ -> assert false);
        bad := (file, why) :: !bad
      in
      match classify file with
      | Parse_failed _ | Cir_accepted_legacy_rejected _ | Cir_other_error _
      | Cir_lowered_invalid _ as o -> bad_outcome o
      | Both_reject cause ->
          counts :=
            (n_parse, n_accepted, n_both_rej + 1, n_lowered, n_fallback, n_other,
             n_invalid);
          both_reject_index := (file, cause) :: !both_reject_index
      | Cir_lowered_validated ->
          counts :=
            (n_parse, n_accepted, n_both_rej, n_lowered + 1, n_fallback, n_other,
             n_invalid)
      | Cir_fallback cause ->
          counts :=
            (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback + 1, n_other,
             n_invalid);
          fallback_index := (file, cause) :: !fallback_index)
    files;
  let ( n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
        n_invalid ) =
    !counts
  in
  let total = List.length files in
  (* Coverage accounting is structural: every swept file lands in
     exactly one category. *)
  assert_equal ~msg:(label ^ ": category counts must sum to the sweep total")
    total
    (n_parse + n_accepted + n_both_rej + n_lowered + n_fallback + n_other
     + n_invalid);
  Printf.eprintf
    "[cabol-cir-diff] %s: total=%d parse-failed=%d cir-accepted-legacy-\
     rejected=%d both-reject=%d cir-lowered-validated=%d cir-fallback=%d \
     cir-other-error=%d cir-lowered-invalid=%d\n%!"
    label total n_parse n_accepted n_both_rej n_lowered n_fallback n_other
    n_invalid;
  List.iter
    (fun (f, c) -> Printf.eprintf "[cabol-cir-diff] FALLBACK %s :: %s\n%!" f c)
    (List.rev !fallback_index);
  List.iter
    (fun (f, c) -> Printf.eprintf "[cabol-cir-diff] BOTH-REJECT %s :: %s\n%!" f c)
    (List.rev !both_reject_index);
  let bad_msgs =
    List.map
      (fun (f, o) ->
        let why =
          match o with
          | Parse_failed w -> w
          | Cir_accepted_legacy_rejected w -> w
          | Cir_other_error w -> w
          | Cir_lowered_invalid w -> w
          | _ -> "internal: non-bad outcome in bad list"
        in
        f ^ " :: " ^ why)
      (List.rev !bad)
  in
  assert_equal
    ~msg:
      (Printf.sprintf
         "%s: divergent outcomes (parse failure, CIR accepted a \
          legacy-rejected program, non-fallback CIR error, or invalid \
          lowered IR):\n%s"
         label (String.concat "\n" bad_msgs))
    [] bad_msgs;
  if require_lowered then begin
    assert_equal ~msg:(label ^ ": fallback on legacy-accepted corpus source")
      ~printer:string_of_int 0 n_fallback;
    assert_bool (Printf.sprintf "%s: only %d corpus sources found" label total)
      (total >= 155);
    assert_equal ~msg:(label ^ ": every corpus source must lower and validate")
      ~printer:string_of_int total n_lowered
  end

let test_bench_lower _ctx =
  let label = "comparison/v3-bench/contracts/cabol" in
  let bench_dir = Filename.concat project_root label in
  let files = list_cabol_files label bench_dir in
  assert_equal ~msg:"bench workload count" 4 (List.length files);
  List.iter
    (fun file ->
      match Cabol_parser.Parse.parse_file ~copy_dirs file with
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
  let label = "test/contracts" in
  let dir = Filename.concat project_root label in
  sweep label (list_cabol_files label dir)

let test_corpus_sweep _ctx =
  let label = "corpus-idiomatic" in
  let dir =
    Filename.concat project_root "examples/corpus-idiomatic/cardano-2026-08-29"
  in
  sweep ~require_lowered:true label (list_cabol_files label dir)

(** Negative self-tests: the classification must not silently absorb a
    non-fallback CIR error as a fallback (review #10), an empty
    diagnostic list is not a fallback, and a legacy-accepted program
    that CIR lowers while legacy rejects is a hard divergence. *)
let mk_diag code message : Cabol_backend.Diagnostic.t =
  Cabol_backend.Diagnostic.error ~code ~message ()

let test_classification _ctx =
  let fb =
    mk_diag Cabol_cir.fallback_code
      "CBL-CIR-FALLBACK: ASSERT statement (construct not yet lowered)"
  in
  let type_err = mk_diag "CIR-E-TYPE" "let 'x' declares a different type" in
  let wrapped =
    mk_diag Cabol_cir.fallback_code
      "CBL-CIR-FALLBACK: lowered IR failed Cardano_ir validation \
       (f.cabol:1:1: CIR-E-TYPE: mismatch) (construct not yet lowered)"
  in
  (* Explicit fallback on a legacy-accepted program stays a fallback. *)
  assert_bool "explicit fallback must classify as fallback"
    (match classify_cir None (Error [ fb ]) with
     | Cir_fallback _ -> true
     | _ -> false);
  (* A non-fallback error must NOT be counted as a fallback. *)
  assert_bool "CIR-E-TYPE must not classify as fallback"
    (match classify_cir None (Error [ type_err ]) with
     | Cir_other_error _ -> true
     | _ -> false);
  (* A fallback-wrapped internal validation failure is not a fallback. *)
  assert_bool "wrapped validation failure must not classify as fallback"
    (match classify_cir None (Error [ wrapped ]) with
     | Cir_other_error _ -> true
     | _ -> false);
  (* Mixed lists are not fallbacks. *)
  assert_bool "mixed fallback+type diagnostics must not classify as fallback"
    (match classify_cir None (Error [ fb; type_err ]) with
     | Cir_other_error _ -> true
     | _ -> false);
  (* Empty diagnostics are not a fallback. *)
  assert_bool "empty diagnostics must not classify as fallback"
    (match classify_cir None (Error []) with
     | Cir_other_error _ -> true
     | _ -> false);
  (* CIR success where legacy rejects is the hard divergence. *)
  assert_bool "CIR accepted legacy-rejected must be a divergence"
    (match classify_cir (Some "validator") (Ok ()) with
     | Cir_accepted_legacy_rejected _ -> true
     | _ -> false);
  (* Both reject: agreement, recorded distinctly from fallback. *)
  assert_bool "both-reject must be its own outcome"
    (match classify_cir (Some "validator") (Error [ type_err ]) with
     | Both_reject _ -> true
     | _ -> false)

let suite =
  "CABOL-CIR differential equivalence"
  >::: [
         "classification rejects silent fallback absorption"
         >:: test_classification;
         "v3-bench workloads lower and validate" >:: test_bench_lower;
         "contract tests differential sweep" >:: test_contracts_sweep;
         "corpus units differential sweep" >:: test_corpus_sweep;
       ]

let () = run_test_tt_main suite
