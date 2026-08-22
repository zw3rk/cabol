(** AdaBasic CLI — line-oriented surface → UPLC + residual eval (W8).

    Product-ish invoke path for the AdaBasic teaching frontend. Mirrors the
    PasCard CLI shape, but the AdaBasic surface is a teaching dialect and the
    standout feature is the {e residual-sum} mode: a top-level
    [REQUIRE SUM [a, b, ...] >= N] program lowers to a real on-chain list walk
    (headList/tailList/unIData + PAdd + PLte), not a host-folded boolean.

    {[
      adabasic compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] \
        [--mode=host|residual]
      adabasic eval FILE.abas
      adabasic cost FILE.abas
      adabasic check FILE.abas
      adabasic parse FILE.abas
      adabasic explain FILE.abas
      adabasic format FILE.abas
      adabasic version
      adabasic help
    ]}

    Reads a [.abas]/[.txt] file or stdin. [compile] writes the UPLC text (or
    [.uplc.map] sidecar with [--source-map]) and prints a short residual
    summary line when the program is a residual sum. [cost] measures ledger
    execution units via [pluc --costs-stdout] (requires pluc on PATH).
    [explain] emits a checked-Core structural walk for canonical CONTRACT
    input and preserves the prose BasicIR walk for legacy PROGRAM input;
    [format] pretty-prints the parsed surface back to canonical keyword form
    (ABAS-0 formatter round-trip). Both parse the source before lowering;
    legacy parse errors retain the [line N:] form, while located-syntax errors
    include filename, line, and column. *)

open Cabol_adabasic
open Cabol_backend

let version_string =
  Printf.sprintf "adabasic %s (language_id=%s)" Adabasic.language_version
    Adabasic.language_id

let usage () =
  List.iter prerr_endline
    [ "Usage:";
      "  adabasic compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] [--mode=host|residual]";
      "  adabasic contract compile FILE.abas --validator Claim --beneficiary-hex HEX --deadline INTEGER --minimum INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic contract check FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic contract eval FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract cost FILE.abas --validator VALIDATOR [policy flags] [live-context flags]";
      "  adabasic contract format FILE.abas";
      "  adabasic contract explain FILE.abas --validator VALIDATOR [policy flags]";
      "  adabasic program compile FILE.abas [-o OUT.uplc] [--source-map] [--blueprint] [--mode=host|residual]";
      "  adabasic compile-contract FILE.abas --validator Vesting --beneficiary-hex HEX --deadline INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Claim --beneficiary-hex HEX --deadline INTEGER --minimum INTEGER -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Cancel --custodian-hex HEX -o OUT.uplc [--emit-flat]";
      "  adabasic compile-contract FILE.abas --validator Authorize --signer-a-hex HEX --signer-b-hex HEX --signer-c-hex HEX -o OUT.uplc [--emit-flat]";
      "    compile-contract writes OUT.uplc, OUT.compact.uplc, and OUT.uplc.map.";
      "    --emit-flat additionally writes OUT.flat and OUT.double-cbor.hex.";
      "  adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N]";
      "  adabasic cost FILE.abas";
      "  adabasic check FILE.abas";
      "  adabasic parse FILE.abas";
      "  adabasic explain FILE.abas";
      "  adabasic format FILE.abas";
      "  adabasic version";
      "  adabasic help";
      "  existing generic commands retain compatibility behavior during migration (compile, compile-contract, check, format, explain, eval, cost).";
      "  compile --mode filters by residual-honesty mode: host or residual." ]

let print_diagnostics (diags : Diagnostic.t list) =
  List.iter (fun d -> prerr_endline (Diagnostic.to_string d)) diags

(** W5-008: the [--mode=host|residual] filter selects which residual-honesty
    mode [compile] reports/admits.

    - [Mode_host] — the compiler decides accept/reject (host fold); only a
      [Host_fold] artifact satisfies it.
    - [Mode_residual] — the on-chain CEK decides via a primop list walk; only a
      [Residual] artifact satisfies it.
    - [Mode_any] — default: no filter, any artifact reports its own mode. *)
type mode_filter = Mode_host | Mode_residual | Mode_any

