(** Sealed source-aware v2 teaching core (preprocessor-injected into
    [V2_teaching] / [Canonical_v2]; not a library compilation unit / not
    installed).

    Public {!V2_teaching} keeps the baseline [compile_typed : v2_program -> _]
    surface. Canonical routes call this nested module with
    filename/source/purpose so maps and guards are honest. *)

module P = Pascore
module S = Surface_ast
module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Backend_config = Cabol_backend.Backend_config
module Backend_input = Cabol_backend.Backend_input
module Backend_artifacts = Cabol_backend.Backend_artifacts
module Cps_builder = Cabol_backend.Cps_builder

let language_id = "pascard"
let language_version = "0.1.0-rc1"

let unsupported_code = "PASC-P5-E022"

let unsupported_message =
  "unsupported teaching lowering: this checked require combination has no \
   correct residual lowerer"

(* M26/M56: the canonical substrate decoder [Cabol_common.Hex.decode]
   replaces this file's private copy (which the dune preprocess used to
   compile twice more, inline into v2_teaching and canonical_v2). Contract
   note: empty and odd-length input are rejected — an empty digest literal
   is never a valid identity. *)
let hex_bytes = Cabol_common.Hex.decode

type leg =
  | Signer of string
  | Signer_datum of string
  | Validity of int
  | Validity_datum of string
  | Paid of string * int
  | Redeemer_message of string
  | Redeemer_sha256 of string
  | Authority of string * int
  | Mint_one

type located_leg = {
  leg : leg;
  span : S.span;
}

let diag_loc_of_span (span : S.span) : Diag.loc =
  {
    filename = span.S.filename;
    line_start = span.S.start_pos.S.line;
    line_end = span.S.end_pos.S.line;
    col_start = span.S.start_pos.S.column;
    col_end = span.S.end_pos.S.column;
  }

let ast_loc_of_span (span : S.span) : Cabol_common.Ast.loc =
  {
    filename = span.S.filename;
    line_start = span.S.start_pos.S.line;
    line_end = span.S.end_pos.S.line;
    col_start = span.S.start_pos.S.column;
    col_end = span.S.end_pos.S.column;
  }

let site_of ~(name : string) (span : S.span) : F.site =
  {
    F.stable_name =
      Printf.sprintf "%s.L%dC%d" name span.S.start_pos.S.line
        span.S.start_pos.S.column;
    loc = ast_loc_of_span span;
  }

(** Fixed stable-name site for datum-bound map pins. *)
let named_site ~filename ~(name : string) (span : S.span) : F.site =
  let loc = ast_loc_of_span span in
  { F.stable_name = name; loc = { loc with filename } }

(** Attach true program-span evidence so Span_final_complete maps [PROGRAM]
    to the source [program] line (not the purpose site). *)
let with_program_loc ~filename ~(program_span : S.span)
    (locs : Backend_input.source_map_locs) : Backend_input.source_map_locs =
  let loc =
    let l = ast_loc_of_span program_span in
    { l with filename }
  in
  {
    locs with
    loc_map =
      ("_program", loc)
      :: List.filter (fun (n, _) -> not (String.equal n "_program")) locs.loc_map;
  }

(** Best exact PURPOSE keyword span from [source], without extending public
    v2_program / parsed records. Falls back to [accept_span]. *)
let purpose_span_of_source ~filename ~source ~(accept_span : S.span) : S.span =
  try
    let lexbuf = Lexing.from_string source in
    lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
    let position (p : Lexing.position) : S.position =
      {
        S.offset = p.pos_cnum;
        line = p.pos_lnum;
        column = p.pos_cnum - p.pos_bol + 1;
      }
    in
    let rec loop () =
      let token = Lexer.v2_token lexbuf in
      let span =
        {
          S.filename = filename;
          start_pos = position (Lexing.lexeme_start_p lexbuf);
          end_pos = position (Lexing.lexeme_end_p lexbuf);
        }
      in
      match token with
      | Parser.EOF -> accept_span
      | Parser.PURPOSE -> span
      | Parser.NEWLINE -> loop ()
      | _ -> loop ()
    in
    loop ()
  with _ -> accept_span

let unsupported_outcome ?(primary : Diag.loc option = None) () :
    Compile.compile_outcome =
  {
    artifacts = None;
    diagnostics =
      [
        Diag.error ~code:unsupported_code ~message:unsupported_message ?primary
          ~origin:Diag.Lowering ~language_id ();
      ];
  }

let unsupported_at (span : S.span) =
  unsupported_outcome ~primary:(Some (diag_loc_of_span span)) ()

type extract_error =
  | Unsupported of S.span
  | Message of string
  | Located_message of string * S.span

let span_of_statement = function
  | P.V2_accept span -> span
  | P.V2_require (_, span) -> span
  | P.V2_case { span; _ } -> span

let first_statement_after_accept stmts =
  let rec go = function
    | [] -> None
    | P.V2_accept _ :: next :: _ -> Some next
    | _ :: rest -> go rest
  in
  go stmts

let rec find_nonterminal_accept stmts =
  match first_statement_after_accept stmts with
  | Some stmt -> Some stmt
  | None ->
      List.find_map
        (function
          | P.V2_case { arms; default; _ } -> (
              match
                List.find_map
                  (fun (arm : P.v2_case_arm) ->
                    find_nonterminal_accept arm.P.body)
                  arms
              with
              | Some _ as hit -> hit
              | None -> find_nonterminal_accept default)
          | P.V2_accept _ | P.V2_require _ -> None)
        stmts

