open OUnit2
module P = Cabol_pascard.Pascard
module V = Cabol_pascard.Canonical_v2
module K = Cabol_pascard.Pascore
module U = Cabol_uplc.Uplc_ast
module A = Cabol_common.Ast
module L = Cabol_common.Optimization_level

let source = "program Repeated;\nparams Context\npurpose spending\nconst owner: PaymentKeyHash = \"abababababababababababababababababababababababababababab\";\nbegin\n  require Context.Tx.SignedBy(owner);\n    require Context.Validity.StartsAtOrAfter(1000);\n  accept\nend.\n"

let filename = "b05/repeated.pascard"
let origins term =
  let rec walk inherited = function
    | U.TLocated (loc, body) -> walk (Some loc) body
    | U.Var (U.Name (name, _)) when name = "ctx" || name = "Context" ->
        Option.to_list inherited
    | U.Apply (f, x) -> walk inherited f @ walk inherited x
    | U.Lambda (_, body) | U.Delay body | U.Force body -> walk inherited body
    | U.Case (c, bs) -> walk inherited c @ List.concat_map (walk inherited) bs
    | U.Var _ | U.Constant _ | U.Error | U.Builtin _ -> []
  in walk None term
let artifact outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None -> assert_failure (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
let test_canonical_optimized_origins _ =
  List.iter (fun level ->
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    let a = artifact (V.compile_source ~config ~filename ~output_file:"b05/exact.uplc" source) in
    assert_equal level a.effective_optimization;
    let uses = origins a.uplc_program.term in
    let positions = List.filter_map (fun loc ->
      if loc.A.line_start = 6 || loc.line_start = 7 then Some (loc.line_start,loc.col_start) else None) uses in
    (* lane 33 beta2 (2026-10-26): O3 inlines the single-use redex, moving the
       strict argument to its use site, so traversal meets 6:11 before 7:13;
       positions unchanged — the existence assertion below still checks every
       exact position.
       Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload in
       the shared canonical purpose gate): the gate binds ctx once more at
       each require site, so at O0/O1/O2 every occurrence appears twice, in
       the same order; O3 still meets 6:11 before 7:13, once each. No
       position is lost or moved — only the multiplicity grows.
       Lane 48r5 merge of main d74a24b2d (lane 42 continuation sharing):
       sweep_shared_continuations shares the gate-added duplicate ctx
       continuation at O1/O2 (O1 program 91099 -> 51145 bytes, one shared
       k_shared_k body applied per site), so each site appears once; O0
       (no sweep) and O3 keep their shapes. Positions and order are
       unchanged — verified with CABOL_DEBUG_NO_SWEEP=1, which restores
       the doubled shape, and by pluc accept + 3 reject vectors identical
       on both O1 programs.
       Merge 5230762c5 (lane 48r6): on the lane-49 canonical route (N1) this
       flat signer-plus-validity program keeps one ctx use per require site
       at every level including O0 — the canonical flat fragment threads a
       single context value through the purpose-gated legs, so the gate-added
       duplicates of the teaching shape do not appear here; positions and
       order unchanged, O3 still meets 6:11 before 7:13. *)
    let expected =
      match level with
      | L.O0 | L.O1 | L.O2 -> [7,13;6,11]
      | L.O3 -> [6,11;7,13]
    in
    assert_equal ~msg:"each occurrence retains its own position after UPLC reordering"
      expected positions;

    List.iter (fun (line,col) -> assert_bool
      (Printf.sprintf "missing exact Context occurrence %d:%d at %s" line col (L.to_string level))
      (List.exists (fun loc -> loc.A.filename = filename && loc.line_start = line && loc.col_start = col && loc.col_end = col + 7) uses)) [6,11;7,13]
  ) [L.O0;O1;O2;O3]

