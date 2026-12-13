(** Shared resolution of pinned reference compilers for regression suites.

    Several tracked suites compare HEAD against a reference ("base")
    compiler built at a pinned old commit. Those exes used to live in a
    session scratch directory that the OS cleaner deletes; this module
    resolves them through a stable cache instead.

    Single source of truth: the [info_of_pin] table below lists every
    pinned commit as [(pin-name, env-override, commit)]. The
    [scripts/reference-exes.sh] builder parses exactly those table lines
    (keep the one-line [| Pin -> ("name", "ENV", "commit")] format
    stable); [make reference-exes] populates the cache.

    Resolution order for [resolve]:
    1. [$ENV], when set and non-empty: the named file is used as-is, so
       existing per-suite overrides keep working. When it names a
       missing file the suite FAILS with a message naming the variable
       and [`make reference-exes`].
    2. Otherwise the stable cache:
       [$CABOL_REF_DIR/<commit>/_build/default/src/cabol.exe],
       defaulting to [${XDG_CACHE_HOME:-$HOME/.cache}/cabol-ref].
    3. Otherwise the suite FAILS (never silently passes) with a message
       naming [`make reference-exes`]. *)

type pin =
  | Binder_scope
  | Cbl45_main
  | Lane37_f
  | L38_base
  | Cbl40_base3
  | Cbl40_base2
  | Cbl41_base3
  | Cbl41_l40
  | Cbl41b_base3
  | Cbl41b_r4
  | Cbl42_l41
  | Cbl44_main
  | Cbl59_main
  | Cbl62_matrix
  | Cbl62_table
  | Homonyms_main
  | Cbl77_base
  | Unknown_main

(* Pin provenance (review r1 N1): each entry cites the suite header line,
   review file:line, or commit message/message-identity that documents it.
   The builder (scripts/reference-exes.sh) parses the table lines below, so
   keep the one-line [| Pin -> ("name", "ENV", "commit")] format stable and
   put provenance on separate comment lines. *)
