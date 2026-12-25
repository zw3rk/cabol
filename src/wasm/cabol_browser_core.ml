(** Unified 13-language browser engine core (v0.5.0 Lane C Part 2).

    Pure dispatch logic shared by the browser bundle
    ([Cabol_browser_worker], js_of_ocaml) and the native harness
    ([cabol_browser_worker_native] + the OUnit2 suite in [test/wasm]).
    No [Js] dependency lives here, so the JSON-RPC dispatcher is
    verified natively and in Node.js through the same code path.

    One JSON API across all thirteen languages ([cabol], [pascard],
    [adabasic], [cardalog], [karda], [cardaql], [uplc-c], [spada],
    [forthano], [lamada], [linada], [adatalk], [obj-uplc]):

    - [compile]  -> [{ok, uplc, sourceMap, flatBytes, diagnostics}]
    - [check]    -> [{ok, diagnostics, symbols}]
    - [eval]     -> [{ok, verdict, cpu, mem, trace}]
    - [test]     -> [{ok, passed, failed, counterexample, results}]
    - [dapStep]  -> steppable [cabol-dap] engine ([Dap_engine])

    Requests are JSON objects: [{method, params}] or flat
    [{method, lang, source, ...}] ([params] wins on conflicts).
    Responses are JSON objects always carrying [ok]. Errors are
    [{ok:false, error:{kind, message}, diagnostics}].

    Native builds are untouched: this library only *calls* the
    existing frontend/backend/testing/dap libraries. In the browser,
    C crypto primitives (blst / hacl-star / libsecp256k1 /
    digestif.c) are provided by [browser_stubs.js], which throws a
    structured [Unsupported_in_browser] failure; Zarith is provided
    by [zarith_stubs_js] (BigInt). See README.md. *)

open Cabol_backend
module D = Diagnostic
module TS = Cabol_testing.Test_spec
module TR = Cabol_testing.Test_runner

exception Unsupported_in_browser of string

type lang =
  | Caboll
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

let lang_name = function
  | Caboll -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "adabasic"
  | Cardalog -> "cardalog"
  | Karda -> "karda"
  | Cardaql -> "cardaql"
  | Uplc_c -> "uplc-c"
  | Spada -> "spada"
  | Forthano -> "forthano"
  | Lamada -> "lamada"
  | Linada -> "linada"
  | Adatalk -> "adatalk"
  | Obj_uplc -> "obj-uplc"

let filename_of_lang l =
  "browser." ^
  match l with
  | Caboll -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "abas"
  | Cardalog -> "clog"
  | Karda -> "karda"
  | Cardaql -> "upql"
  | Uplc_c -> "upc"
  | Spada -> "ada"
  | Forthano -> "4th"
  | Lamada -> "lama"
  | Linada -> "lina"
  | Adatalk -> "atalk"
  | Obj_uplc -> "m"

let test_lang = function
  | Caboll -> TS.Caboll
  | Pascard -> TS.Pascard
  | Adabasic -> TS.Adabasic
  | Cardalog -> TS.Cardalog
  | Karda -> TS.Karda
  | Cardaql -> TS.Cardaql
  | Uplc_c -> TS.Uplc_c
  | Spada -> TS.Spada
  | Forthano -> TS.Forthano
  | Lamada -> TS.Lamada
  | Linada -> TS.Linada
  | Adatalk -> TS.Adatalk
  | Obj_uplc -> TS.Obj_uplc

let lang_of_string = function
  | "cabol" | ".cabol" | "caboll" -> Some Caboll
  | "pascard" | ".pascard" -> Some Pascard
  | "adabasic" | ".abas" | "adasbasic" -> Some Adabasic
  | "cardalog" | ".clog" -> Some Cardalog
  | "karda" | ".karda" -> Some Karda
  | "cardaql" | ".upql" -> Some Cardaql
  | "uplc-c" | "uplc_c" | "uplc" | ".upc" -> Some Uplc_c
  | "spada" | ".ada" -> Some Spada
  | "forthano" | ".4th" -> Some Forthano
  | "lamada" | ".lama" -> Some Lamada
  | "linada" | ".lina" -> Some Linada
  | "adatalk" | ".atalk" -> Some Adatalk
  | "obj-uplc" | "objuplc" | ".m" -> Some Obj_uplc
  | _ -> None

let lang_of_extension ext = lang_of_string ext

(* ── JSON helpers ─────────────────────────────────────────────────── *)

module J = Yojson.Safe

let assoc_of_json = function
  | `Assoc fields -> fields
  | _ -> []

let field fields name = List.assoc_opt name fields

let str_field fields name =
  match field fields name with Some (`String s) -> Some s | _ -> None

let int_field fields name =
  match field fields name with
  | Some (`Int i) -> Some i
  | Some (`Intlit s) -> (try Some (int_of_string s) with _ -> None)
  | Some (`String s) -> (try Some (int_of_string s) with _ -> None)
  | _ -> None

let bool_field fields name =
  match field fields name with Some (`Bool b) -> Some b | _ -> None

let str_list_field fields name =
  match field fields name with
  | Some (`List xs) ->
      List.filter_map (function `String s -> Some s | _ -> None) xs
  | Some (`String s) -> [ s ]
  | _ -> []

let merge_params top =
  let base = assoc_of_json top in
  match field base "params" with
  | Some (`Assoc pf) ->
      let rest =
        List.filter (fun (k, _) -> not (List.mem_assoc k pf)) base
      in
      rest @ pf
  | _ -> base