let leg_of_predicate = function
  | P.V2_signed_by { signer = P.Bytes_lit (s, _); _ } -> Ok (Signer s)
  | P.V2_signed_by { signer = P.Bytes_datum field; _ } ->
      Ok (Signer_datum field)
  (* R-P (2026-10-03): typed Constr redeemer reads lower on the canonical
     case route only; the teaching route refuses them, located at the read. *)
  | P.V2_signed_by { signer = P.Bytes_redeemer_field { index_span; _ }; _ } ->
      Error (Unsupported index_span)
  (* I-P (2026-10-03): own-credential reads are Value_predicates-route
     operands; the teaching route refuses them, located at the read. *)
  | P.V2_signed_by { signer = P.Bytes_own_hash read_span; _ } ->
      Error (Unsupported read_span)
  | P.V2_signed_by
      { signer = P.Bytes_output_datum_field { output_span; _ }; _ } ->
      Error (Unsupported output_span)
  (* XR (2026-10-03): reward-credential reads are Reward_cred-route
     operands; the teaching route refuses them, located at the read. *)
  | P.V2_signed_by { signer = P.Bytes_reward_cred read_span; _ } ->
      Error (Unsupported read_span)
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_field { index_span; _ }; _ }
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_tag index_span; _ } ->
      Error (Unsupported index_span)
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_output_datum_field { output_span; _ }; _ }
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_output_datum_tag { output_span; _ }; _ } ->
      Error (Unsupported output_span)
  | P.V2_validity_starts_at_or_after { deadline = P.Int_lit deadline; _ } ->
      if not (Z.fits_int deadline) then
        Error (Message "deadline is outside the finite backend integer range")
      else Ok (Validity (Z.to_int deadline))
  | P.V2_validity_starts_at_or_after { deadline = P.Int_datum field; _ } ->
      Ok (Validity_datum field)
  (* M-P (gap-closure 2026-10-03): dynamic arithmetic lowers only on the
     Value_predicates route; Canonical_v2's pre-pass refuses it before the
     teaching route sees it — this arm is located totality. *)
  | P.V2_validity_starts_at_or_after { deadline = P.Int_arith { span; _ }; _ } ->
      Error (Unsupported span)
  | P.V2_validity_datum_deadline _ -> Ok (Validity_datum "deadline")
  | P.V2_validity_starts_after { span; _ } -> Error (Unsupported span)
  | P.V2_value_paid_to_at_least
      {
        beneficiary = P.Bytes_lit (beneficiary, _);
        amount = P.Int_lit amount;
        _;
      } ->
      if not (Z.fits_int amount) then
        Error
          (Message "minimum amount is outside the finite backend integer range")
      else Ok (Paid (beneficiary, Z.to_int amount))
  | P.V2_value_paid_to_at_least { span; _ } -> Error (Unsupported span)
  | P.V2_redeemer_message { message; _ } -> Ok (Redeemer_message message)
  | P.V2_redeemer_sha256 { digest = P.Bytes_lit (digest, _); span; _ } -> (
      match hex_bytes digest with
      | None -> Error (Unsupported span)
      | Some _ -> Ok (Redeemer_sha256 digest))
  | P.V2_redeemer_sha256 { digest = P.Bytes_datum _; span; _ } ->
      Error (Unsupported span)
  | P.V2_redeemer_sha256
      { digest = P.Bytes_redeemer_field { index_span; _ }; _ } ->
      Error (Unsupported index_span)
  (* I-P (2026-10-03): the own credential is not a digest — the teaching
     route refuses the read, located at the read. *)
  | P.V2_redeemer_sha256 { digest = P.Bytes_own_hash read_span; _ } ->
      Error (Unsupported read_span)
  | P.V2_redeemer_sha256
      { digest = P.Bytes_output_datum_field { output_span; _ }; _ } ->
      Error (Unsupported output_span)
  | P.V2_redeemer_sha256 { digest = P.Bytes_reward_cred read_span; _ } ->
      Error (Unsupported read_span)
  | P.V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))
  | P.V2_mints_exactly_one _ -> Ok Mint_one
  | P.V2_unique_count_at_least { span; _ } -> Error (Unsupported span)
  (* VP lane (gap-closure 2026-10-03): value/token predicates never reach
     the teaching route — [Canonical_v2] routes them to [Value_predicates]
     first. This arm keeps the match total with a located refusal. *)
  | ( P.V2_output_pays_asset_at_least { span; _ }
    | P.V2_asset_paid_to_at_least { span; _ }
    | P.V2_output_pays_lovelace_at_least { span; _ }
    | P.V2_mints_asset_at_least { span; _ }
    | P.V2_mints_asset_exactly { span; _ }
    | P.V2_spends_asset_at_least { span; _ } ) ->
      Error (Unsupported span)
  (* I-P lane (gap-closure 2026-10-03): own-credential equality rides the
     Value_predicates route too; kept total with the same refusal shape. *)
  | P.V2_own_hash_is { span; _ } -> Error (Unsupported span)
  (* T-P lane (gap-closure 2026-10-03): validity upper-bound fences never
     reach the teaching route — [Canonical_v2] routes them to
     [Validity_upper] first. This arm keeps the match total with a located
     refusal. *)
  | ( P.V2_validity_ends_before { span; _ }
    | P.V2_validity_ends_at_or_before { span; _ } ) ->
      Error (Unsupported span)
  (* XR lane (gap-closure 2026-10-03): the rewarding boundary guards never
     reach the teaching route — [Canonical_v2] routes them to [Reward_cred]
     first. This arm keeps the match total with a located refusal. *)
  | ( P.V2_reward_cred_is { span; _ }
    | P.V2_reward_cred_is_pub_key { span; _ }
    | P.V2_withdraws_from { span; _ }
    | P.V2_withdraws_at_least { span; _ } ) ->
      Error (Unsupported span)
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundary guards never reach the teaching route — [Canonical_v2]
     routes them to [Gov_boundary] first. This arm keeps the match total
     with a located refusal. *)
  | ( P.V2_cert_kind_is { span; _ }
    | P.V2_cert_cred_is { span; _ }
    | P.V2_voter_kind_is { span; _ }
    | P.V2_voter_cred_is { span; _ }
    | P.V2_proposal_action_is { span; _ }
    | P.V2_proposal_deposit_at_least { span; _ } ) ->
      Error (Unsupported span)

