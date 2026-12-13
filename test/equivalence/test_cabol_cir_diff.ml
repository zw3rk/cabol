(** Wave 4d-2 differential equivalence gate: legacy CPS vs
    [--backend=cardano-ir] lowering ([Cabol_cir]), after retirement of
    the in-process legacy CPS lowering path.

    No legacy compiler is linked into this test any more. Compile-level
    differential over every [.cabol] contract test and every CABOL
    corpus unit, parsed exactly as the CLI parses them
    (``-I copybooks`` relative to the project root; see [copy_dirs]):

    - Normal [dune runtest] (the default): [CABOL_LEGACY_CLI] is unset,
      so NO legacy comparison runs and none is claimed (the sweep logs
      this explicitly). The sweep is strict CIR-only: every source must
      parse, lower through [Cabol_cir], and pass
      [Cardano_ir.validate]. A parse failure, a [CBL-CIR-FALLBACK]
      diagnostic, any other lowering error, or invalid lowered IR
      fails the sweep. A fallback is never silently absorbed: a
      diagnostic list is a fallback iff it is nonempty, every code is
      [fallback_code], and no message wraps an internal validation
      failure; anything else is a distinct [Cir_other_error].
    - Full gate (opt-in): when [CABOL_LEGACY_CLI] names an archived
      legacy executable, each source is ALSO compiled through that
      independent reference executable
      (``compile -I copybooks --backend=legacy-cps``), and the
      accept/reject verdicts are compared: a program the archived
      legacy CLI rejects must NOT lower successfully through
      [Cabol_cir] (a CIR success there would be a silent divergence),
      and a legacy run that times out or exits 0 without output is a
      distinct failure, never a verdict. An explicitly named but
      missing/non-executable [CABOL_LEGACY_CLI] is a hard failure,
      never a silent fall-back to the CIR-only sweep. The legacy side
      is deliberately NOT run in the normal OUnit sweep: 155+ corpus
      backend compilations through a subprocess are the full CLI
      gate's job, not every [dune runtest].
    - every source in the contract and corpus trees must lower and
      validate in either mode (coverage counts are asserted:
      category counts sum to the sweep total and totals must meet
      the historical minima);
    - an empty or missing sweep directory fails the sweep (a vacuous
      pass is not evidence).

    Real legacy compatibility on the full gate is checked executably
    by [scripts/test/test_cabol_cir_parity.py --section contracts]
    and [--section corpus] with [--legacy-cabol "$CABOL_LEGACY_CLI"]
    against the current CLI: compile classification on contracts and
    runtime verdict equivalence (deployment params, pinned pluc,
    optimization levels, recorded CABOL oracle) on corpus/bench. It
    returns nonzero on any divergence. This OUnit gate is
    compile-level only and never executes generated UPLC. *)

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
  | Legacy_failed of string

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

(** Independent legacy reference verdict, obtained ONLY from the
    archived executable named by [CABOL_LEGACY_CLI] (full gate). It is
    never synthesised in-process: with the variable unset there is no
    legacy verdict at all, and [classify] passes [None] legacy to
    [classify_cir] explicitly. *)
type legacy_verdict =
  | Legacy_accepted
  | Legacy_rejected
  | Legacy_run_failed

(** Pure mapping of one external legacy compile run to a verdict.
    A timeout is never a rejection, and exit 0 without an output file
    is never an acceptance. *)
let legacy_verdict_of_run ~timed_out rc has_output : legacy_verdict =
  if timed_out then Legacy_run_failed
  else if rc <> 0 then Legacy_rejected
  else if has_output then Legacy_accepted
  else Legacy_run_failed

(** Resolve [CABOL_LEGACY_CLI]. Unset (normal [dune runtest]) means
    strict CIR-only: no legacy run, no legacy claim. Explicitly named
    but empty, missing, or non-executable is a hard failure: an
    explicitly supplied reference archive must never silently degrade
    into a sweep that looks differential but is not. *)
