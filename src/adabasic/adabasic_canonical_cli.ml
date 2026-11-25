(** Canonical CONTRACT-only CLI routing (surface retirement 2026-08-27). *)

module Fragment = Cabol_backend.Residual_sc_fragment
module Enrolled = Cabol_backend.Enrolled_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime
module Ctx = Basic_context_residual
module Core = Basic_core

let ( let* ) = Result.bind

let legacy_retire_message ~command =
  Printf.sprintf
    "[ABAS-CLI-LEGACY-RETIRE] adabasic %s: legacy PROGRAM surface is retired; \
     migrate to CONTRACT … END CONTRACT (model: \
     examples/adabasic/identity/vesting_fc01.abas) or archive under \
     examples/adabasic/legacy/\n"
    command

type surface_route = Canonical | Narrowing | Legacy_program | Not_adabasic

(* RT-A1 (runtime-verified A16): lexically-broken garbage used to fall
   through to the legacy-retire narrative, telling the user their
   non-AdaBasic file is a retired legacy PROGRAM. An explicit not-AdaBasic
   verdict is issued BEFORE any legacy check. *)
let not_adabasic_message ~command =
  "[ABAS-CLI-NOT-ADABASIC] adabasic " ^ command
  ^ ": source is not AdaBasic (expected CONTRACT … END CONTRACT, model: "
    ^ "examples/adabasic/identity/vesting_fc01.abas"
    ^ "); the legacy PROGRAM surface is "
      ^ "retired
"

(* FAM-1 (lane 89): the narrowing surface (PLUTUS V3 / CONTEXT ... AS
   SCRIPTCONTEXT / WITH ...) is retired. Narrowing sources are recognized
   only to issue this located retirement diagnostic naming the forward
   CONTRACT surface; they never produce an artifact. *)

let line_is_noise line =
  let trimmed = String.trim line in
  trimmed = ""
  || String.starts_with ~prefix:"'" trimmed
  ||
  let upper = String.uppercase_ascii trimmed in
  String.starts_with ~prefix:"REM " upper || upper = "REM"

(* Lane 99 r22 (N3): a control character or BOM before the CONTRACT
   header must not misroute the source to the legacy-PROGRAM narrative.
   Leading ASCII controls (e.g. \x01) and a leading U+FEFF BOM are stripped
   from the routing view only — the parser still sees the original source
   and reports the junk located (file:line:col). A line left empty by the
   strip is skipped like a noise line. *)
let strip_routing_junk (token : string) : string =
  let n = String.length token in
  let rec skip i =
    if i >= n then n
    else
      let c = token.[i] in
      if c < ' ' || c = '\x7f' then skip (i + 1)
      else if c = '\xEF' && i + 2 < n && token.[i + 1] = '\xBB'
              && token.[i + 2] = '\xBF' then
        skip (i + 3)
      else i
  in
  let i = skip 0 in
  if i >= n then "" else String.sub token i (n - i)

let first_physical_token (source : string) =
  source
  |> String.split_on_char '\n'
  |> List.find_map (fun line ->
         if line_is_noise line then None
         else
           match
             String.split_on_char ' '
               (strip_routing_junk (String.trim line))
             |> List.filter (fun token -> token <> "")
           with
           | [] -> None
           | token :: _ -> Some (String.uppercase_ascii token))

let first_token_route (lines : Syntax.logical_line list) =
  let rec loop = function
    | [] -> None
    | line :: rest ->
        (match Syntax.logical_tokens line with
         | { Syntax.kind = Syntax.Keyword Syntax.Contract; _ } :: _ ->
             Some Canonical
         | { Syntax.kind = Syntax.Keyword Syntax.Program; _ } :: _ ->
             Some Legacy_program
         | { Syntax.kind = Syntax.Identifier token; _ } :: _
           when String.equal (String.uppercase_ascii token) "PLUTUS"
                || String.equal (String.uppercase_ascii token) "CONTEXT" ->
             Some Narrowing
         | _ :: _ -> Some Legacy_program
         | _ -> loop rest)
  in
  loop lines

let route_source ~filename source =
  match first_physical_token source with
  | Some ("PLUTUS" | "CONTEXT") -> Narrowing
  | Some "CONTRACT" -> Canonical
  | Some "PROGRAM" -> Legacy_program
  | _ -> (
  match Syntax.lex ~filename source with
  | Ok lines -> (
      match first_token_route lines with
      | Some route -> route
      | None -> Legacy_program)
  | Error lexical_error ->
      let physical_lines = String.split_on_char '\n' source in
      let rec probe line_number = function
        (* RT-A1: nothing lexable anywhere — this is not AdaBasic at all,
           not a legacy PROGRAM. *)
        | [] -> Not_adabasic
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
             (* RT-A1: even the prefix of the failing line is garbage —
                not AdaBasic. *)
             | Error _ -> Not_adabasic)
      in
      probe 1 physical_lines)

let located_purpose = function
  | None -> "NONE"
  | Some Syntax_ast.Spending -> "SPENDING"
  | Some Syntax_ast.Minting -> "MINTING"
  | Some Syntax_ast.Certifying -> "CERTIFYING"
  | Some Syntax_ast.Rewarding -> "REWARDING"
  | Some Syntax_ast.Voting -> "VOTING"
  | Some Syntax_ast.Proposing -> "PROPOSING"
  | Some Syntax_ast.Any -> "ANY"
  | Some (Syntax_ast.Unsupported_purpose identifier) -> identifier.spelling

let located_target (program : Syntax_ast.program) =
  match program.target with
  | Some target -> target.spelling
  | None -> "<none>"

let parse_summary (program : Syntax_ast.program) =
  let buffer = Buffer.create 256 in
  Buffer.add_string buffer (Printf.sprintf "contract: %s\n" program.envelope.name.spelling);
  Buffer.add_string buffer (Printf.sprintf "target: %s\n" (located_target program));
  Buffer.add_string buffer
    (Printf.sprintf "validators: %d\n" (List.length program.validators));
  List.iteri
    (fun index (validator : Syntax_ast.validator) ->
      Buffer.add_string buffer
        (Printf.sprintf "validator %d: %s (purpose: %s, body items: %d)\n"
           (index + 1) validator.name.spelling (located_purpose validator.purpose)
           (List.length validator.items)))
    program.validators;
  Buffer.contents buffer

(* MENV: the diagnostic carries the error's precise ABAS-E* code — wrapping
   it in a generic code made the code depend on the route.
   Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare problem text.
   The location and code travel in [primary] and [code], so
   [Diagnostic.to_string] renders each once. Embedding
   [Syntax.error_to_string] here doubled the [file:line:col [CODE]] prefix on
   every Parser/Typing diagnostic. *)
let static_check_error_outcome ~origin (error : Syntax.error) =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:error.code ~message:error.message
          ~primary:(Runtime.builder_span error.span)
          ~origin ~language_id:"adabasic" ();
      ];
  }

let check_error_outcome error =
  static_check_error_outcome ~origin:Cabol_backend.Diagnostic.Parser error

let typing_error_outcome error =
  static_check_error_outcome ~origin:Cabol_backend.Diagnostic.Typing error

let exact_error_outcome ~origin (error : Syntax.error) =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:error.code ~message:error.message
          ~primary:(Runtime.builder_span error.span)
          ~origin ~language_id:"adabasic" ();
      ];
  }

let backend_error_outcome message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CANONICAL-COMPILE"
          ~message ~origin:Cabol_backend.Diagnostic.Backend ~language_id:"adabasic" ();
      ];
  }

(* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35, citing
   SUB-PARAM-1): the deployment sidecar. Values live ONLY in the sidecar
   file referenced by the compile invocation's --params flag — never in
   source text. [bind] enforces the whole name law against the PARAMETER
   section's declared list (unknown, missing, duplicate, out-of-order names
   and count mismatches are hard located BE-PARAM-* errors) and every
   returned parameter is valued; the DATA-ONLY wall (no functions, no
   identity) is the substrate's Apply_params contract. *)

let sidecar_io_error_outcome ~path message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-PARAM-SIDECAR-IO"
          ~message:
            (Printf.sprintf
               "adabasic compile: cannot read deployment sidecar %s (%s)" path
               message)
          ~origin:Cabol_backend.Diagnostic.Backend ~language_id:"adabasic" ();
      ];
  }

(* --params on a source the flag cannot bind. Fail closed rather than
   silently ignoring the deployment file (SUB-PARAM-1: the applied instance
   is the only deployable artifact, so an unapplied sidecar must never look
   like a deployment). *)
let sidecar_scope_error_outcome ~reason =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-PARAM-SIDECAR-SCOPE"
          ~message:
            (Printf.sprintf
               "adabasic compile: --params binds the canonical CONTEXT \
                PARAMETER section; %s, so the sidecar would be silently \
                unapplied — refusing instead (SUB-PARAM-1: the applied \
                instance is the only deployable artifact)"
               reason)
          ~origin:Cabol_backend.Diagnostic.Backend ~language_id:"adabasic" ();
      ];
  }

let read_sidecar_text path =
  match In_channel.with_open_text path In_channel.input_all with
  | text -> Ok text
  | exception Sys_error message -> Error message
  | exception error -> Error (Printexc.to_string error)

(* Fit rules per PARAMETER type: the shapes the CONTEXT route's entry
   decode takes (basic_context_residual.ml [datum_element]): the
   integer-like types (Integer, PosixTime, Lovelace) are integer Data;
   ByteString is byte-string Data of any length; PaymentKeyHash is a
   byte string of exactly 28 bytes and TxId one of exactly 32 bytes (the
   decode itself has no length check). Other
   types are refused by the lowering, so they stay unchecked here. *)
let param_expectations ?(digest_params = []) (bindings : Core.binding list) =
  List.map
    (fun (b : Core.binding) ->
      let is_digest =
        List.exists
          (String.equal b.Core.declared_name)
          digest_params
      in
      let shape =
        match b.typ with
        | Core.PaymentKeyHash -> Cabol_backend.Apply_params.Bytes_data (Some 28)
        | Core.TxId -> Cabol_backend.Apply_params.Bytes_data (Some 32)
        | Core.ByteString when is_digest ->
            Cabol_backend.Apply_params.Bytes_data (Some 32)
        | Core.ByteString -> Cabol_backend.Apply_params.Bytes_data None
        | Core.Integer | Core.PosixTime | Core.Lovelace ->
            Cabol_backend.Apply_params.Integer_data
        | _ -> Cabol_backend.Apply_params.Any_data
      in
      let label =
        match b.typ with
        | Core.PaymentKeyHash -> "is declared PaymentKeyHash (28 bytes)"
        | Core.TxId -> "is declared TxId (32 bytes)"
        | Core.ByteString when is_digest ->
            "is a SHA2_256_EQ digest (32 bytes)"
        | t -> "is declared " ^ Core.typ_name t
      in
      { Cabol_backend.Apply_params.pe_name = b.declared_name;
        pe_shape = shape; pe_label = label })
    bindings

(* Lane 99 r29 B2 (ADDENDUM 12(1), prefer-the-gate): the declared
   ByteString PARAMETERs that reach a SHA2_256_EQ digest slot. Literal
   digests are gated at check (ABAS-E2251); a --params sidecar value is
   only known at bind time, so the CLI scans the helper-inlined
   validator body (the same inline the lowering uses) and the sidecar
   binder refuses a non-32-byte value for a digest-slot parameter with a
   located BE-PARAM-TYPE — never a compiled dead check. Direct
   references and LET/COMPUTE/CONST aliases resolve; a name bound more
   than once is not an alias (reassignment must not widen the gate, and
   must not narrow an unrelated use); every other digest shape keeps its
   existing checking. *)