let extract_legs (body : P.v2_statement list) :
    (located_leg list, extract_error) result =
  match find_nonterminal_accept body with
  | Some stmt ->
      Error
        (Located_message
           ("accept must be the final statement", span_of_statement stmt))
  | None ->
      let rec go acc = function
        | [] -> Error (Message "v2 teaching program must end with accept")
        | [ P.V2_accept _ ] -> Ok (List.rev acc)
        | P.V2_require (pred, span) :: rest -> (
            match leg_of_predicate pred with
            | Error (Unsupported _) ->
                (* Prefer the full checked require span over a narrower
                   predicate-internal span so E022 points at the source leg. *)
                Error (Unsupported span)
            | Error (Message _ as err) | Error (Located_message _ as err) ->
                Error err
            | Ok leg -> go ({ leg; span } :: acc) rest)
        | P.V2_case { span; _ } :: _ -> Error (Unsupported span)
        | P.V2_accept _ :: _ :: _ ->
            (* Unreachable: find_nonterminal_accept already refused. *)
            Error (Message "accept must be the final statement")
      in
      go [] body

let guard_of_purpose = function
  | Cabol_kernel.Script_context.Minting -> F.Guard_minting
  | Spending -> F.Guard_spending
  | Rewarding -> F.Guard_rewarding
  | Certifying -> F.Guard_certifying
  | Voting -> F.Guard_voting
  | Proposing -> F.Guard_proposing

let effective_purpose ~api_purpose (program : P.v2_program) =
  match program.P.purpose with
  | Some p -> p
  | None ->
      Option.value api_purpose ~default:Cabol_kernel.Script_context.Spending

let wrap_leg ?bounds ~scope ~context_var (item : located_leg) (success : F.fragment) :
    (F.fragment, F.error) result =
  let span = item.span in
  match item.leg with
  | Signer pkh ->
      (match bounds with
      | None -> F.signer_present
      | Some bounds ->
          E.signer_present ~bounds
            ~overflow_site:(site_of ~name:"teaching.signer.overflow" span)
            ~overflow_reject:"pascard-teaching: too many signatories")
        ~scope ~context_var ~pkh:(Bytes.of_string pkh)
        ~site:(site_of ~name:"teaching.signer" span)
        ~reject:"pascard-teaching: required signer missing" ~success
  | Validity deadline ->
      F.validity_starts_at_or_after ~scope ~context_var ~deadline
        ~site:(site_of ~name:"teaching.validity" span)
        ~reject:"pascard-teaching: validity lower bound not met" ~success
  | Paid (addr, need) ->
      (match bounds with
      | None -> F.bounded_value_paid_to_at_least ?max_outputs:None
      | Some bounds -> E.bounded_value_paid_to_at_least ~bounds)
        ~scope ~context_var
        ~beneficiary_credential:(Bytes.of_string addr) ~minimum:need
        ~loop_site:(site_of ~name:"teaching.paid.loop" span)
        ~projection_site:(site_of ~name:"teaching.paid.projection" span)
        ~filter_site:(site_of ~name:"teaching.paid.filter" span)
        ~sum_site:(site_of ~name:"teaching.paid.sum" span)
        ~threshold_site:(site_of ~name:"teaching.paid.threshold" span)
        ~overflow_site:(site_of ~name:"teaching.paid.overflow" span)
        ~reject:"pascard-teaching: value paid below minimum"
        ~overflow_reject:"pascard-teaching: too many paid outputs" ~success
  | Redeemer_message message ->
      F.redeemer_message_is ~scope ~context_var
        ~message:(Bytes.of_string message)
        ~site:(site_of ~name:"teaching.redeemer.message" span)
        ~reject:"pascard-teaching: redeemer message mismatch" ~success
  | Redeemer_sha256 hex -> (
      match hex_bytes hex with
      | None -> Error { F.code = unsupported_code; message = unsupported_message }
      | Some digest ->
          F.redeemer_hash_is ~scope ~context_var ~digest
            ~site:(site_of ~name:"teaching.redeemer.sha256" span)
            ~reject:"pascard-teaching: redeemer sha256 mismatch" ~success)
  | Authority (tx_id, index) ->
      (match bounds with
      | None -> F.minting_authority_input_spent ?max_inputs:None
      | Some bounds -> E.minting_authority_input_spent ~bounds)
        ~scope ~context_var
        ~tx_id:(Bytes.of_string tx_id) ~index
        ~site:(site_of ~name:"teaching.authority" span)
        ~reject:"pascard-teaching: authority reference not spent" ~success
  | Mint_one ->
      (match bounds with
      | None -> F.minting_exactly_one_token ?max_policies:None
      | Some bounds -> E.minting_exactly_one_token ~bounds)
        ~scope ~context_var
        ~site:(site_of ~name:"teaching.mint_one" span)
        ~reject:"pascard-teaching: must mint exactly one token" ~success
  | Signer_datum _ | Validity_datum _ ->
      Error { F.code = unsupported_code; message = unsupported_message }