let resolve_legacy_cli () : string option =
  match Sys.getenv_opt "CABOL_LEGACY_CLI" with
  | None -> None
  | Some "" ->
      assert_failure
        "CABOL_LEGACY_CLI is empty: unset it for the strict CIR-only \
         sweep or name the archived legacy executable"
  | Some path ->
      if not (Sys.file_exists path) then
        assert_failure
          (Printf.sprintf
             "CABOL_LEGACY_CLI not found: %s (explicitly named archive \
              must exist; refusing to fall back to a CIR-only sweep \
              that silently drops the legacy comparison)"
             path);
      (try Unix.access path [ Unix.X_OK ]
       with Unix.Unix_error _ ->
         assert_failure
           (Printf.sprintf "CABOL_LEGACY_CLI not executable: %s" path));
      Some path

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let legacy_compile_timeout_s = 600.0

(** Compile [file] through the archived legacy executable, mirroring
    the parity gate's legacy route:
    ``compile -I copybooks --backend=legacy-cps <file> -o <tmp>``.
    Returns the external verdict plus a short reason string. Runs
    only on the opt-in full gate (see [resolve_legacy_cli]). *)
let legacy_verdict exe file : legacy_verdict * string =
  let uplc, out_chan =
    Filename.open_temp_file "cabol-cir-diff-legacy-" ".uplc"
  in
  close_out out_chan;
  let argv =
    Array.of_list
      [
        exe;
        "compile";
        "-I";
        List.hd copy_dirs;
        "--backend=legacy-cps";
        file;
        "-o";
        uplc;
      ]
  in
  let null_fd = Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o600 in
  let pid = Unix.create_process exe argv Unix.stdin null_fd null_fd in
  Unix.close null_fd;
  let deadline = Unix.time () +. legacy_compile_timeout_s in
  let rec wait_loop () =
    match Unix.waitpid [ Unix.WNOHANG ] pid with
    | 0, _ ->
        if Unix.time () > deadline then begin
          Unix.kill pid Sys.sigkill;
          ignore (Unix.waitpid [] pid);
          (true, -1)
        end
        else begin
          ignore (Unix.sleepf 0.1);
          wait_loop ()
        end
    | _, status -> (false, status_code status)
  in
  let timed_out, rc = wait_loop () in
  let has_output =
    try (Unix.stat uplc).Unix.st_size > 0 with Sys_error _ -> false
  in
  (try Sys.remove uplc with Sys_error _ -> ());
  let verdict = legacy_verdict_of_run ~timed_out rc has_output in
  let why =
    match verdict with
    | Legacy_accepted -> "legacy-cli accepted"
    | Legacy_rejected ->
        Printf.sprintf "legacy-cli rejected (exit %d)" rc
    | Legacy_run_failed ->
        if timed_out then
          Printf.sprintf "legacy-cli timed out after %.0fs"
            legacy_compile_timeout_s
        else "legacy-cli exit 0 without output"
  in
  (verdict, why)

(* Report the external process separately from the in-process checks.
   A stalled archive should be visible even if the suite times out. *)
let timed file phase f =
  if not (Cabol_common.Phase_timings.enabled ()) then f ()
  else
    let start = Unix.gettimeofday () in
    let name = Filename.basename file in
    Printf.eprintf "[cabol-cir-diff] start %s %s\n%!" phase name;
    Fun.protect f ~finally:(fun () ->
      Printf.eprintf "[cabol-cir-diff] elapsed %s %.4f %s\n%!" phase
        (Unix.gettimeofday () -. start) name)

(* Only the archived compiler processes overlap. Keep all parser and
   compiler state in the OUnit thread and report results in source order.
   Each worker owns its temporary file and reaps its own child. *)
let archive_verdicts legacy_cli files =
  match legacy_cli with
  | None -> List.map (fun file -> (file, None)) files
  | Some exe ->
      let jobs =
        match Sys.getenv_opt "CABOL_CIR_ARCHIVE_JOBS" with
        | None -> 1
        | Some s -> (
            match int_of_string_opt s with
            | Some n when n >= 1 && n <= 8 -> n
            | _ -> assert_failure "CABOL_CIR_ARCHIVE_JOBS must be in 1..8")
      in
      (* Start large inputs early to avoid leaving the slowest archive
         processes until all other workers have run out of work. *)
      let queue =
        files
        |> List.mapi (fun i path -> ((Unix.stat path).st_size, i, path))
        |> List.stable_sort (fun (a, _, _) (b, _, _) -> Int.compare b a)
        |> Array.of_list
      in
      let results = Array.make (Array.length queue) None in
      let next = Atomic.make 0 in
      let rec worker () =
        let slot = Atomic.fetch_and_add next 1 in
        if slot < Array.length queue then begin
          let _, i, file = queue.(slot) in
          results.(i) <- Some
            (try timed file "archive" (fun () -> legacy_verdict exe file)
             with exn -> (Legacy_run_failed, Printexc.to_string exn));
          worker ()
        end
      in
      let extra = max 0 (min jobs (Array.length queue) - 1) in
      let pool = List.init extra (fun _ -> Thread.create worker ()) in
      worker ();
      List.iter Thread.join pool;
      List.mapi (fun i file ->
        match results.(i) with
        | None -> assert_failure ("missing archived compiler verdict for " ^ file)
        | Some _ as verdict -> (file, verdict)) files

