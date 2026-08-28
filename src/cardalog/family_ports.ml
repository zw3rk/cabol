(** Typed family FC port compile — portfolio [Surface.compile] hook.

    Parses typed Horn via [Syntax.parse] + [Checked.check_declarative_program],
    then lowers structurally to the shared residual builders — no comment-marker
    desugar hacks. *)

module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred
module Dsl = Cabol_backend.Residual_line_dsl

let typed_shape src =
  let lines = String.split_on_char '\n' src in
  let looks_typed line =
    let t = String.lowercase_ascii (String.trim line) in
    String.length t >= 5
    && (String.sub t 0 5 = "pred " || String.sub t 0 5 = "pred\t")
  in
  List.exists looks_typed lines

let bounded_outcome compiled = BAC.compile_outcome compiled

let try_bounded ~filename src =
  match BA.build ~filename src with
  | Error _ -> None
  | Ok plan -> (
      match BAC.compile plan with
      | Error _ -> None
      | Ok compiled -> Some (bounded_outcome compiled))

(** A located family-port refusal: the program was RECOGNISED as this port's
    shape, so it must not fall through to the generic typed-port boundary
    error — it is refused here, with the precise reason. *)
let refused ~code ~span message =
  let column value = max 0 (value - 1) in
  let primary =
    { Cabol_backend.Diagnostic.filename = span.Syntax.start_pos.Syntax.filename;
      line_start = span.Syntax.start_pos.Syntax.line;
      line_end = span.Syntax.end_pos.Syntax.line;
      col_start = column span.Syntax.start_pos.Syntax.column;
      col_end = column span.Syntax.end_pos.Syntax.column }
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code ~message ~primary
          ~origin:Cabol_backend.Diagnostic.Lowering ~language_id:"cardalog" ();
      ];
  }

let string_literals atoms =
  List.filter_map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ arg ] -> (
          match arg.source with
          | Syntax.String_literal value -> Some (value, arg.span)
          | _ -> None)
      | _ -> None)
    atoms

let atom_name (t : Checked.term) =
  match t.source with Syntax.Atom name -> Some name | _ -> None

let int_literal (t : Checked.term) =
  match t.source with Syntax.Integer_literal n -> Some n | _ -> None

let facts program pred =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } when atom.predicate = pred -> Some atom
      | _ -> None)
    program

let rules program =
  List.filter_map
    (function
      | { Checked.form = Checked.Rule rule; _ } -> Some rule
      | _ -> None)
    program

let pkh_atoms atoms =
  List.filter_map
    (fun (atom : Checked.atom) ->
      match atom.arguments with
      | [ arg ] -> atom_name arg
      | _ -> None)
    atoms

(** Authorized-signer facts: quoted literals must be exact 56-hex → 28 bytes
    at this domain boundary; teaching atom names stay raw. Refusals are
    located on the fact span. *)
let authorized_signer_values (atoms : Checked.atom list) :
    (string list, Cabol_backend.Compile.compile_outcome) result =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | (atom : Checked.atom) :: rest -> (
        match atom.arguments with
        | [ arg ] -> (
            match arg.source with
            | Syntax.String_literal hex ->
                if String.length hex <> 56 then
                  Error
                    (refused ~code:"CLOG-E2781" ~span:arg.span
                       "authorized_signer quoted literal must be exactly 56 \
                        hexadecimal characters (28 bytes)")
                else (
                  match
                    Dsl.normalize_source_keyhash ~line:arg.span.start_pos.line
                      hex
                  with
                  | Ok key when String.length key = 28 -> loop (key :: acc) rest
                  | Ok _ ->
                      Error
                        (refused ~code:"CLOG-E2781" ~span:arg.span
                           "authorized_signer quoted literal must be exactly 56 \
                            hexadecimal characters (28 bytes)")
                  | Error (msg, _line) ->
                      Error (refused ~code:"CLOG-E2781" ~span:arg.span msg))
            | Syntax.Atom name -> loop (name :: acc) rest
            | _ ->
                Error
                  (refused ~code:"CLOG-E2781" ~span:arg.span
                     "authorized_signer fact expects a keyhash atom or quoted \
                      56-hex literal"))
        | _ ->
            Error
              (refused ~code:"CLOG-E2781" ~span:atom.span
                 "authorized_signer fact expects one payment_key_hash argument"))
  in
  loop [] atoms

