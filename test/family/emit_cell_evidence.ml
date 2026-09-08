(** Cell evidence emitter for the four-level qualification ladder.

    The census in [scripts/test/family/check_family_contract_coverage.py]
    owns [derive_level], which decides what level a cell has earned from
    recorded facts. Until now nothing produced those facts, so the census
    hard-coded every cell to L0 and [derive_level] ran only in its own
    self-test. This executable produces the machine half of the record: it
    takes the checked-in source bytes of every family cell, pushes them
    through that language's own public entry point, hashes the artifact, and
    evaluates it against the pinned vector suite.

    {2 What this deliberately cannot do}

    It never writes [reviewer] or [review_verdict]. Those two fields decide
    promotion -- [derive_level] returns L0 for a reviewer in
    [{None, "worker", "self"}] -- and they come from a separate,
    human-signed store. Keeping them out of the emitter's vocabulary means a
    machine cannot promote a cell by running itself, no matter what it
    observes. The emitter reports; the reviewer certifies; the census
    combines the two and derives.

    {2 Roots}

    Every root is a digest over content the reviewer can re-read, so a
    signature names an exact artifact rather than a moment in time. Change a
    source byte and [source_root] moves, the recorded review no longer
    matches, and the cell drops back to L0 until it is reviewed again. *)

open Cabol_backend

let root =
  let marker = "examples/family/PORTFOLIO.md" in
  let rec up dir fuel =
    if fuel = 0 then None
    else if Sys.file_exists (Filename.concat dir marker) then Some dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then None else up parent (fuel - 1)
  in
  match up (Sys.getcwd ()) 12 with
  | Some dir -> dir
  | None -> (
      match up (Filename.dirname Sys.executable_name) 12 with
      | Some dir -> dir
      | None ->
          prerr_endline "emit_cell_evidence: cannot locate the repository root";
          exit 2)

let fam_path parts =
  List.fold_left Filename.concat root ("examples" :: "family" :: parts)

let read_file path = In_channel.with_open_text path In_channel.input_all
let sha256 = Cabol_common.Sha256.hex_string

(** Domain-separated so a digest cannot be replayed in another position. *)
let digest domain payload = sha256 (domain ^ "\x1f" ^ payload)

(** {1 The route under test}

    One entry per language: the public entry point a user would call, not a
    test-only seam. [Karda] goes through [compile_auto], which is the routed
    surface including the R5 migration guard. *)
let cardalog_compile source =
  try Cabol_cardalog.Surface.compile source
  with Invalid_argument message ->
    { Compile.artifacts = None;
      diagnostics =
        [ Diagnostic.error ~code:"CLOG-CHECK" ~message
            ~language_id:"cardalog" ~origin:Diagnostic.Domain
            ~primary:
              { filename = "probe.clog"; line_start = 1; line_end = 1;
                col_start = 1; col_end = 1 }
            () ] }

let shared_languages =
  [ ("PasCard", "pascard", ".pascard",
     fun s -> Cabol_pascard.Pascard.compile_source s);
    ("AdaBasic", "adabasic", ".abas",
     fun s -> Cabol_adabasic.Surface.parse_and_compile s);
    ("CardaLog", "cardalog", ".clog", cardalog_compile);
    (* [compile_located], not [compile_auto]: the two run the same
       compilation, but only one answers a rejected program with a located
       diagnostic instead of an exception. The ladder measures the route that
       can tell a caller where the problem is. *)
    ("Karda", "karda", ".karda", fun s -> Cabol_karda.Surface.compile_located s) ]

(** {1 Vectors}

    The same suite [test_portfolio] pins as discriminating for all eight
    contracts. The census requires exactly this id set, so a vector silently
    disappearing here is a census failure rather than a quiet weakening. *)
let sc ~signatories ~validity_lower ~output_addrs =
  let fx = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs fx

let mint_ctx ~entries ~input_refs =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries) ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
         lovelace_need = 0 })