let classify ~legacy file : outcome =
  match timed file "parse" (fun () -> Cabol_parser.Parse.parse_file ~copy_dirs file) with
  | Error _ -> Parse_failed "parse failed (see CLI with -I copybooks)"
  | Ok prog -> (
      match legacy with
      | Some (Legacy_run_failed, why) -> Legacy_failed why
      | _ -> (
          let legacy_rejected =
            match legacy with
            | Some (Legacy_rejected, why) -> Some why
            | _ -> None
          in
          match timed file "lower" (fun () -> Cabol_cir.lower_program ~source_path:file prog) with
          | Ok ir -> (
              match timed file "validate" (fun () -> Cabol_backend.Cardano_ir.validate ir) with
              | Ok () -> classify_cir legacy_rejected (Ok ())
              | Error diags ->
                  Cir_lowered_invalid
                    (Printf.sprintf "lowered IR failed validation: %s"
                       (diag_summary diags)))
          | Error diags -> classify_cir legacy_rejected (Error diags)))

let sweep ~min_sources label files : unit =
  let legacy_cli = resolve_legacy_cli () in
  Printf.eprintf "[cabol-cir-diff] %s: %s\n%!" label
    (match legacy_cli with
     | Some exe ->
         Printf.sprintf
           "legacy-comparison=run via CABOL_LEGACY_CLI=%s (archived \
            executable, --backend=legacy-cps per source)"
           exe
     | None ->
         "legacy-comparison=not-run (CABOL_LEGACY_CLI unset): strict \
          CIR-only sweep, every source must lower and validate; no \
          legacy comparison is claimed here - real legacy \
          compatibility is gated on the full gate by \
          scripts/test/test_cabol_cir_parity.py --section contracts \
          and --section corpus with --legacy-cabol <archived exe>");
  let counts = ref (0, 0, 0, 0, 0, 0, 0, 0) in
  let bad = ref [] in
  let fallback_index = ref [] in
  let both_reject_index = ref [] in
  List.iter
    (fun (file, legacy) ->
      let ( n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
            n_invalid, n_legacy_failed ) =
        !counts
      in
      let bad_outcome why =
        counts :=
          (match why with
           | Parse_failed _ ->
               (n_parse + 1, n_accepted, n_both_rej, n_lowered, n_fallback,
                n_other, n_invalid, n_legacy_failed)
           | Cir_accepted_legacy_rejected _ ->
               (n_parse, n_accepted + 1, n_both_rej, n_lowered, n_fallback,
                n_other, n_invalid, n_legacy_failed)
           | Cir_other_error _ ->
               (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback,
                n_other + 1, n_invalid, n_legacy_failed)
           | Cir_lowered_invalid _ ->
               (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
                n_invalid + 1, n_legacy_failed)
           | Legacy_failed _ ->
               (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
                n_invalid, n_legacy_failed + 1)
           | _ -> assert false);
        bad := (file, why) :: !bad
      in
      match classify ~legacy file with
      | Parse_failed _ | Cir_accepted_legacy_rejected _ | Cir_other_error _
      | Cir_lowered_invalid _ | Legacy_failed _ as o -> bad_outcome o
      | Both_reject cause ->
          counts :=
            (n_parse, n_accepted, n_both_rej + 1, n_lowered, n_fallback, n_other,
             n_invalid, n_legacy_failed);
          both_reject_index := (file, cause) :: !both_reject_index
      | Cir_lowered_validated ->
          counts :=
            (n_parse, n_accepted, n_both_rej, n_lowered + 1, n_fallback, n_other,
             n_invalid, n_legacy_failed)
      | Cir_fallback cause ->
          counts :=
            (n_parse, n_accepted, n_both_rej, n_lowered, n_fallback + 1, n_other,
             n_invalid, n_legacy_failed);
          fallback_index := (file, cause) :: !fallback_index)
    (archive_verdicts legacy_cli files);
  let ( n_parse, n_accepted, n_both_rej, n_lowered, n_fallback, n_other,
        n_invalid, n_legacy_failed ) =
    !counts
  in
  let total = List.length files in
  (* Coverage accounting is structural: every swept file lands in
     exactly one category. *)
  assert_equal ~msg:(label ^ ": category counts must sum to the sweep total")
    total
    (n_parse + n_accepted + n_both_rej + n_lowered + n_fallback + n_other
     + n_invalid + n_legacy_failed);
  Printf.eprintf
    "[cabol-cir-diff] %s: total=%d parse-failed=%d cir-accepted-legacy-\
     rejected=%d both-reject=%d cir-lowered-validated=%d cir-fallback=%d \
     cir-other-error=%d cir-lowered-invalid=%d legacy-cli-failed=%d\n%!"
    label total n_parse n_accepted n_both_rej n_lowered n_fallback n_other
    n_invalid n_legacy_failed;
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
          | Legacy_failed w -> w
          | _ -> "internal: non-bad outcome in bad list"
        in
        f ^ " :: " ^ why)
      (List.rev !bad)
  in
  assert_equal
    ~msg:
      (Printf.sprintf
         "%s: divergent outcomes (parse failure, CIR accepted a \
          legacy-rejected program, non-fallback CIR error, invalid \
          lowered IR, or archived legacy CLI run failure):\n%s"
         label (String.concat "\n" bad_msgs))
    [] bad_msgs;
  assert_equal ~msg:(label ^ ": unexpected fallback (every source must lower)")
    ~printer:string_of_int 0 n_fallback;
  assert_bool (Printf.sprintf "%s: only %d sources found" label total)
    (total >= min_sources);
  assert_equal ~msg:(label ^ ": every source must lower and validate")
    ~printer:string_of_int total n_lowered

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
  sweep ~min_sources:356 label (list_cabol_files label dir)