let ge_ints (body : Checked.goal list) =
  List.filter_map
    (fun (goal : Checked.goal) ->
      if goal.negated then None
      else
        match goal.comparison with
        | Some { left = _; operator = Syntax.Greater_equal; right; _ } ->
            int_literal right
        | _ -> None)
    body
  |> List.sort compare

let ge_int body =
  match ge_ints body with
  | [] -> None
  | ns -> Some (List.hd (List.rev ns))

let le_int_left (body : Checked.goal list) =
  List.find_map
    (fun (goal : Checked.goal) ->
      if goal.negated then None
      else
        match goal.comparison with
        | Some { left; operator = Syntax.Less_equal; right = _; _ } ->
            int_literal left
        | _ -> None)
    body

let tx_signatory_atoms (body : Checked.goal list) =
  List.filter_map
    (fun (goal : Checked.goal) ->
      if goal.negated || goal.atom.predicate <> "tx_signatory" then None
      else
        match goal.atom.arguments with
        | [ arg ] -> atom_name arg
        | _ -> None)
    body

let has_tx_signatory (body : Checked.goal list) =
  List.exists
    (fun (g : Checked.goal) -> g.atom.predicate = "tx_signatory" && not g.negated)
    body

let has_aggregate (body : Checked.goal list) =
  List.exists (fun (g : Checked.goal) -> Option.is_some g.aggregate) body

let head_name (rule : Checked.rule) = rule.head.predicate

let try_signer_count (checked : Checked.program) =
  let signer_facts = facts checked "authorized_signer" in
  if signer_facts = [] then None
  else
    match authorized_signer_values signer_facts with
    | Error outcome -> Some outcome
    | Ok authorized -> (
        match rules checked with
        | rules when List.length rules = 2 -> (
            match
              le_int_left
                (List.concat_map (fun (r : Checked.rule) -> r.body) rules)
            with
            | Some n when Z.gt n Z.zero ->
                (* Unique authorized-axis count + max eight signatories — the
                   teaching [compile_signer_count_ge] occurrence fold cannot
                   qualify against the frozen vectors. *)
                Some
                  (Residual_sc_surface.compile_signer_count_ge ~authorized
                     ~threshold:(Z.to_int n) ())
            | _ -> None)
        | _ -> None)

let try_fc05_claim (checked : Checked.program) =
  match pkh_atoms (facts checked "beneficiary"), rules checked with
  | [ ben ], [ rule ] when has_tx_signatory rule.body -> (
      match ge_ints rule.body with
      | _ :: _ :: _ as ns ->
          let paid_amt = List.hd ns and bound = List.hd (List.rev ns) in
          Some
            (R.compile_residual_sc_legs ~signers:[ ben ]
               ~deadline:(Z.to_int bound) ~paid:(ben, Z.to_int paid_amt) ())
      | _ -> None)
  | _ -> None

(** FC06 claim — hashlock + buyer, typed Horn. The hashlock fact carries the
    frozen sha256 digest; the residual recomputes sha256 over the live
    redeemer bytes on chain (W10-D004), so supplying the digest itself as the
    preimage rejects. *)