let mode_filter_of_string = function
  | "host" | "host-fold" -> Ok Mode_host
  | "residual" -> Ok Mode_residual
  | _ -> Error "adabasic compile --mode: expected host|residual"

(** Map a stamped artifact [residual_mode] to the honest short label printed
    on the compile/cost summary line. Falls back to ["host-fold"] for legacy
    artifacts that predate W5-014 (the [None] case): a residual program is
    always stamped [Some Residual] by [Residual.config_for], so [None] can
    only be a host fold. *)
let mode_label (arts : Backend_artifacts.t) : string =
  (* Short filter label (legacy --mode=host|residual). *)
  match arts.residual_mode with
  | Some Backend_artifacts.Host_fold -> "host-fold"
  | Some Backend_artifacts.Residual -> "residual"
  | Some Backend_artifacts.Fixture_residual -> "fixture-residual"
  | None -> "host-fold"

(** W8-004 bracketed honesty stamp for compile summaries. *)
let mode_stamp (arts : Backend_artifacts.t) : string =
  Backend_artifacts.cli_stamp_of_option arts.residual_mode

(** Does [filter] admit [arts]'s stamped residual mode?

    - [Mode_host] admits [Host_fold] (and legacy [None], which is a host fold)
      but {e rejects} a genuine [Residual] artifact.
    - [Mode_residual] admits [Residual] only.
    - [Mode_any] admits anything (no filter). *)
let mode_admits (filter : mode_filter) (arts : Backend_artifacts.t) : bool =
  match (filter, arts.residual_mode) with
  | Mode_any, _ -> true
  | Mode_host, Some Residual -> false
  | Mode_host, _ -> true
  | Mode_residual, Some Residual -> true
  | Mode_residual, _ -> false

let write_text ~path text =
  Out_channel.with_open_text path (fun oc ->
      output_string oc text;
      if text = "" || text.[String.length text - 1] <> '\n' then
        output_char oc '\n')

let write_uplc ~path_opt text =
  match path_opt with
  | None ->
      print_string text;
      if text = "" || text.[String.length text - 1] <> '\n' then print_newline ()
  | Some path -> write_text ~path text

let read_stdin () = In_channel.input_all stdin