let test_corpus_sweep _ctx =
  let label = "corpus-idiomatic" in
  let dir =
    Filename.concat project_root "examples/corpus-idiomatic/cardano-2026-08-29"
  in
  sweep ~min_sources:155 label (list_cabol_files label dir)

(** Negative self-tests: the classification must not silently absorb a
    non-fallback CIR error as a fallback (review #10), an empty
    diagnostic list is not a fallback, a legacy-accepted program that
    CIR lowers while legacy rejects is a hard divergence, and the
    archived-legacy-CLI verdict mapping must never turn a timeout or
    an output-less exit 0 into an accept/reject verdict. *)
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
    (match classify_cir (Some "legacy-cli rejected") (Ok ()) with
     | Cir_accepted_legacy_rejected _ -> true
     | _ -> false);
  (* Both reject: agreement, recorded distinctly from fallback. *)
  assert_bool "both-reject must be its own outcome"
    (match classify_cir (Some "legacy-cli rejected") (Error [ type_err ]) with
     | Both_reject _ -> true
     | _ -> false);
  (* Archived legacy CLI verdicts: only exit 0 with real output is an
     acceptance, only a clean nonzero exit is a rejection; a timeout
     or an output-less exit 0 is a run failure, never a verdict. *)
  assert_bool "legacy exit 0 with output must be accepted"
    (legacy_verdict_of_run ~timed_out:false 0 true = Legacy_accepted);
  assert_bool "legacy nonzero exit must be rejected"
    (legacy_verdict_of_run ~timed_out:false 1 false = Legacy_rejected);
  assert_bool "legacy exit 0 without output must not be accepted"
    (legacy_verdict_of_run ~timed_out:false 0 false = Legacy_run_failed);
  assert_bool "legacy timeout must not be a rejection"
    (legacy_verdict_of_run ~timed_out:true 0 true = Legacy_run_failed);
  assert_bool "legacy timeout on nonzero exit must not be a rejection"
    (legacy_verdict_of_run ~timed_out:true 1 false = Legacy_run_failed)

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