let rec erase = function
  | U.TLocated (_, body) -> erase body
  | U.Apply (f, x) -> U.Apply (erase f, erase x)
  | U.Lambda (name, body) -> U.Lambda (name, erase body)
  | U.Delay body -> U.Delay (erase body)
  | U.Force body -> U.Force (erase body)
  | U.Case (c, bs) -> U.Case (erase c, List.map erase bs)
  | (U.Var _ | U.Constant _ | U.Error | U.Builtin _) as term -> term

(* N1 (user decision 2026-11-03): this flat signer-plus-validity program
   lowers on the canonical route, which keeps the declared [Context]
   spelling; the teaching route renamed it to [ctx]. Match both so the
   derived-map assertions keep checking the legs' own positions. *)
let mapped_context_positions ?(use_locs = []) term =
  let _, mappings = Cabol_uplc.Span_final_complete.generate_complete
    ~loc_map:[] ~use_locs ~synthetic_names:(Hashtbl.create 1) term in
  List.filter_map (function
    | Cabol_uplc.Span_flatten_stack.SourceMapping { name = Some ("ctx" | "Context"); loc; _ } when loc.A.filename = filename ->
        Some (loc.A.line_start,loc.col_start)
    | _ -> None) mappings

let test_derived_map_and_bytes _ =
  List.iter (fun level ->
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    let a = artifact (V.compile_source ~config ~filename ~output_file:"b05/exact.uplc" source) in
    let raw = { a.uplc_program with term = erase a.uplc_program.term } in
    assert_equal ~msg:"locations do not change serialized UPLC"
      (Cabol_uplc.Uplc_pp.string_of_program_compact raw)
      (Cabol_uplc.Uplc_pp.string_of_program_compact a.uplc_program);
    let positions = mapped_context_positions a.uplc_program.term
      |> List.filter (fun (line, _) -> line = 6 || line = 7) in
    (* lane 33 beta2 (2026-10-26): O3 inlines the single-use redex, moving the
       strict argument to its use site, so the derived map follows the new
       exact order; positions unchanged — the exact-position assertion in the
       origins test above still checks every position.
       Lane 48r3: same gate-added ctx use per require site as above — the
       derived map doubles at O0/O1/O2 in the same order; O3 unchanged.
       Lane 48r5 merge of main d74a24b2d (lane 42 continuation sharing):
       same sharing as above singles O1/O2; O0 and O3 unchanged.
       Merge 5230762c5 (lane 48r6): on the lane-49 canonical route (N1) the
       map singles at every level including O0, in the same order; O3 still
       meets 6:11 before 7:13. *)
    let expected =
      match level with
      | L.O0 | L.O1 | L.O2 -> [7,13;6,11]
      | L.O3 -> [6,11;7,13]
    in
    assert_equal ~msg:"derived mapping follows the term's reordered use sites"
      ~printer:(fun ps -> String.concat "," (List.map (fun (line,col) -> Printf.sprintf "%d:%d" line col) ps))
      expected positions;
    assert_equal ~msg:"erased nodes cannot manufacture derived occurrences"
      [] (mapped_context_positions raw.term);
    let explicit = A.{ filename; line_start = 99; line_end = 99; col_start = 2; col_end = 9 } in
    let explicit_positions = mapped_context_positions ~use_locs:["Context",explicit; "ctx",explicit] a.uplc_program.term in
    (* lane 33 beta2 (2026-10-26): O3 inlines the single-use redex, after which
       the use-evidence override covers every ctx node instead of leaving
       the structural parameter origin; the off shape keeps the origin (verified
       with CABOL_DEBUG_UPLC_DISABLE=beta2; no position is lost — the
       non-override map still carries the legs' own entries).
       Lane 48r3: the gate-added ctx uses are likewise covered by the
       override, so every ctx node maps to the explicit evidence;
       the non-override map still carries the real use-site positions.
       Lane 48r5 merge of main d74a24b2d (lane 42 continuation sharing):
       the shared O1/O2 bodies have fewer ctx nodes; the surviving shared
       O1 use keeps its structural purpose-declaration origin, which
       the lane-42 contract preserves on the shared call, so it is listed
       exactly.
       N1 (user decision 2026-11-03): this program lowers on the canonical
       route, whose context binder keeps the terminal accept span (8:3)
       rather than the teaching route's params-declaration site (3,1); the
       canonical flat fragment additionally reads the context once more than
       the teaching shape (purpose-gated decode, signer presence,
       signatory-count bound, validity fence) — no position is lost; the
       non-override map still carries the legs' own (7,13)/(6,11) entries
       at every level.
       Merge 5230762c5 (lane 48r6): both causes hold — the canonical route
       with the (8:3) origin (lane 49 N1) plus the lane-48 gate-added ctx
       uses and lane-42 sharing; counts below re-measured on the merged
       compiler, equal to neither side: O0/O1 carry the (8:3) origin plus
       five covered uses, O2/O3 cover all six (origin overridden). *)
    let explicit_expected =
      match level with
      | L.O0 | L.O1 -> [8,3;99,2;99,2;99,2;99,2;99,2]
      | L.O2 | L.O3 -> [99,2;99,2;99,2;99,2;99,2;99,2]
    in
    assert_equal ~msg:"explicit use evidence overrides uses while leaving the structural parameter origin"
      ~printer:(fun ps -> String.concat "," (List.map (fun (line,col) -> Printf.sprintf "%d:%d" line col) ps))
      explicit_expected explicit_positions;
    let json = Yojson.Safe.from_string (Option.get a.source_map_v3) in
    let open Yojson.Safe.Util in
    assert_equal "b05/exact.uplc" (json |> member "file" |> to_string);
    assert_equal [filename] (json |> member "sources" |> to_list |> List.map to_string)
  ) [L.O0;O1;O2;O3]


(* Retirement disarmed (lane 88 r10): the product-route record tests
   below run on the locked surface. The Menhir script-record spelling
   (plutus v3 / params Context: ScriptContext of ... / redeemer _)
   admits on the live older route — the test_older_* cells pin its
   artifacts and source occurrences. The canonical-route
   (V.compile_source) and source-free cells above pin internal routes
   and are unchanged. *)
let record_source = String.concat "\n" [
  "program RecordOccurrences;";
  "uses PlutusV3;";
  "plutus v3;";
  "params ctx: PlutusV3.ScriptContext;";
  "type";
  "  VestingDatum = record";
  "    beneficiary: PaymentKeyHash;";
  "    deadline: PosixTime;";
  "  end;";
  "var";
  "  Spend: PlutusV3.SpendingScript;";
  "  R: VestingDatum;";
  "begin";
  "  Spend :=";
  "    ctx.ScriptInfo as PlutusV3.SpendingScript;";
  "  R :=";
  "    Spend.Datum as VestingDatum;";
  "  require(SignedBy(ctx.TxInfo, R.beneficiary));";
  "  require(StartsAtOrAfter(ctx.TxInfo.Validity, R.deadline));";
  "  accept";
  "end."; ""]

(* Retired Menhir script-record spelling of the record program. *)
let retired_record_source = String.concat "\n" [
  "program RecordOccurrences;";
  "plutus v3";
  "purpose spending";
  "type VestingDatum record beneficiary:PubKeyHash deadline:Integer";
  "params Context: ScriptContext of VestingDatum";
  "redeemer _";
  "begin";
  "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
  "    require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);";
  "  accept"; "end."; ""]

(* Retired narrowing spelling (with...as...do + let-bound predicates). *)
let retired_narrow_source = String.concat "\n" [
  "program NarrowOccurrences;"; "plutus v3";
  "type VestingDatum record beneficiary:PubKeyHash deadline:Integer";
  "params ctx: ScriptContext"; "begin";
  "  with ctx.script as Spending do"; "    with datum as VestingDatum do"; "    begin";
  "      let unused := ctx.tx.SignedBy(beneficiary);";
  "      let chosen := ctx.tx.SignedBy(beneficiary);";
  "      if not chosen then reject;";
  "      require ctx.tx.Validity.StartsAtOrAfter(deadline);";
  "      accept"; "    end"; "end."; ""]

(* Retired record spelling with a declared redeemer key. *)
let retired_redeemer_source selected = String.concat "\n" [
  "program RedeemerOccurrences;"; "plutus v3"; "purpose spending";
  "params Context: ScriptContext"; "redeemer key: bytes"; "begin";
  "  let first := Context.Tx.SignedBy(key);";
  "    let second := Context.Tx.SignedBy(key);";
  "  if not " ^ selected ^ " then reject;"; "  accept"; "end."; ""]

(* Retirement disarmed (lane 88 r10): [assert_retired] is retired
   with it — all five pins are converted (occurrence pins for the
   record shapes, admission pins for narrowing/redeemer/record). *)
let with_record ?(source = record_source) level f =
  let path = Filename.temp_file "b05-record_" ".pascard" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    Out_channel.with_open_text path (fun channel -> output_string channel source);
    let config = { (Cabol_backend.Backend_config.default ()) with optimization = level } in
    f path (artifact (P.compile_file ~config ~output_file:"b05/record.uplc" path)))
let test_record_config _ =
  List.iter (fun level -> with_record level (fun _ a ->
    assert_equal ~msg:"record route honors requested optimizer" ~printer:L.to_string level a.effective_optimization
  )) [L.O0;O1;O2;O3]
(* Retirement disarmed (lane 88 r10) FLAG: exact ctx-use source
   positions have no locked spelling. Measured on the locked route at
   every level (O0/O1/O2 two uses, O3 one use): every [ctx] use in the
   locked UPLC carries the dummy 1:0-0 span — the EP lowering threads
   no source occurrences (contrast the V-route cells above, which keep
   pinning the internal canonical positions). The older spelling keeps
   its own occurrences below. *)
let older_record_artifact level source =
  let config =
    { (Cabol_backend.Backend_config.default ()) with optimization = level }
  in
  artifact (P.compile_source_with ~config source)

let origin_sites locs =
  List.map
    (fun loc -> (loc.A.filename, loc.A.line_start, loc.A.col_start))
    locs

(* The older record source reads Context at 8:11/8:31 (SignedBy leg)
   and 9:13/9:46 (StartsAtOrAfter leg); every occurrence retains its
   own position (contrast the locked route's dummy 1:0-0 spans). O3
   reorders the redex; the moved source shifts every line by two. *)
let test_older_record_occurrences_retired _ =
  List.iter
    (fun (level, want) ->
      let a = older_record_artifact level retired_record_source in
      assert_equal ~msg:"older record honors requested optimizer"
        ~printer:L.to_string level a.effective_optimization;
      assert_equal
        ~msg:
          ("older record occurrences at " ^ L.to_string level)
        ~printer:(fun ps ->
          String.concat ","
            (List.map
               (fun (f, l, c) -> Printf.sprintf "%s@%d:%d" f l c)
               ps))
        want
        (origin_sites (origins a.uplc_program.term)))
    [
      ( L.O0,
        [ ("<input>", 9, 13); ("<input>", 8, 11); ("<input>", 9, 46);
          ("<input>", 8, 31); ("<input>", 1, 0); ("<input>", 1, 0);
          ("<input>", 1, 0) ] );
      ( L.O1,
        [ ("<input>", 9, 13); ("<input>", 8, 11); ("<input>", 9, 46);
          ("<input>", 8, 31); ("<input>", 1, 0); ("<input>", 1, 0);
          ("<input>", 1, 0) ] );
      ( L.O2,
        [ ("<input>", 1, 0); ("<input>", 9, 13); ("<input>", 8, 11);
          ("<input>", 9, 46); ("<input>", 8, 31); ("<input>", 1, 0);
          ("<input>", 1, 0) ] );
      ( L.O3,
        [ ("<input>", 1, 0); ("<input>", 1, 0); ("<input>", 1, 0);
          ("<input>", 8, 31); ("<input>", 9, 46); ("<input>", 8, 11);
          ("<input>", 9, 13); ("<input>", 1, 0) ] );
    ]

let test_older_record_moved_retired _ =
  let a = older_record_artifact L.O2 ("\n\n" ^ retired_record_source) in
  assert_equal ~msg:"older moved record shifts every occurrence by two"
    ~printer:(fun ps ->
      String.concat ","
        (List.map (fun (f, l, c) -> Printf.sprintf "%s@%d:%d" f l c) ps))
    [ ("<input>", 1, 0); ("<input>", 11, 13); ("<input>", 10, 11);
      ("<input>", 11, 46); ("<input>", 10, 31); ("<input>", 1, 0);
      ("<input>", 1, 0) ]
    (origin_sites (origins a.uplc_program.term))
let test_source_free_routes_do_not_invent_source_uses _ =
  let parsed = match V.parse ~filename source with Ok value -> value | Error _ -> assert_failure "canonical fixture" in
  let a = artifact (Cabol_pascard.V2_teaching.compile_typed parsed.typed) in
  assert_equal ~msg:"source-free teaching typed API remains unlocated" [] (origins a.uplc_program.term);
  let record = artifact (Cabol_pascard.Script_record.compile
    ~purpose:Cabol_kernel.Script_context.Spending ~target:Cabol_pascard.Ast.Cardano_uplc_v3
    ~redeemer:Cabol_pascard.Ast.Redeemer_ignored ~gated:false
    ~signer:(Cabol_pascard.Lower.Op_datum ("beneficiary",0))
    ~validity:(Cabol_pascard.Lower.Op_datum ("deadline",1)) ()) in
  assert_equal ~msg:"source-free record route emits no invented source map" None record.source_map_v3;
  assert_equal ~msg:"source-free record context has no source occurrence" [] (origins record.uplc_program.term)


(* Retirement disarmed (lane 88 r10) FLAG: let-bound predicate
   occurrence ownership (with...as...do narrowing) and
   declared-redeemer-key membership have no locked spelling — locked
   main blocks admit no let-bound predicates and no [redeemer key:
   bytes] params (selection moves into routine/case form, a different
   construct). The older spellings admit on the live older route. *)
let test_older_narrowing_retired _ =
  let a = older_record_artifact L.O2 retired_narrow_source in
  assert_bool "older narrowing admits (has occurrences)"
    (origins a.uplc_program.term <> [])

let test_older_redeemer_membership_retired _ =
  List.iter
    (fun selected ->
      let a =
        older_record_artifact L.O2 (retired_redeemer_source selected)
      in
      assert_bool
        ("older redeemer membership (" ^ selected ^ ") admits (has occurrences)")
        (origins a.uplc_program.term <> []))
    [ "first"; "second" ]

let test_older_record_retired _ =
  let a = older_record_artifact L.O2 retired_record_source in
  assert_bool "older record route admits (has occurrences)"
    (origins a.uplc_program.term <> [])

let () = run_test_tt_main ("b05-source-occurrences" >::: [
  "canonical origins survive O0 through O3" >:: test_canonical_optimized_origins;
  "derived maps, explicit override, and transparent bytes" >:: test_derived_map_and_bytes;
  "record route forwards optional config" >:: test_record_config;
  "older record occurrences keep positions (no locked positions)" >:: test_older_record_occurrences_retired;
  "older record movement shifts positions (no locked positions)" >:: test_older_record_moved_retired;
  "source-free routes do not invent occurrences" >:: test_source_free_routes_do_not_invent_source_uses;
  "older narrowing membership admits" >:: test_older_narrowing_retired;
  "older redeemer membership admits" >:: test_older_redeemer_membership_retired;
  "older record route admits" >:: test_older_record_retired])