let sha2_digest_parameters ~functions (validator : Core.validator) :
    string list =
  let inlined = Basic_core_residual.inline_validator functions validator in
  let children (expression : Core.expr) =
    let acc = ref [] in
    ignore
      (Basic_core_residual.map_expr
         (fun child ->
           acc := child :: !acc;
           child)
         expression);
    List.rev !acc
  in
  let rec walk_expr witnesses (expression : Core.expr) =
    let witnesses =
      match expression.Core.node with
      | Core.Sha2_256_equals { digest; _ } -> digest :: witnesses
      | _ -> witnesses
    in
    List.fold_left walk_expr witnesses (children expression)
  and walk_statements witnesses aliases
      (statements : Core.statement list) =
    List.fold_left (walk_statement) (witnesses, aliases) statements
  and walk_statement (witnesses, aliases) (statement : Core.statement) =
    let on_expr witnesses expression =
      (walk_expr witnesses expression, aliases)
    in
    match statement.Core.node with
    | Core.Declare _ | Core.Accept | Core.Reject _ -> (witnesses, aliases)
    | Core.Assign (binding, value) | Core.Bind (binding, value) ->
        let witnesses = walk_expr witnesses value in
        let aliases = (binding.Core.declared_name, value) :: aliases in
        (witnesses, aliases)
    | Core.If (test, then_body, else_body) ->
        let witnesses = walk_expr witnesses test in
        let witnesses, aliases = walk_statements witnesses aliases then_body in
        walk_statements witnesses aliases else_body
    | Core.Select (scrutinee, cases, default_body) ->
        let witnesses = walk_expr witnesses scrutinee in
        let witnesses, aliases =
          List.fold_left
            (fun (witnesses, aliases) (case : Core.case) ->
              let witnesses = walk_expr witnesses case.Core.pattern in
              walk_statements witnesses aliases case.Core.body)
            (witnesses, aliases) cases
        in
        let witnesses, aliases =
          match default_body with
          | None -> (witnesses, aliases)
          | Some body -> walk_statements witnesses aliases body
        in
        (witnesses, aliases)
    | Core.For_each (_, iterable, body) ->
        let witnesses = walk_expr witnesses iterable in
        walk_statements witnesses aliases body
    | Core.Reduce_transaction_outputs reduction ->
        let witnesses = walk_expr witnesses reduction.predicate in
        let witnesses = walk_expr witnesses reduction.contribution in
        (witnesses, aliases)
    | Core.Require condition -> on_expr witnesses condition
    | Core.With_as (path, _, body) ->
        let witnesses = walk_expr witnesses path in
        walk_statements witnesses aliases body
    | Core.Match_as (path, arms, default_body) ->
        let witnesses = walk_expr witnesses path in
        let witnesses, aliases =
          List.fold_left
            (fun (witnesses, aliases) (arm : Core.match_arm) ->
              walk_statements witnesses aliases arm.Core.body)
            (witnesses, aliases) arms
        in
        walk_statements witnesses aliases default_body
  in
  let witnesses, aliases = walk_statements [] [] inlined.Core.body in
  (* A usable alias is bound exactly once in the whole body. *)
  let counts =
    List.fold_left
      (fun counts (name, _) ->
        let n = try List.assoc name counts with Not_found -> 0 in
        (name, n + 1) :: List.remove_assoc name counts)
      [] aliases
  in
  let usable name =
    try List.assoc name counts = 1 with Not_found -> false
  in
  let rec resolve depth (expression : Core.expr) =
    if depth <= 0 then None
    else
      match expression.Core.node with
      | Core.Name binding
        when binding.Core.kind = Core.Parameter
             && binding.Core.typ = Core.ByteString ->
          Some binding.Core.declared_name
      | Core.Name binding when usable binding.Core.declared_name -> (
          match List.assoc_opt binding.Core.declared_name aliases with
          | Some target -> resolve (depth - 1) target
          | None -> None)
      | Core.Parenthesized inner -> resolve depth inner
      | _ -> None
  in
  List.filter_map (resolve 32) witnesses
  |> List.sort_uniq String.compare

(* [None] path with declared parameters → the declared-unvalued AUDIT list
   (SUB-PARAM-1: the curried audit form is emitted, with the backend's
   BE-PARAM-AUDIT warning that it is not deployable). [Some] path →
   read + parse_and_bind against the declared names; sidecar diagnostics
   surface verbatim (BE-PARAM-SIDECAR/NAME/DATA/ARITY), located in the
   sidecar file. *)
let resolve_script_params ?(types = []) ?(digest_params = []) ~path ~declared () =
  match path with
  | None ->
      if declared = [] then Ok []
      else
        Ok
          (List.map
             (fun name -> { Config.sp_name = name; sp_data = None })
             declared)
  | Some path -> (
      match read_sidecar_text path with
      | Error message -> Error (sidecar_io_error_outcome ~path message)
      | Ok text -> (
          match
            Cabol_backend.Apply_params.parse_and_bind ~declared ~path ~text
          with
          | Ok params -> (
              (* Ruling of 2026-10-13: a value that does not fit the
                 declared type is BE-PARAM-TYPE. *)
              match
                Cabol_backend.Apply_params.check_types
                  ~sidecar:(path, text)
                  ~expect:(param_expectations ~digest_params types) params
              with
              | [] -> Ok params
              | diagnostics ->
                  Error { Compile.artifacts = None; diagnostics })
          | Error diagnostics ->
              Error { Compile.artifacts = None; diagnostics }))

let legacy_program_span ~filename source =
  source |> String.split_on_char '\n'
  |> List.mapi (fun index line -> (index + 1, line))
  |> List.find_map (fun (line_number, line) ->
         let length = String.length line in
         let rec first_nonspace column =
           if column >= length then None
           else
             match line.[column] with
             | ' ' | '\t' | '\r' -> first_nonspace (column + 1)
             | _ -> Some column
         in
         match first_nonspace 0 with
         | None -> None
         | Some column ->
             let remaining = String.sub line column (length - column) in
             if
               String.length remaining >= 7
               && String.equal
                    (String.uppercase_ascii (String.sub remaining 0 7))
                    "PROGRAM"
             then
               let start = { Syntax.filename; line = line_number; column = column + 1 } in
               let stop = { start with Syntax.column = column + 8 } in
               Some { Syntax.start; stop }
             else None)

let legacy_program_outcome ~filename source =
  let primary =
    legacy_program_span ~filename source |> Option.map Runtime.builder_span
  in
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CLI-LEGACY-RETIRE"
          ~message:(String.trim (legacy_retire_message ~command:"compile"))
          ?primary ~origin:Cabol_backend.Diagnostic.Parser
          ~language_id:"adabasic" ();
      ];
  }

let narrowing_retired_bare =
  "the narrowing surface (PLUTUS V3 / CONTEXT ... AS SCRIPTCONTEXT / \
   WITH ...) is retired; rewrite on the forward surface CONTRACT ... \
   TARGET PlutusV3 ... VALIDATOR ... SPENDING CONTEXT ... (model: \
   examples/adabasic/identity/vesting_fc01.abas)"

let narrowing_retire_message ~command =
  Printf.sprintf "adabasic %s: %s\n" command narrowing_retired_bare

(* The retirement diagnostic is located at the leading narrowing token
   (the first non-noise physical line's first word): FAM-1 requires a
   located retirement diagnostic naming the forward form. *)
let narrowing_span ~filename source =
  source |> String.split_on_char '\n'
  |> List.mapi (fun index line -> (index + 1, line))
  |> List.find_map (fun (line_number, line) ->
         if line_is_noise line then None
         else
           let length = String.length line in
           let rec first_nonspace column =
             if column >= length then None
             else
               match line.[column] with
               | ' ' | '\t' | '\r' -> first_nonspace (column + 1)
               | _ -> Some column
           in
           (match first_nonspace 0 with
           | None -> None
           | Some column ->
               let remaining = String.sub line column (length - column) in
               let width =
                 match String.index_opt remaining ' ' with
                 | None -> String.length remaining
                 | Some space -> space
               in
               let start =
                 { Syntax.filename; line = line_number; column = column + 1 }
               in
               let stop =
                 { start with Syntax.column = column + 1 + width }
               in
               Some { Syntax.start; stop }))

let narrowing_retire_outcome ?(command = "compile") ~filename source =
  let primary =
    (match narrowing_span ~filename source with
    | Some span -> span
    | None ->
        {
          Syntax.start = { filename; line = 1; column = 1 };
          stop = { filename; line = 1; column = 1 };
        })
    |> Runtime.builder_span
  in
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-SURFACE-RETIRED"
          ~message:(String.trim (narrowing_retire_message ~command))
          ~primary ~origin:Cabol_backend.Diagnostic.Parser
          ~language_id:"adabasic" ();
      ];
  }

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun error ->
      Syntax.
        {
          code = "ABAS-CANONICAL-FRAGMENT";
          span;
          message =
            Fragment.error_code error ^ ": " ^ Fragment.error_message error;
        })
    result

let fragment_result_string span result =
  fragment_result span result |> Result.map_error Syntax.error_to_string

let backend_config ~version ~residual_mode =
  let config = Config.default () in
  {
    config with
    language_id = "adabasic";
    language_version = version;
    compiler_version = version;
    deterministic_seed = version;
    emit_source_map = true;
    residual_mode = Some residual_mode;
  }

(* Lane 96: shared-home alias; see Basic_purpose_read. *)
let keyhash_literal = Basic_purpose_read.keyhash_literal

let time_literal = Basic_purpose_read.time_literal

let terminal_accept = Basic_purpose_read.terminal_accept

let require_intrinsic = Basic_purpose_read.require_intrinsic

let checked_signer_list_max = Basic_purpose_read.checked_signer_list_max

(* Lane 99 r2 B1 (review r1): the lowering envelope keeps the inner
   route code in the human text — `[ABAS-LOWER] [<route-code>] <text>` —
   exactly as USAGE.md:330-363 and examples/adabasic/README.md document
   and as the contract route renders. The structured fields keep code and
   span separately (code ABAS-LOWER, primary span); the human
   [Diagnostic.to_string] still shows both codes. *)
let lowering_error_outcome ~span ~inner ~message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-LOWER"
          ~message:(Printf.sprintf "[%s] %s" inner message)
          ~primary:(Runtime.builder_span span)
          ~origin:Cabol_backend.Diagnostic.Lowering ~language_id:"adabasic" ();
      ];
  }

let e2401_body_message = "checked validator body has no supported AdaBasic lowering"

let e2401_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2401" ~message:e2401_body_message

let e2402_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2402"
    ~message:"checked validator purpose has no supported AdaBasic lowering"

let e2403_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2403"
    ~message:"integer literal outside the finite backend range"

(** Lane 50 (A1; r2 R2): the plain [compile] route compiles one validator
    and binds no policy. A multi-validator contract, or a single validator
    that carries PARAMETER bindings without a CONTEXT line (the
    factory-route shape), is refused with the exact [contract compile
    --validator ...] command to run — but only when the named overlay's
    envelope check would admit the file (see [overlay_envelope_admits]):
    a hinted command that fails its own envelope check is worse than the
    body refusal it replaces. Catalog names map to the factory overlays
    (Claim/Cancel/Authorize carry their flag sets; a single non-frozen
    Claim validator is the FC01 vesting shape and selects [--validator
    Vesting], whose TxSigners binds from the script context). Non-catalog
    names keep the lowering refusal: from a multi-validator file there is
    no standalone source route (the contract route re-enters this shape
    check), and a single non-catalog validator with parameters is a
    check/eval-only shape. The hinted [-o] names [<Validator>.uplc] in the
    working directory, never a repo-relative artifact path. *)
(* Lane 89 r3 (R2-B3) + lane 96: the factory catalog predicate, the overlay
   envelope check, and the contract-route command builders live in
   [Basic_purpose_read] — the single shared home the LD-A2 check exemption,
   the check-side multi-hint message, and this file's hint substitution all
   use. Aliased here so the call sites below read unchanged. *)
let is_catalog_validator = Basic_purpose_read.is_catalog_validator

let overlay_envelope_admits = Basic_purpose_read.overlay_envelope_admits

let contract_command ~filename ~contract_name ~single validator_name =
  Basic_purpose_read.contract_command ~filename ~contract_name ~single
    validator_name

let contract_route_outcome ~span ~message ~notes =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-LOWER"
          ~message:(Printf.sprintf "[ABAS-E2401] %s" message)
          ~primary:(Runtime.builder_span span)
          ~notes ~origin:Cabol_backend.Diagnostic.Lowering
          ~language_id:"adabasic" ();
      ];
  }

