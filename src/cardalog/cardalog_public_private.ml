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

(** Lane 78r4: the effective check policy the product compile resolved
    (CLI merged with in-source directives), offered to dispatch entry
    points whose public signatures predate policy threading (FC05/FC06
    dispatch [try_compile_with] and the bounded-auth refusal sites).
    [Family_ports.with_policy] sets it before dispatch; unset means
    everything on (the historical strict behaviour). A plain save/restore
    cell like the lane-48 [Family_ports] one it replaces: the product
    route is single-shot, and the value is read synchronously within
    the dynamic scope. This module is private to the library (never
    installed), so the installed public interfaces keep their approved
    digests. *)
let offered_check_policy_cell : Cabol_common.Check_policy.t option ref =
  ref None

let with_offered_check_policy policy f =
  let previous = !offered_check_policy_cell in
  offered_check_policy_cell := Some policy;
  Fun.protect ~finally:(fun () -> offered_check_policy_cell := previous) f

let offered_check_policy () = !offered_check_policy_cell

let offered_check_policy_or_all_on () =
  match !offered_check_policy_cell with
  | Some policy -> policy
  | None -> Cabol_common.Check_policy.all_on

(** Keep the actual parsed argument at each narrowing root. The validated
    narrowing grammar permits one of each role; no variable-name lookup or
    source-line reconstruction is involved. These locations are consumed at
    fragment construction, before siblings are composed or optimized. *)
type narrowing_occurrences = {
  declaration : Cabol_common.Ast.loc option;
  script : Cabol_common.Ast.loc option;
  transaction : Cabol_common.Ast.loc option;
  redeemer : Cabol_common.Ast.loc option;
}

let narrowing_occurrences (syntax : Syntax.program) =
  let atom origins (atom : Syntax.atom Syntax.located) =
    match atom.node.arguments with
    | { node = Syntax.Variable _; span } :: _ ->
        let loc = Some {
          Cabol_common.Ast.filename = span.start_pos.filename;
          line_start = span.start_pos.line; line_end = span.end_pos.line;
          col_start = span.start_pos.column - 1;
          col_end = span.end_pos.column - 1 } in
        (match atom.node.predicate.node with
        | "context" -> { origins with declaration = loc }
        | "script" -> { origins with script = loc }
        | "tx" -> { origins with transaction = loc }
        | "redeemer" -> { origins with redeemer = loc }
        | _ -> origins)
    | _ -> origins
  in
  List.fold_left (fun origins (statement : Syntax.statement Syntax.located) ->
    match statement.node with
    | Syntax.Fact a -> atom origins a
    | Syntax.Query goals ->
        List.fold_left (fun origins (goal : Syntax.goal Syntax.located) ->
          atom origins goal.node.atom) origins goals
    | Syntax.Predicate _ | Syntax.Rule _ -> origins)
    { declaration = None; script = None; transaction = None; redeemer = None }
    syntax

type output_context = {
  source_file : string;
  source : string;
  output_file : string;
  optimization : Cabol_common.Optimization_level.t;
  occurrences : narrowing_occurrences;
}

let output_key : output_context option Domain.DLS.key =
  Domain.DLS.new_key (fun () -> None)

let current_output () = Domain.DLS.get output_key

let with_output ~syntax ~source_file ~source ~output_file ~optimization f =
  let previous = current_output () in
  let occurrences = narrowing_occurrences syntax in
  Domain.DLS.set output_key
    (Some { source_file; source; output_file; optimization; occurrences });
  Fun.protect ~finally:(fun () -> Domain.DLS.set output_key previous) f

(* A no-map request still owns its optimization level. Keep this separate
   from output_context: its presence must not enable locations or a map. *)
let unmapped_optimization_key :
    Cabol_common.Optimization_level.t option Domain.DLS.key =
  Domain.DLS.new_key (fun () -> None)

let unmapped_optimization () = Domain.DLS.get unmapped_optimization_key

