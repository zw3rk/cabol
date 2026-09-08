(** Domain-local context for the installed public compile profile.

    The public API stays unchanged while the owning route passes its one
    checked program and exact artifact identity through legacy module entry
    points. Domain-local storage keeps concurrent library calls isolated. *)

module Enrolled = Cabol_backend.Enrolled_sc_fragment

type context = {
  checked : Checked.program;
  output_file : string;
  optimization : Cabol_common.Optimization_level.t;
}

let key : context option Domain.DLS.key = Domain.DLS.new_key (fun () -> None)

let current () = Domain.DLS.get key

let with_compile ~checked ~output_file ~optimization f =
  let previous = current () in
  Domain.DLS.set key (Some { checked; output_file; optimization });
  Fun.protect ~finally:(fun () -> Domain.DLS.set key previous) f

type output_context = {
  source_file : string;
  source : string;
  output_file : string;
  optimization : Cabol_common.Optimization_level.t;
}

let output_key : output_context option Domain.DLS.key =
  Domain.DLS.new_key (fun () -> None)

let current_output () = Domain.DLS.get output_key

let with_output ~source_file ~source ~output_file ~optimization f =
  let previous = current_output () in
  Domain.DLS.set output_key
    (Some { source_file; source; output_file; optimization });
  Fun.protect ~finally:(fun () -> Domain.DLS.set output_key previous) f

(** Fragment tables retain declaration fallback and their public evidence
    inventory. Variable uses come from their CPS nodes: table order cannot
    describe uses after CPS lowering and UPLC optimization. *)
let node_source_map_locs (locs : Cabol_backend.Backend_input.source_map_locs) =
  { locs with use_locs = [] }

let map_variable_origin ~name ~origin (program : Cabol_cps.Cps_ast.program) =
  let open Cabol_cps.Cps_ast in
  let rec walk current = function
    | TLocated (loc, term) -> TLocated (loc, walk (Some loc) term)
    | TVar variable when variable = name ->
        (match origin current with
        | Some loc -> TLocated (loc, TVar variable)
        | None -> TVar variable)
    | (TVar _ | TValue _ | TError _) as term -> term
    | TLet (v, value, body) -> TLet (v, walk current value, walk current body)
    | TLetCont (k, ps, body, rest) ->
        TLetCont (k, ps, walk current body, walk current rest)
    | TApp (fn, args) -> TApp (walk current fn, List.map (walk current) args)
    | TContApp (k, args) -> TContApp (k, List.map (walk current) args)
    | TIf (c, yes, no) -> TIf (walk current c, walk current yes, walk current no)
    | TPrimApp (op, args, k) -> TPrimApp (op, List.map (walk current) args, k)
    | TSelect (body, field) -> TSelect (walk current body, field)
    | THalt term -> THalt (walk current term)
  in
  { program with body = walk None program.body }

(** Narrowing lowers several projections of Ctx. Their source owner is the
    script goal for datum/redeemer projections, or tx for ledger fields.
    Keep that distinction on each node, before optimization reorders uses. *)
let narrowing_origins ~context ~ctx ~ctx_line ~script_line ~tx_use_lines
    program locs =
  let lines = String.split_on_char '\n' context.source in
  let token_loc line =
    let text = List.nth lines (line - 1) in
    let ident = function
      | 'a'..'z' | 'A'..'Z' | '0'..'9' | '_' -> true | _ -> false
    in
    let rec find i =
      if i + String.length ctx > String.length text then
        invalid_arg "narrowing origin has no context token"
      else if String.sub text i (String.length ctx) = ctx
        && (i = 0 || not (ident text.[i-1]))
        && (i + String.length ctx = String.length text
            || not (ident text.[i + String.length ctx])) then i
      else find (i+1)
    in
    let column = find 0 in
    { Cabol_common.Ast.filename = context.source_file;
      line_start = line; line_end = line;
      col_start = column; col_end = column + String.length ctx }
  in
  let script = token_loc script_line in
  let tx = lines |> List.mapi (fun index text -> index + 1, text)
    |> List.find_map (fun (line, text) ->
      match String.index_opt text '(' with
      | Some i when String.trim (String.sub text 0 i) = "tx" ->
          Some (token_loc line)
      | _ -> None)
  in
  let origin = function
    | Some loc when List.mem loc.Cabol_common.Ast.line_start tx_use_lines ->
        Some (Option.value tx ~default:script)
    | _ -> Some script
  in
  let program = map_variable_origin ~name:ctx ~origin program in
  let locs = node_source_map_locs locs in
  program, { locs with loc_map = (ctx, token_loc ctx_line) ::
    List.remove_assoc ctx locs.loc_map }

(** Exact installed-profile lowering for the line-oriented production cells.
    This remains private so the compatibility Surface interface does not grow.
    The map is generated from the same fragment and exact pretty output; no
    provenance or generated-file field is rewritten after compilation. *)
type line_predicate =
  | Always_accept
  | Redeemer_message of string
  | Signed_by of string
  | Authority of string * int
  | Mints_one