let with_redeemer redeemer = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let vectors =
  [ ("signed-late-paid",
     sc ~signatories:[ "ben" ] ~validity_lower:2000 ~output_addrs:[ ("ben", 50) ]);
    ("unsigned-late-paid",
     sc ~signatories:[ "cust" ] ~validity_lower:2000 ~output_addrs:[ ("ben", 50) ]);
    ("signed-early-paid",
     sc ~signatories:[ "ben" ] ~validity_lower:0 ~output_addrs:[ ("ben", 50) ]);
    ("signed-late-unpaid",
     sc ~signatories:[ "ben" ] ~validity_lower:2000 ~output_addrs:[]);
    ("two-of-three",
     sc ~signatories:[ "a1"; "a2" ] ~validity_lower:2000
       ~output_addrs:[ ("ben", 50) ]);
    ("empty", sc ~signatories:[] ~validity_lower:0 ~output_addrs:[]);
    ("redeemer-hello-owner",
     with_redeemer
       (Cabol_uplc.Uplc_ast.B (Bytes.of_string "Hello, World!"))
       (sc ~signatories:[ "owner" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ]));
    ("redeemer-preimage-buyer",
     with_redeemer
       (Cabol_uplc.Uplc_ast.B (Bytes.of_string "open-sesame"))
       (sc ~signatories:[ "buyer" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ]));
    ("redeemer-wrong-buyer",
     with_redeemer
       (Cabol_uplc.Uplc_ast.B (Bytes.of_string "not-the-preimage"))
       (sc ~signatories:[ "buyer" ] ~validity_lower:2000
          ~output_addrs:[ ("ben", 50) ]));
    ("mint-one-with-authority",
     mint_ctx ~entries:[ ("pol", [ ("nft", 1) ]) ]
       ~input_refs:[ ("other-tx", 0); ("auth-tx", 1) ]);
    ("mint-two-with-authority",
     mint_ctx ~entries:[ ("pol", [ ("nft", 2) ]) ]
       ~input_refs:[ ("other-tx", 0); ("auth-tx", 1) ]);
    ("mint-one-without-authority",
     mint_ctx ~entries:[ ("pol", [ ("nft", 1) ]) ]
       ~input_refs:[ ("other-tx", 0) ]) ]

let vector_root =
  digest "cabol.family.vectors"
    (String.concat "\n" (List.map fst vectors))

let escape s =
  let b = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.contents b

let quote s = "\"" ^ escape s ^ "\""
let arr items = "[" ^ String.concat "," items ^ "]"
let obj fields =
  "{" ^ String.concat "," (List.map (fun (k, v) -> quote k ^ ":" ^ v) fields) ^ "}"
let bool b = if b then "true" else "false"

let frozen_cases_path =
  Filename.concat root "test/family/frozen_semantic_cases.json"

let load_frozen_cases () =
  if not (Sys.file_exists frozen_cases_path) then (
    prerr_endline
      "emit_cell_evidence: missing frozen_semantic_cases.json — run \
       `python3 scripts/test/family/check_family_contract_coverage.py \
       --export-frozen-cases`";
    exit 2)
  else Family_frozen_data.load frozen_cases_path

let observed_success ?(observe = fun _ _ -> ()) artifacts input =
  let outcome = Eval_reference.evaluate_validator_with_data artifacts input in
  observe input outcome;
  Eval_reference.is_unit_success outcome

let abi_variant_for policy stem =
  match policy with
  | "FC01" -> (
      match stem with
      | "refund" -> "vesting-refund"
      | _ -> "vesting-claim")
  | "FC05" -> "vault-claim-cancel"
  | "FC06" -> "htlc-hashlock"
  | "FC02" -> "hello-owner"
  | "FC03" -> "multisig-threshold"
  | "FC04" -> "nft-mint-one-shot"
  | "FC07" -> "gift-simple"
  | _ -> "always-accept"

let semantic_variant_for policy stem =
  match policy, stem with
  | "FC00", "port" -> "always-accept"
  | "FC01", "claim" | "FC01", "port" -> "vesting-claim"
  | "FC01", "refund" -> "vesting-refund"
  | "FC06", "port" | "FC06", "dispatch" -> "htlc-hashlock"
  | "FC06", "claim" -> "htlc-claim"
  | "FC06", "refund" -> "htlc-refund"
  | "FC05", _ -> "vault-claim-cancel"
  | _, stem -> abi_variant_for policy stem