let with_unmapped_optimization optimization f =
  let previous = unmapped_optimization () in
  Domain.DLS.set unmapped_optimization_key (Some optimization);
  Fun.protect
    ~finally:(fun () -> Domain.DLS.set unmapped_optimization_key previous) f

(** Fragment tables retain declaration fallback and their public evidence
    inventory. Variable uses come from their CPS nodes: table order cannot
    describe uses after CPS lowering and UPLC optimization. *)
let node_source_map_locs (locs : Cabol_backend.Backend_input.source_map_locs) =
  { locs with use_locs = [] }

let map_variable_origin ~name ~origin (program : Cabol_cps.Cps_ast.program) =
  let open Cabol_cps.Cps_ast in
  (* DEF-K-05 (defect packet 2026-09-27): the walk used to attribute every
     textual occurrence of [name], including occurrences under an inner
     TLet/TLetCont binder that re-binds the same identifier. Those uses belong
     to the inner binder, so the walk tracks shadowing and stops attributing
     below a re-binding (sourcemap attribution only). *)
  let rec walk shadowed current = function
    | TLocated (loc, term) -> TLocated (loc, walk shadowed (Some loc) term)
    | TVar variable when variable = name && not shadowed ->
        (match origin current with
        | Some loc -> TLocated (loc, TVar variable)
        | None -> TVar variable)
    | (TVar _ | TValue _ | TError _) as term -> term
    | TLet (v, value, body) ->
        TLet
          ( v,
            walk shadowed current value,
            walk (shadowed || String.equal v name) current body )
    | TLetCont (k, ps, body, rest) ->
        let body_shadowed =
          shadowed || List.exists (fun p -> String.equal p name) ps
        in
        TLetCont (k, ps, walk body_shadowed current body, walk shadowed current rest)
    | TApp (fn, args) ->
        TApp (walk shadowed current fn, List.map (walk shadowed current) args)
    | TContApp (k, args) ->
        TContApp (k, List.map (walk shadowed current) args)
    | TIf (c, yes, no) ->
        TIf
          (walk shadowed current c, walk shadowed current yes,
           walk shadowed current no)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map (walk shadowed current) args, k)
    | TSelect (body, field) -> TSelect (walk shadowed current body, field)
    | THalt term -> THalt (walk shadowed current term)
  in
  { program with body = walk false None program.body }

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