(** Lane 50 (r4 N1) + lane 96: the multi-validator hint gate. It mirrors what
    [contract compile --validator <name>] would do on this file: Claim
    and Cancel route through the FC05 overlay (the contract route
    checks ABAS-A4G-FC05-ENVELOPE there, as the mixed Claim/Open
    fixture demonstrates), so a Claim outside the FC05 Claim-then-
    Cancel envelope gets no command. Authorize/Vesting keep their
    single-validator overlays (never admitted in a multi file).
    Lane 96: the message and notes live in [Basic_purpose_read] — the
    single shared home the bare-check multi refusal uses — so check and
    the lowering chain emit byte-identical text and notes by construction.
    (The r2 R2 honesty rule survives there: naming the contract route for
    non-catalog validators points at a route that does not exist for the
    file, so the no-route variant says so. This outcome is reached from
    both the plain route and [contract compile --validator <name>], so
    both stay honest.) *)
let multi_validator_outcome ~filename ~span ~contract_name contract =
  contract_route_outcome ~span
    ~message:(Basic_purpose_read.multi_hint_message ~contract_name contract)
    ~notes:
      (Basic_purpose_read.multi_hint_notes ~filename ~contract_name contract)

let parameterized_factory_outcome ~filename ~span ~contract_name name =
  match contract_command ~filename ~contract_name ~single:true name with
  | None -> e2401_outcome ~span
  | Some command ->
      let message =
        Printf.sprintf
          "plain `compile` binds no validator policy; validator `%s` carries \
           PARAMETER bindings for the contract route"
          name
      in
      let notes =
        if
          String.equal (String.lowercase_ascii name) "claim"
          && not
               (String.equal (String.lowercase_ascii contract_name)
                  "familyvaultclaim")
        then
          [ command;
            "TxSigners binds from the script context at eval; no signer flag \
             is needed at compile time" ]
        else [ command ]
      in
      contract_route_outcome ~span ~message ~notes

let context_lowering_outcome (error : Syntax.error) =
  lowering_error_outcome ~span:error.span ~inner:error.code ~message:error.message

(* Lane 96 (R3-N3 option (a)): check newly refuses the single-validator
   parameterized no-CONTEXT SPENDING bodies the lowering chain used to
   refuse (DEBT-ABAS-LD-A2-RESIDUAL row 5; pre-flip check passed them and
   the chain wrapped the refusal in ABAS-LOWER, substituting the factory
   hint with its command notes where the overlay admits). A bare echo of
   the check error would drop the wrapper (and the notes), changing plain
   compile's contract (test_a1a_contract_tools pins the exact bytes), so
   the echo branch reproduces the chain envelope for exactly this class:
   the LOWER wrap always, the full factory-hint substitution (command
   notes included) where check emitted the hint text. Every other check
   error keeps the exact echo. *)
let item3_lowering_validator (program : Syntax_ast.program) =
  match program.Syntax_ast.validators with
  | [ validator ]
    when validator.Syntax_ast.parameters <> []
         && validator.Syntax_ast.context = None
         && validator.Syntax_ast.purpose = Some Syntax_ast.Spending ->
      Some (Syntax_ast.identifier_name validator.Syntax_ast.name)
  | _ -> None

let chain_equivalent_outcome ~filename ~contract_name validator_name
    (error : Syntax.error) =
  if
    String.equal error.Syntax.message
      (Basic_purpose_read.factory_hint_message ~validator_name)
  then
    parameterized_factory_outcome ~filename ~span:error.Syntax.span
      ~contract_name validator_name
  else lowering_error_outcome ~span:error.Syntax.span ~inner:error.Syntax.code
    ~message:error.Syntax.message

(** Lane 99 r2 item 3 (q2 multi): the `check` subcommand reports the same
    outcome `compile` reports for check-detected refusals: the
    chain-equivalent wrap for the single-hint class, the contract-route
    wrap for the multi-hint class (E2401 + command notes), the exact echo
    otherwise. This is the shared home of the [compile_source_for_output_with]
    check-echo arms, so the two subcommands agree triple-for-triple. *)
let check_subcommand_outcome ~filename (program : Syntax_ast.program)
    (detailed : Basic_check.detailed_error) : Compile.compile_outcome =
  match
    ( item3_lowering_validator program,
      detailed.error.Syntax.code,
      detailed.multi_notes )
  with
  | Some validator_name, "ABAS-E2401", _ ->
      let contract_name =
        Syntax_ast.identifier_name program.Syntax_ast.envelope.Syntax_ast.name
      in
      chain_equivalent_outcome ~filename ~contract_name validator_name
        detailed.error
  | None, "ABAS-E2401", Some notes ->
      (* The check-side multi-hint refusal carries its command notes;
         reproduce the lowering outcome byte-identically (ABAS-LOWER wrap +
         message + notes) so check == compile holds for multi files exactly
         as for the single-hint class. *)
      contract_route_outcome ~span:detailed.error.Syntax.span
        ~message:detailed.error.Syntax.message ~notes
  | _ ->
      exact_error_outcome ~origin:Cabol_backend.Diagnostic.Typing
        detailed.error

let ledger_projected (policy : Cabol_common.Check_policy.t) =
  not (Cabol_common.Check_policy.class_on policy
         Cabol_common.Check_policy.Ledger_context)

let ledger_checks_of (policy : Cabol_common.Check_policy.t) :
    Fragment.ledger_checks =
  if ledger_projected policy then `Purpose_tag_only else `All

let compile_from_fragment_with_purpose ?requested_optimization
    ?(ledger_checks : Fragment.ledger_checks = `All) ~output_file ~filename
    ~source ~version ~residual_mode ~program_name ~purpose fragment =
  let span =
    { Syntax.start = { filename; line = 1; column = 1 };
      stop = { filename; line = 1; column = 1 } }
  in
  let* explicit =
    fragment_result span (Fragment.to_source_map_locs ~output_file fragment)
  in
  let program =
    Builder.program ~name:program_name ~params:[ "ctx" ]
      ~body:(Fragment.term ~ledger_checks fragment) ()
  in
  let program, locs =
    Runtime.Cps_spans.attach_program
      ~program_loc:(Runtime.Cps_spans.loc_of_span span)
      ~explicit ~filename ~source program
  in
  let input =
    {
      Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = version;
      purpose = Some purpose;
      source_map_locs = Some locs;
    }
  in
  Ok (Compile.compile_from_cps ?requested_optimization (backend_config ~version ~residual_mode) input)

(** A source-parameterized residual artifact keeps the declared parameters as
    leading UPLC lambdas, in declaration order, and takes [ctx] last.  The
    fragment owns the Spending guard in this route.  [Backend_input.purpose]
    must therefore stay [None]: the backend purpose wrapper treats its first
    program parameter as the context, which is true for ordinary validators
    but false for a parameterized validator before its policy arguments have
    been applied. *)
(* Lane 99 r31 C2: apply resolved Data parameter values to a factory
   (no-CONTEXT) template. The originals apply parameters as Plutus Data
   (applyCode); the contract route hands fully-mapped values here in
   declaration order. Each value is decoded per its declared type through
   the same element law the CONTEXT params route enforces
   ([Basic_context_residual.parameter_decode_plan], located refusal for
   anything outside the scalar channel), and bound to its leading binder
   as a constant let — the legs keep referencing the binder names, so
   source maps and the template path are untouched. The caller drops the
   applied binders from the program entry lambdas, so the emitted
   program is the deployable instance (takes only [ctx]); with no values
   this is the identity and the template compiles byte-identically. *)
let factory_applied_lets (validator : Core.validator)
    (parameter_vars : string list)
    (applied : (string * Cabol_uplc.Uplc_ast.data) list)
    (term : Cabol_cps.Cps_ast.term) :
    (Cabol_cps.Cps_ast.term, string) result =
  if applied = [] then Ok term
  else
    let declared =
      List.map
        (fun (binding : Core.binding) -> binding.Core.declared_name)
        validator.parameters
    in
    let given = List.map fst applied in
    if
      List.length applied <> List.length declared
      || not (List.for_all2 String.equal given declared)
    then
      Error
        "factory parameter application arity/naming mismatch (contract \
         route supplies every declared PARAMETER in declaration order)"
    else
      let* plans =
        Result.map_error Ctx.error_to_string
          (Ctx.parameter_decode_plan validator)
      in
      let const_of (plan : Ctx.parameter_decode) (name, data) =
        let sp = Runtime.builder_span plan.Ctx.param_span in
        match plan.Ctx.param_op, data with
        | Cabol_cps.Cps_ast.PUnBData, Cabol_uplc.Uplc_ast.B bytes ->
            Ok (Builder.value sp (Cabol_cps.Cps_ast.VByteString bytes))
        | Cabol_cps.Cps_ast.PUnIData, Cabol_uplc.Uplc_ast.I z ->
            Ok (Builder.integer sp z)
        | _, _ ->
            Error
              (Printf.sprintf
                 "factory parameter %s: applied value shape does not fit \
                  its declared type"
                 name)
      in
      let* pairs =
        (try
           Ok
             (List.map2
                (fun binder (plan, value) ->
                  (binder, (plan, value)))
                parameter_vars
                (List.combine plans applied))
         with Invalid_argument _ ->
           Error
             "factory parameter application arity mismatch (binders)")
      in
      let* bound =
        List.fold_left
          (fun acc (binder, (plan, value)) ->
            let* pairs = acc in
            let* const = const_of plan value in
            Ok ((binder, const) :: pairs))
          (Ok []) pairs
      in
      let term =
        List.fold_left
          (fun body (binder, const) ->
            let sp = Runtime.builder_span validator.Core.span in
            Builder.let_ sp binder const body)
          term bound
      in
      Ok term

let compile_parameterized_fragment ?requested_optimization
    ?(ledger_checks : Fragment.ledger_checks = `All) ~output_file ~filename
    ~source ~version ~program_name ~parameter_vars ~parameter_bindings
    ~(validator : Core.validator)
    ?(applied : (string * Cabol_uplc.Uplc_ast.data) list = [])
    ~operands fragment =
  let span =
    { Syntax.start = { filename; line = 1; column = 1 };
      stop = { filename; line = 1; column = 1 } }
  in
  let* explicit =
    fragment_result span (Fragment.to_source_map_locs ~output_file fragment)
  in
  let explicit =
    { explicit with Input.loc_map =
        List.map2
          (fun name (binding : Core.binding) ->
            (name, Runtime.backend_loc binding.span))
          parameter_vars parameter_bindings
        @ explicit.loc_map }
  in
  (* Lane 99 r31 C2: with applied values the template's leading
     parameter binders are dropped from the entry lambdas and bound to
     the decoded constants instead; without values this is unchanged.
     [factory_applied_lets] enforces full declaration-order coverage,
     so a non-empty [applied] always binds every leading binder. *)
  let entry_vars =
    if applied = [] then parameter_vars @ [ "ctx" ] else [ "ctx" ]
  in
  let (term_result :
      (Cabol_cps.Cps_ast.term, string) result) =
    factory_applied_lets validator parameter_vars applied
      (Fragment.term ~ledger_checks fragment)
  in
  match term_result with
  | Error message ->
      Error
        Syntax.
          { code = "ABAS-CLI-CONTRACT-POLICY";
            span = validator.Core.span;
            message }
  | Ok applied_term -> (
      let program =
        Builder.program ~name:program_name ~params:entry_vars
          ~body:applied_term ()
      in
      let program, locs =
        Runtime.Cps_spans.attach_program
          ~program_loc:(Runtime.Cps_spans.loc_of_span span)
          ~operands ~explicit ~filename ~source program
      in
      let input =
        {
          Input.program;
          source_files = [ { path = filename; content = Some source } ];
          field_strategy = Input.No_fields;
          language_id = "adabasic";
          language_version = version;
          purpose = None;
          source_map_locs = Some locs;
        }
      in
      Ok
        (Compile.compile_from_cps ?requested_optimization
           (backend_config ~version ~residual_mode:Artifacts.Residual)
           input))

(* Lane 96 (R3-N3 option (a)): the plan matchers live in
   [Basic_purpose_read] (the single shared home check and compile both
   use); aliased here so the call sites below read unchanged. *)
let same_binding = Basic_purpose_read.same_binding

let parameter_var = Basic_purpose_read.parameter_var