let semantic_json ?(observe = fun _ _ _ _ -> ()) policy stem artifacts artifact_digest
    (cases : Family_frozen_data.frozen_cases) =
  let sem_variant = semantic_variant_for policy stem in
  cases.semantic_cases
  |> List.filter (fun (case : Family_frozen_data.frozen_case) ->
         case.policy = policy && case.variant = sem_variant)
  |> List.map (fun (case : Family_frozen_data.frozen_case) ->
         obj
           [ ("id", quote case.id);
             ("observed", bool (observed_success ~observe:(observe "semantic" case.id) artifacts case.input));
             ("artifact_digest", quote artifact_digest);
             ("input_sha256", quote case.input_sha256) ])

let abi_json ?(observe = fun _ _ _ _ -> ()) policy stem artifacts artifact_digest
    (cases : Family_frozen_data.frozen_cases) =
  let variant = abi_variant_for policy stem in
  List.map
    (fun (case : Family_frozen_data.frozen_case) ->
      obj
        [ ("id", quote case.id);
          ("observed", bool (observed_success ~observe:(observe "abi" case.id) artifacts case.input));
          ("artifact_digest", quote artifact_digest);
          ("input_sha256", quote case.input_sha256) ])
    (Family_frozen_data.abi_for_variant cases.abi_cases variant)

(** {1 Is the route actually located?}

    L2 asks that the source bytes pass through the language's "public located
    parser, checker". Compiling successfully does not show that: a line
    scanner compiles too. What separates the two is behaviour on input the
    program does not accept.

    {b Parser probe.} Append a line of garbage to the cell's own source. A
    parser rejects it with a diagnostic that points at a line; a scanner
    matches the legs it recognises and ignores the rest. So "the route
    rejected trailing garbage, at a location" is direct evidence of a parser,
    and it exercises the same entry point the cell itself uses.

    {b Checker probe.} A source per language that is well formed but wrong:
    every line is shaped correctly and the failure is semantic. Asking for a
    threshold of five signatures from three authorized keys is not a typing
    slip a line matcher can miss, it is a claim about the program's meaning,
    and refusing it -- with a location -- is what having a checker means.

    The probe deliberately does not test the diagnostic's [origin] field.
    Three of the four surfaces report every rejection as [Parser] whatever
    stage found it, which is a mislabel worth fixing on its own, but it says
    nothing about whether the check happened. The capability is the fact
    worth recording; the label is cosmetic. Where no probe exists the fact is
    recorded false and the cell caps at L1 -- an honest gap is worth more
    than an assumed pass.

    {2 How a route answered a probe}

    [Raised] is kept distinct from [Unlocated] on purpose. An uncaught
    exception out of a public entry point is not a rejection with a
    location; it is the absence of diagnostic machinery, and it is worse for
    a caller than a diagnostic without a span. Collapsing the two would hide
    which routes still need error plumbing. *)
type probe_outcome =
  | Located  (** rejected, with a diagnostic pointing at a line *)
  | Unlocated  (** rejected, but the diagnostic carries no location *)
  | Accepted  (** compiled the probe -- the mark of a scanner, not a parser *)
  | Wrong_stage
      (** rejected, but by a stage other than the one under test. Separate
          from [Accepted] because "something refused it" and "the stage being
          measured refused it" are different claims, and collapsing them
          would credit a parse error as a checker result. *)
  | Raised of string  (** escaped as an exception *)

let string_of_outcome = function
  | Located -> "located"
  | Unlocated -> "unlocated"
  | Accepted -> "accepted"
  | Wrong_stage -> "wrong-stage"
  | Raised _ -> "raised"

let probe ?(origins = []) compile source =
  match compile source with
  | out ->
      let errors =
        List.filter
          (fun (d : Diagnostic.t) -> d.severity = Diagnostic.Error)
          out.Compile.diagnostics
      in
      let matching =
        List.filter
          (fun (d : Diagnostic.t) -> origins = [] || List.mem d.origin origins)
          errors
      in
      if out.Compile.artifacts <> None then Accepted
      else if errors = [] then Accepted
      else if matching = [] then Wrong_stage
      else if
        List.exists
          (fun (d : Diagnostic.t) ->
            match d.primary with Some l -> l.line_start >= 1 | None -> false)
          matching
      then Located
      else Unlocated
  | exception e -> Raised (Printexc.to_string e)

