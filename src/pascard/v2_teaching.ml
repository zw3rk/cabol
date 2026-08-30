(** General v2 Pascal teaching compile — family FC ports and shared examples.

    Flagship FC01/FC03/FC05 dispatch stays in {!Canonical_v2}; everything
    else that parses as v2 Menhir Pascal lowers here through
    {!Cabol_backend.Residual_sc_fragment} as a source-ordered conjunction,
    stamped with the checked source purpose. *)

module P = Pascore
module S = Surface_ast
module F = Cabol_backend.Residual_sc_fragment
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

let hex_bytes hex =
  let n = String.length hex in
  if n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun i ->
             Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))
    with _ -> None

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
  | P.V2_validity_starts_at_or_after { deadline = P.Int_lit deadline; _ } ->
      if not (Z.fits_int deadline) then
        Error (Message "deadline is outside the finite backend integer range")
      else Ok (Validity (Z.to_int deadline))
  | P.V2_validity_starts_at_or_after { deadline = P.Int_datum field; _ } ->
      Ok (Validity_datum field)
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
  | P.V2_redeemer_sha256 { digest = P.Bytes_lit (digest, _); _ } ->
      Ok (Redeemer_sha256 digest)
  | P.V2_redeemer_sha256 { digest = P.Bytes_datum _; span; _ } ->
      Error (Unsupported span)
  | P.V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))
  | P.V2_mints_exactly_one _ -> Ok Mint_one
  | P.V2_unique_count_at_least { span; _ } -> Error (Unsupported span)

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

let wrap_leg ~scope ~context_var (item : located_leg) (success : F.fragment) :
    (F.fragment, F.error) result =
  let span = item.span in
  match item.leg with
  | Signer pkh ->
      F.signer_present ~scope ~context_var ~pkh:(Bytes.of_string pkh)
        ~site:(site_of ~name:"teaching.signer" span)
        ~reject:"pascard-teaching: required signer missing" ~success
  | Validity deadline ->
      F.validity_starts_at_or_after ~scope ~context_var ~deadline
        ~site:(site_of ~name:"teaching.validity" span)
        ~reject:"pascard-teaching: validity lower bound not met" ~success
  | Paid (addr, need) ->
      F.bounded_value_paid_to_at_least ~scope ~context_var
        ~beneficiary_credential:(Bytes.of_string addr) ~minimum:need
        ?max_outputs:None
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
      F.minting_authority_input_spent ~scope ~context_var
        ~tx_id:(Bytes.of_string tx_id) ~index ?max_inputs:None
        ~site:(site_of ~name:"teaching.authority" span)
        ~reject:"pascard-teaching: authority reference not spent" ~success
  | Mint_one ->
      F.minting_exactly_one_token ~scope ~context_var ?max_policies:None
        ~site:(site_of ~name:"teaching.mint_one" span)
        ~reject:"pascard-teaching: must mint exactly one token" ~success
  | Signer_datum _ | Validity_datum _ ->
      Error { F.code = unsupported_code; message = unsupported_message }

let compile_fragment_legs ?config ~filename ~output_file ~source
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) (legs : located_leg list) :
    Compile.compile_outcome =
  let ( let* ) = Result.bind in
  let built =
    let* scope = F.scope "pascard-teaching" in
    let* terminal =
      F.unit_success ~scope ~site:(site_of ~name:"teaching.accept" accept_span)
    in
    let* body =
      List.fold_left
        (fun acc item ->
          let* success = acc in
          wrap_leg ~scope ~context_var:"ctx" item success)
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
      unsupported_outcome ()
  | Error err ->
      {
        artifacts = None;
        diagnostics =
          [
            Diag.error ~code:(F.error_code err) ~message:(F.error_message err)
              ~origin:Diag.Lowering ~language_id ();
          ];
      }
  | Ok fragment -> (
      match F.to_source_map_locs ~output_file fragment with
      | Error err ->
          {
            artifacts = None;
            diagnostics =
              [
                Diag.error ~code:(F.error_code err)
                  ~message:(F.error_message err) ~origin:Diag.Lowering
                  ~language_id ();
              ];
          }
      | Ok source_map_locs ->
          let program =
            Cps_builder.program ~name:"pascard-teaching" ~params:[ "ctx" ]
              ~body:(F.term fragment) ()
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
          Compile.compile_from_cps config input)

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

(** Locate the first leg that proves the shape is not the exact shortcut. *)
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
  let rec first_mismatch expected_index = function
    | [] -> fallback
    | { leg = Signer_datum field; _ } :: rest
      when expected_index = 0 && datum_field_eq "beneficiary" field ->
        first_mismatch 1 rest
    | { leg = Validity_datum field; _ } :: rest
      when expected_index = 1 && datum_field_eq "deadline" field ->
        (match rest with extra :: _ -> extra.span | [] -> fallback)
    | { span; _ } :: _ -> span
  in
  first_mismatch 0 legs

let compile_legs ?config ~filename ~output_file ~source
    ~(purpose : Cabol_kernel.Script_context.purpose) ~(accept_span : S.span)
    ~(purpose_span : S.span) (legs : located_leg list) :
    Compile.compile_outcome =
  let has_datum = List.exists (fun i -> is_datum_leg i.leg) legs in
  if has_datum then
    match (purpose, exact_datum_shortcut_legs legs) with
    | Cabol_kernel.Script_context.Spending, true -> (
        match legs with
        | [ { span = signer_span; _ }; { span = validity_span; _ } ] ->
            let sites : Datum_bound.sites =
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
            Datum_bound.compile ?config ~filename ~output_file ~source ~sites
              ~beneficiary:(Some ("beneficiary", 0))
              ~deadline:(Some ("deadline", 1)) ()
        | _ -> unsupported_at (datum_refusal_span legs))
    | _ -> unsupported_at (datum_refusal_span legs)
  else
    compile_fragment_legs ?config ~filename ~output_file ~source ~purpose
      ~accept_span ~purpose_span legs

let accept_span_of_body body =
  match List.rev body with
  | P.V2_accept span :: _ -> span
  | _ ->
      {
        S.filename = "<input>";
        start_pos = { S.offset = 0; line = 1; column = 1 };
        end_pos = { S.offset = 0; line = 1; column = 1 };
      }

let compile_typed ?config
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source (program : P.v2_program) :
    Compile.compile_outcome =
  let purpose = effective_purpose ~api_purpose:purpose program in
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let accept_span = accept_span_of_body program.P.body in
  let purpose_span =
    purpose_span_of_source ~filename ~source ~accept_span
  in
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
      compile_legs ?config ~filename ~output_file ~source ~purpose ~accept_span
        ~purpose_span legs
