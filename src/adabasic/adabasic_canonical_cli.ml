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

let first_physical_token (source : string) =
  source
  |> String.split_on_char '\n'
  |> List.find_map (fun line ->
         if line_is_noise line then None
         else
           match String.split_on_char ' ' (String.trim line) with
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
let param_expectations (bindings : Core.binding list) =
  List.map
    (fun (b : Core.binding) ->
      let shape =
        match b.typ with
        | Core.PaymentKeyHash -> Cabol_backend.Apply_params.Bytes_data (Some 28)
        | Core.TxId -> Cabol_backend.Apply_params.Bytes_data (Some 32)
        | Core.ByteString -> Cabol_backend.Apply_params.Bytes_data None
        | Core.Integer | Core.PosixTime | Core.Lovelace ->
            Cabol_backend.Apply_params.Integer_data
        | _ -> Cabol_backend.Apply_params.Any_data
      in
      let label =
        match b.typ with
        | Core.PaymentKeyHash -> "is declared PaymentKeyHash (28 bytes)"
        | Core.TxId -> "is declared TxId (32 bytes)"
        | t -> "is declared " ^ Core.typ_name t
      in
      { Cabol_backend.Apply_params.pe_name = b.declared_name;
        pe_shape = shape; pe_label = label })
    bindings

(* [None] path with declared parameters → the declared-unvalued AUDIT list
   (SUB-PARAM-1: the curried audit form is emitted, with the backend's
   BE-PARAM-AUDIT warning that it is not deployable). [Some] path →
   read + parse_and_bind against the declared names; sidecar diagnostics
   surface verbatim (BE-PARAM-SIDECAR/NAME/DATA/ARITY), located in the
   sidecar file. *)
let resolve_script_params ?(types = []) ~path ~declared () =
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
                  ~expect:(param_expectations types) params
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

let rec keyhash_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Keyhash bytes -> Some bytes
  | Core.Parenthesized inner -> keyhash_literal inner
  | _ -> None

let rec time_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Time value -> Some (value, expression.span)
  | Core.Parenthesized inner -> time_literal inner
  | _ -> None

let terminal_accept (validator : Core.validator) =
  match List.rev validator.body with
  | { Core.node = Core.Accept; span; _ } :: _ -> Ok span
  | _ -> Error "validator must terminate with ACCEPT"

let require_intrinsic (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> (
      match expression.Core.node with
      | Core.Transaction_signed_by { signer } -> Ok (`Signer_key signer)
      (* SIGNER_PRESENT(TxSigners, "56-hex") is the literal-capable spelling
         of the same ctx-membership check: the grammar admits a quoted
         PaymentKeyHash only here, so the teaching route accepts this form
         (and F1 lowers it identically). The checked list MAX owns the
         live signatory walk bound. *)
      | Core.Signer_present { signers; signer } ->
          Ok (`Signer_present (signers, signer))
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Ok (`Validity deadline)
      (* VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000): integer deadline
         literals type only in this two-argument spelling. *)
      | Core.Validity_starts_at_or_after { deadline; _ } ->
          Ok (`Validity deadline)
      | _ -> Error "unsupported REQUIRE for teaching residual compile")
  | _ -> Error "expected REQUIRE before ACCEPT"

(** Checked [LIST OF PaymentKeyHash MAX N] bound for teaching SIGNER_PRESENT. *)
let checked_signer_list_max (expression : Core.expr) =
  match expression.Core.typ with
  | Core.List (_, Core.PaymentKeyHash, max_size)
    when Z.fits_int max_size && Z.sign max_size >= 0 ->
      Some (Z.to_int max_size)
  | _ -> None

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
let catalog_policy_flags = function
  | "claim" -> " --beneficiary-hex <56-hex> --deadline <n> --minimum <n>"
  | "cancel" -> " --custodian-hex <56-hex>"
  | "authorize" ->
      " --signer-a-hex <56-hex> --signer-b-hex <56-hex> --signer-c-hex <56-hex>"
  | "vesting" -> " --beneficiary-hex <56-hex> --deadline <n>"
  | _ -> ""

let is_catalog_validator name =
  match String.lowercase_ascii name with
  | "claim" | "cancel" | "authorize" | "vesting" -> true
  | _ -> false

(** Lane 50 (r2 R2): the named overlay's envelope check, run against the
    checked contract before any hint is emitted. A lone [Cancel] never
    satisfies the FC05 Claim-then-Cancel envelope, and a lone validator
    named [Vesting] never satisfies the FC01 exactly-Claim envelope — so
    those shapes keep the old body refusal instead of a command that fails
    fast on its own envelope. Reuses the A4G (FC05), A4H (FC01) and FC03
    envelope predicates; parameters and bodies are the contract route's own
    located errors, not the hint's business. *)
let overlay_envelope_admits ~contract_name validator_name
    (contract : Core.contract) =
  let frozen_factory =
    String.equal (String.lowercase_ascii contract_name) "familyvaultclaim"
  in
  match String.lowercase_ascii validator_name with
  | "claim" when frozen_factory ->
      Result.is_ok (Basic_fc05_residual.check_canonical_envelope contract)
  | "claim" ->
      Result.is_ok (Basic_fc01_residual.exact_envelope contract)
  | "cancel" ->
      Result.is_ok (Basic_fc05_residual.check_canonical_envelope contract)
  | "authorize" ->
      Result.is_ok (Basic_fc03_residual.exact_validator contract)
  | "vesting" ->
      (* The [--validator Vesting] overlay is the FC01 envelope, which admits
         exactly one validator named Claim: a lone validator literally named
         Vesting can never satisfy it. *)
      Result.is_ok (Basic_fc01_residual.exact_envelope contract)
  | _ -> false

let contract_command ~filename ~contract_name ~single validator_name =
  let key = String.lowercase_ascii validator_name in
  let single_claim_vesting =
    single && String.equal key "claim"
    && not
         (String.equal (String.lowercase_ascii contract_name)
            "familyvaultclaim")
  in
  let selector, flags =
    if single_claim_vesting then ("Vesting", catalog_policy_flags "vesting")
    else (validator_name, catalog_policy_flags key)
  in
  if String.equal flags "" && not single_claim_vesting then None
  else
    Some
      (Printf.sprintf "adabasic contract compile --validator %s %s -o %s%s"
         selector (Filename.quote filename)
         (Filename.quote (selector ^ ".uplc"))
         flags)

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

(** Lane 50 (r4 N1): the multi-validator hint gate. It mirrors what
    [contract compile --validator <name>] would do on this file: Claim
    and Cancel route through the FC05 overlay (the contract route
    checks ABAS-A4G-FC05-ENVELOPE there, as the mixed Claim/Open
    fixture demonstrates), so a Claim outside the FC05 Claim-then-
    Cancel envelope gets no command. Authorize/Vesting keep their
    single-validator overlays (never admitted in a multi file). *)
let multi_envelope_admits contract name =
  match String.lowercase_ascii name with
  | "claim" | "cancel" ->
      Result.is_ok (Basic_fc05_residual.check_canonical_envelope contract)
  | "authorize" ->
      Result.is_ok (Basic_fc03_residual.exact_validator contract)
  | "vesting" ->
      Result.is_ok (Basic_fc01_residual.exact_envelope contract)
  | _ -> false

let multi_validator_outcome ~filename ~span ~contract_name contract names =
  let commands =
    List.map
      (fun name ->
        let command =
          if multi_envelope_admits contract name then
            contract_command ~filename ~contract_name ~single:false name
          else None
        in
        (name, command))
      names
  in
  let notes = List.filter_map snd commands in
  let routed, unrouted =
    List.partition (fun (_, command) -> command <> None) commands
  in
  let routed = List.map fst routed in
  let unrouted = List.map fst unrouted in
  let message =
    match routed, unrouted with
    | _, [] ->
        Printf.sprintf
          "plain `compile` compiles one validator; contract `%s` declares \
           %d validators (%s): compile one with the contract route"
          contract_name (List.length names) (String.concat ", " names)
    | [], _ ->
        (* Lane 50 (r2 R2): the contract route re-enters this shape check,
           so naming it for non-catalog validators points at a route that
           does not exist for this file. Say so honestly. This outcome is
           reached from both the plain route and [contract compile
           --validator <name>], so both stay honest. *)
        Printf.sprintf
          "plain `compile` compiles one validator; contract `%s` declares \
           %d validators (%s): there is no contract route for these \
           validators"
          contract_name (List.length names) (String.concat ", " names)
    | _, _ ->
        Printf.sprintf
          "plain `compile` compiles one validator; contract `%s` declares \
           %d validators (%s): compile %s with the contract route; there \
           is no contract route for %s"
          contract_name (List.length names) (String.concat ", " names)
          (String.concat ", " routed) (String.concat ", " unrouted)
  in
  contract_route_outcome ~span ~message ~notes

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

let compile_from_fragment_with_purpose ?requested_optimization ~output_file ~filename ~source ~version
    ~residual_mode ~program_name ~purpose fragment =
  let span =
    { Syntax.start = { filename; line = 1; column = 1 };
      stop = { filename; line = 1; column = 1 } }
  in
  let* explicit =
    fragment_result span (Fragment.to_source_map_locs ~output_file fragment)
  in
  let program =
    Builder.program ~name:program_name ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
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
let compile_parameterized_fragment ?requested_optimization ~output_file ~filename ~source ~version
    ~program_name ~parameter_vars ~parameter_bindings ~operands fragment =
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
  let program =
    Builder.program ~name:program_name ~params:(parameter_vars @ [ "ctx" ])
      ~body:(Fragment.term fragment) ()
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
       input)

let same_binding (left : Core.binding) (right : Core.binding) =
  left.kind = right.kind && left.typ = right.typ
  && String.equal left.declared_name right.declared_name
  && left.span = right.span

let rec names_binding (expression : Core.expr) (binding : Core.binding) =
  match expression.node with
  | Core.Name actual -> same_binding actual binding
  | Core.Parenthesized inner -> names_binding inner binding
  | _ -> false

let is_parameter typ (binding : Core.binding) =
  binding.kind = Core.Parameter && binding.typ = typ

let is_lovelace_projection (expression : Core.expr)
    (output : Core.binding) =
  match expression.node with
  | Core.Field_projection (receiver, field) ->
      String.equal (String.lowercase_ascii field.field_name) "lovelace"
      && field.typ = Core.Lovelace && names_binding receiver output
  | _ -> false

type parameterized_structural_plan =
  | Parameterized_claim of {
      beneficiary_var : string;
      deadline_var : string;
      minimum_var : string;
      max_outputs : Z.t option;
      loop_span : Syntax.span;
      projection_span : Syntax.span;
      filter_span : Syntax.span;
      sum_span : Syntax.span;
      threshold_span : Syntax.span;
      overflow_span : Syntax.span;
      signer_span : Syntax.span;
      validity_span : Syntax.span;
      accept_span : Syntax.span;
    }
  | Parameterized_cancel of {
      custodian_var : string;
      signer_span : Syntax.span;
      accept_span : Syntax.span;
    }
  | Parameterized_refund of {
      seller_var : string;
      deadline_var : string;
      validity_span : Syntax.span;
      signer_span : Syntax.span;
      accept_span : Syntax.span;
    }

let parameter_var index = Printf.sprintf "adabasic_parameter_%d" index

(** Recognize source semantics from checked bindings and statement structure.
    Contract names, validator names, paths, and source bytes are deliberately
    absent from this decision. *)
let parameterized_structural_plan (validator : Core.validator) =
  match validator.parameters, validator.body with
  | [ beneficiary; deadline; minimum ],
    [ { Core.node = Core.Declare paid; _ };
      { Core.node = Core.Reduce_transaction_outputs reduction; _ };
      { Core.node = Core.Require signer; _ };
      { Core.node = Core.Require validity; _ };
      { Core.node = Core.Require threshold; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash beneficiary
         && is_parameter Core.PosixTime deadline
         && is_parameter Core.Lovelace minimum
         && paid.kind = Core.Dim && paid.typ = Core.Lovelace
         && same_binding paid reduction.accumulator
         && is_lovelace_projection reduction.contribution reduction.output
         && (match reduction.max_outputs with
             | None -> true
             | Some bound -> Z.sign bound >= 0) -> (
      match
        reduction.predicate.node, signer.node, validity.node, threshold.node
      with
      | Core.Output_paid_to { output; beneficiary = paid_beneficiary },
        Core.Transaction_signed_by { signer = actual_signer },
        Core.Transaction_validity_starts_at_or_after
          { deadline = actual_deadline },
        Core.Binary (Core.Greater_equal, actual_paid, actual_minimum)
        when names_binding output reduction.output
             && names_binding paid_beneficiary beneficiary
             && names_binding actual_signer beneficiary
             && names_binding actual_deadline deadline
             && names_binding actual_paid paid
             && names_binding actual_minimum minimum ->
          Some
            (Parameterized_claim
               {
                 beneficiary_var = parameter_var 0;
                 deadline_var = parameter_var 1;
                 minimum_var = parameter_var 2;
                 max_outputs = reduction.max_outputs;
                 loop_span = reduction.loop_span;
                 projection_span = reduction.contribution.span;
                 filter_span = paid_beneficiary.span;
                 sum_span = reduction.sum_span;
                 threshold_span = actual_minimum.span;
                 overflow_span = reduction.bound_span;
                 signer_span = actual_signer.span;
                 validity_span = actual_deadline.span;
                 accept_span;
               })
      | _ -> None)
  | [ custodian ],
    [ { Core.node = Core.Require signer; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash custodian -> (
      match signer.node with
      | Core.Transaction_signed_by { signer = actual }
        when names_binding actual custodian ->
          Some
            (Parameterized_cancel
               { custodian_var = parameter_var 0; signer_span = actual.span; accept_span })
      | _ -> None)
  | [ seller; deadline ],
    [ { Core.node = Core.Require validity; _ };
      { Core.node = Core.Require signer; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash seller
         && is_parameter Core.PosixTime deadline -> (
      match validity.node, signer.node with
      | Core.Transaction_validity_starts_at_or_after
          { deadline = actual_deadline },
        Core.Transaction_signed_by { signer = actual_signer }
        when names_binding actual_deadline deadline
             && names_binding actual_signer seller ->
          Some
            (Parameterized_refund
               {
                 seller_var = parameter_var 0;
                 deadline_var = parameter_var 1;
                 validity_span = actual_deadline.span;
                 signer_span = actual_signer.span;
                 accept_span;
               })
      | _ -> None)
  | _ -> None

let compile_parameterized_structural ?requested_optimization ~output_file ~filename ~source
    (contract : Core.contract) (validator : Core.validator) plan =
  let operands = ref [] in
  let use role binding span =
    let operand = Runtime.Cps_spans.operand ~role ~binding ~span in
    operands := operand :: !operands;
    operand.use_name
  in
  let result =
    match plan with
    | Parameterized_cancel { custodian_var; signer_span; accept_span } ->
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
            (Fragment.with_decoded_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Cancel: script purpose mismatch"
               ~body:(fun context ->
                 Enrolled.signer_present_bound_in_context ~bounds:Enrolled.bounds
                   ~overflow_site:
                     (fragment_site "signer-overflow" signer_span)
                   ~overflow_reject:
                     "AdaBasic parameterized Cancel signatory list exceeds approved MAX 8"
                   ~context
                   ~pkh_var:(use "cancel_signer" custodian_var signer_span)
                   ~site:(fragment_site "signer" signer_span)
                   ~reject:"AdaBasic parameterized Cancel signer REQUIRE failed"
                   ~success ()))
        in
        compile_parameterized_fragment ?requested_optimization ~output_file ~filename ~source
          ~version:"adabasic-parameterized-cancel"
          ~program_name:(contract.name ^ "-parameterized-cancel")
          ~parameter_vars:[ custodian_var ] ~parameter_bindings:validator.parameters ~operands:!operands fragment
        |> Result.map_error Syntax.error_to_string
    | Parameterized_refund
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
            (Fragment.with_decoded_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Refund: script purpose mismatch"
               ~body:(fun context ->
                 let* signed =
                   Enrolled.signer_present_bound_in_context ~bounds:Enrolled.bounds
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
                 Fragment.validity_starts_at_or_after_bound_in_context ~context
                   ~deadline_var:(use "deadline" deadline_var validity_span)
                   ~site:(fragment_site "validity" validity_span)
                   ~reject:
                     "AdaBasic parameterized Refund validity REQUIRE failed"
                   ~success:signed))
        in
        compile_parameterized_fragment ?requested_optimization ~output_file ~filename ~source
          ~version:"adabasic-parameterized-refund"
          ~program_name:(contract.name ^ "-parameterized-refund")
          ~parameter_vars:[ seller_var; deadline_var ] ~parameter_bindings:validator.parameters ~operands:!operands fragment
        |> Result.map_error Syntax.error_to_string
    | Parameterized_claim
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
            (Fragment.with_decoded_context
               ~purpose:Fragment.Guard_spending ~scope ~context_var:"ctx"
               ~decoder_use_site:(fragment_site "purpose" validator.span)
               ~stable_projection_site:None
               ~reject:"AdaBasic parameterized Claim: script purpose mismatch"
               ~body:(fun context ->
                 let* paid =
                   Fragment.bounded_value_paid_to_at_least_bound_in_context
                     ~context
                     ~beneficiary_var:(use "paid_beneficiary" beneficiary_var filter_span)
                     ~minimum_var:(use "paid_minimum" minimum_var threshold_span)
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
                   Fragment.validity_starts_at_or_after_bound_in_context ~context
                     ~deadline_var:(use "deadline" deadline_var validity_span)
                     ~site:(fragment_site "validity" validity_span)
                     ~reject:
                       "AdaBasic parameterized Claim validity REQUIRE failed"
                     ~success:paid
                 in
                 Enrolled.signer_present_bound_in_context ~bounds:Enrolled.bounds
                   ~overflow_site:
                     (fragment_site "signer-overflow" signer_span)
                   ~overflow_reject:
                     "AdaBasic parameterized Claim signatory list exceeds approved MAX 8"
                   ~context
                   ~pkh_var:(use "claim_signer" beneficiary_var signer_span)
                   ~site:(fragment_site "signer" signer_span)
                   ~reject:"AdaBasic parameterized Claim signer REQUIRE failed"
                   ~success:valid ()))
        in
        compile_parameterized_fragment ?requested_optimization ~output_file ~filename ~source
          ~version:"adabasic-parameterized-claim"
          ~program_name:(contract.name ^ "-parameterized-claim")
          ~parameter_vars:[ beneficiary_var; deadline_var; minimum_var ]
          ~parameter_bindings:validator.parameters ~operands:!operands fragment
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

let rec is_arith_expression (expression : Core.expr) =
  match (strip_parens expression).node with
  | Core.Int _ | Core.Name _ -> true
  | Core.Unary ((Core.Negate | Core.Positive), inner) ->
      is_arith_expression inner
  | Core.Binary
      ((Multiply | Divide | Mod | Add | Subtract), left, right) ->
      is_arith_expression left && is_arith_expression right
  | _ -> false

let is_arith_comparison operator =
  match operator with
  | Core.Less | Core.Less_equal | Core.Greater | Core.Greater_equal
  | Core.Equal | Core.Not_equal ->
      true
  | Multiply | Divide | Mod | Add | Subtract | And | Or ->
      false

(* Recognize the lane-M-A parameterized arithmetic shape: parameters all
   Integer (at least one), body = AT LEAST ONE COMPUTE bind plus comparison
   REQUIRE legs in any order, terminal ACCEPT, no CONTEXT. Anything else is
   [None] and falls through to the existing routes unchanged. The >=1-bind
   requirement is the additive-only guard: a zero-bind walk would also
   capture pre-existing programs that use no new form — an accept-only body
   would lose the legacy route's purpose guard, and a comparison-only body
   would stop being the ABAS-E2401 it always was. Round-2 review N1: the
   bind kind required here is [Compute] — set only by the COMPUTE
   elaboration arm — NOT the generic [Let], which a legacy [LET x = expr]
   statement also elaborates to (a pure-LET arithmetic body must keep its
   ABAS-E2401, pinned by the P3 test). *)
let parameterized_arithmetic_plan (validator : Core.validator) :
    Core.binding list option =
  match validator.parameters with
  | [] -> None
  | parameters when List.for_all (is_parameter Core.Integer) parameters -> (
      let rec walk saw_compute = function
        | [] -> false
        | [ { Core.node = Core.Accept; _ } ] -> saw_compute
        | { Core.node = Core.Bind (binding, value); _ } :: rest
          when binding.Core.kind = Core.Compute
               && binding.Core.typ = Core.Integer
               && is_arith_expression value ->
            walk true rest
        | { Core.node = Core.Require { Core.node = Core.Binary (op, l, r); _ }; _ }
          :: rest
          when is_arith_comparison op
               && is_arith_expression l
               && is_arith_expression r ->
            walk saw_compute rest
        | _ -> false
      in
      if walk false validator.body then Some parameters else None)
  | _ -> None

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
    (contract : Core.contract) (validator : Core.validator)
    (parameters : Core.binding list) : Compile.compile_outcome =
  let e2401 () = e2401_outcome ~span:validator.span in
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
    let program =
      Builder.program ~name:contract.name
        ~params:(parameter_vars @ [ "ctx" ]) ~body ()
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
    Compile.compile_from_cps ?requested_optimization
      (backend_config ~version:"adabasic-parameterized-arithmetic"
         ~residual_mode:Artifacts.Residual)
      input
  with
  | Invalid_argument _ -> e2401 ()

(** Structural non-CONTEXT lowerer: [ACCEPT] (Spending-gated), or one
    signer/validity REQUIRE then ACCEPT. Unsupported shapes are ABAS-E2401.
    Non-Spending declarations are ABAS-E2402 at the validator span. Out-of-range
    PosixTime literals are ABAS-E2403 at the literal span ([Z.fits_int] before
    the sole [Z.to_int]). Supported route purpose remains Spending.
    Lane M-A adds the parameterized arithmetic plan ahead of the legacy
    structural shapes. *)
let compile_structural_validator ?requested_optimization ~output_file ~filename source
    (contract : Core.contract) (validator : Core.validator) =
  let unsupported_at (statements : Core.statement list) =
    match statements with
    | stmt :: _ -> e2401_outcome ~span:stmt.span
    | [] -> e2401_outcome ~span:validator.span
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
          compile_parameterized_structural ?requested_optimization ~output_file ~filename ~source
            contract validator plan
      | None -> (
        match parameterized_arithmetic_plan validator with
        | Some parameters ->
            compile_parameterized_arithmetic ?requested_optimization ~output_file ~filename ~source
              contract validator parameters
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
                (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending
                   ~scope ~context_var:"ctx"
                   ~decoder_use_site:(fragment_site "purpose" validator.span)
                   ~stable_projection_site:None
                   ~reject:"AdaBasic accept: script purpose mismatch"
                   ~body:(fun _ -> Ok success))
            in
            compile_from_fragment_with_purpose ?requested_optimization ~output_file ~filename ~source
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
                        (Fragment.with_decoded_context
                           ~purpose:Fragment.Guard_spending ~scope
                           ~context_var:"ctx"
                           ~decoder_use_site:
                             (fragment_site "purpose" validator.span)
                           ~stable_projection_site:None
                           ~reject:"AdaBasic shared signer: script purpose mismatch"
                           ~body:(fun context ->
                             Fragment.signer_present_in_context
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
                    compile_from_fragment_with_purpose ?requested_optimization ~output_file ~filename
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
                    let* fragment =
                      fragment_result_string require.span
                        (Enrolled.signer_present ~bounds:Enrolled.bounds ~scope ~context_var:"ctx" ~pkh
                           ~overflow_site:(fragment_site "signer-overflow" require.span)
                           ~overflow_reject:"AdaBasic signatory overflow"
                           ~site:(fragment_site "signer" require.span)
                           ~reject:"AdaBasic shared signer REQUIRE failed"
                           ~success)
                    in
                    compile_from_fragment_with_purpose ?requested_optimization ~output_file ~filename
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
                    let* fragment =
                      fragment_result_string require.span
                        (Fragment.validity_starts_at_or_after ~scope
                           ~context_var:"ctx" ~deadline:(Z.to_int bound)
                           ~site:(fragment_site "validity" require.span)
                           ~reject:"AdaBasic shared valid-from REQUIRE failed"
                           ~success)
                    in
                    compile_from_fragment_with_purpose ?requested_optimization ~output_file ~filename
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

let check_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> Basic_check.check_with_filename ~filename program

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

let explain_source ~filename source = Basic_core_explain.explain_source ~filename source

(** Compile routes recognize structural validator bodies. Checked immutable
    literals stay as [Bind] nodes for explain and host evaluation, but those
    nodes must not hide the structure from a residual route. This pass is
    private to compilation: it substitutes only an exact checked binding
    identity and never performs a case-folded name lookup. *)
let normalize_compile_constants (contract : Core.contract) =
  let rec literal (expression : Core.expr) =
    match expression.node with
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _ -> true
    | Core.Parenthesized inner -> literal inner
    | Core.Name _ | Core.Signer_present _
    | Core.Validity_starts_at_or_after _ | Core.Output_paid_to _
    | Core.Transaction_signed_by _
    | Core.Transaction_redeemer_message _
    | Core.Transaction_authority_spent _
    | Core.Transaction_mints_exactly_one
    | Core.Transaction_validity_starts_at_or_after _
    | Core.Transaction_validity_starts_after _
    | Core.Context_validity_end | Core.Context_signers
    | Core.Context_validity_start | Core.Redeemer_constr_tag
    | Core.Validity_ends_at_or_before _
    | Core.Validity_ends_before _
    | Core.Value_paid_to_at_least _ | Core.Sha2_256_equals _
    | Core.Outputs_pay_asset_at_least _ | Core.Inputs_pay_asset_at_least _
    | Core.Mints_asset_at_least _ | Core.Mints_asset_exactly _
    | Core.Output_paid_any_asset _
    | Core.Continuation_datum_int_at_least _
    | Core.Continuation_datum_bytes_equal _
    | Core.Own_script_credential_eq _
    | Core.Outputs_pay_asset_at_least_own_script _
    | Core.Output_paid_any_asset_own_script _
    | Core.Reward_credential_eq _ | Core.Reward_pays_to_key _
    | Core.Reward_withdrawn_present | Core.Reward_withdrawn_at_least _
    | Core.Mints_own_asset_at_least _ | Core.Mints_own_asset_present _
    | Core.Mints_own_assets_exactly _
    | Core.Cert_at_index _ | Core.Cert_credential_is _
    | Core.Voter_is_committee | Core.Voter_is_drep
    | Core.Voter_is_stake_pool | Core.Voter_credential_is _
    | Core.Proposal_deposit_at_least _ | Core.Proposal_action_is _
    | Core.Transaction_outputs _ | Core.Call _ | Core.Field_projection _
    | Core.Unary _ | Core.Binary _ -> false
  in
  let find_constant
      (constants : (Core.binding * Core.expr) list)
      (binding : Core.binding) =
    List.find_map
      (fun (candidate, value) ->
        if same_binding candidate binding then Some value else None)
      constants
  in
  let rec expression constants (source : Core.expr) =
    let node =
      match source.node with
      | Core.Name binding -> (
          match find_constant constants binding with
          | Some value -> value.Core.node
          | None -> source.node)
      | Core.Signer_present { signers; signer } ->
          Core.Signer_present
            { signers = expression constants signers;
              signer = expression constants signer }
      | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
          Core.Validity_starts_at_or_after
            { validity_lower = expression constants validity_lower;
              deadline = expression constants deadline }
      | Core.Output_paid_to { output; beneficiary } ->
          Core.Output_paid_to
            { output = expression constants output;
              beneficiary = expression constants beneficiary }
      | Core.Transaction_signed_by { signer } ->
          Core.Transaction_signed_by { signer = expression constants signer }
      | Core.Transaction_redeemer_message { message } ->
          Core.Transaction_redeemer_message
            { message = expression constants message }
      | Core.Transaction_authority_spent { tx_id; index } ->
          Core.Transaction_authority_spent
            { tx_id = expression constants tx_id;
              index = expression constants index }
      | Core.Transaction_mints_exactly_one ->
          Core.Transaction_mints_exactly_one
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Core.Transaction_validity_starts_at_or_after
            { deadline = expression constants deadline }
      | Core.Transaction_validity_starts_after { deadline } ->
          Core.Transaction_validity_starts_after
            { deadline = expression constants deadline }
      (* Gap-closure 2026-10-03 lane T-A: a fence bound may name a checked
         CONST; the projection is a leaf. *)
      | Core.Validity_ends_at_or_before { bound } ->
          Core.Validity_ends_at_or_before
            { bound = expression constants bound }
      | Core.Validity_ends_before { bound } ->
          Core.Validity_ends_before { bound = expression constants bound }
      | Core.Context_validity_end -> Core.Context_validity_end
      | Core.Context_signers -> Core.Context_signers
      | Core.Context_validity_start -> Core.Context_validity_start
      | Core.Redeemer_constr_tag -> Core.Redeemer_constr_tag
      | Core.Value_paid_to_at_least { beneficiary; minimum } ->
          Core.Value_paid_to_at_least
            { beneficiary = expression constants beneficiary;
              minimum = expression constants minimum }
      | Core.Sha2_256_equals { preimage; digest } ->
          Core.Sha2_256_equals
            { preimage = expression constants preimage;
              digest = expression constants digest }
      | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
          Core.Outputs_pay_asset_at_least
            { beneficiary = expression constants beneficiary;
              policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Inputs_pay_asset_at_least { policy; name; bound } ->
          Core.Inputs_pay_asset_at_least
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_asset_at_least { policy; name; bound } ->
          Core.Mints_asset_at_least
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_asset_exactly { policy; name; quantity } ->
          Core.Mints_asset_exactly
            { policy = expression constants policy;
              name = expression constants name;
              quantity = expression constants quantity }
      | Core.Output_paid_any_asset { beneficiary; policy; name } ->
          Core.Output_paid_any_asset
            { beneficiary = expression constants beneficiary;
              policy = expression constants policy;
              name = expression constants name }
      | Core.Continuation_datum_int_at_least { party; tag; arity; field; bound }
        ->
          Core.Continuation_datum_int_at_least
            { party = expression constants party; tag; arity; field;
              bound = expression constants bound }
      | Core.Continuation_datum_bytes_equal { party; tag; arity; field; own }
        ->
          Core.Continuation_datum_bytes_equal
            { party = expression constants party; tag; arity; field;
              own = expression constants own }
      | Core.Own_script_credential_eq { credential } ->
          Core.Own_script_credential_eq
            { credential = expression constants credential }
      | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
          Core.Outputs_pay_asset_at_least_own_script
            { policy = expression constants policy;
              name = expression constants name;
              bound = expression constants bound }
      | Core.Output_paid_any_asset_own_script { policy; name } ->
          Core.Output_paid_any_asset_own_script
            { policy = expression constants policy;
              name = expression constants name }
      | Core.Reward_credential_eq { credential } ->
          Core.Reward_credential_eq
            { credential = expression constants credential }
      | Core.Reward_pays_to_key { key } ->
          Core.Reward_pays_to_key { key = expression constants key }
      | Core.Reward_withdrawn_present -> Core.Reward_withdrawn_present
      | Core.Reward_withdrawn_at_least { bound } ->
          Core.Reward_withdrawn_at_least
            { bound = expression constants bound }
      | Core.Mints_own_asset_at_least { name; bound } ->
          Core.Mints_own_asset_at_least
            { name = expression constants name;
              bound = expression constants bound }
      | Core.Mints_own_asset_present { name } ->
          Core.Mints_own_asset_present
            { name = expression constants name }
      | Core.Mints_own_assets_exactly { count } ->
          Core.Mints_own_assets_exactly
            { count = expression constants count }
      | Core.Cert_at_index { index } ->
          Core.Cert_at_index { index = expression constants index }
      | Core.Cert_credential_is { credential } ->
          Core.Cert_credential_is
            { credential = expression constants credential }
      | Core.Voter_is_committee -> Core.Voter_is_committee
      | Core.Voter_is_drep -> Core.Voter_is_drep
      | Core.Voter_is_stake_pool -> Core.Voter_is_stake_pool
      | Core.Voter_credential_is { credential } ->
          Core.Voter_credential_is
            { credential = expression constants credential }
      | Core.Proposal_deposit_at_least { bound } ->
          Core.Proposal_deposit_at_least
            { bound = expression constants bound }
      | Core.Proposal_action_is { kind } ->
          Core.Proposal_action_is { kind }
      | Core.Call (signature, arguments) ->
          Core.Call (signature, List.map (expression constants) arguments)
      | Core.Field_projection (receiver, field) ->
          Core.Field_projection (expression constants receiver, field)
      | Core.Parenthesized inner ->
          Core.Parenthesized (expression constants inner)
      | Core.Unary (operator, inner) ->
          Core.Unary (operator, expression constants inner)
      | Core.Binary (operator, left, right) ->
          Core.Binary
            ( operator,
              expression constants left,
              expression constants right )
      | Core.Int _ | Core.Bool _ | Core.Bytes_literal _
      | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
      | Core.Transaction_outputs _ -> source.node
    in
    match source.node, node with
    | Core.Name binding, _ -> (
        match find_constant constants binding with
        | Some value -> value
        | None -> { source with node })
    | _ -> { source with node }
  in
  let rec statement_list constants statements =
    match statements with
    | [] -> ([], constants)
    | (source : Core.statement) :: rest ->
        let keep node constants =
          let tail, constants = statement_list constants rest in
          ({ source with node } :: tail, constants)
        in
        (match source.node with
         | Core.Bind (binding, value) ->
             let value = expression constants value in
             if binding.kind = Core.Const && literal value then
               statement_list ((binding, value) :: constants) rest
             else keep (Core.Bind (binding, value)) constants
         | Core.Assign (binding, value) ->
             keep (Core.Assign (binding, expression constants value)) constants
         | Core.If (test, then_body, else_body) ->
             let then_body, _ = statement_list constants then_body in
             let else_body, _ = statement_list constants else_body in
             keep
               (Core.If
                  (expression constants test, then_body, else_body))
               constants
         | Core.Select (scrutinee, cases, default_body) ->
             let cases =
               List.map
                 (fun (case : Core.case) ->
                   let body, _ = statement_list constants case.body in
                   { case with
                     pattern = expression constants case.pattern;
                     body })
                 cases
             in
             let default_body =
               Option.map
                 (fun body -> fst (statement_list constants body))
                 default_body
             in
             keep
               (Core.Select
                  (expression constants scrutinee, cases, default_body))
               constants
         | Core.For_each (binding, iterable, body) ->
             let body, _ = statement_list constants body in
             keep
               (Core.For_each
                  (binding, expression constants iterable, body))
               constants
         | Core.Reduce_transaction_outputs reduction ->
             keep
               (Core.Reduce_transaction_outputs
                  { reduction with
                    predicate = expression constants reduction.predicate;
                    contribution =
                      expression constants reduction.contribution })
               constants
         | Core.Require condition ->
             keep (Core.Require (expression constants condition)) constants
         | Core.With_as (path, typ, body) ->
             let body, _ = statement_list constants body in
             keep
               (Core.With_as (expression constants path, typ, body))
               constants
         | Core.Match_as (path, arms, default_body) ->
             let arms =
               List.map
                 (fun (arm : Core.match_arm) ->
                   let body, _ = statement_list constants arm.body in
                   { arm with body })
                 arms
             in
             let default_body, _ = statement_list constants default_body in
             keep
               (Core.Match_as
                  (expression constants path, arms, default_body))
               constants
         | Core.Declare _ | Core.Accept | Core.Reject _ ->
             keep source.node constants)
  in
  let validators =
    List.map
      (fun (validator : Core.validator) ->
        let body, _ = statement_list [] validator.body in
        { validator with body })
      contract.validators
  in
  { contract with validators }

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
  (* A class that is off is implemented on the general route only. Another
     route that would have compiled refuses, naming itself. With every class
     on, [keep] returns the route's own outcome. *)
  let keep ~route ~span outcome =
    if not (Cabol_common.Check_policy.any_off policy) then outcome
    else
      match Cabol_common.Check_policy.refusal ~route policy with
      | Some message ->
          lowering_error_outcome ~span ~inner:"ABAS-CHECK-ROUTE" ~message
      | None -> outcome
  in
  let contract = normalize_compile_constants contract in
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
          (List.map (fun (validator : Core.validator) -> validator.Core.name)
             validators)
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
            keep ~route:"pure" ~span:validator.span outcome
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
          Basic_core_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source contract
            validator
        with
        | Basic_core_residual.Compiled outcome ->
            keep ~route:"core" ~span:validator.span outcome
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
          Basic_rewarding_residual.try_compile_with ?requested_optimization ~output_file ~filename ~source
            contract validator
        with
        | Basic_rewarding_residual.Compiled outcome ->
            keep ~route:"rewarding" ~span:validator.span outcome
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
                      Ctx.compile_source_for_output_with ?requested_optimization ~output_file ~filename
                        ~source contract
                    with
                    | Ok outcome ->
                        keep ~route:"context" ~span:validator.span outcome
                    | Error error -> context_lowering_outcome error))
            | None ->
                if Cabol_common.Check_policy.any_off policy then
                  keep ~route:"structural" ~span:validator.span
                    (e2402_outcome ~span:validator.span)
                else
                  compile_structural_validator ?requested_optimization
                    ~output_file ~filename source contract validator))))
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
      (* FAM-1 (lane 89): the narrowing surface is retired. The classifier
         still recognizes it so the user gets a located retirement
         diagnostic naming the forward surface; no artifact is produced on
         any route, under any policy. *)
      narrowing_retire_outcome ~filename source
  | Canonical -> (
      match Syntax_parser.parse ~filename source with
      | Error error when missing_validator_parse_error error ->
          e2401_outcome ~span:error.span
      | Error error ->
          exact_error_outcome ~origin:Cabol_backend.Diagnostic.Parser error
      | Ok program -> (
          match Basic_check.check_with_filename ~filename program with
          | Error error ->
              exact_error_outcome ~origin:Cabol_backend.Diagnostic.Typing error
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
  | Narrowing ->
      Error (String.trim (narrowing_retire_message ~command:"eval"))
  | Canonical -> (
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
  | Narrowing ->
      (* M29: the message is unprefixed (the CLI adds "adabasic cost: "
         once) and the failing outcome is kept so the located retirement
         diagnostic reaches the user instead of being discarded. *)
      Error
        ( narrowing_retired_bare,
          Some (narrowing_retire_outcome ~command:"cost" ~filename source) )
  | Canonical -> (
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