let diag_json (d : D.t) : J.t =
  let sev =
    match d.D.severity with
    | D.Error -> "error"
    | D.Warning -> "warning"
    | D.Info -> "info"
    | D.Hint -> "hint"
  in
  let loc =
    match d.D.primary with
    | Some p ->
        `Assoc
          [
            ("file", `String p.D.filename);
            ("lineStart", `Int p.D.line_start);
            ("lineEnd", `Int p.D.line_end);
            ("columnStart", `Int p.D.col_start);
            ("columnEnd", `Int p.D.col_end);
          ]
    | None -> `Null
  in
  let related =
    `List
      (List.map
         (fun (r : D.related_span) ->
           `Assoc
             [
               ("file", `String r.D.loc.D.filename);
               ("lineStart", `Int r.D.loc.D.line_start);
               ("lineEnd", `Int r.D.loc.D.line_end);
               ("columnStart", `Int r.D.loc.D.col_start);
               ("columnEnd", `Int r.D.loc.D.col_end);
               ("message", `String r.D.message);
             ])
         d.D.related)
  in
  `Assoc
    [
      ("code", `String d.D.code);
      ("severity", `String sev);
      ("message", `String d.D.message);
      ("loc", loc);
      ("notes", `List (List.map (fun n -> `String n) d.D.notes));
      ( "help",
        (match d.D.help with Some h -> `String h | None -> `Null) );
      ( "languageId",
        (match d.D.language_id with
        | Some l -> `String l
        | None -> `Null) );
      ("related", related);
      (* All stored diagnostic columns are 0-based (Wave P0). *)
      ("columnBase", `Int 0);
      ( "origin",
        `String
          (match d.D.origin with
          | D.Parser -> "parser"
          | D.Resolver -> "resolver"
          | D.Typing -> "typing"
          | D.Domain -> "domain"
          | D.Lowering -> "lowering"
          | D.Backend -> "backend"
          | D.Artifact -> "artifact") );
    ]

let diags_json ds = `List (List.map diag_json ds)

let has_error ds =
  List.exists (fun (d : D.t) -> d.D.severity = D.Error) ds

(* ── Compile routes (mirror Dap_compile / the six CLIs) ─────────── *)

let opt_level_of_fields fields =
  match field fields "optLevel" with
  | Some (`Int i) when i >= 0 && i <= 3 ->
      Some (match i with 0 -> Cabol_common.Optimization_level.O0 | 1 -> O1 | 2 -> O2 | _ -> O3)
  | Some (`String s) -> (
      try Some (Cabol_common.Optimization_level.of_string s) with _ -> None)
  | _ -> None

let backend_config lang level : Backend_config.t =
  let base = Backend_config.default () in
  {
    base with
    Backend_config.optimization = level;
    pretty = false;
    validate_semantics = false;
    emit_source_map = true;
    language_id = lang_name lang;
  }

let unchecked_cli names =
  List.fold_left
    (fun cli name ->
      match Cabol_common.Check_policy.add_unchecked cli name with
      | Ok cli -> cli
      | Error msg -> failwith msg)
    Cabol_common.Check_policy.empty_cli names

(* Merged policy for the four newest frontends: [None] when all-on
   with no explicit request (library-default preamble bytes, the
   Pascard route — matching their CLIs), [Some] otherwise. *)
let policy_or_none unchecked =
  let cli = unchecked_cli unchecked in
  let p = Cabol_common.Check_policy.merge ~cli ~source:[] in
  if
    Cabol_common.Check_policy.cli_requested cli
    || p.Cabol_common.Check_policy.suppressed <> []
  then Some p
  else None

let outcome_to_result outcome =
  match outcome.Compile.artifacts with
  | Some arts when not (has_error outcome.Compile.diagnostics) ->
      Ok (arts, outcome.Compile.diagnostics)
  | Some arts -> Ok (arts, outcome.Compile.diagnostics)
  | None -> Error outcome.Compile.diagnostics

let compile_cabol lang level ~unchecked ~filename src :
    (Backend_artifacts.t * D.t list, D.t list) result =
  match Cabol_parser.Parse.parse_string ~filename src with
  | Error err ->
      (* Preserve CABOL's real diagnostic code and token span width
         (Wave P0): the code comes from [diagnostic_code] (BW-PARSE
         only as the no-code fallback), and the width is the token
         at the error column in the snapshot source line. *)
      let width =
        match err.Cabol_parser.Parse.source_line with
        | None -> 1
        | Some line ->
            let n = String.length line in
            let col = err.Cabol_parser.Parse.column in
            if col < 0 || col >= n then 1
            else
              let is_word c =
                (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                || (c >= '0' && c <= '9') || c = '_' || c = '-'
              in
              let j = ref col in
              while !j < n && is_word line.[!j] do
                incr j
              done;
              max 1 (!j - col)
      in
      Error
        [
          D.error
            ~code:
              (Option.value err.Cabol_parser.Parse.diagnostic_code
                 ~default:"BW-PARSE")
            ~origin:D.Parser ~language_id:"cabol"
            ~message:err.Cabol_parser.Parse.message
            ~primary:
              {
                D.filename = err.Cabol_parser.Parse.filename;
                line_start = err.Cabol_parser.Parse.line;
                line_end = err.Cabol_parser.Parse.line;
                col_start = err.Cabol_parser.Parse.column;
                col_end = err.Cabol_parser.Parse.column + width;
              }
            ();
        ]
  | Ok program ->
      if
        program.Cabol_common.Ast.environment.node.compiler_target
        <> Cabol_common.Ast.CardanoUplcV3
      then
        Error
          [
            D.error ~code:"BW-TARGET" ~origin:D.Domain
              ~message:
                "a CARDANO-UPLC-V3 document is required (no \
                 COMPILER-TARGET. CARDANO-UPLC-V3 found)"
              ();
          ]
      else
        let cli = unchecked_cli unchecked in
        let policy =
          Cabol_common.Check_policy.merge ~cli
            ~source:program.Cabol_common.Ast.environment.node.check_directives
        in
        let config = backend_config lang level in
        (match Cabol_cir.compile ~source_path:filename ~policy config program with
        | Error ds -> Error ds
        | Ok outcome -> outcome_to_result outcome)

let compile_adabasic lang level ~unchecked ~filename src :
    (Backend_artifacts.t * D.t list, D.t list) result =
  let to_ir g =
    match Cabol_adabasic.Adabasic.validators g with
    | [] -> Cabol_adabasic.Adabasic.to_program ~filename src
    | first :: _ ->
        Cabol_adabasic.Adabasic.to_program ~validator:first ~filename src
  in
  match Cabol_adabasic.Adabasic.check ~filename src with
  | Error ds -> Error ds
  | Ok g -> (
      match to_ir g with
      | Error ds -> Error ds
      | Ok prog ->
          (* Wave-5A 1a: merge browser [unchecked] with source
             [PRAGMA SUPPRESS] and forward the check policy (the
             direct [Cardano_ir_lower] call previously dropped
             [unchecked:true] entirely for AdaBasic). *)
          let cli = unchecked_cli unchecked in
          let policy, cabol_checks =
            Cabol_adabasic.Adabasic.resolve_check_policy ~cli
              ~source:(Cabol_adabasic.Adabasic.checks_of_genv g)
          in
          Cabol_common.Check_policy.report policy;
          let cabol_checks =
            Cabol_adabasic.Adabasic.cabol_checks_for_level (Some level)
              cabol_checks
          in
          (match
             Cardano_ir_lower.compile ~requested_optimization:level
               ?cabol_checks (backend_config lang level) prog
           with
          | Error ds -> Error ds
          | Ok outcome -> outcome_to_result outcome))

let compile_lang lang level ~unchecked ~filename src :
    (Backend_artifacts.t * D.t list, D.t list) result =
  let req = Some level in
  match lang with
  | Caboll -> compile_cabol lang level ~unchecked ~filename src
  | Pascard ->
      (* Forward the merged check policy (source switches + unchecked). *)
      let cli = unchecked_cli unchecked in
      let policy =
        match Cabol_pascard.Pascard.resolve_check_policy ~filename src cli with
        | Ok (_, pol) -> pol
        | Error _ -> None
      in
      outcome_to_result
        (Cabol_pascard.Pascard.compile_source_with ?requested_optimization:req
           ?check_policy:policy ~filename src)
  | Adabasic -> compile_adabasic lang level ~unchecked ~filename src
  | Cardalog -> (
      (* Wave-5A 1a: forward [unchecked] like CABOL/PasCard/CardaQL. *)
      match
        Cabol_cardalog.Cardalog.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked) ~filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Karda -> (
      match
        Cabol_karda.Karda.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked) ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Cardaql -> (
      match
        Cabol_cardaql.Cardaql.compile_source ?requested_optimization:req
          ?cabol_checks:
            (Some
               (Cabol_common.Check_policy.merge
                  ~cli:(unchecked_cli unchecked) ~source:[]))
            ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Uplc_c ->
      outcome_to_result
        (Cabol_uplc_c.Uplc_c.compile_source ?requested_optimization:req
           ?cabol_checks:
             (Some
                (Cabol_common.Check_policy.merge
                   ~cli:(unchecked_cli unchecked) ~source:[]))
           ~filename src)
  | Spada -> (
      match
        Cabol_spada.Spada.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked)
          ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Forthano -> (
      (* Forthano's facade takes the optimization as a CLI-style string
         flag ("-O3"); forward the merged check policy like every peer. *)
      match
        Cabol_forthano.Forthano.compile_source
          ~optimization:
            ("-" ^ Cabol_common.Optimization_level.to_string level)
          ?cabol_checks:(policy_or_none unchecked)
          ~emit_source_map:true ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Lamada -> (
      match
        Cabol_lamada.Lamada.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked)
          ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Linada -> (
      match
        Cabol_linada.Linada.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked)
          ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Adatalk -> (
      match
        Cabol_adatalk.Adatalk.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked)
          ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)
  | Obj_uplc -> (
      match
        Cabol_obj_uplc.Obj_uplc.compile_source ?requested_optimization:req
          ?cabol_checks:(policy_or_none unchecked)
          ~path:filename src
      with
      | Error ds -> Error ds
      | Ok outcome -> outcome_to_result outcome)

(** Compile [src] (inline-test blocks already stripped by callers that
    need it). Returns [Ok (artifacts, diagnostics)] on success —
    warnings ride along — or [Error diagnostics]. *)
let compile_source lang ~opt_level ~unchecked src =
  (* Fresh-worker stack-boundary retry (M-3): the deepest first
     compiles (obj-uplC [auction] checked at O3) sit right at the
     V8 worker stack limit before the js_of_ocaml hot functions are
     JIT-warmed, and intermittently (~1/15) raised a bare
     [Stack_overflow] that the backend surfaced as BE-INTERNAL while
     warm compiles always passed. The stack has fully unwound (and
     the compiler-state lock released via [Fun.protect]) by the time
     the exception is caught here, and the first attempt has warmed
     the JIT, so exactly one retry is made; a second overflow
     propagates and is surfaced by name (Printexc.to_string) as
     BE-INTERNAL instead of being silently swallowed. *)
  let attempt () =
    compile_lang lang opt_level ~unchecked ~filename:(filename_of_lang lang) src
  in
  try attempt () with Stack_overflow -> attempt ()

(* ── Request plumbing ─────────────────────────────────────────────── *)

let strip_tests lang src =
  match TS.extract (test_lang lang) src with
  | Ok (stripped, spec) -> (stripped, spec)
  | Error msg -> failwith ("inline test extraction: " ^ msg)

let require_lang fields =
  match str_field fields "lang" with
  | Some s -> (
      match lang_of_string (String.lowercase_ascii s) with
      | Some l -> l
      | None -> failwith ("unknown lang: " ^ s))
  | None -> failwith "missing required field: lang"

let require_source fields =
  match str_field fields "source" with
  | Some s -> s
  | None -> failwith "missing required field: source"

let opt_level fields =
  match opt_level_of_fields fields with
  | Some l -> l
  | None -> (
      match field fields "optLevel" with
      | Some _ -> failwith "invalid optLevel (expected O0..O3 or 0..3)"
      (* Browser default is O3, not the native CLI default O1: the
         unoptimized CABOL lowering is deeply nested and needs several
         MB of V8 stack under js_of_ocaml (default ~1 MB), while O3
         collapses it well below the limit. Explicit optLevel is
         honoured. *)
      | None -> Cabol_common.Optimization_level.O3)

let unchecked_of fields =
  (* Boolean [true] is accepted as [--unchecked=all] alongside the
     canonical string-list form: JS callers (and the CSP browser
     harness) naturally send a mode flag, and silently dropping it
     compiled "unchecked" requests as checked. *)
  let bool_all name =
    match field fields name with Some (`Bool true) -> [ "all" ] | _ -> []
  in
  let from_params = str_list_field fields "unchecked" @ bool_all "unchecked" in
  let from_checks = str_list_field fields "checks" @ bool_all "checks" in
  from_params @ from_checks

let err_json kind message =
  `Assoc [ ("ok", `Bool false); ("error", `Assoc [ ("kind", `String kind); ("message", `String message) ]) ]

let compile_json fields =
  let lang = require_lang fields in
  let (stripped, _) = strip_tests lang (require_source fields) in
  match compile_source lang ~opt_level:(opt_level fields) ~unchecked:(unchecked_of fields) stripped with
  | Error ds -> `Assoc [ ("ok", `Bool false); ("diagnostics", diags_json ds) ]
  | Ok (arts, ds) ->
      let flat = Cli_eval.flat_bytes arts in
      let flat_hex =
        match
          Cabol_uplc.Flat_encode.encode_program
            arts.Backend_artifacts.uplc_program.version
            arts.Backend_artifacts.uplc_program.term
        with
        | None -> None
        | Some bytes ->
            Some
              (String.init (Bytes.length bytes * 2) (fun i ->
                   let b = Char.code (Bytes.get bytes (i / 2)) in
                   let v = if i mod 2 = 0 then b lsr 4 else b land 0x0f in
                   "0123456789abcdef".[v]))
      in
      `Assoc
        [
          ("ok", `Bool (not (has_error ds)));
          ("uplc", `String arts.Backend_artifacts.uplc_text);
          ("sourceMap", match arts.Backend_artifacts.source_map_v3 with Some s -> `String s | None -> `Null);
          ("flatBytes", match flat with Some n -> `Int n | None -> `Null);
          ("flatHex", match flat_hex with Some h -> `String h | None -> `Null);
          ("flat", match (match flat with Some _ -> Cli_eval.flat_bytes arts | None -> None) with Some _ -> `Bool true | None -> `Bool false);
          ("diagnostics", diags_json ds);
          ("optimization", `String (Cabol_common.Optimization_level.to_string arts.Backend_artifacts.effective_optimization));
        ]

let symbols_of_artifacts arts =
  match arts.Backend_artifacts.source_map_v3 with
  | None -> []
  | Some sm -> (
      try
        match J.from_string sm with
        | `Assoc fields -> (
            match field fields "names" with
            | Some (`List xs) ->
                List.filter_map
                  (function `String s -> Some s | _ -> None) xs
            | _ -> [])
        | _ -> []
      with _ -> [])

let check_json fields =
  let lang = require_lang fields in
  let (stripped, _) = strip_tests lang (require_source fields) in
  match compile_source lang ~opt_level:(opt_level fields) ~unchecked:(unchecked_of fields) stripped with
  | Error ds -> `Assoc [ ("ok", `Bool false); ("diagnostics", diags_json ds); ("symbols", `List []) ]
  | Ok (arts, ds) ->
      let symbols = symbols_of_artifacts arts in
      `Assoc
        [
          ("ok", `Bool (not (has_error ds)));
          ("diagnostics", diags_json ds);
          ("symbols", `List (List.map (fun s -> `String s) symbols));
        ]

let data_of_hex_opt fields name =
  match str_field fields name with
  | None -> None
  | Some hex -> (
      match Cli_eval.parse_data hex with
      | Ok d -> Some d
      | Error msg -> failwith (name ^ ": " ^ msg))

let context_data_of fields =
  match data_of_hex_opt fields "context" with
  | Some d -> d
  | None ->
      Cli_eval.spending_context_data
        ~datum:(data_of_hex_opt fields "datum")
        ~redeemer:(data_of_hex_opt fields "redeemer")

let verdict_of_eval = function
  | Eval_reference.Success _ -> "accept"
  | Eval_reference.Failure _ -> "reject"
  | Eval_reference.Unsupported _ -> "unsupported"

let trace_of_eval = function
  | Eval_reference.Success v ->
      "Success " ^ Eval_reference.string_of_outcome (Eval_reference.Success v)
  | other -> Eval_reference.string_of_outcome other

(** Compile [src] and step it to completion on the DAP CEK engine to
    obtain the Cardano-exact Plutus V3 ExBudget (see [Dap_engine] and
    [Plutus_v3_cost_model]). Budget values are [Int64.t] internally
    (js_of_ocaml [int] is 32-bit) and serialized below as Yojson
    [`Intlit], so JS receives exact JSON numbers with no 32-bit
    truncation. *)
let dap_budget_of lang arts ~arg_constant =
  let compiled : Cabol_dap.Dap_compile.compiled =
    {
      program = arts.Backend_artifacts.uplc_program;
      source_map = arts.Backend_artifacts.source_map_v3;
      spans = [];
      language_id = lang_name lang;
      source_path = filename_of_lang lang;
    }
  in
  let sess = Cabol_dap.Dap_engine.create compiled ~arg:arg_constant in
  ignore (Cabol_dap.Dap_engine.continue_run sess);
  Cabol_dap.Dap_engine.budget sess

let eval_json fields =
  let lang = require_lang fields in
  let (stripped, _) = strip_tests lang (require_source fields) in
  match compile_source lang ~opt_level:(opt_level fields) ~unchecked:(unchecked_of fields) stripped with
  | Error ds -> `Assoc [ ("ok", `Bool false); ("diagnostics", diags_json ds) ]
  | Ok (arts, _) ->
      let ctx = context_data_of fields in
      let outcome = Eval_reference.evaluate_validator_with_data arts ctx in
      let budget =
        dap_budget_of lang arts ~arg_constant:(Cabol_uplc.Uplc_ast.Data ctx)
      in
      `Assoc
        [
          ("ok", `Bool true);
          ("verdict", `String (verdict_of_eval outcome));
          ("cpu", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.cpu));
          ("mem", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.mem));
          ("trace", `String (trace_of_eval outcome));
          ("diagnostics", `List []);
        ]

let counterexample_json = function
  | TR.Pass -> `Null
  | TR.Fail { case_index; shrunk_steps; counterexample; verdict; detail } ->
      `Assoc
        [
          ("caseIndex", match case_index with Some i -> `Int i | None -> `Null);
          ("shrunkSteps", `Int shrunk_steps);
          ("assignments",
           `List
             (List.map
                (fun (name, lit) ->
                  `Assoc [ ("field", `String name); ("value", `String (TS.pp_literal lit)) ])
                counterexample));
          ("detail", `String detail);
          ( "verdict",
            `Assoc
              [
                ("accepted", `Bool verdict.TR.accepted);
                ("unsupported", match verdict.TR.unsupported with Some s -> `String s | None -> `Null);
                ("cpu", match verdict.TR.cpu with Some n -> `Int n | None -> `Null);
                ("mem", match verdict.TR.mem with Some n -> `Int n | None -> `Null);
              ] );
        ]

let test_json fields =
  let lang = require_lang fields in
  let src = require_source fields in
  let (stripped, spec) = strip_tests lang src in
  let cases = match int_field fields "cases" with Some n when n > 0 -> n | _ -> 100 in
  let seed =
    match int_field fields "seed" with
    | Some n -> Int64.of_int n
    | None -> Cabol_testing.Test_cli.default_seed
  in
  let max_shrinks =
    match int_field fields "maxShrinks" with Some n when n >= 0 -> n | _ -> 500
  in
  match compile_source lang ~opt_level:(opt_level fields) ~unchecked:(unchecked_of fields) stripped with
  | Error ds -> `Assoc [ ("ok", `Bool false); ("diagnostics", diags_json ds) ]
  | Ok (arts, _) ->
      let config : TR.config = { cases; seed; max_shrinks; pluc = false } in
      let result = TR.run (test_lang lang) arts spec config in
      let first_fail =
        List.find_opt
          (fun (c : TR.case_result) ->
            match c.TR.outcome with TR.Fail _ -> true | TR.Pass -> false)
          result.TR.results
      in
      let cex =
        match first_fail with
        | Some c -> counterexample_json c.TR.outcome
        | None -> `Null
      in
      let results =
        `List
          (List.map
             (fun (c : TR.case_result) ->
               let (status, detail) =
                 match c.TR.outcome with
                 | TR.Pass -> ("pass", "")
                 | TR.Fail { detail; _ } -> ("fail", detail)
               in
               `Assoc
                 [
                   ("name", `String c.TR.name);
                   ("status", `String status);
                   ("detail", `String detail);
                 ])
             result.TR.results)
      in
      `Assoc
        [
          ("ok", `Bool (result.TR.cases_failed = 0));
          ("passed", `Int result.TR.cases_passed);
          ("failed", `Int result.TR.cases_failed);
          ("seed", `String (Int64.to_string seed));
          ("counterexample", cex);
          ("results", results);
        ]

(* ── DAP stepping (stateful sessions) ─────────────────────────────── *)

let dap_sessions : (int, Cabol_dap.Dap_engine.t) Hashtbl.t = Hashtbl.create 16
let next_session = ref 0

let loc_json = function
  | None -> `Null
  | Some (l : Cabol_dap.Dap_engine.loc) ->
      `Assoc
        [
          ("file", `String l.Cabol_dap.Dap_engine.file);
          ("line", `Int l.Cabol_dap.Dap_engine.line);
          ("column", `Int l.Cabol_dap.Dap_engine.column);
        ]