let info_of_pin = function
  (* reg_CBL37_binder_scope.ml:26 ("pinned commit 0a2b269ac"); was the
     round-1 hardcoded path. Commit: "cost: add the STRING/UNSTRING
     program to the cost corpus". *)
  | Binder_scope -> ("binder-scope", "CABOL_CBL37_BASE", "0a2b269ac")
  (* reg_CBL45_ws_value_init.ml:15-16 ("MAIN (CABOL_CBL45_MAIN, the
     pre-fix exe)"); = f38025d8b^, parent of "lane45: base D2/D3/A-width
     WORKING-STORAGE VALUE init (D1 parked)". *)
  | Cbl45_main -> ("cbl45-main", "CABOL_CBL45_MAIN", "3b46a4858")
  (* reg_CBL37_unknown_is_main.ml:529-531 ("Frozen lane-37 FINAL exe
     (lane 37 without lane 36, head 5a5cb013e)"). Commit: "lane37:
     round 16 K1 homonym-crossed group-leaf invariant cells". *)
  | Lane37_f -> ("lane37-f", "CABOL_LANE37_F", "5a5cb013e")
  (* reg_CBL38_r7_read_site.ml:48-50 ("the lane-36 final compiler").
     Commit: "lane36: r10 Q1 regression cells head-vs-L37F". *)
  | L38_base -> ("l38-base", "CABOL_L38_BASE", "88ab611f4")
  (* Lane-74 follow-up resolved: Cbl40_base3/base2 are used by
     reg_CBL40_duplicate_name_paths and Unknown_main by
     reg_CBL37_unknown_is_main (both fail closed via [resolve]). *)
  (* reg_CBL40_duplicate_name_paths.ml:51 ("BASE3 (lane-39 final)");
     lane-40 base per cabol-duplicate-name-paths/REVIEW.md:4
     (`git diff 6bc8f3e79..HEAD`, HEAD = lane-40 28097b952). Commit:
     "Merge family/cabol-ambiguous-names-20261030 (lane 39 r8)". *)
  | Cbl40_base3 -> ("cbl40-base3", "CABOL_CBL40_BASE3", "6bc8f3e79")
  (* reg_CBL40_duplicate_name_paths.ml:52 ("BASE2 (main before lane
     39)"). Commit: "Merge family/cabol-type-checks-2-20261027
     (lane 38)". *)
  | Cbl40_base2 -> ("cbl40-base2", "CABOL_CBL40_BASE2", "2eca8c67b")
  (* reg_CBL41_loop_boundaries.ml:15-16 ("BASE3 (CABOL_CBL41_BASE3, r13
     weight baseline)"). Commit: "Merge family/cabol-fieldwalk-share-
     20261027 (lane 35)"; same commit the matrix header (:6936-37)
     names as the main-before-lane-29 R13 base. *)
  | Cbl41_base3 -> ("cbl41-base3", "CABOL_CBL41_BASE3", "02e6dc552")
  (* reg_CBL41_loop_boundaries.ml:15-16 ("L40 (CABOL_CBL41_L40, lane-40
     base)"); cabol-loop-boundaries/REVIEW-R2.md:79 (item 4:
     "L40 = l40-28097b952"). Commit: "lane40: keep call-site locations
     around spliced paragraph markers". *)
  | Cbl41_l40 -> ("cbl41-l40", "CABOL_CBL41_L40", "28097b952")
  (* reg_CBL41b_branch_continuations.ml:18 ("BASE3 (CABOL_CBL41B_BASE3,
     lane-39 base)"); cabol-loop-boundaries/REVIEW.md:5 and
     REVIEW-R2.md:79 name BASE3 = l39-9f2f437af. Commit: "lane39: R7
     cells for r4 blockers H1-H4 in CBL-77 suite". *)
  | Cbl41b_base3 -> ("cbl41b-base3", "CABOL_CBL41B_BASE3", "9f2f437af")
  (* reg_CBL41b_branch_continuations.ml:20-21 ("R4");
     cabol-loop-boundaries/REVIEW-R2.md:79 (item 4: "R4 =
     l41-296e470ee"). Commit: "lane41: add 3 r4 merge cells". *)
  | Cbl41b_r4 -> ("cbl41b-r4", "CABOL_CBL41B_R4", "296e470ee")
  (* Src-identical to MAINX l41-a92a71e7d (`git diff a92a71e7d
     3b46a4858 -- src/` empty); commit 6320f6f6e message: "27/27 green
     with MAINX (l41-a92a71e7d) as the L41 oracle". Commit a92a71e7d:
     "lane41: add B7/B8/B9 value cells in CBL41/CBL41b (r10 K5)". *)
  | Cbl42_l41 -> ("cbl42-l41", "CABOL_CBL42_L41", "3b46a4858")
  (* reg_CBL44_perform_control.ml header (MAIN (CABOL_CBL44_MAIN,
     lane-41 exe)): the pinned lane-41 compiler the suite MAIN legs
     were recorded against, verified lane-86 r31 (all 106 non-red
     MAIN legs pass with it; the sibling Cbl42_l41 pin is
     src-identical to MAINX l41-a92a71e7d, the L41 oracle). Same
     commit as Cbl42_l41, so it shares the reference-exes cache
     directory. *)
  | Cbl44_main -> ("cbl44-main", "CABOL_CBL44_MAIN", "3b46a4858")
  (* Lane-59 merge-base (test-hygiene/REVIEW.md:19);
     reg_ws_databind_flows.ml:653 ("verified by direct execution
     against main-859baa83d"). Commit: "merge AdaBasic wdrl:
     withdrawal keys decoded as V3 Map Credential Lovelace (...)". *)
  | Cbl59_main -> ("cbl59-main", "CABOL_CBL59_MAIN", "859baa83d")
  (* reg_CBL62_operand_matrix.ml:6936-37 ("After the merge into main
     the base is main before lane 29, 02e6dc552"). *)
  | Cbl62_matrix -> ("cbl62-matrix", "CABOL_MATRIX_BASE", "02e6dc552")
  (* reg_CBL62_table_field.ml:147 ("The base compiler is the pinned
     main-before-lane-29 exe (02e6dc552; ...)"). *)
  | Cbl62_table -> ("cbl62-table", "CABOL_MATRIX_BASE", "02e6dc552")
  (* reg_CBL66_67_68_homonyms.ml:47-49 ("the pre-lane-34 MAIN
     compiler"); lode/GAPS.md:8088 ("pre-lane-34 main exe
     (`cost-run/main-618f03406`)");
     reg_CBL66_67_lane37_deferred.ml:14 ("MAIN (main 618f03406)");
     reg_CBL62_operand_matrix.ml:6944 ("3243/3243 on main 618f03406"). *)
  | Homonyms_main -> ("homonyms-main", "CABOL_MATRIX_BASE", "618f03406")
  (* reg_CBL77_ambiguous_names.ml:35-37 ("the pre-lane-39 BASE
     compiler"); = L36F per test-hygiene/REVIEW.md:19. Commit:
     "lane36: r10 Q1 regression cells head-vs-L37F". *)
  | Cbl77_base -> ("cbl77-base", "CABOL_MATRIX_BASE", "88ab611f4")
  (* Same pre-lane-34 MAIN as Homonyms_main; used by
     reg_CBL37_unknown_is_main. *)
  | Unknown_main -> ("unknown-main", "CABOL_MATRIX_BASE", "618f03406")

let cache_root () =
  match Sys.getenv_opt "CABOL_REF_DIR" with
  | Some dir when String.trim dir <> "" -> dir
  | _ -> (
      match Sys.getenv_opt "XDG_CACHE_HOME" with
      | Some dir when String.trim dir <> "" ->
          Filename.concat dir "cabol-ref"
      | _ -> (
          match Sys.getenv_opt "HOME" with
          | Some home when String.trim home <> "" ->
              Filename.concat (Filename.concat home ".cache") "cabol-ref"
          | _ ->
              failwith
                "Ref_exe: no home directory found; set CABOL_REF_DIR to the \
                 reference-compiler cache (see `make reference-exes`)"))

let exe_of_commit commit =
  Filename.concat
    (Filename.concat
       (Filename.concat (cache_root ()) commit)
       "_build/default/src")
    "cabol.exe"

let resolve pin =
  let _name, env, commit = info_of_pin pin in
  match Sys.getenv_opt env with
  | Some path when String.trim path <> "" ->
      if Sys.file_exists path then path
      else
        failwith
          (Printf.sprintf
             "Ref_exe: $%s names %s, which does not exist. Point it at a \
              built reference exe, unset it to use the reference cache, or \
              run `make reference-exes` to build the pinned %s compiler."
             env path commit)
  | _ ->
      let cached = exe_of_commit commit in
      if Sys.file_exists cached then cached
      else
        failwith
          (Printf.sprintf
             "Ref_exe: reference compiler for pinned commit %s not found \
              (override $%s is unset and %s is missing). Run `make \
              reference-exes` to build it."
             commit env cached)

(* Lane 86 moved single-use continuations instead of copying them.
   The old text pins include the fresh names allocated by those copies.
   Keep the replay local to a child, including the compiler's name
   supplies and the environment OUnit checks on return. *)
let replay_continuation_names compile =
  let path = Filename.temp_file "cabol-replay-" ".uplc" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    match Unix.fork () with
    | 0 ->
        (try
           Unix.putenv "CABOL_DEBUG_CONT_MOVE_DISABLE" "1";
           let text = compile () in
           Out_channel.with_open_bin path (fun oc -> output_string oc text);
           Unix._exit 0
         with exn ->
           Printf.eprintf "Continuation replay failed: %s\n%!" (Printexc.to_string exn);
           Unix._exit 1)
    | pid ->
        match Unix.waitpid [] pid with
        | _, Unix.WEXITED 0 -> In_channel.with_open_bin path In_channel.input_all
        | _ -> failwith "Continuation replay failed")

(* Also pin what actually ships: after removing binder names the
   production and replayed programs must have identical Flat bytes. *)
let check_replay_flat production replay =
  let flat text =
    let src = Filename.temp_file "cabol-replay-" ".uplc" in
    let out = Filename.temp_file "cabol-replay-" ".flat" in
    Fun.protect ~finally:(fun () -> Sys.remove src; Sys.remove out) (fun () ->
      Out_channel.with_open_bin src (fun oc -> output_string oc text);
      let cmd = Printf.sprintf "timeout 30 pluc --echo --output-format flat %s > %s"
          (Filename.quote src) (Filename.quote out) in
      if Sys.command cmd <> 0 then failwith "Cannot encode replay as Flat";
      let bytes = In_channel.with_open_bin out In_channel.input_all in
      if bytes = "" then failwith "Empty Flat encoding";
      bytes)
  in
  if flat production <> flat replay then
    failwith "Single-use continuation move changed the Flat program"