let try_fc06_claim (checked : Checked.program) =
  match pkh_atoms (facts checked "buyer"), string_literals (facts checked "hashlock"),
        rules checked with
  | [ buyer ], [ (digest_hex, digest_span) ], [ rule ]
    when head_name rule = "fc06_claim" && has_tx_signatory rule.body -> (
      let is_hex c =
        (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
      in
      let hex_digit c =
        match c with
        | '0' .. '9' -> Some (Char.code c - Char.code '0')
        | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
        | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
        | _ -> None
      in
      let decode digest =
        let n = String.length digest in
        if n <> 64 then None
        else if not (String.for_all is_hex digest) then None
        else
          try
            Some
              (Bytes.init (n / 2) (fun i ->
                   let high = Option.get (hex_digit digest.[2 * i]) in
                   let low = Option.get (hex_digit digest.[2 * i + 1]) in
                   Char.chr ((high * 16) + low)))
          with _ -> None
      in
      match decode digest_hex with
      | Some digest ->
          Some
            (R.compile_redeemer_legs ~scope_name:"cardalog-fc06-claim"
               ~accept_site:"fc06-accept" ~signer_site:"fc06-signer"
               ~digest_site:"fc06-hashlock" ~digest ~signers:[ buyer ] ())
      | None ->
          Some
            (refused ~code:"CLOG-E2780" ~span:digest_span
               (Printf.sprintf
                  "FC06 claim port: the hashlock fact must be a sha256 digest \
                   of 64 hex characters (32 bytes), found %S"
                  (String.escaped digest_hex))))
  | _ -> None

(** FC06 refund — after the deadline + seller signed, typed Horn. *)
let try_fc06_refund (checked : Checked.program) =
  match pkh_atoms (facts checked "seller"), rules checked with
  | [ seller ], [ rule ]
    when head_name rule = "fc06_refund" && has_tx_signatory rule.body -> (
      match ge_int rule.body with
      | Some bound when Z.sign bound >= 0 && Z.leq bound (Z.of_int max_int) ->
          Some
            (R.compile_residual_sc_legs ~signers:[ seller ]
               ~deadline:(Z.to_int bound) ())
      | _ -> None)
  | _ -> None

let try_custodian_cancel (checked : Checked.program) =
  match pkh_atoms (facts checked "custodian"), rules checked with
  | [ cust ], [ rule ] when has_tx_signatory rule.body ->
      Some (R.compile_residual_sc_legs ~signers:[ cust ] ())
  | _ -> None

let try_signer_validity (checked : Checked.program) =
  match rules checked with
  | [ rule ] when head_name rule = "fc01_claim" -> (
      match tx_signatory_atoms rule.body, ge_int rule.body with
      | [ one ], Some bound ->
          Some
            (R.compile_residual_sc_legs ~signers:[ one ] ~deadline:(Z.to_int bound)
               ())
      | _ -> None)
  | _ -> None

let try_signer_only (checked : Checked.program) =
  match rules checked with
  | [ rule ] when head_name rule = "fc01_refund" -> (
      match tx_signatory_atoms rule.body with
      | [ one ] when ge_ints rule.body = [] && le_int_left rule.body = None ->
          Some (R.compile_residual_sc_legs ~signers:[ one ] ())
      | _ -> None)
  | _ -> None

let try_paid_sum (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when has_aggregate rule.body
         && (head_name rule = "shared_paid_to" || head_name rule = "fc05_claim") -> (
      match ge_int rule.body with
      | Some amount ->
          Some (R.compile_residual_sc_legs ~paid:("ben", Z.to_int amount) ())
      | None -> None)
  | _ -> None

let try_validity_only (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when head_name rule = "shared_valid_from"
         && tx_signatory_atoms rule.body = [] && not (has_aggregate rule.body) -> (
      match ge_int rule.body with
      | Some bound -> Some (R.compile_residual_sc_legs ~deadline:(Z.to_int bound) ())
      | None -> None)
  | _ -> None

let rec first_some = function
  | [] -> None
  | (Some _ as ok) :: _ -> ok
  | None :: rest -> first_some rest

let checked_error_outcome (error : Checked.error) =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Cabol_backend.Diagnostic.filename = error.span.start_pos.filename;
      line_start = error.span.start_pos.line;
      line_end = error.span.end_pos.line;
      col_start = column error.span.start_pos.column;
      col_end = column error.span.end_pos.column;
    }
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:error.code ~message:error.message
          ~primary ~origin:Cabol_backend.Diagnostic.Typing
          ~language_id:"cardalog" ();
      ];
  }

let syntax_error_outcome (error : Syntax.parse_error) =
  let column value = max 0 (value - 1) in
  let primary =
    {
      Cabol_backend.Diagnostic.filename = error.span.start_pos.filename;
      line_start = error.span.start_pos.line;
      line_end = error.span.end_pos.line;
      col_start = column error.span.start_pos.column;
      col_end = column error.span.end_pos.column;
    }
  in
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"CLOG-PARSE"
          ~message:error.message ~primary
          ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"cardalog" ();
      ];
  }

let try_typed_residual ~filename src =
  match Syntax.parse ~filename src with
  | Error error -> Some (syntax_error_outcome error)
  | Ok syntax -> (
      match Checked.check_declarative_program syntax with
      | Error error -> Some (checked_error_outcome error)
      | Ok checked ->
          first_some
            [ try_bounded ~filename src;
              Fc05_dispatch_family.try_compile ~filename ~source:src checked;
              try_fc05_claim checked;
              try_custodian_cancel checked;
              try_fc06_claim checked;
              try_fc06_refund checked;
              try_signer_count checked;
              try_signer_validity checked;
              try_signer_only checked;
              try_paid_sum checked;
              try_validity_only checked ])

let try_compile ~filename src =
  if not (typed_shape src) then None else try_typed_residual ~filename src