(** Recognize source semantics from checked bindings and statement structure.
    Contract names, validator names, paths, and source bytes are deliberately
    absent from this decision. *)
let parameterized_structural_plan =
  Basic_purpose_read.parameterized_structural_plan

let compile_parameterized_structural ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    ~source
    ?(applied : (string * Cabol_uplc.Uplc_ast.data) list = [])
    (contract : Core.contract) (validator : Core.validator) plan =
  (* D2 (user decision 2026-11-05): the decided kind checks ride the
     level, like the policy's D2 bit. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  let operands = ref [] in
  let use role binding span =
    let operand = Runtime.Cps_spans.operand ~role ~binding ~span in
    operands := operand :: !operands;
    operand.use_name
  in
  (* Lane 96 r4 (ruling 18 opt-out): with ledger-context off the shared
     envelope decode projects raw and the gate discharges tag-only; the
     datum, redeemer, parameters and the program's own REQUIRE checks
     always stay. *)
  let projected = ledger_projected check_policy in
  let ledger_checks = ledger_checks_of check_policy in
  (* D2: the decoded branch carries the decided kind checks; the
     projected (opt-out) branch keeps raw walks. *)
  let decode_context ~purpose ~scope ~context_var ~decoder_use_site
      ~stable_projection_site ~reject ~body =
    if projected then
      Fragment.with_projected_context ~purpose ~scope ~context_var
        ~decoder_use_site ~stable_projection_site ~reject ~body
    else
      Fragment.with_decoded_context_d2 ~purpose ~scope ~context_var
        ~decoder_use_site ~stable_projection_site ~reject ~d2_checks ~body
  in
  let result =
    match plan with
    | Basic_purpose_read.Parameterized_cancel { custodian_var; signer_span; accept_span } ->
        let* scope =
          fragment_result_string validator.span
            (Fragment.make_scope "adabasic-parameterized-cancel")
        in
        let* success =
          fragment_result_string accept_span
            (Fragment.unit_success ~scope
               ~site:(fragment_site "accept" accept_span))
        in
        let* fragment =
          fragment_result_string signer_span
            (decode_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Cancel: script purpose mismatch"
               ~body:(fun context ->
                 Enrolled.signer_present_bound_in_context_d2 ~bounds:Enrolled.bounds
                   ~d2_checks ~overflow_site:
                     (fragment_site "signer-overflow" signer_span)
                   ~overflow_reject:
                     "AdaBasic parameterized Cancel signatory list exceeds approved MAX 8"
                   ~context
                   ~pkh_var:(use "cancel_signer" custodian_var signer_span)
                   ~site:(fragment_site "signer" signer_span)
                   ~reject:"AdaBasic parameterized Cancel signer REQUIRE failed"
                   ~success ()))
        in
        (* Lane 98 (Fable r3 N2, ruling 18): the Cancel plan checks the
           spent output reference too, fused into the gate walk; the
           opt-out path keeps no intent (discharging it tag-only would
           fail closed). *)
        let* fragment =
          if projected then Ok fragment
          else
            fragment_result_string signer_span
              (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
                 ~site:(fragment_site "spent-ref" signer_span)
                 ~reject:Basic_spent_ref.reject_message ~success:fragment)
        in
        compile_parameterized_fragment ?requested_optimization ~ledger_checks ~output_file ~filename ~source
          ~version:"adabasic-parameterized-cancel"
          ~program_name:(contract.name ^ "-parameterized-cancel")
          ~parameter_vars:[ custodian_var ] ~parameter_bindings:validator.parameters ~validator ~applied ~operands:!operands fragment
        |> Result.map_error Syntax.error_to_string
    | Basic_purpose_read.Parameterized_refund
        { seller_var; deadline_var; validity_span; signer_span; accept_span } ->
        let* scope =
          fragment_result_string validator.span
            (Fragment.make_scope "adabasic-parameterized-refund")
        in
        let* success =
          fragment_result_string accept_span
            (Fragment.unit_success ~scope
               ~site:(fragment_site "accept" accept_span))
        in
        let* fragment =
          fragment_result_string validity_span
            (decode_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Refund: script purpose mismatch"
               ~body:(fun context ->
                 let* signed =
                   Enrolled.signer_present_bound_in_context_d2 ~bounds:Enrolled.bounds
                     ~d2_checks
                     ~overflow_site:
                       (fragment_site "signer-overflow" signer_span)
                     ~overflow_reject:
                       "AdaBasic parameterized Refund signatory list exceeds approved MAX 8"
                     ~context
                     ~pkh_var:(use "refund_signer" seller_var signer_span)
                     ~site:(fragment_site "signer" signer_span)
                     ~reject:
                       "AdaBasic parameterized Refund signer REQUIRE failed"
                     ~success ()
                 in
                 Fragment.validity_starts_at_or_after_bound_in_context_d2
                   ~context
                   ~deadline_var:(use "deadline" deadline_var validity_span)
                   ~site:(fragment_site "validity" validity_span)
                   ~reject:
                     "AdaBasic parameterized Refund validity REQUIRE failed"
                   ~d2_checks ~success:signed))
        in
        (* Lane 98 (Fable r3 N2, ruling 18): the Refund plan checks the
           spent output reference too, fused into the gate walk; the
           opt-out path keeps no intent (discharging it tag-only would
           fail closed). *)
        let* fragment =
          if projected then Ok fragment
          else
            fragment_result_string validity_span
              (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
                 ~site:(fragment_site "spent-ref" validity_span)
                 ~reject:Basic_spent_ref.reject_message ~success:fragment)
        in
        compile_parameterized_fragment ?requested_optimization ~ledger_checks ~output_file ~filename ~source
          ~version:"adabasic-parameterized-refund"
          ~program_name:(contract.name ^ "-parameterized-refund")
          ~parameter_vars:[ seller_var; deadline_var ] ~parameter_bindings:validator.parameters ~validator ~applied ~operands:!operands fragment
        |> Result.map_error Syntax.error_to_string
    | Basic_purpose_read.Parameterized_claim
        { beneficiary_var; deadline_var; minimum_var; max_outputs; loop_span;
          projection_span; filter_span; sum_span; threshold_span;
          overflow_span; signer_span; validity_span; accept_span } ->
        let* scope =
          fragment_result_string validator.span
            (Fragment.make_scope "adabasic-parameterized-claim")
        in
        let* success =
          fragment_result_string accept_span
            (Fragment.unit_success ~scope
               ~site:(fragment_site "accept" accept_span))
        in
        let* fragment =
          fragment_result_string signer_span
            (decode_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Claim: script purpose mismatch"
               ~body:(fun context ->
                 let* paid =
                   Fragment.bounded_value_paid_to_at_least_bound_in_context_d2
                     ~context
                     ~beneficiary_var:(use "paid_beneficiary" beneficiary_var filter_span)
                     ~minimum_var:(use "paid_minimum" minimum_var threshold_span)
                     ~d2_checks
                     ?max_outputs:max_outputs
                     ~loop_site:(fragment_site "loop" loop_span)
                     ~projection_site:
                       (fragment_site "projection" projection_span)
                     ~filter_site:(fragment_site "filter" filter_span)
                     ~sum_site:(fragment_site "sum" sum_span)
                     ~threshold_site:
                       (fragment_site "threshold" threshold_span)
                     ~overflow_site:
                       (fragment_site "overflow" overflow_span)
                     ~reject:"AdaBasic parameterized Claim paid REQUIRE failed"
                     ~overflow_reject:
                       "AdaBasic parameterized Claim transaction output overflow"
                     ~success
                 in
                 let* valid =
                   Fragment.validity_starts_at_or_after_bound_in_context_d2
                     ~context
                     ~deadline_var:(use "deadline" deadline_var validity_span)
                     ~site:(fragment_site "validity" validity_span)
                     ~reject:
                       "AdaBasic parameterized Claim validity REQUIRE failed"
                     ~d2_checks ~success:paid
                 in
                 Enrolled.signer_present_bound_in_context_d2 ~bounds:Enrolled.bounds
                   ~d2_checks ~overflow_site:
                     (fragment_site "signer-overflow" signer_span)
                   ~overflow_reject:
                     "AdaBasic parameterized Claim signatory list exceeds approved MAX 8"
                   ~context
                   ~pkh_var:(use "claim_signer" beneficiary_var signer_span)
                   ~site:(fragment_site "signer" signer_span)
                   ~reject:"AdaBasic parameterized Claim signer REQUIRE failed"
                   ~success:valid ()))
        in
        (* Lane 98 (Fable r3 N2, ruling 18): the Claim plan checks the
           spent output reference too, fused into the gate walk; the
           opt-out path keeps no intent (discharging it tag-only would
           fail closed). *)
        let* fragment =
          if projected then Ok fragment
          else
            fragment_result_string signer_span
              (Fragment.with_spent_ref_checked ~scope ~context_var:"ctx"
                 ~site:(fragment_site "spent-ref" signer_span)
                 ~reject:Basic_spent_ref.reject_message ~success:fragment)
        in
        compile_parameterized_fragment ?requested_optimization ~ledger_checks ~output_file ~filename ~source
          ~version:"adabasic-parameterized-claim"
          ~program_name:(contract.name ^ "-parameterized-claim")
          ~parameter_vars:[ beneficiary_var; deadline_var; minimum_var ]
          ~parameter_bindings:validator.parameters ~validator ~applied ~operands:!operands fragment
        |> Result.map_error Syntax.error_to_string
  in
  match result with
  | Ok outcome -> outcome
  | Error message -> backend_error_outcome message

(* ======================================================================== *)
(* Gap-closure 2026-10-03 lane M-A: parameterized integer arithmetic.        *)
(*                                                                          *)
(* A Spending validator with at least one [PARAMETER x AS INT], whose body  *)
(* is COMPUTE binds + comparison REQUIRE legs + a terminal ACCEPT, lowers   *)
(* here as a real on-chain arithmetic program: the parameters are the       *)
(* leading UPLC lambdas (the established parameterized convention), every   *)
(* COMPUTE/operand is computed at UPLC runtime with multiplyInteger / the   *)
(* division-family builtins, and every division or modulo by zero rejects   *)
(* through an explicit located error term — never a default value.          *)
(*                                                                          *)
(* Sign semantics (fixed and tested): [a * b] is multiplyInteger; [a / b]   *)
(* is FLOOR division (divideInteger, Haskell [div] — rounds toward -∞;      *)
(* see the basic_eval.ml UPLC DivideInteger audit); [a MOD b] is modInteger *)
(* (Haskell [mod] — remainder with the sign of the divisor), so             *)
(* [a = b * (a / b) + (a MOD b)] holds for every b <> 0. The CPS substrate  *)
(* exposes [/] as quotientInteger (truncating, DEF-A-01 D-1(a) for COBOL),  *)
(* so the floor quotient is derived exactly:                                *)
(*    a / b  =  (a - (a MOD b)) quotientInteger b                           *)
(* [a - (a MOD b)] is an exact multiple of [b], so the truncating quotient  *)
(* is exact there for every sign combination and equals the floor quotient. *)
(* ======================================================================== *)

module Cps = Cabol_cps.Cps_ast

let arith_div_zero_message operator (span : Syntax.span) =
  Printf.sprintf "AdaBasic integer %s by zero at %s:%d:%d" operator
    span.Syntax.start.filename span.Syntax.start.line span.Syntax.start.column

let rec strip_parens (expression : Core.expr) =
  match expression.node with
  | Core.Parenthesized inner -> strip_parens inner
  | _ -> expression

(* Lane 96: shared-home alias; see Basic_purpose_read. *)
let is_arith_comparison = Basic_purpose_read.is_arith_comparison

let parameterized_arithmetic_plan =
  Basic_purpose_read.parameterized_arithmetic_plan

(* Lower one checked arithmetic expression to CPS. [k] receives a VALUE term
   (a literal or a variable); non-leaf nodes bind their result with a fresh
   [letcont] first, so primop arguments are always values. [fresh] supplies
   unique generated names; [use] registers a source-located operand use. *)
let rec lower_arith ~(fresh : string -> string)
    ~(use : string -> string -> Syntax.span -> string)
    env (expression : Core.expr)
    (k : Cps.term -> Cps.term) : Cps.term =
  let stripped = strip_parens expression in
  let sp = Runtime.builder_span stripped.span in
  let bound_var binding =
    match
      List.find_opt
        (fun (candidate, _) -> same_binding candidate binding)
        env
    with
    | Some (_, var) -> var
    | None -> invalid_arg "lane M-A: arithmetic name lost its binding"
  in
  let binary primop left right =
    lower_arith ~fresh ~use env left (fun left_value ->
        lower_arith ~fresh ~use env right (fun right_value ->
            let k_op = fresh "op" in
            let result = fresh "v" in
            Builder.letcont sp k_op [ result ]
              (k (Builder.var sp result))
              (Builder.prim sp primop [ left_value; right_value ] k_op)))
  in
  match stripped.node with
  | Core.Int value -> k (Builder.integer sp value)
  | Core.Name binding ->
      k (Builder.var sp (use "arith" (bound_var binding) stripped.span))
  | Core.Unary (Core.Positive, inner) -> lower_arith ~fresh ~use env inner k
  | Core.Unary (Core.Negate, inner) ->
      lower_arith ~fresh ~use env inner (fun value ->
          let k_neg = fresh "neg" in
          let result = fresh "negv" in
          Builder.letcont sp k_neg [ result ]
            (k (Builder.var sp result))
            (Builder.prim sp Cps.PSub
               [ Builder.integer sp Z.zero; value ] k_neg))
  | Core.Binary (Core.Add, l, r) -> binary Cps.PAdd l r
  | Core.Binary (Core.Subtract, l, r) -> binary Cps.PSub l r
  | Core.Binary (Core.Multiply, l, r) -> binary Cps.PMul l r
  | Core.Binary (Core.Mod, l, r) ->
      (* modInteger directly; the explicit zero check below fail-closes. *)
      lower_zero_checked ~fresh ~use env "MOD" l r k
        (fun left_value right_value k_result ->
           Builder.prim sp Cps.PMod [ left_value; right_value ] k_result)
  | Core.Binary (Core.Divide, l, r) ->
      (* Floor division derived from the truncating pieces (see the module
         header): (a - a MOD b) quotientInteger b. *)
      lower_zero_checked ~fresh ~use env "DIV" l r k
        (fun left_value right_value k_result ->
           let k_mod = fresh "fmod" in
           let m = fresh "m" in
           let k_num = fresh "num" in
           let n = fresh "n" in
           Builder.letcont sp k_mod [ m ]
             (Builder.letcont sp k_num [ n ]
                (Builder.prim sp Cps.PDiv
                   [ Builder.var sp n; right_value ] k_result)
                (Builder.prim sp Cps.PSub
                   [ left_value; Builder.var sp m ] k_num))
             (Builder.prim sp Cps.PMod [ left_value; right_value ] k_mod))
  | _ -> invalid_arg "lane M-A: unsupported arithmetic node"

(* [a / 0] and [a MOD 0] reject with a located error term before any
   division-family builtin runs. The check-time pass (ABAS-E2278) catches
   literal-zero divisors; this is the runtime mirror for dynamic divisors. *)
and lower_zero_checked
    ~(fresh : string -> string)
    ~(use : string -> string -> Syntax.span -> string)
    env operator left right
    (k : Cps.term -> Cps.term)
    (mk : Cps.term -> Cps.term -> Cps.cont -> Cps.term) : Cps.term =
  let divisor_span = (strip_parens right).span in
  let sp = Runtime.builder_span divisor_span in
  lower_arith ~fresh ~use env left (fun left_value ->
      lower_arith ~fresh ~use env right (fun right_value ->
          let k_zero = fresh "zero" in
          let k_result = fresh "res" in
          let result = fresh "v" in
          Builder.letcont sp k_zero [ "is_zero" ]
            (Builder.if_ sp (Builder.var sp "is_zero")
               (Builder.error sp (arith_div_zero_message operator divisor_span))
               (Builder.letcont sp k_result [ result ]
                  (k (Builder.var sp result))
                  (mk left_value right_value k_result)))
            (Builder.prim sp Cps.PEq
               [ right_value; Builder.integer sp Z.zero ] k_zero)))

(* One comparison REQUIRE leg over computed integer values: reject through
   the located error term when the comparison fails, continue to [success]
   when it holds. *)
let lower_arith_comparison ~fresh ~use env comparison left right ~success span
    =
  let sp = Runtime.builder_span span in
  let reject = "AdaBasic arithmetic REQUIRE failed" in
  lower_arith ~fresh ~use env left (fun left_value ->
      lower_arith ~fresh ~use env right (fun right_value ->
          let k_cmp = fresh "cmp" in
          let ok = fresh "ok" in
          let held, failed =
            match comparison with
            | Core.Not_equal -> (Builder.error sp reject, success)
            | _ -> (success, Builder.error sp reject)
          in
          Builder.letcont sp k_cmp [ ok ]
            (Builder.if_ sp (Builder.var sp ok) held failed)
            ((match comparison with
              | Core.Less -> Builder.prim sp Cps.PLt [ left_value; right_value ]
              | Core.Less_equal ->
                  Builder.prim sp Cps.PLte [ left_value; right_value ]
              | Core.Greater -> Builder.prim sp Cps.PLt [ right_value; left_value ]
              | Core.Greater_equal ->
                  Builder.prim sp Cps.PLte [ right_value; left_value ]
              | Core.Equal -> Builder.prim sp Cps.PEq [ left_value; right_value ]
              | Core.Not_equal ->
                  Builder.prim sp Cps.PEq [ left_value; right_value ]
              | Multiply | Divide | Mod | Add | Subtract | And | Or ->
                  invalid_arg "lane M-A: comparison recognition changed")
               k_cmp)))

let compile_parameterized_arithmetic ?requested_optimization ~output_file ~filename ~source
    ?(applied : (string * Cabol_uplc.Uplc_ast.data) list = [])
    (contract : Core.contract) (validator : Core.validator)
    (parameters : Core.binding list) :
    (Compile.compile_outcome, Syntax.error) result =
  let e2401 () = Error
    Syntax.
      { code = "ABAS-E2401";
        span = validator.Core.span;
        message = "[ABAS-E2401] " ^ e2401_body_message } in
  try
    let counter = ref 0 in
    let fresh label =
      incr counter;
      Printf.sprintf "ma_%s_%d" label !counter
    in
    let operands = ref [] in
    let computed_bindings = ref [] in
    let use role name span =
      incr counter;
      let use_name =
        Printf.sprintf "$adabasic-arith:%d:%s:%s" !counter name role in
      operands :=
        { Runtime.Cps_spans.use_name; binding_name = name;
          origin = Runtime.Cps_spans.loc_of_span span }
        :: !operands;
      use_name
    in
    let parameter_vars = List.mapi (fun i _ -> parameter_var i) parameters in
    let rec walk env statements =
      match statements with
      | [ { Core.node = Core.Accept; span; _ } ] ->
          let sp = Runtime.builder_span span in
          Builder.halt sp (Builder.unit sp)
      | { Core.node = Core.Bind (binding, value); span; _ } :: rest ->
          let var = Printf.sprintf "adabasic_computed_%d" (List.length env) in
          computed_bindings := (var, binding.Core.span) :: !computed_bindings;
          let sp = Runtime.builder_span span in
          lower_arith ~fresh ~use env value (fun value_term ->
              let k_bind = fresh "bind" in
              Builder.letcont sp k_bind [ var ]
                (walk ((binding, var) :: env) rest)
                (Builder.cont_app sp k_bind [ value_term ]))
      | { Core.node = Core.Require { Core.node = Core.Binary (op, l, r); span; _ }; _ }
        :: rest when is_arith_comparison op ->
          lower_arith_comparison ~fresh ~use env op l r
            ~success:(walk env rest) span
      | _ -> invalid_arg "lane M-A: statement shape changed after recognition"
    in
    let env = List.combine parameters parameter_vars in
    let body = walk env validator.body in
    let explicit =
      { (Runtime.Cps_spans.empty_locs ~output_file) with
        Input.loc_map =
          List.map2
            (fun name (binding : Core.binding) ->
              (name, Runtime.backend_loc binding.span))
            parameter_vars parameters
          @ List.map
              (fun (name, span) -> (name, Runtime.backend_loc span))
              !computed_bindings }
    in
    (* Lane 99 r31 C2: with applied values the leading parameter
       binders leave the entry lambdas and bind the decoded constants
       instead; without values this is unchanged. *)
    let entry_vars =
      if applied = [] then parameter_vars @ [ "ctx" ] else [ "ctx" ]
    in
    match factory_applied_lets validator parameter_vars applied body with
    | Error message ->
        Error
          Syntax.
            { code = "ABAS-CLI-CONTRACT-POLICY";
              span = validator.Core.span;
              message }
    | Ok applied_body -> (
        let program =
          Builder.program ~name:contract.name ~params:entry_vars
            ~body:applied_body ()
        in
        let program, locs =
          Runtime.Cps_spans.attach_program ~operands:!operands ~explicit
            ~filename ~source program
        in
        let input =
          { Input.program;
            source_files = [ { path = filename; content = Some source } ];
            field_strategy = Input.No_fields;
            language_id = "adabasic";
            language_version = "adabasic-parameterized-arithmetic";
            purpose = None;
            source_map_locs = Some locs }
        in
        Ok
          (Compile.compile_from_cps ?requested_optimization
             (backend_config ~version:"adabasic-parameterized-arithmetic"
                ~residual_mode:Artifacts.Residual)
             input))
  with
  | Invalid_argument _ -> e2401 ()

(* Lane 99 r31 C2: the contract route's application entry for factory
   (no-CONTEXT) parameterised validators. [applied] carries one Plutus
   Data value per declared PARAMETER, in declaration order, already
   mapped from the contract policy flags by the caller; the values are
   decoded per declared type and baked as constants, so the emitted
   program is the deployable applied instance. A validator that matches
   no factory plan is a located refusal (there is no application route
   for it) — never a silently unapplied template. *)
let compile_contract_parameterized ?requested_optimization ~output_file
    ~filename source (contract : Core.contract)
    (validator : Core.validator)
    (applied : (string * Cabol_uplc.Uplc_ast.data) list) :
    (Compile.compile_outcome, string) result =
  match parameterized_structural_plan validator with
  | Some plan -> (
      match
        compile_parameterized_structural ?requested_optimization ~output_file
          ~filename ~source contract validator plan ~applied
      with
      | outcome -> Ok outcome)
  | None -> (
      match parameterized_arithmetic_plan validator with
      | Some parameters -> (
          match
            compile_parameterized_arithmetic ?requested_optimization
              ~output_file ~filename ~source contract validator parameters
              ~applied
          with
          | Ok outcome -> Ok outcome
          | Error error -> Error (Syntax.error_to_string error))
      | None ->
          let at = validator.Core.span.Syntax.start in
          Error
            (Printf.sprintf "%s:%d:%d: [ABAS-CLI-CONTRACT-POLICY] validator %s \
                            declares PARAMETER bindings but matches no factory \
                            application plan, so contract policy flags cannot \
                            be applied to it"
               at.Syntax.filename at.Syntax.line at.Syntax.column
               validator.Core.name))

(** Structural non-CONTEXT lowerer: [ACCEPT] (Spending-gated), or one
    signer/validity REQUIRE then ACCEPT. Unsupported shapes are ABAS-E2401.
    Non-Spending declarations are ABAS-E2402 at the validator span. Out-of-range
    PosixTime literals are ABAS-E2403 at the literal span ([Z.fits_int] before
    the sole [Z.to_int]). Supported route purpose remains Spending.
    Lane M-A adds the parameterized arithmetic plan ahead of the legacy
    structural shapes. *)
let compile_structural_validator ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~output_file ~filename
    source (contract : Core.contract) (validator : Core.validator) =
  let unsupported_at (statements : Core.statement list) =
    match statements with
    | stmt :: _ -> e2401_outcome ~span:stmt.span
    | [] -> e2401_outcome ~span:validator.span
  in
  (* D2 (user decision 2026-11-05): the decided kind checks ride the
     level, like the policy's D2 bit. *)
  let d2_checks =
    Cabol_common.Check_policy.d2_checks_wanted requested_optimization
  in
  (* Lane 96 r4 (ruling 18 opt-out): with ledger-context off the shared
     envelope decode projects raw and the gate discharges tag-only; the
     program's own signer/validity checks always stay. *)
  let projected = ledger_projected check_policy in
  let ledger_checks = ledger_checks_of check_policy in
  (* D2: the decoded branch carries the decided kind checks; the
     projected (opt-out) branch keeps raw walks. *)
  let decode_context ~purpose ~scope ~context_var ~decoder_use_site
      ~stable_projection_site ~reject ~body =
    if projected then
      Fragment.with_projected_context ~purpose ~scope ~context_var
        ~decoder_use_site ~stable_projection_site ~reject ~body
    else
      Fragment.with_decoded_context_d2 ~purpose ~scope ~context_var
        ~decoder_use_site ~stable_projection_site ~reject ~d2_checks ~body
  in
  match validator.purpose with
  | Some
      ( Core.Minting | Core.Certifying | Core.Rewarding | Core.Voting
      | Core.Proposing ) ->
      e2402_outcome ~span:validator.span
  | Some Core.Any | None ->
      e2401_outcome ~span:validator.span
  | Some Core.Spending -> (
      match parameterized_structural_plan validator with
      | Some plan ->
          compile_parameterized_structural ?requested_optimization
            ~check_policy ~output_file ~filename ~source contract validator
            plan
      | None -> (
        match parameterized_arithmetic_plan validator with
        | Some parameters -> (
            match
              compile_parameterized_arithmetic ?requested_optimization ~output_file ~filename ~source
                contract validator parameters
            with
            | Ok outcome -> outcome
            | Error error ->
                backend_error_outcome (Syntax.error_to_string error))
        | None -> (
      match validator.body with
      | [ { Core.node = Core.Accept; span = accept_span; _ } ] -> (
          match
            let* scope =
              fragment_result_string validator.span
                (Fragment.make_scope "adabasic-structural-accept")
            in
            let* success =
              fragment_result_string accept_span
                (Fragment.unit_success ~scope
                   ~site:(fragment_site "accept" accept_span))
            in
            let* fragment =
              fragment_result_string validator.span
                (decode_context ~purpose:Fragment.Guard_spending
                   ~scope ~context_var:"ctx"
                   ~decoder_use_site:(fragment_site "purpose" validator.span)
                   ~stable_projection_site:None
                   ~reject:"AdaBasic accept: script purpose mismatch"
                   ~body:(fun _ -> Ok success))
            in
            (* Lane 98 (Fable r3 N2, ruling 18): the accept arm checks the
               spent output reference too. The intent is recorded around
               the decoded envelope and discharged fused into the gate
               walk (the lane-96 item-2b machinery); the opt-out path
               keeps no intent (the check is dropped). *)
            let* fragment =
              if projected then Ok fragment
              else
                fragment_result_string validator.span
                  (Fragment.with_spent_ref_checked ~scope
                     ~context_var:"ctx"
                     ~site:(fragment_site "spent-ref" accept_span)
                     ~reject:Basic_spent_ref.reject_message ~success:fragment)
            in
            compile_from_fragment_with_purpose ?requested_optimization
              ~ledger_checks ~output_file ~filename ~source
              ~version:"adabasic-structural-accept"
              ~residual_mode:Artifacts.Residual ~program_name:contract.name
              ~purpose:Cabol_kernel.Script_context.Spending fragment
            |> Result.map_error Syntax.error_to_string
          with
          | Ok out -> out
          | Error message -> backend_error_outcome message)
      | [ require; rest ] when require.Core.node <> Core.Accept -> (
          match require_intrinsic require, rest.Core.node, terminal_accept validator with
          | Ok (`Signer_present (signers, signer)), Core.Accept, Ok accept_span
            -> (
              match keyhash_literal signer, checked_signer_list_max signers with
              | None, _ | _, None -> unsupported_at [ require ]
              | Some pkh, Some max_signatories -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-signer")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    let* fragment =
                      fragment_result_string require.span
                        (decode_context
                           ~purpose:Fragment.Guard_spending ~scope
                           ~context_var:"ctx"
                           ~decoder_use_site:
                             (fragment_site "purpose" validator.span)
                           ~stable_projection_site:None
                           ~reject:"AdaBasic shared signer: script purpose mismatch"
                           ~body:(fun context ->
                             Fragment.signer_present_in_context_d2 ~d2_checks
                               ~max_signatories
                               ~overflow_site:
                                 (fragment_site "signer-overflow" require.span)
                               ~overflow_reject:
                                 "AdaBasic shared signer list exceeds checked MAX"
                               ~context ~pkh
                               ~site:(fragment_site "signer" require.span)
                               ~reject:
                                 "AdaBasic shared signer REQUIRE failed"
                               ~success ()))
                    in
                    (* Lane 98 (Fable r3 N2, ruling 18): the Signer_present
                       arm checks the spent output reference too (the
                       lane-96 item-3 machinery, fused into the gate walk);
                       the opt-out path keeps no intent. *)
                    let* fragment =
                      if projected then Ok fragment
                      else
                        fragment_result_string require.span
                          (Fragment.with_spent_ref_checked ~scope
                             ~context_var:"ctx"
                             ~site:(fragment_site "spent-ref" require.span)
                             ~reject:Basic_spent_ref.reject_message
                             ~success:fragment)
                    in
                    compile_from_fragment_with_purpose ?requested_optimization
                      ~ledger_checks ~output_file ~filename
                      ~source ~version:"adabasic-shared-signer"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          | Ok (`Signer_key signer), Core.Accept, Ok accept_span -> (
              match keyhash_literal signer with
              | None -> unsupported_at [ require ]
              | Some pkh -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-signer")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    (* Lane 96 r4 (ruling 18 opt-out): with ledger-context
                       off the signatories project raw (no envelope walk);
                       the membership check and its rejects always stay. *)
                    let* fragment =
                      if projected then
                        fragment_result_string require.span
                          (decode_context ~purpose:Fragment.Guard_spending
                             ~scope ~context_var:"ctx"
                             ~decoder_use_site:
                               (fragment_site "purpose" validator.span)
                             ~stable_projection_site:None
                             ~reject:
                               "AdaBasic shared signer: script purpose \
                                mismatch"
                             ~body:(fun context ->
                               Fragment.signer_present_in_context_d2 ~context
                                 ~d2_checks ~pkh
                                 ~site:
                                   (fragment_site "signer" require.span)
                                 ~reject:
                                   "AdaBasic shared signer REQUIRE failed"
                                 ~success ()))
                      else
                        let* legs =
                          fragment_result_string require.span
                            (Enrolled.signer_present_d2 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx" ~d2_checks ~pkh
                               ~overflow_site:(fragment_site "signer-overflow" require.span)
                               ~overflow_reject:"AdaBasic signatory overflow"
                               ~site:(fragment_site "signer" require.span)
                               ~reject:"AdaBasic shared signer REQUIRE failed"
                               ~success)
                        in
                        (* Lane 96 r4 item 3: the structural signer route
                           checks the spent output reference too (ruling
                           18): the intent is recorded around the legs and
                           discharged fused into the gate walk, exactly
                           like the flat context route. The opt-out path
                           above keeps no intent (the check is dropped). *)
                        fragment_result_string require.span
                          (Fragment.with_spent_ref_checked ~scope
                             ~context_var:"ctx"
                             ~site:(fragment_site "spent-ref" require.span)
                             ~reject:Basic_spent_ref.reject_message
                             ~success:legs)
                    in
                    compile_from_fragment_with_purpose ?requested_optimization
                      ~ledger_checks ~output_file ~filename
                      ~source ~version:"adabasic-shared-signer"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          | Ok (`Validity deadline), Core.Accept, Ok accept_span -> (
              match time_literal deadline with
              | None -> unsupported_at [ require ]
              | Some (bound, literal_span) when not (Z.fits_int bound) ->
                  e2403_outcome ~span:literal_span
              | Some (bound, _literal_span) -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-valid-from")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    (* Lane 96 r4 (ruling 18 opt-out): with ledger-context
                       off the range projects raw (no envelope walk); the
                       bound check and its rejects always stay. *)
                    let* fragment =
                      if projected then
                        fragment_result_string require.span
                          (decode_context ~purpose:Fragment.Guard_spending
                             ~scope ~context_var:"ctx"
                             ~decoder_use_site:
                               (fragment_site "purpose" validator.span)
                             ~stable_projection_site:None
                             ~reject:
                               "AdaBasic shared valid-from: script purpose \
                                mismatch"
                             ~body:(fun context ->
                               Fragment.validity_starts_at_or_after_in_context_d2
                                 ~context ~deadline:(Z.to_int bound)
                                 ~site:(fragment_site "validity" require.span)
                                 ~reject:
                                   "AdaBasic shared valid-from REQUIRE \
                                    failed"
                                 ~d2_checks ~success))
                      else
                        fragment_result_string require.span
                          (Fragment.validity_starts_at_or_after_d2 ~scope
                             ~context_var:"ctx" ~d2_checks ~deadline:(Z.to_int bound)
                             ~site:(fragment_site "validity" require.span)
                             ~reject:"AdaBasic shared valid-from REQUIRE failed"
                             ~success)
                    in
                    (* Lane 98 (Fable r3 N2, ruling 18): the Validity arm
                       checks the spent output reference too, fused into
                       the gate walk; the opt-out path keeps no intent. *)
                    let* fragment =
                      if projected then Ok fragment
                      else
                        fragment_result_string require.span
                          (Fragment.with_spent_ref_checked ~scope
                             ~context_var:"ctx"
                             ~site:(fragment_site "spent-ref" require.span)
                             ~reject:Basic_spent_ref.reject_message
                             ~success:fragment)
                    in
                    compile_from_fragment_with_purpose ?requested_optimization
                      ~ledger_checks ~output_file ~filename
                      ~source ~version:"adabasic-shared-valid-from"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          (* Supported REQUIRE prefix owned this body; primary the first
             unsupported statement (e.g. REJECT), not the earlier REQUIRE. *)
          | Ok _, _, _ -> unsupported_at [ rest ]
          | Error _, _, _ -> unsupported_at [ require ])
      | body -> unsupported_at body)))

module RSS = Residual_sc_surface

let check_source ~filename ?(skip_single_validator_rule = false) source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program ->
      Basic_check.check_with_filename ~skip_single_validator_rule ~filename
        program

let format_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program ->
      let formatted = Syntax_format.format program in
      (* Never drop text silently: every comment of the source must come
         back, else refuse with the located first lost comment. *)
      let rec remove comment = function
        | [] -> None
        | (_, kept) :: rest when String.equal kept comment -> Some rest
        | other :: rest ->
            Option.map (fun rest -> other :: rest) (remove comment rest)
      in
      let rec first_lost remaining = function
        | [] -> None
        | ((_, comment) as lost) :: rest -> (
            match remove comment remaining with
            | Some remaining -> first_lost remaining rest
            | None -> Some lost)
      in
      (match first_lost (Syntax.source_comments formatted)
               (Syntax.source_comments source) with
       | None -> Ok formatted
       | Some (line, comment) ->
           let position = { Syntax.filename; line; column = 1 } in
           Error
             { Syntax.code = "ABAS-E-FORMAT-COMMENT";
               span = { Syntax.start = position; stop = position };
               message =
                 "format cannot keep this comment in place, and will not \
                  drop it: " ^ comment })

(* Lane 98 (Fable r3 N6): [explain] retires on the older routes like
   [compile]/[check]/[eval] — a narrowing or record source gets the
   located [ABAS-SURFACE-RETIRED] naming the forward model, never the
   parse-level [ABAS-E2101]. Legacy PROGRAM and non-AdaBasic sources
   keep their existing diagnostics. *)
let explain_source ~filename source =
  match route_source ~filename source with
  | Narrowing -> (
      let span =
        match narrowing_span ~filename source with
        | Some span -> span
        | None ->
            {
              Syntax.start = { filename; line = 1; column = 1 };
              stop = { filename; line = 1; column = 1 };
            }
      in
      Error
        {
          Syntax.code = "ABAS-SURFACE-RETIRED";
          span;
          message = String.trim (narrowing_retire_message ~command:"explain");
        })
  | Legacy_program | Not_adabasic | Canonical ->
      Basic_core_explain.explain_source ~filename source

(** Compile routes recognize structural validator bodies. Checked immutable
    literals stay as [Bind] nodes for explain and host evaluation, but those
    nodes must not hide the structure from a residual route. This pass is
    private to compilation: it substitutes only an exact checked binding
    identity and never performs a case-folded name lookup. *)

(* Review A-1: the general lowering is the fallback for every named
   purpose, not just SPENDING. A shape the enrolled routes refuse but
   the general route lowers compiles; anything else keeps the original
   refusal ([refused]), so existing artifacts and diagnostics stay
   put. *)
let general_fallback ?requested_optimization
    ?(check_policy = Cabol_common.Check_policy.all_on) ~route ~output_file
    ~filename ~source contract validator ~refused =
  match
    Basic_general_cps.try_compile_with ?requested_optimization ~check_policy
      ~output_file ~filename ~source contract validator
  with
  | Basic_general_cps.Compiled outcome -> outcome
  | Basic_general_cps.Lowering_error _ | Basic_general_cps.Not_applicable ->
      if Cabol_common.Check_policy.any_off check_policy then
        match Cabol_common.Check_policy.refusal ~route check_policy with
        | Some message ->
            lowering_error_outcome ~span:validator.Core.span
              ~inner:"ABAS-CHECK-ROUTE" ~message
        | None -> refused ()
      else refused ()

let compile_checked_contract ?requested_optimization ?check_policy ~output_file
    ~filename source ~(script_params_path : string option)
    (contract : Core.contract) =
  let policy =
    match check_policy with
    | None -> Cabol_common.Check_policy.all_on
    | Some policy -> policy
  in
  (* A class that is off is implemented on the general route and, for
     [Ledger_context], on the forward routes that project it (structural,
     core, context, parameterized structural). Another route that would
     have compiled refuses, naming itself and the unhonoured classes.
     With every class on, [keep] returns the route's own outcome. *)
  let keep ~route ~span ?(honoured = []) outcome =
    match Cabol_common.Check_policy.refusal_for ~route honoured policy with
    | Some message ->
        lowering_error_outcome ~span ~inner:"ABAS-CHECK-ROUTE" ~message
    | None -> outcome
  in
  let contract = Basic_core_residual.normalize_contract contract in
  let contract = Basic_core_residual.inline_helpers contract in
  let outcome =
    match contract.validators with
    | [] -> e2401_outcome ~span:contract.span
    | _ :: _ :: _ as validators ->
        let primary =
          match validators with
          | v :: _ -> v.Core.span
          | [] -> contract.span
        in
        multi_validator_outcome ~filename ~span:primary
          ~contract_name:contract.name contract
    | [ validator ] when validator.Core.parameters <> []
                       && validator.Core.context <> None ->
        (* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35, citing
           SUB-PARAM-1): the sanctioned parameter spelling dispatches here,
           BEFORE the pre-lane route chain, so a parameterized CONTEXT
           validator is never claimed by a parameter-unaware route. The
           parameter-aware CONTEXT route lowers the declared names as the
           program's LEADING CPS binders (`ctx` final) and threads the
           sidecar's values as Backend_config.script_params; with no --params
           the declared-unvalued audit list keeps the curried form under the
           backend's BE-PARAM-AUDIT warning. *)
        let declared =
          List.map
            (fun (binding : Core.binding) -> binding.declared_name)
            validator.parameters
        in
        (match resolve_script_params ~types:validator.parameters
                 ~digest_params:
                   (sha2_digest_parameters ~functions:contract.functions
                      validator)
                 ~path:script_params_path ~declared () with
         | Error outcome -> outcome
         | Ok script_params -> (
             match
               Ctx.compile_source_for_output_with ?requested_optimization ~script_params ~output_file
                 ~filename ~source contract
             with
             | Ok outcome ->
                 keep ~route:"parameters" ~span:validator.span outcome
             | Error error -> context_lowering_outcome error))
    | [ validator ] when validator.Core.parameters <> []
                       && script_params_path <> None ->
        (* The pre-existing factory plans (parameters without a CONTEXT line)
           bind their values from the contract policy flags — the sidecar is
           not a factory mechanism, and silently ignoring it would dress an
           unapplied sidecar up as a deployment. *)
        sidecar_scope_error_outcome
          ~reason:"this validator declares PARAMETER bindings for the factory \
                   routes, which bind values from the contract policy flags"
    | [ validator ] ->
        (* The route chain: the EP-ADABASIC pure and general routes first,
           then the earlier routes. Reached with no --params, or with a
           sidecar that binds against the empty declaration below. *)
        let chain () =
        (* EP-ADABASIC M1: R1 validators (no purpose) lower through the
           pure route, which ignores the context argument. R2 (ANY) has
           no lowering yet (M2 wires it); it is honestly E2401. *)
        match Basic_pure_cps.try_compile_with ?requested_optimization ~output_file ~filename ~source contract
                validator with
        | Basic_pure_cps.Compiled outcome ->
            (* Lane 99 item 2: the pure route takes no context and proves
               no checks, so ledger-context off changes nothing — it
               compiles unchanged rather than refusing. *)
            keep ~route:"pure" ~span:validator.span
              ~honoured:[ Cabol_common.Check_policy.Ledger_context ]
              outcome
        | Basic_pure_cps.Lowering_error error ->
            context_lowering_outcome error
        | Basic_pure_cps.Not_applicable -> (
        match validator.Core.purpose with
        (* EP-ADABASIC M2: R2 lowers through the general route (no
           purpose check); what it declines stays honestly E2401. The
           enrolled legs never see R1/R2. *)
        | Some Core.Any -> (
            match
              Basic_general_cps.try_compile_with ?requested_optimization
                ~check_policy:policy ~output_file ~filename ~source contract
                validator
            with
            | Basic_general_cps.Compiled outcome -> outcome
            | Basic_general_cps.Lowering_error error ->
                context_lowering_outcome error
            | Basic_general_cps.Not_applicable ->
                e2401_outcome ~span:validator.span)
        | _ -> (
        match
          Basic_core_residual.try_compile_with ?requested_optimization
            ~check_policy:policy ~output_file ~filename ~source contract
            validator
        with
        | Basic_core_residual.Compiled outcome ->
            keep ~route:"core" ~span:validator.span
              ~honoured:[ Cabol_common.Check_policy.Ledger_context ]
              outcome
        | Basic_core_residual.Lowering_error error ->
            context_lowering_outcome error
        | Basic_core_residual.Not_applicable -> (
        (* Gap-closure 2026-10-03 lane V-A: the typed multi-asset value
           predicates own SPENDING datum-WITH bodies whose REQUIRE legs are all
           lane-V-A builtins; anything else falls through to the CONTEXT
           residual / structural routes below. *)
        match
          Basic_value_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_value_residual.Compiled outcome ->
            keep ~route:"value" ~span:validator.span outcome
        | Basic_value_residual.Lowering_error error ->
            context_lowering_outcome error
        | Basic_value_residual.Not_applicable ->
        (* Gap-closure 2026-10-03 lane D-A: the output-datum / continuation
           reads own SPENDING datum-WITH bodies whose REQUIRE legs are all
           lane-D-A builtins; anything else falls through to the CONTEXT
           residual / structural routes below. *)
        match
          Basic_datum_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_datum_residual.Compiled outcome ->
            keep ~route:"datum" ~span:validator.span outcome
        | Basic_datum_residual.Lowering_error error ->
            context_lowering_outcome error
        | Basic_datum_residual.Not_applicable ->
        (* Gap-closure 2026-10-03 lane T-A: the validity-interval UPPER bound
           (Ctx.ValidityEnd fences) plus rider signer legs own SPENDING
           datum-WITH bodies carrying at least one fence leg (additive-only:
           a signer-only body uses no new form and keeps its owning route);
           anything else falls through to the CONTEXT residual / structural
           routes below. *)
        match
          Basic_validity_end_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_validity_end_residual.Compiled outcome ->
            keep ~route:"validity-end" ~span:validator.span outcome
        | Basic_validity_end_residual.Lowering_error error ->
            context_lowering_outcome error
        | Basic_validity_end_residual.Not_applicable ->
        (* Gap-closure 2026-10-03 lane X-R: the rewarding boundary owns every
           REWARDING CONTEXT validator (the purpose line is the carrier): a
           WITH PAYLOAD AS <record> body over REWARD_* legs lowers through
           Basic_rewarding_residual; any other REWARDING CONTEXT shape is
           refused with that route's located diagnostic (fail closed). Bodies
           without the purpose line keep their exact previous routes (GEN-7
           purpose-gated empty ACCEPT; ABAS-E2402). *)
        match
          Basic_rewarding_residual.try_compile_with ?requested_optimization ~check_policy:policy
            ~output_file ~filename ~source contract validator
        with
        | Basic_rewarding_residual.Compiled outcome ->
            keep ~route:"rewarding" ~span:validator.span
              ~honoured:[ Cabol_common.Check_policy.Ledger_context ]
              outcome
        | Basic_rewarding_residual.Lowering_error error ->
            general_fallback ?requested_optimization ~check_policy:policy
              ~route:"rewarding" ~output_file ~filename ~source contract validator
              ~refused:(fun () -> context_lowering_outcome error)
        | Basic_rewarding_residual.Not_applicable ->
        (* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary
           owns every MINTING CONTEXT validator whose body decodes WITH
           PAYLOAD AS <record> over MINTS_OWN_* legs (the purpose line is the
           carrier). Claiming is shape-narrow on purpose: every other minting
           shape keeps its exact pre-lane route (GEN-5 structural mint-only,
           GEN-10 CONTEXT minting over the enrolled legs, the empty-ACCEPT
           E2402 law) — additive-only. *)
        match
          Basic_minting_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_minting_residual.Compiled outcome ->
            keep ~route:"minting" ~span:validator.span outcome
        | Basic_minting_residual.Lowering_error error ->
            context_lowering_outcome error
        | Basic_minting_residual.Not_applicable ->
        (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
           boundaries own every CERTIFYING / VOTING / PROPOSING CONTEXT
           validator that reaches this chain (the purpose line is the
           carrier; GEN-7 purpose-gated empty ACCEPT — with or without a
           CONTEXT — is owned by Basic_core_residual above and never arrives
           here). A WITH PAYLOAD AS <record> body over the purpose's own
           governance legs lowers through Basic_governance_residual; any
           other shape is refused with that route's located diagnostic
           (fail closed, never a silent accept). Bodies without one of the
           three purposes or without a context keep their exact previous
           routes (GEN-7; ABAS-E2402). *)
        match
          Basic_governance_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_governance_residual.Compiled outcome ->
            keep ~route:"governance" ~span:validator.span outcome
        | Basic_governance_residual.Lowering_error error ->
            general_fallback ?requested_optimization ~check_policy:policy
              ~route:"governance" ~output_file ~filename ~source contract validator
              ~refused:(fun () -> context_lowering_outcome error)
        | Basic_governance_residual.Not_applicable ->
        (* Purpose owns the route before CONTEXT-versus-structural selection.
           GEN-5 mint-only MINTING + TRANSACTION_MINTS_EXACTLY_ONE, GEN-6
           structural SHA2_256_EQ, GEN-11 FUNCTION+SHA2 after
           [inline_helpers], GEN-7 purpose-gated empty ACCEPT on
           CERTIFYING / REWARDING / VOTING / PROPOSING, and GEN-10 CONTEXT
           minting / CONTEXT hashlock+signer of enrolled legs are owned by
           [try_compile] and must not fall through here. Remaining
           non-Spending structural shapes stay ABAS-E2402; remaining
           CONTEXT shapes try the general lowering first (review A-1) and
           keep E2402 only when it declines. Spending empty ACCEPT stays
           the structural route below. *)
        match validator.purpose with
        | Some
            ( Core.Minting | Core.Certifying | Core.Rewarding | Core.Voting
            | Core.Proposing ) -> (
            (* Review A-1: CONTEXT validators the enrolled routes decline
               fall through to the general lowering; structural ones keep
               E2402, as does anything the general route declines. *)
            match validator.context with
            | None -> e2402_outcome ~span:validator.span
            | Some _ -> (
                match
                  Basic_general_cps.try_compile_with ?requested_optimization
                    ~check_policy:policy ~output_file ~filename ~source contract
                    validator
                with
                | Basic_general_cps.Compiled outcome -> outcome
                | Basic_general_cps.Lowering_error error ->
                    context_lowering_outcome error
                | Basic_general_cps.Not_applicable ->
                    e2402_outcome ~span:validator.span))
        (* EP-ADABASIC M2: R2 is dispatched to the general route
           above (no purpose check); reaching here with ANY would be a
           cascade defect, kept honestly E2401. R1 never reaches here. *)
        | None | Some Core.Any -> e2401_outcome ~span:validator.span
        | Some Core.Spending -> (
            match validator.context with
            | Some _ -> (
                match
                  Basic_general_cps.try_compile_with ?requested_optimization
                    ~check_policy:policy ~output_file ~filename ~source contract
                    validator
                with
                | Basic_general_cps.Compiled outcome -> outcome
                | Basic_general_cps.Lowering_error error ->
                    context_lowering_outcome error
                | Basic_general_cps.Not_applicable -> (
                    match
                      Ctx.compile_source_for_output_with ?requested_optimization
                        ~check_policy:policy ~output_file ~filename
                        ~source contract
                    with
                    | Ok outcome ->
                        keep ~route:"context" ~span:validator.span
                          ~honoured:[ Cabol_common.Check_policy.Ledger_context ]
                          outcome
                    | Error error -> context_lowering_outcome error))
            | None ->
                (* Lane 96 r4 (ruling 18 opt-out): with only
                   ledger-context off the structural route projects it;
                   any other off class keeps the located refusal. *)
                keep ~route:"structural" ~span:validator.span
                  ~honoured:[ Cabol_common.Check_policy.Ledger_context ]
                  (compile_structural_validator ?requested_optimization
                     ~check_policy:policy ~output_file ~filename source
                     contract validator)))))
        in
        (* --params with no PARAMETER section to bind (every parameterized
           shape was dispatched above): an entry-bearing sidecar is a hard
           BE-PARAM-ARITY refusal, never a silent ignore; a genuinely empty
           sidecar declares nothing and applies nothing, so the plain chain
           compiles byte-identically. *)
        if script_params_path = None then chain ()
        else
          (match resolve_script_params ~path:script_params_path ~declared:[] () with
           | Error outcome -> outcome
           (* bind against the empty declaration can only succeed as [] —
              nothing declared, nothing applied. *)
           | Ok _ -> chain ())
  in
  (* Lane 50 (A1; r2 R2): a lone factory-shape validator (PARAMETERs, no
     CONTEXT line, contract-route name) that the chain above leaves with
     exactly the old E2401 body refusal never lowered on the plain route —
     name the exact contract command instead of the body lowering
     confusion, but only when the named overlay's envelope check admits
     this file ([overlay_envelope_admits]): a lone Cancel or a lone
     Vesting-named validator keeps the old refusal, since the hinted
     command would fail its own envelope check. Shapes the chain lowers
     (the frozen single-action envelopes, any future route) compile
     untouched: the replacement only fires on the exact old refusal. *)
  match contract.validators with
  | [ validator ]
    when validator.Core.parameters <> [] && validator.Core.context = None
         && is_catalog_validator validator.Core.name
         && overlay_envelope_admits ~contract_name:contract.name
              validator.Core.name contract -> (
      match outcome with
      | {
       Compile.artifacts = None;
       diagnostics =
         [
           {
             Cabol_backend.Diagnostic.code = "ABAS-LOWER";
             message;
             _
           };
         ];
      }
        when String.equal message ("[ABAS-E2401] " ^ e2401_body_message) ->
          parameterized_factory_outcome ~filename ~span:validator.span
            ~contract_name:contract.name validator.Core.name
      | _ -> outcome)
  | _ -> outcome

let missing_validator_parse_error (error : Syntax.error) =
  String.equal error.code "ABAS-E2101"
  && String.equal error.message "CONTRACT requires at least one VALIDATOR"

(* Lane 99 r10 (review r9 N1): the CONTRACT-with-no-VALIDATOR parse error
   is a checked-lowering refusal, not a malformed-syntax refusal:
   [compile]'s canonical arm reports it with the lowering triple
   ([ABAS-LOWER] [ABAS-E2401] at the CONTRACT tail). The decided law is
   that [check] reports compile's code, text and span, so both
   subcommands' canonical parse-error arms share this home — the same
   admission order [compile] uses, not a check-side special case. *)
let canonical_parse_error_outcome (error : Syntax.error) =
  match error with
  | _ when missing_validator_parse_error error -> e2401_outcome ~span:error.span
  | _ -> check_error_outcome error

(* RT-A1: not-AdaBasic sources get their own verdict outcome, never the
   legacy-retire narrative. *)
let not_adabasic_outcome ~filename source =
  let line, column =
    match Syntax.lex ~filename source with
    | Error lexical_error -> (lexical_error.span.start.line, 1)
    | Ok _ -> (1, 1)
  in
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CLI-NOT-ADABASIC"
          ~message:
            (Printf.sprintf
               "%s:%d:%d: source is not AdaBasic (expected CONTRACT … END \
                CONTRACT or PLUTUS V3 WITH … END WITH)"
               filename line column)
          ~primary:
            (Runtime.builder_span
               {
                 start = { Syntax.filename; line; column };
                 stop = { Syntax.filename; line; column };
               })
          ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic" ();
      ];
  }

let compile_source_for_output_with ?requested_optimization ?(script_params_path)
    ?check_policy ~output_file ~filename source =
  let script_params_path : string option = script_params_path in
  (* D2 (user decision 2026-11-05) keys off the effective level:
     requested, else the O3 backend default. Level-authoritative: a
     caller-resolved policy is re-keyed to the level compiled at. *)
  let level =
    Option.value requested_optimization
      ~default:Cabol_common.Optimization_level.default
  in
  let policy =
    Cabol_common.Check_policy.with_d2_for_level level
      (match check_policy with
      | Some policy -> policy
      | None ->
          let resolved =
            match Syntax_parser.parse ~filename source with
            | Ok program ->
                Cabol_common.Check_policy.merge
                  ~cli:Cabol_common.Check_policy.empty_cli
                  ~source:program.checks
            | Error _ -> Cabol_common.Check_policy.all_on
          in
          Cabol_common.Check_policy.report resolved;
          resolved)
  in
  let refuse ~route =
    let span =
      {
        Syntax.start = { filename; line = 1; column = 1 };
        stop = { filename; line = 1; column = 1 };
      }
    in
    match Cabol_common.Check_policy.refusal ~route policy with
    | Some message ->
        lowering_error_outcome ~span ~inner:"ABAS-CHECK-ROUTE" ~message
    | None -> not_adabasic_outcome ~filename source
  in
  match route_source ~filename source with
  | Legacy_program ->
      if Cabol_common.Check_policy.any_off policy then refuse ~route:"legacy"
      else legacy_program_outcome ~filename source
  | Not_adabasic -> not_adabasic_outcome ~filename source
  | Narrowing ->
      (* FAM-1 (lane 96): the narrowing surface is retired; the
         retirement inside [Residual_sc_surface] (reached via
         [RSS.try_compile_with]) is armed. *)
      if Cabol_common.Check_policy.any_off policy then refuse ~route:"narrowing"
      else if script_params_path <> None then
        sidecar_scope_error_outcome
          ~reason:"the narrowing surface has no PARAMETER section"
      else (
        match RSS.try_compile_with ?requested_optimization ~output_file ~filename source with
        | Some out -> out
        | None ->
            backend_error_outcome
              "adabasic compile: narrowing source did not compile (expected \
               PLUTUS \
             V3 WITH … END WITH)")
  | Canonical -> (
      match Syntax_parser.parse ~filename source with
      | Error error ->
          (* Lane 99 r10 (review r9 N1): the shared parse-error home, so
             `check` and `compile` report the same triple. *)
          canonical_parse_error_outcome error
      | Ok program -> (
          match
            Basic_check.check_with_filename_detailed ~filename program
          with
          | Error detailed ->
              (* Lane 99 r2 item 3: the shared check-echo home, so `check`
                 and `compile` report check-detected refusals identically. *)
              check_subcommand_outcome ~filename program detailed
          | Ok contract ->
              compile_checked_contract ?requested_optimization ~check_policy:policy
                ~output_file ~filename ~script_params_path source contract))

(* MENV (runtime-verified A15): the old compatibility envelope rewrote
   precise ABAS-E* codes to the generic ABAS-CHECK on this route while
   `contract compile`/`check` kept exact codes — the same source reported
   different codes depending on the route. The envelope is retired:
   precise codes win on EVERY route. *)
let compile_source_for_output ?script_params_path ?check_policy ~output_file
    ~filename __p1 =
  compile_source_for_output_with ?script_params_path ?check_policy ~output_file
    ~filename __p1

let compile_source_with ?requested_optimization ?(script_params_path)
    ?check_policy ~filename source =
  let script_params_path : string option = script_params_path in
  compile_source_for_output_with ?requested_optimization
    ?script_params_path:(script_params_path : string option) ?check_policy
    ~output_file:(filename ^ ".uplc") ~filename source

let compile_source ?script_params_path ?check_policy ~filename __p1 =
  compile_source_with ?script_params_path ?check_policy ~filename __p1

type eval_context = {
  eval_signatories : string list;
  eval_validity_lower : int;
}

let eval_context_data (ctx : eval_context) =
  let spending =
    Cabol_kernel.Sc_fixture.Spending
      {
        tx_id = "adabasic-eval";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 0;
        lovelace_have = 0;
        lovelace_need = 0;
        datum_beneficiary = "";
      }
  in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:ctx.eval_signatories
    ~validity_lower:ctx.eval_validity_lower ~output_addrs:[] spending

let eval_source_with ?requested_optimization ?(script_params_path) ~filename source
    (ctx : eval_context) =
  let script_params_path : string option = script_params_path in
  match route_source ~filename source with
  | Legacy_program -> Error (legacy_retire_message ~command:"eval")
  | Not_adabasic -> Error (not_adabasic_message ~command:"eval")
  | Narrowing | Canonical -> (
      match
        compile_source_with ?requested_optimization ?script_params_path:(script_params_path : string option)
          ~filename source
      with
      | { artifacts = Some arts; diagnostics } when not (Cabol_backend.Diagnostic.has_error diagnostics) ->
          Ok (Eval_reference.evaluate_validator_with_data arts (eval_context_data ctx))
      | _ -> Error "adabasic eval: compile failed")

(* M29: [cost] compiles the source exactly once and keeps the whole outcome.
   The [Ok] result carries that outcome (so the CLI reports the mode
   label/stamp from the same compile that was measured, not a second
   compile), and the [Error] result carries the failing outcome when one
   exists so a failing source surfaces its real diagnostics instead of
   silence. Error messages here are unprefixed; the CLI adds one
   "adabasic cost: " prefix exactly once. *)
let eval_source ?script_params_path ~filename __p1 __p2 =
  eval_source_with ?script_params_path ~filename __p1 __p2

type cost_result = {
  cost_outcome : Compile.compile_outcome;
  cost_cpu : int option;
  cost_mem : int option;
}

let cost_source_with ?requested_optimization ~filename source _ctx =
  match route_source ~filename source with
  | Legacy_program -> Error (legacy_retire_message ~command:"cost", None)
  | Not_adabasic -> Error (not_adabasic_message ~command:"cost", None)
  | Narrowing | Canonical -> (
      if not (Residual.pluc_on_path ()) then
        Error
          ( "pluc not found on PATH (enter nix develop shell)",
            None )
      else
        let out = compile_source_with ?requested_optimization ~filename source in
        if
          Cabol_backend.Diagnostic.has_error out.diagnostics
          || out.artifacts = None
        then Error ("compile failed", Some out)
        else
          match Residual.pluc_cost_of_outcome out with
          | Error message -> Error (message, Some out)
          | Ok { cpu; mem } ->
              Ok { cost_outcome = out; cost_cpu = cpu; cost_mem = mem })
let cost_source ~filename __p1 __p2 =
  cost_source_with ~filename __p1 __p2