(** Read a source file, or stdin when [path] is ["-"]. Mirrors the convention
    used by Cabol's own CLI entry points. *)
let read_file path =
  if path = "-" then Ok (read_stdin ())
  else
    try Ok (In_channel.with_open_text path In_channel.input_all)
    with Sys_error msg -> Error msg

let default_uplc_path (src : string) : string =
  let base =
    if Filename.check_suffix src ".abas" then Filename.chop_suffix src ".abas"
    else if Filename.check_suffix src ".txt" then Filename.chop_suffix src ".txt"
    else src
  in
  base ^ ".uplc"

let cmd_version () =
  print_endline version_string;
  0

(** Print a teaching summary of a parsed program: name, purpose, body kind. *)
let body_kind (s : Basic_ir.stmt) : string =
  match s with
  | Accept -> "accept"
  | Reject _ -> "reject"
  | Dim _ -> "dim"
  | Require _ -> "require"
  | Require_cardano _ -> "require-cardano"
  | If_then _ -> "if"
  | Evaluate _ -> "evaluate"
  | For_each _ -> "for"
  | Residual_sum _ -> "residual-sum"
  | Residual_for _ -> "residual-for"
  | Map_dim _ -> "map"
  | Residual_map_sum _ -> "residual-map-sum"
  | Tx_output_dim _ -> "tx-outputs"
  | Residual_tx_outputs _ -> "residual-tx-outputs"
  | Residual_sc_outputs_foreach _ -> "residual-sc-outputs-foreach"

let purpose_kind (p : Cabol_kernel.Script_context.purpose option) : string =
  match p with
  | None -> "None (default Spending at compile)"
  | Some purp -> "Some " ^ Cabol_kernel.Script_context.purpose_to_string purp

type cli_surface_route = Located_syntax | Legacy_surface

let first_token_route (lines : Syntax.logical_line list) =
  let rec loop = function
    | [] -> None
    | line :: rest ->
        (match Syntax.logical_tokens line with
         | { Syntax.kind = Syntax.Keyword Syntax.Contract; _ } :: _ ->
             Some Located_syntax
         | _ :: _ -> Some Legacy_surface
         | _ -> loop rest)
  in
  loop lines

(** Select the public parse/format surface from the first located token.

    The full lex normally supplies the decision.  On a lexical error, probe
    physical lines through the same lexer up to the error position so a
    malformed CONTRACT still receives the located parser diagnostic instead
    of being misreported by the legacy PROGRAM scanner. *)
let cli_surface_route ~filename source =
  match Syntax.lex ~filename source with
  | Ok lines ->
      (match first_token_route lines with
       | Some route -> route
       | None -> Legacy_surface)
  | Error lexical_error ->
      let physical_lines = String.split_on_char '\n' source in
      let rec probe line_number = function
        | [] -> Legacy_surface
        | line :: rest ->
            let probe_line =
              if line_number = lexical_error.span.start.line then
                let length =
                  min (String.length line)
                    (max 0 (lexical_error.span.start.column - 1))
                in
                String.sub line 0 length
              else line
            in
            (match Syntax.lex ~filename probe_line with
             | Ok lines ->
                 (match first_token_route lines with
                  | Some route -> route
                  | None -> probe (line_number + 1) rest)
             | Error _ -> Legacy_surface)
      in
      probe 1 physical_lines

let reject_contract_for_legacy_command ~command ~filename source =
  match cli_surface_route ~filename source with
  | Located_syntax ->
      Printf.eprintf
        "[ABAS-CLI-CONTRACT-ROUTE] adabasic %s is the legacy PROGRAM route; for canonical CONTRACT input, use: adabasic compile-contract FILE.abas --validator ...\n"
        command;
      true
  | Legacy_surface -> false

let located_purpose = function
  | Syntax_ast.Spending -> "SPENDING"
  | Syntax_ast.Minting -> "MINTING"
  | Syntax_ast.Certifying -> "CERTIFYING"
  | Syntax_ast.Rewarding -> "REWARDING"
  | Syntax_ast.Voting -> "VOTING"
  | Syntax_ast.Proposing -> "PROPOSING"
  | Syntax_ast.Unsupported_purpose identifier -> identifier.spelling

let located_target (program : Syntax_ast.program) =
  match program.target with
  | Some target -> target.spelling
  | None -> "<none>"

let print_located_parse_summary (program : Syntax_ast.program) =
  Printf.printf "contract: %s\n" program.envelope.name.spelling;
  Printf.printf "target: %s\n" (located_target program);
  Printf.printf "validators: %d\n" (List.length program.validators);
  List.iteri
    (fun index (validator : Syntax_ast.validator) ->
      Printf.printf "validator %d: %s (purpose: %s, body items: %d)\n"
        (index + 1) validator.name.spelling (located_purpose validator.purpose)
        (List.length validator.items))
    program.validators

let cmd_parse path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src -> (
      match cli_surface_route ~filename:path src with
      | Located_syntax ->
          (match Syntax_parser.parse ~filename:path src with
           | Error error ->
               prerr_endline (Syntax_parser.error_to_string error);
               1
           | Ok program ->
               print_located_parse_summary program;
               0)
      | Legacy_surface ->
          (match Surface.parse_program src with
           | Error { line; message } ->
               prerr_endline (Printf.sprintf "line %d: %s" line message);
               1
           | Ok prog ->
               Printf.printf "name: %s\n" prog.name;
               Printf.printf "params: [%s]\n" (String.concat ", " prog.params);
               Printf.printf "purpose: %s\n" (purpose_kind prog.purpose);
               Printf.printf "body: %s\n" (body_kind prog.body);
               0))

(** Parse + explain: route canonical CONTRACT through checked BasicCore and
    preserve the legacy PROGRAM BasicIR walk.

    Dossier §18/§23 make [explain] a {e central product feature}, not docs
    polish: canonical input lists typed declarations and the structural
    checked statement tree. Canonical failures use the located
    [Syntax.error_to_string] form; legacy diagnostics remain unchanged. *)
let cmd_explain path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src -> (
      match cli_surface_route ~filename:path src with
      | Located_syntax ->
          (match Basic_core_explain.explain_source ~filename:path src with
           | Error error ->
               prerr_endline (Syntax.error_to_string error);
               1
           | Ok explanation ->
               print_string explanation;
               0)
      | Legacy_surface ->
          (match Surface.parse_program src with
           | Error { line; message } ->
               prerr_endline (Printf.sprintf "line %d: %s" line message);
               1
           | Ok prog -> (
               match Basic_ir.explain prog with
               | Error m ->
                   prerr_endline ("adabasic explain: " ^ m);
                   1
               | Ok lines -> List.iter print_endline lines; 0)))

(** Parse + format: pretty-print the surface back to canonical keyword form
    (ABAS-0 formatter).

    The formatter round-trips: a pretty-printed program re-parses to the same
    shape (tested in the OUnit corpus). A parse failure is reported with a
    [line N:] prefix for the legacy surface and with a located diagnostic for
    the located syntax. Exit 0 on printed output, 1 on parse error. *)
let cmd_format path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src -> (
      match cli_surface_route ~filename:path src with
      | Located_syntax ->
          (match Syntax_parser.parse ~filename:path src with
           | Error error ->
               prerr_endline (Syntax_parser.error_to_string error);
               1
           | Ok program ->
               print_string (Syntax_format.format program);
               0)
      | Legacy_surface ->
          (match Surface.parse_program src with
           | Error { line; message } ->
               prerr_endline (Printf.sprintf "line %d: %s" line message);
               1
           | Ok prog ->
               print_string (Surface.pretty prog);
               0))

(** Compile [path]; write UPLC (stdout or [-o]); optional [.map] sidecar.
    When [~blueprint], emit one [Adabasic.blueprint_stub_json] line on stdout
    after the UPLC (A5). When [~blueprint] and compile produced no artifacts,
    emit a one-line error marker (mirrors PasCard [cmd_compile]).

    W5-008: prints a [mode=<host-fold|residual|fixture-residual>] label on the
    summary line, read from the artifact's stamped [residual_mode] — not from a
    source-text heuristic. So [REQUIRE MAP_SUM]/[REQUIRE TX_OUTPUT_SUM] (which
    look like plain REQUIRE lines but route to the on-chain walk) report
    [mode=residual], while a constant [REQUIRE x > 0] host-fold reports
    [mode=host-fold]. When [--mode=host|residual] is set, a program whose
    stamped mode does not match is rejected with exit 1. *)
let cmd_compile ?(command = "compile") path out_opt ~source_map ~blueprint ~mode =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_contract_for_legacy_command ~command ~filename:path src -> 1
  | Ok src ->
      let out = Surface.parse_and_compile src in
      let emit_blueprint () =
        if blueprint then
          match Adabasic.blueprint_stub_json ~title:(Filename.basename path) out
          with
          | Some bp -> print_endline bp
          | None ->
              print_endline
                {|{"ok":false,"adabasicStub":true,"error":"no artifacts"}|}
      in
      if Diagnostic.has_error out.diagnostics then (
        print_diagnostics out.diagnostics;
        emit_blueprint ();
        1)
      else
        match out.artifacts with
        | None ->
            prerr_endline
              "adabasic: compile produced no artifacts without Error \
               diagnostics (internal)";
            print_diagnostics out.diagnostics;
            emit_blueprint ();
            1
        | Some arts ->
            let lbl = mode_label arts in
            (* W5-008 [--mode] filter: reject a program whose stamped mode does
               not match {e before} writing any UPLC, so a rejected program
               leaves no half-written artifact. The filter is checked against
               the artifact's real mode, not a source-text guess. *)
            if not (mode_admits mode arts) then begin
              Printf.eprintf
                "adabasic compile: --mode=%s rejects this program \
                 (stamped mode=%s)\n"
                (match mode with
                 | Mode_host -> "host"
                 | Mode_residual -> "residual"
                 | Mode_any -> "any")
                lbl;
              print_diagnostics out.diagnostics;
              1
            end
            else begin
              let uplc_path =
                match out_opt with
                | Some p -> Some p
                | None when source_map -> Some (default_uplc_path path)
                | None -> None
              in
              write_uplc ~path_opt:uplc_path arts.uplc_text;
              let map_status =
                if not source_map then Ok ()
                else
                  match (uplc_path, arts.source_map_v3) with
                  | None, _ ->
                      Error
                        "adabasic compile: --source-map requires a file output \
                         (-o or default .uplc path)"
                  | Some uplc, Some map_json ->
                      let map_file = uplc ^ ".map" in
                      write_text ~path:map_file map_json;
                      Ok ()
                  | Some _, None ->
                      Error
                        "adabasic compile: --source-map requested but backend \
                         returned no source_map_v3"
              in
              (match map_status with
              | Error msg ->
                  prerr_endline msg;
                  1
              | Ok () ->
                  Printf.printf "uplc_text length: %d mode=%s stamp=%s ok\n"
                    (String.length arts.uplc_text) lbl (mode_stamp arts);
                  emit_blueprint ();
                  print_diagnostics out.diagnostics;
                  0)
            end

(** Parse + compile; print ok/fail diagnostics only (no UPLC emit). *)
let cmd_check path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_contract_for_legacy_command ~command:"check" ~filename:path src -> 1
  | Ok src ->
      let out = Surface.parse_and_compile src in
      if Diagnostic.has_error out.diagnostics then (
        prerr_endline (Printf.sprintf "fail: %s" path);
        print_diagnostics out.diagnostics;
        1)
      else
        match out.artifacts with
        | None ->
            prerr_endline (Printf.sprintf "fail: %s" path);
            prerr_endline
              "adabasic check: no artifacts without Error diagnostics (internal)";
            print_diagnostics out.diagnostics;
            1
        | Some _ ->
            print_endline (Printf.sprintf "ok: %s" path);
            print_diagnostics out.diagnostics;
            0

(** Eval: parse + compile + run [Eval_reference] over the compiled artifact.

    This is the {e residual} invoke path. 2026-08-22 (adversarial review):
    eval used to run the legacy host fold, whose [Require_cardano] case
    errors — so every policy source the compiler accepts (HAS_SIGNER /
    TX_LOWER_BOUND / VALUE_PAID_TO / SIGNER_COUNT / ALWAYS_ACCEPT) printed
    "reject" / exit 2. Eval now shares [Surface.parse_and_compile] with
    [compile] (agreement by construction) and observes the artifact with the
    reference CEK evaluator over a teaching ScriptContext stand-in.

    Context flags (all optional): [--tx-signer NAME] (repeatable) supplies
    ScriptContext signatories; [--tx-validity-lower N] the validity range
    lower bound. Defaults are the {e vacuous} context — no signers, lower
    bound 0 — under which every signer/deadline/payment demand honestly
    fails. Verdict: accept (exit 0) / reject (exit 2, including runtime
    error — on Cardano an evaluation error {e is} a validation failure) /
    unsupported (exit 3). A compile failure is a compile failure: diagnostics
    on stderr, exit 1 — the same exit code [compile] uses, never a fabricated
    verdict. *)
let cmd_eval path ctx_args =
  let rec parse_ctx acc = function
    | [] -> Ok acc
    | "--tx-signer" :: [] -> Error "adabasic eval: --tx-signer requires a value"
    | "--tx-signer" :: name :: rest -> (
        (* Same normalization as a source HAS_SIGNER operand: a 56-hex
           literal is a real keyhash and decodes to its 28 bytes, so
           [--tx-signer <56-hex>] can satisfy a source keyhash; anything else
           is compared as raw bytes (teaching names). *)
        match
          Cabol_backend.Residual_line_dsl.normalize_source_keyhash ~line:0 name
        with
        | Ok key ->
            parse_ctx
              { acc with
                Surface.eval_signatories =
                  acc.Surface.eval_signatories @ [ key ] }
              rest
        | Error (msg, _) -> Error ("adabasic eval: --tx-signer: " ^ msg))
    | "--tx-validity-lower" :: [] ->
        Error "adabasic eval: --tx-validity-lower requires a value"
    | "--tx-validity-lower" :: value :: rest -> (
        match int_of_string_opt value with
        | None ->
            Error
              (Printf.sprintf
                 "adabasic eval: --tx-validity-lower expects an integer, got %S"
                 value)
        | Some n -> parse_ctx { acc with Surface.eval_validity_lower = n } rest)
    | flag :: _ ->
        Error (Printf.sprintf "adabasic eval: unknown flag %S" flag)
  in
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_contract_for_legacy_command ~command:"eval" ~filename:path src -> 2
  | Ok src -> (
      match parse_ctx Surface.default_eval_context ctx_args with
      | Error msg ->
          prerr_endline msg;
          1
      | Ok ctx ->
          let out = Surface.parse_and_compile src in
          if Diagnostic.has_error out.diagnostics then (
            print_diagnostics out.diagnostics;
            1)
          else
            match out.artifacts with
            | None ->
                prerr_endline
                  "adabasic eval: no artifacts without Error diagnostics \
                   (internal)";
                print_diagnostics out.diagnostics;
                1
            | Some arts ->
                let ev =
                  Eval_reference.evaluate_validator_with_data arts
                    (Surface.eval_context_data ctx)
                in
                let verdict =
                  if Eval_reference.is_unit_success ev then "accept" else "reject"
                in
                Printf.printf "eval: %s (%s) mode=%s\n" verdict
                  (Eval_reference.string_of_outcome ev)
                  (mode_label arts);
                if Eval_reference.is_unit_success ev then 0
                else if Eval_reference.is_failure ev then 2
                else 3)

(** Cost: parse + compile + measure ledger cost via [pluc --costs-stdout].

    Reports Cardano execution units (CPU steps + memory units) — the metric
    CABOL performance is measured in. Requires [pluc] on PATH (nix develop).
    Exits 0 on a measured cost, 1 on compile error or missing [pluc]. *)
let cmd_cost path =
  match read_file path with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok src when reject_contract_for_legacy_command ~command:"cost" ~filename:path src -> 1
  | Ok src ->
      let out = Surface.parse_and_compile src in
      if Diagnostic.has_error out.diagnostics then (
        print_diagnostics out.diagnostics;
        1)
      else
        match out.artifacts with
        | None ->
            prerr_endline
              "adabasic cost: no artifacts without Error diagnostics (internal)";
            print_diagnostics out.diagnostics;
            1
        | Some arts -> (
            if not (Residual.pluc_on_path ()) then (
              prerr_endline "adabasic cost: pluc not found on PATH (enter nix develop shell)";
              1)
            else
              match Residual.pluc_cost_of_outcome out with
              | Error msg ->
                  prerr_endline ("adabasic cost: " ^ msg);
                  1
              | Ok { cpu; mem } ->
                  let cpu_s = match cpu with Some n -> string_of_int n | None -> "?" in
                  let mem_s = match mem with Some n -> string_of_int n | None -> "?" in
                  Printf.printf "cost: cpu=%s mem=%s (mode=%s stamp=%s)\n"
                    cpu_s mem_s (mode_label arts) (mode_stamp arts);
                  0)

(** Parse [compile FILE [-o OUT] [--source-map] [--blueprint] [--mode=HOST|RESIDUAL]].

    [--mode] filters by the artifact's stamped residual-honesty mode (W5-008):
    [host] admits only host-fold programs; [residual] admits only residual
    programs. Omitted ⇒ [Mode_any] (report the program's own mode, no filter). *)
let parse_compile_args (args : string list) :
    (string * string option * bool * bool * mode_filter, string) result =
  let rec loop path out source_map blueprint mode = function
    | [] -> (
        match path with
        | None -> Error "adabasic compile: missing FILE.abas"
        | Some p -> Ok (p, out, source_map, blueprint, mode))
    | "-o" :: out_path :: rest ->
        if out <> None then Error "adabasic compile: duplicate -o"
        else loop path (Some out_path) source_map blueprint mode rest
    | "-o" :: [] -> Error "adabasic compile: -o requires an argument"
    | "--source-map" :: rest ->
        if source_map then Error "adabasic compile: duplicate --source-map"
        else loop path out true blueprint mode rest
    | "--blueprint" :: rest ->
        if blueprint then Error "adabasic compile: duplicate --blueprint"
        else loop path out source_map true mode rest
    | "--mode" :: m :: rest -> (
        if mode <> Mode_any then Error "adabasic compile: duplicate --mode"
        else
          match mode_filter_of_string (String.lowercase_ascii m) with
          | Error _ as e -> e
          | Ok mf -> loop path out source_map blueprint mf rest)
    | "--mode" :: [] ->
        Error "adabasic compile: --mode requires an argument"
    | flag :: rest
      when String.length flag > 7 && String.sub flag 0 7 = "--mode=" -> (
        let m = String.sub flag 7 (String.length flag - 7) in
        if mode <> Mode_any then Error "adabasic compile: duplicate --mode"
        else
          match mode_filter_of_string (String.lowercase_ascii m) with
          | Error _ as e -> e
          | Ok mf -> loop path out source_map blueprint mf rest)
    | "--mode=" :: _ ->
        Error "adabasic compile: --mode requires an argument (host|residual)"
    | flag :: _ when String.length flag > 1 && flag.[0] = '-' ->
        Error (Printf.sprintf "adabasic compile: unknown flag %S" flag)
    | file :: rest ->
        if path <> None then Error "adabasic compile: unexpected extra argument"
        else loop (Some file) out source_map blueprint mode rest
  in
  loop None None false false Mode_any args

let run_legacy_compile ~command args =
  match parse_compile_args args with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok (path, out_opt, source_map, blueprint, mode) ->
      cmd_compile ~command path out_opt ~source_map ~blueprint ~mode

let main () =
  match Array.to_list Sys.argv with
  | [] | [ _ ] ->
      usage ();
      1
  | _ :: "help" :: _ | _ :: "-h" :: _ | _ :: "--help" :: _ ->
      usage ();
      0
  | _ :: "version" :: _ | _ :: "--version" :: _ | _ :: "-v" :: _ ->
      cmd_version ()
  | _ :: "parse" :: path :: [] -> cmd_parse path
  | _ :: "parse" :: _ ->
      prerr_endline "Usage: adabasic parse FILE.abas";
      1
  | _ :: "explain" :: path :: [] -> cmd_explain path
  | _ :: "explain" :: _ ->
      prerr_endline "Usage: adabasic explain FILE.abas";
      1
  | _ :: "format" :: path :: [] -> cmd_format path
  | _ :: "format" :: _ ->
      prerr_endline "Usage: adabasic format FILE.abas";
      1
  | _ :: "check" :: path :: [] -> cmd_check path
  | _ :: "check" :: _ ->
      prerr_endline "Usage: adabasic check FILE.abas";
      1
  | _ :: "eval" :: path :: rest -> cmd_eval path rest
  | _ :: "eval" :: _ ->
      prerr_endline "Usage: adabasic eval FILE.abas [--tx-signer NAME] ... [--tx-validity-lower N]";
      1
  | _ :: "cost" :: path :: [] -> cmd_cost path
  | _ :: "cost" :: _ ->
      prerr_endline "Usage: adabasic cost FILE.abas";
      1
  | _ :: "contract" :: "compile" :: rest -> Adabasic_contract_cli.run rest
  | _ :: "contract" :: "check" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Check rest
  | _ :: "contract" :: "eval" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Eval rest
  | _ :: "contract" :: "cost" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Cost rest
  | _ :: "contract" :: "format" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Format rest
  | _ :: "contract" :: "explain" :: rest ->
      Adabasic_contract_cli.run ~operation:Adabasic_contract_cli.Explain rest
  | _ :: "program" :: "compile" :: rest ->
      run_legacy_compile ~command:"program compile" rest
  | _ :: "compile" :: rest -> run_legacy_compile ~command:"compile" rest
  | _ :: "compile-contract" :: rest -> Adabasic_contract_cli.run rest
  | _ :: other :: _ ->
      prerr_endline (Printf.sprintf "adabasic: unknown command %S" other);
      usage ();
      1

let () = exit (main ())