let compile_cardano_program_public_with ?requested_optimization ~filename ~source ~output_file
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
    (* M46 (defect campaign 2026-09-13): fragment-build errors used to be
       re-pinned at line 1, discarding the signer/authority line the branch
       had in hand. Each branch now tags its steps' errors with the line of
       the failing step, so the diagnostic lands on the offending source
       line. *)
    let tag line result =
      match result with
      | Ok _ as ok -> ok
      | Error e -> Error (e, line)
    in
    let build =
      (* DEF-K-04 (defect packet 2026-09-27): the public route used to match
          the leg list in a FIXED source order, so FC02 with the signer line
          first (or FC04 with the mint leg first) was refused as
          CLOG-LC2-E-SHAPE even though the canonical route is
          order-insensitive. Match legs by kind instead, and keep the exact
          per-leg line attribution via the located leg. The arity guards keep
          the old exact-shape behavior: FC00 is the sole leg, FC02 is exactly
          message+signer, FC04 is exactly authority+mints_one. *)
      let find_leg predicate =
        List.find_map
          (fun (leg, line) -> if predicate leg then Some (leg, line) else None)
          cardano
      in
      match find_leg (function Always_accept -> true | _ -> false) with
      | Some (Always_accept, line) when List.length cardano = 1 ->
          Some
            (
          let ( let* ) = Result.bind in
          let* scope = tag line (Fragment.scope "cardalog-public-fc00") in
          let* success =
            tag line
              (Fragment.unit_success ~scope ~site:(site "fc00-accept" line))
          in
          let* fragment =
            tag line
              (Fragment.with_decoded_context ~d2_checks:false ~purpose:Fragment.Guard_spending
                 ~scope ~context_var:"ctx"
                 ~decoder_use_site:(site "fc00-script-context" line)
                 ~stable_projection_site:None
                 ~reject:"malformed ScriptContext" ~body:(fun _context -> Ok success))
          in
          Ok
            ("CardaLog-public-FC00", Cabol_kernel.Script_context.Spending,
             fragment, line))
      | _ -> (
          match
            ( find_leg (function Redeemer_message _ -> true | _ -> false),
              find_leg (function Signed_by _ -> true | _ -> false) )
          with
          | Some (Redeemer_message message, message_line),
            Some (Signed_by signer, signer_line)
            when List.length cardano = 2 ->
              Some
            (
          let ( let* ) = Result.bind in
          let* signer_bytes =
            match
              Cabol_backend.Residual_line_dsl.normalize_source_keyhash
                ~line:signer_line signer
            with
            | Ok key -> Ok key
            | Error (msg, error_line) ->
                (* M46: keep the DSL's line instead of dropping it. *)
                Error
                  ({ Fragment.code = "CLOG-E2013"; message = msg }, error_line)
          in
          let* scope =
            tag message_line (Fragment.scope "cardalog-public-fc02")
          in
          let* success =
            tag message_line
              (Fragment.unit_success ~scope
                 ~site:(site "fc02-accept" message_line))
          in
          let* signed =
            tag signer_line
              (Enrolled.signer_present ~d2_checks:false
                 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
                 ~pkh:(Bytes.of_string signer_bytes)
                 ~overflow_site:(site "fc02-signer" signer_line)
                 ~overflow_reject:"CardaLog signatories exceed enrolled bound"
                 ~site:(site "fc02-signer" signer_line)
                 ~reject:"FC02 requires the owner signer" ~success)
          in
          let* fragment =
            tag message_line
              (Fragment.redeemer_message_is ~scope ~context_var:"ctx"
                 ~message:(Bytes.of_string message)
                 ~site:(site "fc02-redeemer" message_line)
                 ~reject:"FC02 redeemer message does not match" ~success:signed)
          in
          Ok
            ("CardaLog-public-FC02", Cabol_kernel.Script_context.Spending,
             fragment, message_line))
          | _ -> (
              match
                ( find_leg (function Authority _ -> true | _ -> false),
                  find_leg (function Mints_one -> true | _ -> false) )
              with
              | (Some (Authority (tx_id, index), authority_line),
                Some (Mints_one, mint_line))
                when List.length cardano = 2 ->
                  Some
            (
          let ( let* ) = Result.bind in
          let* scope =
            tag mint_line (Fragment.scope "cardalog-public-fc04")
          in
          let* success =
            tag mint_line
              (Fragment.unit_success ~scope ~site:(site "fc04-accept" mint_line))
          in
          let* minted =
            tag mint_line
              (Enrolled.minting_exactly_one_token ~d2_checks:false
                 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
                 ~site:(site "fc04-mint-one" mint_line)
                 ~reject:"FC04 must mint exactly one token" ~success)
          in
          let* fragment =
            tag authority_line
              (Enrolled.minting_authority_input_spent ~d2_checks:false
                 ~bounds:Enrolled.bounds ~scope ~context_var:"ctx"
                 ~tx_id:(Bytes.of_string tx_id) ~index
                 ~site:(site "fc04-authority" authority_line)
                 ~reject:"FC04 authority reference is not spent exactly once"
                 ~success:minted)
          in
          Ok
            ("CardaLog-public-FC04", Cabol_kernel.Script_context.Minting,
             fragment, authority_line))
              | _ -> None))
    in
    match build with
    | None -> None
    | Some (Error (error, error_line)) ->
        Some
          (failure ~line:error_line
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
                optimization = Cabol_common.Optimization_level.default;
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
            Some (Cabol_backend.Compile.compile_from_cps ?requested_optimization config input))
let compile_cardano_program_public ~filename ~source ~output_file __p1 =
  compile_cardano_program_public_with ~filename ~source ~output_file __p1