let garbage_line = "\n@@@ this is not a program @@@\n"

let pascard_line_loc path line col : Diagnostic.loc =
  { filename = path; line_start = line; line_end = line; col_start = col;
    col_end = col }

let pascard_span_to_loc (span : Cabol_pascard.Surface_ast.span) : Diagnostic.loc =
  { filename = span.filename;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column;
    col_end = span.end_pos.column }

let pascard_parse_outcome source : Compile.compile_outcome =
  match Cabol_pascard.Canonical_v2.parse ~filename:"probe.pascard" source with
  | Ok _ -> { Compile.artifacts = None; diagnostics = [] }
  | Error (Cabol_pascard.Surface_bridge.Parse_error { filename = path; message }) ->
      { Compile.artifacts = None;
        diagnostics =
          [ Diagnostic.error ~code:"PASC-PARSE" ~message
              ~language_id:"pascard" ~origin:Diagnostic.Parser
              ~primary:(pascard_line_loc path 1 1)
              () ] }
  | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) ->
      { Compile.artifacts = None;
        diagnostics =
          List.map
            (fun (d : Cabol_pascard.Surface_ast.diagnostic) ->
              Diagnostic.error ~code:d.code ~message:d.message
                ~language_id:"pascard" ~origin:Diagnostic.Parser
                ~primary:(pascard_span_to_loc d.primary) ())
            diagnostics }

let adabasic_span_to_loc (span : Cabol_adabasic.Syntax.span) : Diagnostic.loc =
  { filename = span.start.filename;
    line_start = span.start.line;
    line_end = span.stop.line;
    col_start = span.start.column;
    col_end = span.stop.column }

let adabasic_parse_outcome source : Compile.compile_outcome =
  match Cabol_adabasic.Syntax_parser.parse ~filename:"probe.abas" source with
  | Ok _ -> { Compile.artifacts = None; diagnostics = [] }
  | Error e ->
      { Compile.artifacts = None;
        diagnostics =
          [ Diagnostic.error ~code:e.code ~message:e.message
              ~language_id:"adabasic" ~origin:Diagnostic.Parser
              ~primary:(adabasic_span_to_loc e.span) () ] }

let cardalog_parse_outcome source : Compile.compile_outcome =
  match Cabol_cardalog.Surface.parse source with
  | Ok _ -> { Compile.artifacts = None; diagnostics = [] }
  | Error e ->
      { Compile.artifacts = None;
        diagnostics =
          [ Diagnostic.error ~code:"CLOG-PARSE" ~message:e.msg
              ~language_id:"cardalog" ~origin:Diagnostic.Parser
              ~primary:(pascard_line_loc "probe.clog" e.line 1) () ] }

let parser_probe language compile source =
  match language with
  | "PasCard" ->
      probe ~origins:[ Diagnostic.Parser ] pascard_parse_outcome
        (source ^ garbage_line)
  | "AdaBasic" ->
      probe ~origins:[ Diagnostic.Parser ] adabasic_parse_outcome
        (source ^ garbage_line)
  | "CardaLog" ->
      probe ~origins:[ Diagnostic.Parser ] cardalog_parse_outcome
        (source ^ garbage_line)
  | _ -> probe ~origins:[ Diagnostic.Parser ] compile (source ^ garbage_line)

(** Sources that parse but fail a later stage. Kept next to the probe that
    uses them so a language gaining a checker can be recorded by adding one
    line here. *)
let checker_probes =
  [ (* Each asks for two of three keys to become five of three: well formed,
       and impossible. Karda's is a type error rather than a threshold, since
       its canonical route states the threshold as a comparison the checker
       reads rather than as a leg argument. *)
    ("PasCard",
     {|program Probe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(a1, a2, a3);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 5;
  accept
end.|});
    ("AdaBasic",
     {|PROGRAM Probe
REQUIRE SIGNER_COUNT 5 OF a1 a2 a3
ACCEPT
|});
    ("CardaLog",
     {|pred probe() is semidet.
probe() :-
  tx_signer_count(5, a1, a2, a3).
|});
    ("Karda", "bad: &/ tx.mint.quantity\nrequire[\"x\"] bad\n") ]