let admit_teaching_locs ~filename ~output_file ~(program_span : S.span)
    (fragment : F.fragment) : Diag.t list =
  match F.to_source_map_locs ~output_file fragment with
  | Error err ->
      [
        Diag.error ~code:(F.error_code err) ~message:(F.error_message err)
          ~origin:Diag.Lowering ~language_id ();
      ]
  | Ok source_map_locs ->
      let _ = with_program_loc ~filename ~program_span source_map_locs in
      []

(** Lane 48r2 S3: the payload gate for pure gate programs (no legs).
    Lane 48r3 B3: the gate applies independently of the legs on every
    teaching program. The teaching route refuses [--unchecked] outright,
    so the check runs under default checks alone. *)
let payload_gate_name = function
  | Cabol_kernel.Script_context.Spending -> "Spending"
  | Cabol_kernel.Script_context.Minting -> "Minting"
  | Cabol_kernel.Script_context.Rewarding -> "Rewarding"
  | Cabol_kernel.Script_context.Certifying -> "Certifying"
  | Cabol_kernel.Script_context.Voting -> "Voting"
  | Cabol_kernel.Script_context.Proposing -> "Proposing"

let finish_teaching_fragment_with ?requested_optimization ?config ~filename ~output_file ~source ~purpose
    ~(program_span : S.span) ?(payload_span : S.span option = None)
    (fragment : F.fragment) : Compile.compile_outcome =
  match F.to_source_map_locs ~output_file fragment with
  | Error err ->
      {
        artifacts = None;
        diagnostics =
          [
            Diag.error ~code:(F.error_code err) ~message:(F.error_message err)
              ~origin:Diag.Lowering ~language_id ();
          ];
      }
  | Ok source_map_locs ->
      let source_map_locs =
        with_program_loc ~filename ~program_span source_map_locs
      in
      let term0 = F.term fragment in
      let term1, source_map_locs =
        match payload_span with
        | None -> (term0, source_map_locs)
        | Some payload_span ->
            let sp = Cps_builder.synthetic_span ~filename:"payload-gate" () in
            let reject =
              Printf.sprintf "pascard teaching: malformed %s payload"
                (payload_gate_name purpose)
            in
            let term1 =
              Cabol_backend.Purpose_gate.gate_payload_term ~sp
                ~context_var:"ctx" ~reject
                ~purpose:
                  (Cabol_backend.Purpose_gate.of_kernel_purpose purpose)
                ~body:term0
            in
            (* The wrapper's binders are deterministic in [term0], so the
               evidence recomputes the same names the wrapper bound. *)
            let names =
              Cabol_backend.Purpose_gate.payload_binder_names ~body:term0
            in
            let loc =
              let l = ast_loc_of_span payload_span in
              { l with filename }
            in
            let locs =
              {
                source_map_locs with
                Backend_input.loc_map =
                  List.map (fun name -> (name, loc)) names
                  @ source_map_locs.Backend_input.loc_map;
                Backend_input.use_locs =
                  List.map (fun name -> (name, loc)) names
                  @ source_map_locs.Backend_input.use_locs;
                Backend_input.use_site_names =
                  names @ source_map_locs.Backend_input.use_site_names;
              }
            in
            (term1, locs)
      in
      let program =
        Cps_builder.program ~name:"pascard-teaching" ~params:[ "ctx" ]
          ~body:(Datum_bound_core.with_context_origins ~context_var:"ctx" ~filename ~source term1) ()
      in
      let base = Option.value config ~default:(Backend_config.default ()) in
      let config =
        {
          base with
          language_id;
          language_version;
          pretty = true;
          emit_source_map = true;
          residual_mode = Some Backend_artifacts.Residual;
        }
      in
      let input : Backend_input.t =
        {
          program;
          source_files = [ { path = filename; content = Some source } ];
          field_strategy = No_fields;
          language_id;
          language_version;
          purpose = Some purpose;
          source_map_locs = Some source_map_locs;
        }
      in
      Compile.compile_from_cps ?requested_optimization config input

(** Fragment build only — no [compile_from_cps]. Shared by admit + compile. *)
let finish_teaching_fragment ?config ~filename ~output_file ~source ~purpose ~program_span __p1 =
  finish_teaching_fragment_with ?config ~filename ~output_file ~source ~purpose ~program_span __p1