let compile_cardano_program_public ~filename ~source ~output_file
    (program : (line_predicate * int) list) :
    Cabol_backend.Compile.compile_outcome option =
  let module Fragment = Cabol_backend.Residual_sc_fragment in
  let cardano = program in
  if List.length cardano <> List.length program then None
  else
    let loc line : Cabol_common.Ast.loc =
      { filename; line_start = line; line_end = line; col_start = 0; col_end = 0 }
    in
    let site name line : Fragment.site =
      { Fragment.stable_name = name; loc = loc line }
    in
    let failure ~line message =
      let primary =
        { Cabol_backend.Diagnostic.filename;
          line_start = line; line_end = line; col_start = 0; col_end = 0 }
      in
      { Cabol_backend.Compile.artifacts = None;
        diagnostics =
          [ Cabol_backend.Diagnostic.error ~code:"CLOG-SURFACE" ~message
              ~primary ~origin:Cabol_backend.Diagnostic.Lowering
              ~language_id:"cardalog" () ] }
    in
    let build =
      match cardano with
      | [ (Always_accept, line) ] ->
          Some
            (
          let ( let* ) = Result.bind in
          let* scope = Fragment.scope "cardalog-public-fc00" in
          let* success =
            Fragment.unit_success ~scope ~site:(site "fc00-accept" line)
          in
          let* fragment =
            Fragment.with_decoded_context ~purpose:Fragment.Guard_spending
              ~scope ~context_var:"ctx"
              ~decoder_use_site:(site "fc00-script-context" line)
              ~stable_projection_site:None
              ~reject:"malformed ScriptContext" ~body:(fun _context -> Ok success)
          in
          Ok
            ("CardaLog-public-FC00", Cabol_kernel.Script_context.Spending,
             fragment, line))
      | [ (Redeemer_message message, message_line);
          (Signed_by signer, signer_line) ] ->
          Some
            (
          let ( let* ) = Result.bind in
          let* signer_bytes =
            match
              Cabol_backend.Residual_line_dsl.normalize_source_keyhash
                ~line:signer_line signer
            with
            | Ok key -> Ok key
            | Error (msg, _) ->
                Error
                  { Fragment.code = "CLOG-E2013";
                    message = msg }
          in
          let* scope = Fragment.scope "cardalog-public-fc02" in
          let* success =
            Fragment.unit_success ~scope ~site:(site "fc02-accept" message_line)
          in
          let* signed =
            Enrolled.signer_present
              ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
              ~pkh:(Bytes.of_string signer_bytes)
              ~overflow_site:(site "fc02-signer" signer_line)
              ~overflow_reject:"CardaLog signatories exceed enrolled bound"
              ~site:(site "fc02-signer" signer_line)
              ~reject:"FC02 requires the owner signer" ~success
          in
          let* fragment =
            Fragment.redeemer_message_is ~scope ~context_var:"ctx"
              ~message:(Bytes.of_string message)
              ~site:(site "fc02-redeemer" message_line)
              ~reject:"FC02 redeemer message does not match" ~success:signed
          in
          Ok
            ("CardaLog-public-FC02", Cabol_kernel.Script_context.Spending,
             fragment, message_line))
      | [ (Authority (tx_id, index), authority_line);
          (Mints_one, mint_line) ] ->
          Some
            (
          let ( let* ) = Result.bind in
          let* scope = Fragment.scope "cardalog-public-fc04" in
          let* success =
            Fragment.unit_success ~scope ~site:(site "fc04-accept" mint_line)
          in
          let* minted =
            Enrolled.minting_exactly_one_token
              ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
              ~site:(site "fc04-mint-one" mint_line)
              ~reject:"FC04 must mint exactly one token" ~success
          in
          let* fragment =
            Enrolled.minting_authority_input_spent
              ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
              ~tx_id:(Bytes.of_string tx_id) ~index
              ~site:(site "fc04-authority" authority_line)
              ~reject:"FC04 authority reference is not spent exactly once"
              ~success:minted
          in
          Ok
            ("CardaLog-public-FC04", Cabol_kernel.Script_context.Minting,
             fragment, authority_line))
      | _ -> None
    in
    match build with
    | None -> None
    | Some (Error error) ->
        Some
          (failure ~line:1
             ("public CardaLog fragment failed: "
             ^ Fragment.error_code error ^ ": " ^ Fragment.error_message error))
    | Some (Ok (name, purpose, fragment, error_line)) -> (
        match Fragment.to_source_map_locs ~output_file fragment with
        | Error error ->
            Some
              (failure ~line:error_line
                 ("public CardaLog map failed: " ^ Fragment.error_code error
                ^ ": " ^ Fragment.error_message error))
        | Ok source_map_locs ->
            let cps =
              Cabol_backend.Cps_builder.program ~name ~params:[ "ctx" ]
                ~body:(Fragment.term fragment) ()
            in
            let base = Cabol_backend.Backend_config.default () in
            let config =
              { base with
                language_id = "cardalog";
                language_version = "0.0.0";
                compiler_version = "cardalog-public-profile";
                deterministic_seed = "cardalog-public-profile-v1";
                optimization = Cabol_common.Optimization_level.O0;
                emit_source_map = true;
                pretty = true;
                validate_semantics = false;
                residual_mode = Some Cabol_backend.Backend_artifacts.Residual }
            in
            let input : Cabol_backend.Backend_input.t =
              { program = cps;
                source_files = [ { path = filename; content = Some source } ];
                field_strategy = Cabol_backend.Backend_input.No_fields;
                language_id = "cardalog";
                language_version = "0.0.0";
                purpose = Some purpose;
                source_map_locs = Some (node_source_map_locs source_map_locs) }
            in
            Some (Cabol_backend.Compile.compile_from_cps config input))