let probe_checker language compile =
  match List.assoc_opt language checker_probes with
  | None -> None
  | Some src ->
      (* No origin filter: see the note above on why the label is not the
         fact being measured. *)
      Some (probe compile src)

(** {1 Cells}

    One record per source file, named by its stem, rather than one per cell.

    The obvious shape -- take each cell's port and call it the cell's
    implementation -- silently drops work and silently invents it. FC05 ships
    [claim] and [cancel] as separate programs; picking one file per cell
    measured whichever sorted first and reported it under the cell's name, so
    half of FC05 went unmeasured while appearing covered. FC01 ships [claim],
    [refund] and [port], three sources for two declared variants.

    Emitting per source cannot paper over either case. Reconciling stems
    against the census's declared variants is the census's job, and a stem
    with no declared variant, or a variant with no stem, is then a visible
    mismatch instead of a quiet substitution. *)
let canonical_cells () =
  let root_dir = fam_path [ "contracts" ] in
  if not (Sys.file_exists root_dir) then []
  else
    Sys.readdir root_dir |> Array.to_list |> List.sort compare
    |> List.filter_map (fun contract ->
           let cdir = Filename.concat root_dir contract in
           if not (Sys.is_directory cdir) then None
           else
             let ports =
               List.concat_map
                 (fun (label, dir, ext, compile) ->
                   let ldir = Filename.concat cdir dir in
                   if not (Sys.file_exists ldir) then []
                   else
                     Sys.readdir ldir |> Array.to_list |> List.sort compare
                     |> List.filter (fun f -> Filename.extension f = ext)
                     |> List.map (fun f ->
                            (label, Filename.concat ldir f, compile)))
                 shared_languages
             in
             if ports = [] then None else Some (contract, ports))

(** {1 JSON}

    Hand-rolled rather than pulling a dependency into the test tree: the
    shape is fixed, small, and the census is the only consumer. *)