let build_fragment_legs ?bounds ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(accept_span : S.span) ~(purpose_span : S.span) (legs : located_leg list) :
    (F.fragment, Diag.t list) result =
  let open struct
    type fold_error =
      | Unsupported_at of S.span
      | Frag of F.error
  end in
  let built =
    match F.scope "pascard-teaching" with
    | Error err -> Error (Frag err)
    | Ok scope -> (
        match
          F.unit_success ~scope
            ~site:(site_of ~name:"teaching.accept" accept_span)
        with
        | Error err -> Error (Frag err)
        | Ok terminal
          when legs = []
               && purpose = Cabol_kernel.Script_context.Spending -> (
            (* FC00 is the empty business conjunction, but it still consumes
               one exact Plutus V3 Spending ScriptContext.  Use the same
               shared decoder as [Residual_sc_pred.compile_accept_all]: it
               validates the outer Context and TxInfo shapes, then records
               the ScriptInfo Spending gate which [F.term] emits once. *)
            match
              F.with_decoded_context ~purpose:F.Guard_spending ~scope
                ~context_var:"ctx"
                ~decoder_use_site:
                  { F.stable_name = "teaching.context";
                    loc = ast_loc_of_span purpose_span }
                ~stable_projection_site:None
                ~reject:"pascard-teaching: malformed Spending ScriptContext"
                ~body:(fun _context -> Ok terminal)
            with
            | Error err -> Error (Frag err)
            | Ok fragment -> Ok fragment)
        | Ok terminal -> (
            let body =
              List.fold_left
                (fun acc item ->
                  match acc with
                  | Error _ as e -> e
                  | Ok success -> (
                      match
                        wrap_leg ?bounds ~scope ~context_var:"ctx" item success
                      with
                      | Ok frag -> Ok frag
                      | Error err
                        when String.equal (F.error_code err) unsupported_code ->
                          Error (Unsupported_at item.span)
                      | Error err -> Error (Frag err)))
                (Ok terminal) (List.rev legs)
            in
            match body with
            | Error _ as e -> e
            | Ok body -> (
                match
                  F.declare_purpose ~purpose:(guard_of_purpose purpose) ~scope
                    ~context_var:"ctx"
                    ~site:(site_of ~name:"teaching.purpose" purpose_span)
                    ~reject:
                      "pascard-teaching: the script does not run for this purpose"
                    ~success:body
                with
                | Error err
                  when String.equal (F.error_code err) unsupported_code ->
                    Error (Unsupported_at purpose_span)
                | Error err -> Error (Frag err)
                | Ok fragment -> Ok fragment)))
  in
  match built with
  | Error (Unsupported_at span) -> Error (unsupported_at span).diagnostics
  | Error (Frag err) when String.equal (F.error_code err) unsupported_code ->
      Error (unsupported_outcome ()).diagnostics
  | Error (Frag err) ->
      Error
        [
          Diag.error ~code:(F.error_code err) ~message:(F.error_message err)
            ~origin:Diag.Lowering ~language_id ();
        ]
  | Ok fragment -> Ok fragment

let compile_fragment_legs ?bounds ?requested_optimization ?config ~filename ~output_file ~source
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Compile.compile_outcome =
  match build_fragment_legs ?bounds ~purpose ~accept_span ~purpose_span legs with
  | Error diagnostics -> { artifacts = None; diagnostics }
  | Ok fragment ->
      (* Lane 48r2 S3: pure gate programs (no legs) prove the payload
         shapes; programs with legs decode what they read. Lane 48r3 B3:
         a satisfied policy leg must not remove the ScriptInfo field
         checks, so the payload gate applies independently of the legs:
         legs decode what they read, and the gate proves the TxInfo
         envelope and the payload shapes on every route. *)
      let payload_span = Some purpose_span in
      finish_teaching_fragment_with ?requested_optimization ?config ~filename ~output_file ~source ~purpose
        ~program_span ~payload_span fragment

let check_fragment_legs ?bounds ~filename ~output_file
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Diag.t list =
  match build_fragment_legs ?bounds ~purpose ~accept_span ~purpose_span legs with
  | Error diagnostics -> diagnostics
  | Ok fragment ->
      admit_teaching_locs ~filename ~output_file ~program_span fragment

let is_datum_leg = function
  | Signer_datum _ | Validity_datum _ -> true
  | _ -> false

let datum_field_eq expected got =
  String.equal
    (String.lowercase_ascii expected)
    (String.lowercase_ascii got)

(** Exact permitted datum shortcut: source-ordered
    [Signer_datum beneficiary; Validity_datum deadline] (case-insensitive
    field names) and nothing else. *)
let exact_datum_shortcut_legs = function
  | [ { leg = Signer_datum signer_field; _ }; { leg = Validity_datum deadline_field; _ } ]
    ->
      datum_field_eq "beneficiary" signer_field
      && datum_field_eq "deadline" deadline_field
  | _ -> false

(** Case-insensitive field position inside a declared record (mirrors
    Canonical_v2.record_field_index). *)
let record_field_index (record : P.v2_record) (name : string) =
  let rec find index = function
    | [] -> None
    | (field : P.v2_record_field) :: rest ->
        if datum_field_eq field.P.name name then Some index
        else find (index + 1) rest
  in
  find 0 record.P.fields

(** DEF-H-01 (decision D-6): the exact datum shortcut must read its field
    positions from the single declared record instead of assuming the
    (beneficiary, 0) / (deadline, 1) layout. [None] records = the public
    legs API bridge, whose fixture datum shape is fixed at
    [beneficiary; deadline]; [Some records] = a typed program, where the
    shortcut is only legal when exactly one record is declared and it
    contains both shortcut fields — anything else must refuse (the caller
    turns this into a located unsupported-teaching diagnostic), never fall
    back to hardcoded positions. *)
let shortcut_datum_indices ~(records : P.v2_record list option) :
    ((string * int) * (string * int), unit) result =
  match records with
  | None -> Ok (("beneficiary", 0), ("deadline", 1))
  | Some records -> (
      match records with
      | [ record ] -> (
          match
            (record_field_index record "beneficiary", record_field_index record "deadline")
          with
          | Some beneficiary_index, Some deadline_index ->
              Ok (("beneficiary", beneficiary_index), ("deadline", deadline_index))
          | _ -> Error ())
      | _ -> Error ())

(** First combination-breaking leg across both supported datum-bearing shapes:
    exact [Signer_datum beneficiary; Validity_datum deadline], and zero or more
    fixed [Signer] plus exactly one [Validity_datum deadline] in any order.
    Incomplete shapes at EOF cite the last seen require span. *)