let outcome_json = function
  | Cabol_dap.Dap_engine.Stopped reason -> ("stopped", reason)
  | Cabol_dap.Dap_engine.Finished v -> ("finished", Eval_reference.string_of_outcome v)

let dap_state_json session_id sess outcome =
  let (kind, detail) = outcome_json outcome in
  let value =
    match outcome with
    | Cabol_dap.Dap_engine.Finished v ->
        `String (Eval_reference.string_of_outcome v)
    | Cabol_dap.Dap_engine.Stopped _ -> `Null
  in
  let budget = Cabol_dap.Dap_engine.budget sess in
  let frames =
    `List
      (List.map
         (fun (f : Cabol_dap.Dap_engine.frame) ->
           `Assoc
             [
               ("id", `Int f.Cabol_dap.Dap_engine.frame_id);
               ("name", `String f.Cabol_dap.Dap_engine.frame_name);
               ("loc", loc_json f.Cabol_dap.Dap_engine.frame_loc);
             ])
         (Cabol_dap.Dap_engine.frames sess))
  in
  let locals =
    match Cabol_dap.Dap_engine.frames sess with
    | [] -> `List []
    | top :: _ ->
        `List
          (List.map
             (fun (name, v) ->
               `Assoc
                 [
                   ("name", `String name);
                   ("value", `String (Cabol_dap.Dap_engine.format_value v));
                 ])
             (Cabol_dap.Dap_engine.locals_of_frame top))
  in
  `Assoc
    [
      ("ok", `Bool true);
      ("session", `Int session_id);
      ("stopped", `Bool (kind = "stopped"));
      ("finished", `Bool (Cabol_dap.Dap_engine.is_finished sess));
      ("outcome", `String kind);
      ("detail", `String detail);
      ("value", value);
      ("loc", loc_json (Cabol_dap.Dap_engine.current_loc sess));
      ("frames", frames);
      ("locals", locals);
      ( "budget",
        `Assoc
          [
            ("cpu", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.cpu));
            ("mem", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.mem));
            ("deltaCpu", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.delta_cpu));
            ("deltaMem", `Intlit (Int64.to_string budget.Cabol_dap.Dap_engine.delta_mem));
            ("steps", `Int budget.Cabol_dap.Dap_engine.steps);
            ("lastKind", `String budget.Cabol_dap.Dap_engine.last_kind);
          ] );
      ("depth", `Int (Cabol_dap.Dap_engine.depth sess));
    ]

let dap_get fields =
  match int_field fields "session" with
  | Some id -> (
      match Hashtbl.find_opt dap_sessions id with
      | Some sess -> (id, sess)
      | None -> failwith ("unknown dap session: " ^ string_of_int id))
  | None -> failwith "missing required field: session"

let dap_step_json fields =
  let op =
    match str_field fields "op" with
    | Some o -> String.lowercase_ascii o
    | None -> "stepIn"
  in
  match op with
  | "init" | "launch" | "start" ->
      let lang = require_lang fields in
      let (stripped, _) = strip_tests lang (require_source fields) in
      (match compile_source lang ~opt_level:(opt_level fields) ~unchecked:(unchecked_of fields) stripped with
      | Error ds -> `Assoc [ ("ok", `Bool false); ("diagnostics", diags_json ds) ]
      | Ok (arts, _) ->
          let compiled : Cabol_dap.Dap_compile.compiled =
            {
              program = arts.Backend_artifacts.uplc_program;
              source_map = arts.Backend_artifacts.source_map_v3;
              spans = [];
              language_id = lang_name lang;
              source_path = filename_of_lang lang;
            }
          in
          let arg = Cabol_uplc.Uplc_ast.Data (context_data_of fields) in
          let sess = Cabol_dap.Dap_engine.create compiled ~arg in
          incr next_session;
          let id = !next_session in
          Hashtbl.replace dap_sessions id sess;
          let outcome = Cabol_dap.Dap_engine.run_to_entry sess in
          dap_state_json id sess outcome)
  | "close" ->
      let (id, _) = dap_get fields in
      Hashtbl.remove dap_sessions id;
      `Assoc [ ("ok", `Bool true); ("session", `Int id); ("closed", `Bool true) ]
  | "evaluate" ->
      let (id, sess) = dap_get fields in
      let frame_id =
        match int_field fields "frameId" with Some n -> n | None -> 0
      in
      let expr =
        match str_field fields "expression" with
        | Some e -> e
        | None -> failwith "missing required field: expression"
      in
      (match Cabol_dap.Dap_engine.evaluate sess ~frame_id expr with
      | Ok rendered ->
          `Assoc
            [ ("ok", `Bool true); ("session", `Int id); ("result", `String rendered) ]
      | Error msg -> err_json "dap_evaluate" msg)
  | "stepin" | "step_in" | "step" ->
      let (id, sess) = dap_get fields in
      dap_state_json id sess (Cabol_dap.Dap_engine.step_in sess)
  | "stepover" | "step_over" ->
      let (id, sess) = dap_get fields in
      dap_state_json id sess (Cabol_dap.Dap_engine.step_over sess)
  | "stepout" | "step_out" ->
      let (id, sess) = dap_get fields in
      dap_state_json id sess (Cabol_dap.Dap_engine.step_out sess)
  | "continue" | "run" ->
      let (id, sess) = dap_get fields in
      dap_state_json id sess (Cabol_dap.Dap_engine.continue_run sess)
  | other -> failwith ("unknown dapStep op: " ^ other)

(* ── Raw UPLC evaluation ([evalUplc]) ─────────────────────────────── *)

(** Test/parity surface: evaluate a textual UPLC term through the same
    [Eval_reference] the validators use and return the normalized
    outcome ([bool] / [bytes] hex / [int] decimal string / [failure] /
    [unsupported]). Grammar (prefix, fully parenthesized):

    [(program VERSION term)] with
    [term ::= (con integer DEC) | (con bool True|False)
            | (con bytestring #HEX) | (con string "...") | (con unit ())
            | (builtin NAME) | (lam VAR term) | (var VAR)
            | (apply term term) | (delay term) | (force term)
            | (error)]

    Builtin names follow [Uplc_ast.string_of_builtin] for the crypto
    and common builtins in [builtin_of_name]. This is how
    [test_worker.mjs] pins full Plutus V3/PV11 crypto parity between
    the browser bundle ([cabol_crypto.wasm] provider) and the native
    evaluator without going through a source language. *)

module U = Cabol_uplc.Uplc_ast

let builtin_of_name = function
  | "sha2_256" -> Some U.Sha2_256
  | "sha3_256" -> Some U.Sha3_256
  | "keccak_256" -> Some U.Keccak_256
  | "blake2b_256" -> Some U.Blake2b_256
  | "blake2b_224" -> Some U.Blake2b_224
  | "ripemd_160" -> Some U.Ripemd_160
  | "verifyEd25519Signature" -> Some U.VerifyEd25519Signature
  | "verifyEcdsaSecp256k1Signature" -> Some U.VerifyEcdsaSecp256k1Signature
  | "verifySchnorrSecp256k1Signature" -> Some U.VerifySchnorrSecp256k1Signature
  | "bls12_381_G1_add" -> Some U.Bls12_381_G1_add
  | "bls12_381_G1_neg" -> Some U.Bls12_381_G1_neg
  | "bls12_381_G1_scalarMul" -> Some U.Bls12_381_G1_scalarMul
  | "bls12_381_G1_equal" -> Some U.Bls12_381_G1_equal
  | "bls12_381_G1_hashToGroup" -> Some U.Bls12_381_G1_hashToGroup
  | "bls12_381_G1_compress" -> Some U.Bls12_381_G1_compress
  | "bls12_381_G1_uncompress" -> Some U.Bls12_381_G1_uncompress
  | "bls12_381_G2_add" -> Some U.Bls12_381_G2_add
  | "bls12_381_G2_neg" -> Some U.Bls12_381_G2_neg
  | "bls12_381_G2_scalarMul" -> Some U.Bls12_381_G2_scalarMul
  | "bls12_381_G2_equal" -> Some U.Bls12_381_G2_equal
  | "bls12_381_G2_hashToGroup" -> Some U.Bls12_381_G2_hashToGroup
  | "bls12_381_G2_compress" -> Some U.Bls12_381_G2_compress
  | "bls12_381_G2_uncompress" -> Some U.Bls12_381_G2_uncompress
  | "bls12_381_millerLoop" -> Some U.Bls12_381_millerLoop
  | "bls12_381_mulMlResult" -> Some U.Bls12_381_mulMlResult
  | "bls12_381_finalVerify" -> Some U.Bls12_381_finalVerify
  | "equalsByteString" -> Some U.EqualsByteString
  | "appendByteString" -> Some U.AppendByteString
  | "lengthOfByteString" -> Some U.LengthOfByteString
  | "countSetBits" -> Some U.CountSetBits
  | "findFirstSetBit" -> Some U.FindFirstSetBit
  | "expModInteger" -> Some U.ExpModInteger
  | "andByteString" -> Some U.AndByteString
  | "orByteString" -> Some U.OrByteString
  | "xorByteString" -> Some U.XorByteString
  | "complementByteString" -> Some U.ComplementByteString
  | "shiftByteString" -> Some U.ShiftByteString
  | "rotateByteString" -> Some U.RotateByteString
  | "readBit" -> Some U.TestBitByteString
  | "writeBits" -> Some U.WriteBitByteString
  | "replicateByte" -> Some U.ReplicateByte
  | "integerToByteString" -> Some U.IntegerToByteString
  | "byteStringToInteger" -> Some U.ByteStringToInteger
  | "addInteger" -> Some U.AddInteger
  | "subtractInteger" -> Some U.SubtractInteger
  | "multiplyInteger" -> Some U.MultiplyInteger
  | "equalsInteger" -> Some U.EqualsInteger
  | "lessThanInteger" -> Some U.LessThanInteger
  | "lessThanEqualsInteger" -> Some U.LessThanEqualsInteger
  | "ifThenElse" -> Some U.IfThenElse
  | _ -> None

type uplc_tok = UL | UR | UAtom of string | UStr of string

let lex_uplc s =
  let n = String.length s in
  let is_sep c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '(' || c = ')'
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      match s.[i] with
      | ' ' | '\t' | '\n' | '\r' -> go (i + 1) acc
      | '(' -> go (i + 1) (UL :: acc)
      | ')' -> go (i + 1) (UR :: acc)
      | '"' ->
          let buf = Buffer.create 16 in
          let rec str j =
            if j >= n then failwith "evalUplc: unterminated string"
            else
              match s.[j] with
              | '"' -> (Buffer.contents buf, j + 1)
              | '\\' when j + 1 < n -> (
                  (match s.[j + 1] with
                   | 'n' -> Buffer.add_char buf '\n'
                   | 't' -> Buffer.add_char buf '\t'
                   | c -> Buffer.add_char buf c);
                  str (j + 2))
              | c ->
                  Buffer.add_char buf c;
                  str (j + 1)
          in
          let value, j = str (i + 1) in
          go j (UStr value :: acc)
      | _ ->
          let j = ref i in
          while !j < n && not (is_sep s.[!j]) do
            incr j
          done;
          go !j (UAtom (String.sub s i (!j - i)) :: acc)
  in
  go 0 []

let parse_uplc_program text =
  let toks = Array.of_list (lex_uplc text) in
  let pos = ref 0 in
  let next () =
    if !pos >= Array.length toks then failwith "evalUplc: unexpected end of input"
    else
      let t = toks.(!pos) in
      incr pos;
      t
  in
  let expect_l () =
    match next () with UL -> () | _ -> failwith "evalUplc: expected ("
  in
  let expect_r () =
    match next () with UR -> () | _ -> failwith "evalUplc: expected )"
  in
  let atom () =
    match next () with
    | UAtom a -> a
    | _ -> failwith "evalUplc: expected atom"
  in
  let fresh = ref 0 in
  let hex_bytes hex =
    let len = String.length hex in
    if len mod 2 <> 0 then failwith "evalUplc: odd-length bytestring";
    let digit c =
      match c with
      | '0' .. '9' -> Char.code c - Char.code '0'
      | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
      | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
      | _ -> failwith "evalUplc: bad hex digit"
    in
    Bytes.init (len / 2) (fun i ->
        Char.chr ((digit hex.[2 * i] * 16) + digit hex.[(2 * i) + 1]))
  in
  let const_of () : U.constant =
    match atom () with
    | "integer" -> U.Integer (Z.of_string (atom ()))
    | "bool" -> (
        match atom () with
        | "True" -> U.Bool true
        | "False" -> U.Bool false
        | other -> failwith ("evalUplc: bad bool " ^ other))
    | "bytestring" -> (
        match atom () with
        | a when String.length a >= 1 && a.[0] = '#' ->
            U.ByteString (hex_bytes (String.sub a 1 (String.length a - 1)))
        | _ -> failwith "evalUplc: bytestring must be #hex")
    | "string" -> (
        match next () with
        | UStr s -> U.String s
        | _ -> failwith "evalUplc: expected string literal")
    | "unit" ->
        expect_l ();
        expect_r ();
        U.Unit
    | other -> failwith ("evalUplc: unsupported const type " ^ other)
  in
  let rec term_of env : U.term =
    expect_l ();
    match atom () with
    | "con" ->
        let c = const_of () in
        expect_r ();
        U.Constant c
    | "builtin" -> (
        let name = atom () in
        expect_r ();
        match builtin_of_name name with
        | Some b -> U.Builtin b
        | None -> failwith ("evalUplc: unknown builtin " ^ name))
    | "lam" ->
        let var = atom () in
        incr fresh;
        let unique = !fresh in
        let body = term_of ((var, unique) :: env) in
        expect_r ();
        U.Lambda (U.Name (var, unique), body)
    | "var" -> (
        let var = atom () in
        expect_r ();
        match List.assoc_opt var env with
        | Some unique -> U.Var (U.Name (var, unique))
        | None -> failwith ("evalUplc: unbound var " ^ var))
    | "apply" ->
        let f = term_of env in
        let a = term_of env in
        expect_r ();
        U.Apply (f, a)
    | "delay" ->
        let t = term_of env in
        expect_r ();
        U.Delay t
    | "force" ->
        let t = term_of env in
        expect_r ();
        U.Force t
    | "error" ->
        expect_r ();
        U.Error
    | other -> failwith ("evalUplc: unknown term head " ^ other)
  in
  expect_l ();
  (match atom () with
   | "program" -> ()
   | other -> failwith ("evalUplc: expected program, got " ^ other));
  (* R2 WASM: honor the declared program version instead of
     silently discarding it for (1,1,0). *)
  let version_text = atom () in
  let version =
    match String.split_on_char '.' version_text with
    | [ a; b; c ] -> (
        match (int_of_string_opt a, int_of_string_opt b, int_of_string_opt c) with
        | Some x, Some y, Some z -> (x, y, z)
        | _ -> failwith ("evalUplc: malformed version " ^ version_text))
    | _ -> failwith ("evalUplc: malformed version " ^ version_text)
  in
  let term = term_of [] in
  expect_r ();
  if !pos <> Array.length toks then failwith "evalUplc: trailing tokens";
  U.mk_program ~version term

let hex_of_bytes bs =
  let buf = Buffer.create (Bytes.length bs * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bs;
  Buffer.contents buf

let eval_uplc_json fields =
  let text =
    match str_field fields "uplc" with
    | Some s -> s
    | None -> (
        match str_field fields "source" with
        | Some s -> s
        | None -> failwith "missing required field: uplc")
  in
  let program = parse_uplc_program text in
  let version_text =
    let x, y, z = program.U.version in
    Printf.sprintf "%d.%d.%d" x y z
  in
  let base kind fields' =
    `Assoc
      (("ok", `Bool true) :: ("kind", `String kind)
       :: ("version", `String version_text) :: fields')
  in
  match Eval_reference.run program with
  | Eval_reference.Success (Eval_reference.VConst (U.Bool b)) ->
      base "bool" [ ("value", `Bool b) ]
  | Eval_reference.Success (Eval_reference.VConst (U.ByteString bs)) ->
      base "bytes" [ ("hex", `String (hex_of_bytes bs)) ]
  | Eval_reference.Success (Eval_reference.VConst (U.Integer z)) ->
      base "int" [ ("value", `String (Z.to_string z)) ]
  | Eval_reference.Success (Eval_reference.VConst (U.String s)) ->
      base "string" [ ("value", `String s) ]
  | Eval_reference.Success (Eval_reference.VConst U.Unit) -> base "unit" []
  | Eval_reference.Success v ->
      base "other"
        [ ("value", `String (Eval_reference.string_of_outcome (Eval_reference.Success v))) ]
  | Eval_reference.Failure msg -> base "failure" [ ("message", `String msg) ]
  | Eval_reference.Unsupported msg ->
      base "unsupported" [ ("message", `String msg) ]

(* ── Dispatcher ───────────────────────────────────────────────────── *)

let dispatch_json (request : J.t) : J.t =
  let fields = merge_params request in
  let method_ =
    match str_field fields "method" with
    | Some m -> String.lowercase_ascii m
    | None -> (
        match str_field fields "op" with
        | Some _ -> "dapstep"
        | None -> failwith "missing required field: method")
  in
  let response =
    match method_ with
    | "compile" -> compile_json fields
    | "check" -> check_json fields
    | "eval" | "evaluate" -> eval_json fields
    | "evaluplc" -> eval_uplc_json fields
    | "test" -> test_json fields
    | "dapstep" | "dap" -> dap_step_json fields
    | "ping" ->
        `Assoc
          [
            ("ok", `Bool true);
            ("engine", `String "cabol-browser-worker");
            ("languages",
             `List
               (List.map
                  (fun l -> `String (lang_name l))
                  [ Caboll; Pascard; Adabasic; Cardalog; Karda; Cardaql; Uplc_c;
                    Spada; Forthano; Lamada; Linada; Adatalk; Obj_uplc ]));
          ]
    | other -> failwith ("unknown method: " ^ other)
  in
  (* Echo the request id when present (JSON-RPC style). *)
  (match field fields "id" with
  | Some id -> (
      match response with
      | `Assoc rs ->
          `Assoc (("id", id) :: List.filter (fun (k, _) -> k <> "id") rs)
      | other -> other)
  | None -> response)

(** R2 WASM: classify a [Failure] message from the JS stub layer.
    The old hardcoded length (25) never matched the 22-char prefix
    [Unsupported_in_browser], so stub failures were misreported as
    generic errors. *)
let unsupported_failure_kind msg =
  let prefix = "Unsupported_in_browser" in
  if
    String.length msg >= String.length prefix
    && String.sub msg 0 (String.length prefix) = prefix
  then "unsupported_in_browser"
  else "error"

let dispatch (request_json : string) : string =
  (* R2 WASM: echo the incoming request [id] on error responses too
     (success responses already echo it in [dispatch_json]). *)
  let request_id =
    try
      match field (merge_params (J.from_string request_json)) "id" with
      | Some id -> Some id
      | None -> None
    with _ -> None
  in
  let with_id json =
    match request_id with
    | None -> json
    | Some id -> (
        match json with
        | `Assoc fields ->
            `Assoc (("id", id) :: List.filter (fun (k, _) -> k <> "id") fields)
        | other -> other)
  in
  let err kind msg = J.to_string (with_id (err_json kind msg)) in
  try
    let request = J.from_string request_json in
    J.to_string (dispatch_json request)
  with
  | Unsupported_in_browser msg -> err "unsupported_in_browser" msg
  | Failure msg -> err (unsupported_failure_kind msg) msg
  | Invalid_argument msg ->
      err "error"
        ("internal error: " ^ msg
         ^ " (internal compiler error — please report)")
  | Assert_failure _ as exn ->
      err "error"
        ("internal error: " ^ Printexc.to_string exn
         ^ " (internal compiler error — please report)")
  | exn ->
      err "error"
        ("internal error: " ^ Printexc.to_string exn
         ^ " (internal compiler error — please report)")

(** Typed-entry convenience used by the JS binding layer: build a
    request object for [method_] from [fields] and dispatch it. *)
let call method_ fields =
  let req = ("method", `String method_) :: fields in
  J.to_string (dispatch_json (`Assoc req))

let languages =
  [ "cabol"; "pascard"; "adabasic"; "cardalog"; "karda"; "cardaql"; "uplc-c";
    "spada"; "forthano"; "lamada"; "linada"; "adatalk"; "obj-uplc" ]