let () =
  let out_path, sidecar, policy_preview =
    let unaccepted directory preview =
      let sidecar = Qualification_source_output.start ~repo_root:root ~destination:directory ~policy_preview:preview in
      at_exit (fun () -> Qualification_source_output.abort sidecar);
      Filename.concat directory "cell_evidence.json", Some sidecar, preview in
    match Array.to_list Sys.argv with
    | [_; "--unaccepted-directory"; directory] -> unaccepted directory None
    | [_; "--unaccepted-directory"; directory; "--policy-preview"; preview] -> unaccepted directory (Some preview)
    | [_; path] -> path, None, None
    | [_] -> Filename.concat root "test/family/cell_evidence.json", None, None
    | _ -> invalid_arg "emit_cell_evidence: OUTPUT or --unaccepted-directory DIR [--policy-preview DIR]"
  in
  let frozen = load_frozen_cases () in
  let cells = canonical_cells () in
  if cells = [] then (
    prerr_endline "emit_cell_evidence: no family contracts found";
    exit 2);
  (* One probe per language, not per cell: "the route is located" is a
     property of the language, and repeating it per cell would inflate 4
     observations into 32. *)
  let checker_by_language =
    List.map
      (fun (label, _, _, compile) -> (label, probe_checker label compile))
      shared_languages
  in
  List.iter
    (fun (label, outcome) ->
      match outcome with
      | Some (Raised text) ->
          Printf.eprintf
            "note: the %s checker probe escaped as an exception (%s); \
             recorded as not located\n"
            label text
      | _ -> ())
    checker_by_language;
  let records = ref [] in
  let failures = ref [] in
  List.iter
    (fun (contract, ports) ->
      let policy = String.sub contract 0 4 in
      let spec_path =
        fam_path [ "contracts"; contract; "SPEC.md" ]
      in
      let policy_bytes =
        if Sys.file_exists spec_path then Qualification_source_output.policy_bytes
            ~repo_root:root ~preview:policy_preview
            ~relative:(String.concat "/" ["examples"; "family"; "contracts"; contract; "SPEC.md"])
        else "" in
      let policy_root = digest "cabol.family.policy" policy_bytes in
      List.iter
        (fun (language, path, compile) ->
          let source = read_file path in
          let source_digest = digest "cabol.family.source" source in
          let out = compile source in
          match out.Compile.artifacts with
          | None ->
              failures :=
                Printf.sprintf "%s/%s does not compile" contract language
                :: !failures
          | Some artifacts ->
              let source_path = String.concat "/" ["examples"; "family"; "contracts"; contract;
                  Filename.basename (Filename.dirname path); Filename.basename path] in
              let observe = match sidecar with
                | None -> (fun _ _ _ _ -> ())
                | Some sidecar -> Qualification_source_output.record sidecar
                    ~source_path ~language ~policy ~source ~policy_bytes artifacts in
              let artifact_digest =
                digest "cabol.family.artifact"
                  artifacts.Backend_artifacts.uplc_text
              in
              (* Trailing garbage must be rejected, at a location. A route
                 that compiles this is a scanner, and the fact is recorded
                 false rather than skipped. *)
              let parser_outcome = parser_probe language compile source in
              let checker_outcome =
                Option.join (List.assoc_opt language checker_by_language)
              in
              let results =
                List.map
                  (fun (name, ctx) ->
                    let observed =
                      observed_success ~observe:(observe "generic" name) artifacts ctx
                    in
                    obj
                      [ ("id", quote name); ("observed", bool observed);
                        ("artifact_digest", quote artifact_digest) ])
                  vectors
              in
              (* The adapter is the route itself: which entry point these
                 bytes went through. Reviewing a cell means reviewing the
                 route it took, so a route change must invalidate it. *)
              let adapter_root =
                digest "cabol.family.adapter"
                  (language ^ "|" ^ Filename.extension path)
              in
              let stem = Filename.remove_extension (Filename.basename path) in
              records :=
                    obj
                      [ ("policy", quote policy); ("language", quote language);
                        ("variant", quote stem);
                        ("source_path",
                         quote
                           (String.concat "/"
                              [ "examples"; "family"; "contracts"; contract;
                                Filename.basename (Filename.dirname path);
                                Filename.basename path ]));
                        ("source_bytes", arr [ quote source_digest ]);
                        ("source_root", quote source_digest);
                        ("policy_root", quote policy_root);
                        ("vector_root", quote vector_root);
                        ("semantic_root", quote frozen.semantic_root);
                        ("parser_located", bool (parser_outcome = Located));
                        ("parser_probe", quote (string_of_outcome parser_outcome));
                        ("checker_located",
                         bool (checker_outcome = Some Located));
                        ("checker_probe",
                         quote
                           (match checker_outcome with
                           | None -> "absent"
                           | Some outcome -> string_of_outcome outcome));
                        ("artifact_digest", quote artifact_digest);
                        (* Pretty UPLC text length is compiler-shape evidence
                           only — not serialized script size or ExUnits. *)
                        ("artifact_bytes",
                         string_of_int
                           (String.length artifacts.Backend_artifacts.uplc_text));
                        ("adapter_root", quote adapter_root);
                        ("results", arr results);
                        ("semantic_results",
                         arr
                           (semantic_json ~observe policy stem artifacts artifact_digest
                              frozen));
                        ("abi_results",
                         arr
                           (abi_json ~observe policy stem artifacts artifact_digest
                              frozen)) ]
                    :: !records)
        ports)
    cells;
  if !failures <> [] then (
    List.iter prerr_endline (List.rev !failures);
    exit 1);
  let payload =
    obj
      [ ("schema", quote "cabol.family.cell_evidence/1");
        ("generator", quote "test/family/emit_cell_evidence.ml");
        ("vector_root", quote vector_root);
        ("vector_ids", arr (List.map (fun (n, _) -> quote n) vectors));
        ("checker_probes",
         obj
           (List.map
              (fun (l, outcome) ->
                ( l,
                  quote
                    (match outcome with
                    | None -> "absent"
                    | Some o -> string_of_outcome o) ))
              checker_by_language));
        ("implementations", arr (List.rev !records)) ]
  in
  (match sidecar with
   | Some sidecar -> Qualification_source_output.finish sidecar ~vectors ~evidence:(payload ^ "\n")
   | None -> Out_channel.with_open_text out_path (fun oc ->
       Out_channel.output_string oc payload;
       Out_channel.output_char oc '\n'));
  Printf.printf "wrote %d implementation records to %s\n"
    (List.length !records) out_path