let datum_refusal_span (legs : located_leg list) =
  let fallback =
    match legs with
    | { span; _ } :: _ -> span
    | [] ->
        {
          S.filename = "<input>";
          start_pos = { S.offset = 0; line = 1; column = 1 };
          end_pos = { S.offset = 0; line = 1; column = 1 };
        }
  in
  let open struct
    type exact_st =
      | Ex_start
      | Ex_after_ben
      | Ex_complete
      | Ex_dead

    type fixed_st =
      | Fx_alive of int
      | Fx_dead
  end in
  let step_exact st leg =
    match st with
    | Ex_dead -> Ex_dead
    | Ex_complete -> Ex_dead
    | Ex_start -> (
        match leg with
        | Signer_datum field when datum_field_eq "beneficiary" field ->
            Ex_after_ben
        | _ -> Ex_dead)
    | Ex_after_ben -> (
        match leg with
        | Validity_datum field when datum_field_eq "deadline" field ->
            Ex_complete
        | _ -> Ex_dead)
  in
  let step_fixed st leg =
    match st with
    | Fx_dead -> Fx_dead
    | Fx_alive n -> (
        match leg with
        | Signer _ -> Fx_alive n
        | Validity_datum field when datum_field_eq "deadline" field ->
            if n = 0 then Fx_alive 1 else Fx_dead
        | _ -> Fx_dead)
  in
  let exact_viable = function Ex_dead -> false | _ -> true in
  let fixed_viable = function Fx_dead -> false | _ -> true in
  let exact_complete = function Ex_complete -> true | _ -> false in
  let fixed_complete = function Fx_alive 1 -> true | _ -> false in
  let rec scan exact fixed last_span = function
    | [] ->
        if
          (exact_viable exact && not (exact_complete exact))
          || (fixed_viable fixed && not (fixed_complete fixed))
        then last_span
        else fallback
    | { leg; span } :: rest ->
        let exact' = step_exact exact leg in
        let fixed' = step_fixed fixed leg in
        let before = exact_viable exact || fixed_viable fixed in
        let after = exact_viable exact' || fixed_viable fixed' in
        if before && not after then span
        else scan exact' fixed' span rest
  in
  scan Ex_start (Fx_alive 0) fallback legs

(** Shape check for fixed-signer + datum-deadline composition: exactly one
    [Validity_datum deadline], zero or more fixed [Signer] legs, nothing else.
    Returns the original source-ordered leg list when valid. *)
let fixed_signers_plus_deadline_datum (legs : located_leg list) =
  let validity_datums =
    List.filter
      (fun i -> match i.leg with Validity_datum _ -> true | _ -> false)
      legs
  in
  let signer_datums =
    List.filter
      (fun i -> match i.leg with Signer_datum _ -> true | _ -> false)
      legs
  in
  let other =
    List.filter
      (fun i ->
        match i.leg with Signer _ | Validity_datum _ -> false | _ -> true)
      legs
  in
  match (validity_datums, signer_datums, other) with
  | [ { leg = Validity_datum field; _ } ], [], []
    when datum_field_eq "deadline" field ->
      Some legs
  | _ -> None

(** Build fixed-signer + datum-deadline fragment without emit. *)
let build_fixed_signers_deadline_datum ?bounds ~filename
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) (legs : located_leg list) :
    (F.fragment, Diag.t list) result =
  let ( let* ) = Result.bind in
  let wrap_ordered ~scope ~context_var (item : located_leg) (success : F.fragment)
      : (F.fragment, F.error) result =
    match item.leg with
    | Signer _ -> wrap_leg ?bounds ~scope ~context_var item success
    | Validity_datum field when datum_field_eq "deadline" field ->
        F.validity_lower_at_least_datum_deadline ~scope ~context_var
          ~site:(named_site ~filename ~name:"datum-deadline" item.span)
          ~reject:
            "pascard-teaching: validity lower bound is before the datum deadline"
          ~success
    | _ -> Error { F.code = unsupported_code; message = unsupported_message }
  in
  let built =
    let* scope = F.scope "pascard-teaching" in
    let* terminal =
      F.unit_success ~scope ~site:(site_of ~name:"teaching.accept" accept_span)
    in
    let* body =
      List.fold_left
        (fun acc item ->
          let* success = acc in
          wrap_ordered ~scope ~context_var:"ctx" item success)
        (Ok terminal) (List.rev legs)
    in
    F.declare_purpose ~purpose:(guard_of_purpose purpose) ~scope
      ~context_var:"ctx"
      ~site:(site_of ~name:"teaching.purpose" purpose_span)
      ~reject:"pascard-teaching: the script does not run for this purpose"
      ~success:body
  in
  match built with
  | Error err when String.equal (F.error_code err) unsupported_code ->
      Error (unsupported_outcome ()).diagnostics
  | Error err ->
      Error
        [
          Diag.error ~code:(F.error_code err) ~message:(F.error_message err)
            ~origin:Diag.Lowering ~language_id ();
        ]
  | Ok fragment -> Ok fragment

(** Compose fixed Signer / Validity_datum deadline legs in source order.
    [List.rev] + fold wraps the first source leg outermost. *)
let compile_fixed_signers_deadline_datum ?bounds ?requested_optimization ?config ~filename ~output_file ~source
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Compile.compile_outcome =
  match
    build_fixed_signers_deadline_datum ?bounds ~filename ~purpose ~accept_span
      ~purpose_span legs
  with
  | Error diagnostics -> { artifacts = None; diagnostics }
  | Ok fragment ->
      finish_teaching_fragment_with ?requested_optimization ?config ~filename ~output_file ~source ~purpose
        ~program_span fragment

let check_fixed_signers_deadline_datum ?bounds ~filename ~output_file
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Diag.t list =
  match
    build_fixed_signers_deadline_datum ?bounds ~filename ~purpose ~accept_span
      ~purpose_span legs
  with
  | Error diagnostics -> diagnostics
  | Ok fragment ->
      admit_teaching_locs ~filename ~output_file ~program_span fragment

(** [MintsExactlyOne] is enrolled on Minting purpose only. A program under
    any other purpose that names the mint primitive fail-closes with the
    located purpose refusal [PASC-E2330] — the same code the R3 era-clause
    route reports for a mint leg under a foreign purpose (parser.mly's mint
    gate) — instead of the generic [PASC-P5-E022]. The refusal names the
    actual purpose (P2 diagnostics lane, 2026-11-03). *)
let mint_one_purpose_mismatch ~purpose (legs : located_leg list) =
  match purpose with
  | Cabol_kernel.Script_context.Minting -> None
  | _ ->
      List.find_map
        (fun (item : located_leg) ->
          match item.leg with Mint_one -> Some item.span | _ -> None)
        legs

let mint_purpose_refusal ~purpose span : Diag.t =
  Diag.error ~code:"PASC-E2330"
    ~message:
      (Printf.sprintf
         "MintsExactlyOne() states a minting policy leg, but the declared \
          purpose is %s; minting legs are minting-only (declare 'purpose \
          minting')"
         (Cabol_kernel.Script_context.purpose_to_string purpose))
    ~primary:(diag_loc_of_span span) ~origin:Diag.Lowering ~language_id ()

let compile_legs ?bounds ?requested_optimization ?config ?(records : P.v2_record list option = None)
    ~filename ~output_file ~source
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Compile.compile_outcome =
  match mint_one_purpose_mismatch ~purpose legs with
  | Some span ->
      { artifacts = None; diagnostics = [ mint_purpose_refusal ~purpose span ] }
  | None ->
      let has_datum = List.exists (fun i -> is_datum_leg i.leg) legs in
      if has_datum then
        match (purpose, exact_datum_shortcut_legs legs) with
        | Cabol_kernel.Script_context.Spending, true -> (
            match (legs, shortcut_datum_indices ~records) with
            | [ { span = signer_span; _ }; { span = validity_span; _ } ],
              Ok (beneficiary, deadline) ->
                (* B1 (ledger-shape review r1): the datum envelope must
                   prove the DECLARED record width, not a pinned width 2.
                   [Some [record]] is the only [Some] shape that reaches
                   this arm ([shortcut_datum_indices] refuses the rest);
                   [None] is the public-legs bridge whose fixture datum
                   shape is fixed at [beneficiary; deadline] (width 2). *)
                let record_width =
                  match records with
                  | Some [ record ] -> List.length record.P.fields
                  | _ -> 2
                in
                let sites : Datum_bound_core.sites =
                  {
                    beneficiary_field =
                      named_site ~filename ~name:"datum-beneficiary" signer_span;
                    deadline_field =
                      named_site ~filename ~name:"datum-deadline" validity_span;
                    signer = named_site ~filename ~name:"signer-bound" signer_span;
                    validity =
                      named_site ~filename ~name:"validity-bound" validity_span;
                    accept = named_site ~filename ~name:"accept" accept_span;
                    purpose = named_site ~filename ~name:"purpose" purpose_span;
                  }
                in
                Datum_bound_core.compile ?bounds ?requested_optimization ?config ~filename ~output_file ~source
                  ~sites ~program_span ~record_width
                  ~beneficiary:(Some beneficiary)
                  ~deadline:(Some deadline) ()
            | _ -> unsupported_at (datum_refusal_span legs))
        | Cabol_kernel.Script_context.Spending, false -> (
            match fixed_signers_plus_deadline_datum legs with
            | Some ordered_legs ->
                compile_fixed_signers_deadline_datum ?bounds ?requested_optimization ?config ~filename
                  ~output_file ~source ~purpose ~accept_span ~purpose_span
                  ~program_span ordered_legs
            | None -> unsupported_at (datum_refusal_span legs))
        | _ -> unsupported_at (datum_refusal_span legs)
      else
        compile_fragment_legs ?bounds ?requested_optimization ?config ~filename ~output_file ~source
          ~purpose ~accept_span ~purpose_span ~program_span legs

(** Admit teaching legs without UPLC emit. Exact datum-bound shortcut is a
    fixed residual construction that compile always completes when the shape
    matches, so check admits it after shape gate without calling the datum
    emit path. *)
let check_legs ?bounds ?(records : P.v2_record list option = None)
    ~filename ~output_file
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) ~(program_span : S.span) (legs : located_leg list) :
    Diag.t list =
  match mint_one_purpose_mismatch ~purpose legs with
  | Some span -> [ mint_purpose_refusal ~purpose span ]
  | None ->
      let has_datum = List.exists (fun i -> is_datum_leg i.leg) legs in
      if has_datum then
        match (purpose, exact_datum_shortcut_legs legs) with
        | Cabol_kernel.Script_context.Spending, true -> (
            match (legs, shortcut_datum_indices ~records) with
            | [ _; _ ], Ok _ -> []
            | _ -> (unsupported_at (datum_refusal_span legs)).diagnostics)
        | Cabol_kernel.Script_context.Spending, false -> (
            match fixed_signers_plus_deadline_datum legs with
            | Some ordered_legs ->
                check_fixed_signers_deadline_datum ?bounds ~filename ~output_file
                  ~purpose ~accept_span ~purpose_span ~program_span ordered_legs
            | None -> (unsupported_at (datum_refusal_span legs)).diagnostics)
        | _ -> (unsupported_at (datum_refusal_span legs)).diagnostics
      else
        check_fragment_legs ?bounds ~filename ~output_file ~purpose ~accept_span
          ~purpose_span ~program_span legs

let accept_span_of_body body =
  match List.rev body with
  | P.V2_accept span :: _ -> span
  | _ ->
      {
        S.filename = "<input>";
        start_pos = { S.offset = 0; line = 1; column = 1 };
        end_pos = { S.offset = 0; line = 1; column = 1 };
      }

let compile_typed ?bounds ?requested_optimization ?config
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source (program : P.v2_program) :
    Compile.compile_outcome =
  let purpose = effective_purpose ~api_purpose:purpose program in
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let accept_span = accept_span_of_body program.P.body in
  let purpose_span =
    purpose_span_of_source ~filename ~source ~accept_span
  in
  let program_span = program.P.span in
  match extract_legs program.P.body with
  | Error (Unsupported span) -> unsupported_at span
  | Error (Located_message (message, span)) ->
      {
        artifacts = None;
        diagnostics =
          [
            Diag.error ~code:"PASC-P5-E012" ~message
              ~primary:(diag_loc_of_span span) ~origin:Diag.Lowering ~language_id
              ();
          ];
      }
  | Error (Message message) ->
      {
        artifacts = None;
        diagnostics =
          [
            Diag.error ~code:"PASC-P5-E012" ~message ~origin:Diag.Lowering
              ~language_id ();
          ];
      }
  | Ok legs ->
      compile_legs ?bounds ?requested_optimization ?config ~records:(Some program.P.records) ~filename
        ~output_file ~source ~purpose ~accept_span ~purpose_span ~program_span
        legs

(** Static teaching admission: same routing / fragment / loc validation as
    [compile_typed], without [Compile.compile_from_cps] or artifact emit. *)
let check_typed ?bounds ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source (program : P.v2_program) :
    Diag.t list =
  let purpose = effective_purpose ~api_purpose:purpose program in
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let accept_span = accept_span_of_body program.P.body in
  let purpose_span =
    purpose_span_of_source ~filename ~source ~accept_span
  in
  let program_span = program.P.span in
  match extract_legs program.P.body with
  | Error (Unsupported span) -> (unsupported_at span).diagnostics
  | Error (Located_message (message, span)) ->
      [
        Diag.error ~code:"PASC-P5-E012" ~message
          ~primary:(diag_loc_of_span span) ~origin:Diag.Lowering ~language_id ();
      ]
  | Error (Message message) ->
      [
        Diag.error ~code:"PASC-P5-E012" ~message ~origin:Diag.Lowering
          ~language_id ();
      ]
  | Ok legs ->
      check_legs ?bounds ~records:(Some program.P.records) ~filename ~output_file
        ~purpose ~accept_span ~purpose_span ~program_span legs

(** —— Installed public API compatibility bridge —— *)

module Public_leg = struct
  type t =
    | Signer of string
    | Signer_datum of string
    | Validity of int
    | Validity_datum
    | Paid of string * int
    | Redeemer_message of string
    | Redeemer_sha256 of string
    | Authority of string * int
    | Mint_one
end

type public_leg = Public_leg.t

(** Distinct synthetic spans so A4G stable names ([teaching.*.L#C#]) do not
    collide when the public API lists several legs of the same kind. *)
let synthetic_span ~line ~column =
  {
    S.filename = "<v2_teaching>";
    start_pos = { S.offset = 0; line; column };
    end_pos = { S.offset = 0; line; column };
  }

(** Map nullary public [Validity_datum] onto the core fielded form. *)
let core_leg_of_public : public_leg -> leg = function
  | Public_leg.Signer s -> Signer s
  | Public_leg.Signer_datum field -> Signer_datum field
  | Public_leg.Validity n -> Validity n
  | Public_leg.Validity_datum -> Validity_datum "deadline"
  | Public_leg.Paid (a, n) -> Paid (a, n)
  | Public_leg.Redeemer_message m -> Redeemer_message m
  | Public_leg.Redeemer_sha256 h -> Redeemer_sha256 h
  | Public_leg.Authority (t, i) -> Authority (t, i)
  | Public_leg.Mint_one -> Mint_one

let compile_public_legs (legs : public_leg list) : Compile.compile_outcome =
  match legs with
  | [] -> Cabol_backend.Residual_sc_pred.compile_accept_all ()
  | _ ->
      let located =
        List.mapi
          (fun i pub ->
            {
              leg = core_leg_of_public pub;
              (* Columns 1..n on line 10 — unique per operand index. *)
              span = synthetic_span ~line:10 ~column:(i + 1);
            })
          legs
      in
      let filename = "<v2_teaching>" in
      let output_file = filename ^ ".uplc" in
      let purpose = Cabol_kernel.Script_context.Spending in
      let program_span = synthetic_span ~line:1 ~column:1 in
      let purpose_span = synthetic_span ~line:2 ~column:1 in
      let accept_span = synthetic_span ~line:11 ~column:1 in
      compile_legs ~filename ~output_file ~source:"" ~purpose ~accept_span
        ~purpose_span ~program_span located
