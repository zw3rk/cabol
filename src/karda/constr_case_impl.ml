(** Constr-case programs on the Narrowing surface.

    Owns sources that declare Constr tags/arities alongside a datum record and
    state arms as [on <ConstrName>:] bodies. Builds a {!Constr_dispatch.plan}
    from declared record order and Constr declarations. *)

module S = Syntax
module F = Cabol_backend.Residual_sc_fragment
module D = Constr_dispatch
module L = Cabol_common.Ledger_v3

let ( let* ) = Result.bind

type staged_error = {
  detail : Typed.error;
  origin : Cabol_backend.Diagnostic.origin;
}

let error ?(origin = Cabol_backend.Diagnostic.Typing) ~code ~span message =
  { detail = ({ Typed.code; span; message } : Typed.error); origin }

let span_of_line line =
  { S.start_pos = { S.line; column = 1 }; S.end_pos = { S.line; column = 1 } }

let token_span line column length =
  { S.start_pos = { S.line; column };
    S.end_pos = { S.line; column = column + length } }

let trim s =
  let n = String.length s in
  let is_blank c = c = ' ' || c = '\t' || c = '\r' in
  let i = ref 0 in
  while !i < n && is_blank s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_blank s.[!j] do
    decr j
  done;
  String.sub s !i (!j - !i + 1)

let significant line =
  let t = trim line in
  if t = "" then None
  else if t.[0] = '%' then None
  else if String.length t > 1 && t.[0] = '/' && t.[1] = '/' then None
  else Some t

(** 1-based column of [needle] inside [raw], preferring the first match. *)
let column_of raw needle =
  match String.index_opt raw needle.[0] with
  | None -> 1
  | Some _ ->
      let n = String.length raw in
      let m = String.length needle in
      let rec find i =
        if i + m > n then 1
        else if String.sub raw i m = needle then i + 1
        else find (i + 1)
      in
      find 0

let expand_unexpected_character_span source (span : S.span) =
  if span.start_pos <> span.end_pos then span
  else
    match List.nth_opt (String.split_on_char '\n' source) (span.start_pos.line - 1)
    with
    | None -> span
    | Some line ->
        let first = span.start_pos.column - 1 in
        if first < 0 || first >= String.length line then span
        else
          let rec token_end index =
            if index >= String.length line then index
            else
              match line.[index] with
              | ' ' | '\t' | '\r' -> index
              | _ -> token_end (index + 1)
          in
          token_span span.start_pos.line span.start_pos.column
            (token_end first - first)

let owns (sp : Narrowing.split) = sp.constrs <> []

let loc_of_span path (span : S.span) : Cabol_common.Ast.loc =
  { filename = path;
    line_start = span.S.start_pos.S.line;
    line_end = span.S.end_pos.S.line;
    col_start = span.S.start_pos.S.column;
    col_end = span.S.end_pos.S.column }

let site path name span : F.site =
  { stable_name = name; loc = loc_of_span path span }

let datum_element_of = function
  | Cabol_common.Ledger_v3.Bytes | PubKeyHash | CurrencySymbol ->
      Some F.Datum_bytes
  | Integer | PosixTime | Lovelace -> Some F.Datum_int
  | Data | Address | Value -> None

type arm_source = {
  constr : Narrowing.constr_decl;
  body_text : string;
  header_line : int;
}

type case_body = {
  arms : arm_source list;
  reject_message : string;
  other_line : int;
}

(** Exact ledger paths rooted at the ScriptContext argument name. *)
let ledger_paths (sp : Narrowing.split) =
  let tx =
    match
      List.find_opt
        (fun (f : L.field) ->
          match f.L.ty with L.Record _ -> true | _ -> false)
        L.script_context.L.fields
    with
    | Some f -> f.L.name
    | None -> "tx"
  in
  let signatories =
    match
      List.find_opt
        (fun (f : L.field) -> f.L.index = Cabol_common.Plutus_v3.TxInfo.signatories)
        L.tx_info.L.fields
    with
    | Some f -> f.L.name
    | None -> "signatories"
  in
  let validity =
    match
      List.find_opt
        (fun (f : L.field) ->
          match f.L.ty with L.Record _ -> true | _ -> false)
        L.tx_info.L.fields
    with
    | Some f -> f.L.name
    | None -> "validity"
  in
  let from =
    match L.record "Interval" with
    | Some rec_ -> (
        match
          List.find_opt
            (fun (f : L.field) ->
              f.L.index = Cabol_common.Plutus_v3.Interval.lower_bound_idx)
            rec_.L.fields
        with
        | Some f -> f.L.name
        | None -> "from")
    | None -> "from"
  in
  let outputs =
    match
      List.find_opt
        (fun (f : L.field) -> f.L.index = Cabol_common.Plutus_v3.TxInfo.outputs)
        L.tx_info.L.fields
    with
    | Some f -> f.L.name
    | None -> "outputs"
  in
  let address = "address" in
  let value = "value" in
  ( [ sp.arg_name; tx; signatories ],
    [ sp.arg_name; tx; validity; from ],
    [ sp.arg_name; tx; outputs; address ],
    [ sp.arg_name; tx; outputs; value ] )

let exact_path path expected = List.equal String.equal path expected

let parse_case_body (sp : Narrowing.split) : (case_body, staged_error) result =
  let lines = String.split_on_char '\n' sp.body in
  let constr_of name =
    List.find_opt
      (fun (c : Narrowing.constr_decl) -> String.equal c.constr_name name)
      sp.constrs
  in
  let rec refuse_trailing i =
    if i >= List.length lines then Ok ()
    else
      let lineno = i + 1 in
      let raw = List.nth lines i in
      match significant raw with
      | None -> refuse_trailing (i + 1)
      | Some text ->
          let column = column_of raw text in
          Error
            (error ~origin:Cabol_backend.Diagnostic.Parser
               ~code:"KARD-E2626"
               ~span:(token_span lineno column (String.length text))
               "no significant content is allowed after `other: reject \"...\"`")
  in
  let rec scan i acc current =
    if i >= List.length lines then
      match current with
      | None ->
          Error
            (error ~origin:Cabol_backend.Diagnostic.Parser
               ~code:"KARD-E2626" ~span:(span_of_line sp.first_line)
               "Constr-case body needs `on <Constr>:` arms and `other: reject`")
      | Some _ ->
          Error
            (error ~origin:Cabol_backend.Diagnostic.Parser
               ~code:"KARD-E2626" ~span:(span_of_line (List.length lines))
               "Constr-case body ends without `other: reject \"...\"`")
    else
      let lineno = i + 1 in
      let raw = List.nth lines i in
      match significant raw with
      | None -> (
          (* Preserve blank/comment offsets inside an active arm so Syntax
             spans stay aligned with the original source. *)
          match current with
          | Some (c, buf, line) ->
              Buffer.add_char buf '\n';
              scan (i + 1) acc (Some (c, buf, line))
          | None -> scan (i + 1) acc current)
      | Some t ->
          if String.length t >= 3 && String.sub t 0 3 = "on " then
            match String.index_opt t ':' with
            | None ->
                Error
                  (error ~origin:Cabol_backend.Diagnostic.Parser
                     ~code:"KARD-E2626" ~span:(span_of_line lineno)
                     "expected `on <ConstrName>:`")
            | Some colon ->
                let name = trim (String.sub t 3 (colon - 3)) in
                let after = trim (String.sub t (colon + 1) (String.length t - colon - 1)) in
                if after <> "" then
                  let col = column_of raw after in
                  Error
                    (error ~origin:Cabol_backend.Diagnostic.Parser
                       ~code:"KARD-E2626"
                       ~span:(token_span lineno col (String.length after))
                       "no text is allowed after `on <ConstrName>:`")
                else
                  (match constr_of name with
                   | None ->
                       Error
                         (error ~code:"KARD-E2626" ~span:(span_of_line lineno)
                            (Printf.sprintf
                               "`on %s:` does not name a declared Constr" name))
                   | Some constr ->
                       let acc =
                         match current with
                         | None -> acc
                         | Some (c, buf, line) ->
                             { constr = c;
                               body_text = Buffer.contents buf;
                               header_line = line }
                             :: acc
                       in
                       let buf = Buffer.create 64 in
                       scan (i + 1) acc (Some (constr, buf, lineno)))
          else if String.length t >= 6 && String.sub t 0 6 = "other:" then
            let rest = trim (String.sub t 6 (String.length t - 6)) in
            let msg =
              if String.length rest >= 8 && String.sub rest 0 7 = "reject "
              then
                let q = trim (String.sub rest 7 (String.length rest - 7)) in
                if
                  String.length q >= 2 && q.[0] = '"'
                  && q.[String.length q - 1] = '"'
                then Some (String.sub q 1 (String.length q - 2))
                else None
              else None
            in
            (match msg, current with
             | None, _ ->
                 Error
                   (error ~origin:Cabol_backend.Diagnostic.Parser
                      ~code:"KARD-E2626" ~span:(span_of_line lineno)
                      "expected `other: reject \"...\"`")
             | Some _, None ->
                 Error
                   (error ~origin:Cabol_backend.Diagnostic.Parser
                      ~code:"KARD-E2626" ~span:(span_of_line lineno)
                      "`other:` requires at least one `on <Constr>:` arm")
             | Some reject_message, Some (c, buf, line) ->
                 let arms =
                   List.rev
                     ({ constr = c;
                        body_text = Buffer.contents buf;
                        header_line = line }
                     :: acc)
                 in
                 let named =
                   List.map
                     (fun (a : arm_source) -> a.constr.constr_name)
                     arms
                 in
                 let missing =
                   List.filter
                     (fun (c : Narrowing.constr_decl) ->
                       not (List.mem c.constr_name named))
                     sp.constrs
                 in
                 (match missing with
                  | c :: _ ->
                      Error
                        (error ~code:"KARD-E2626" ~span:(span_of_line c.line)
                           (Printf.sprintf
                              "declared Constr `%s` has no `on` arm"
                              c.constr_name))
                  | [] ->
                      let rec duplicate seen = function
                        | [] -> None
                        | (arm : arm_source) :: rest ->
                            if List.mem arm.constr.constr_name seen then Some arm
                            else duplicate (arm.constr.constr_name :: seen) rest
                      in
                      let dup = duplicate [] arms
                      in
                      (match dup with
                       | Some arm ->
                           Error
                             (error ~code:"KARD-E2603"
                                ~span:(span_of_line lineno)
                                (Printf.sprintf "duplicate `on %s:` arm"
                                   arm.constr.constr_name))
                       | None -> (
                           match refuse_trailing (i + 1) with
                           | Error e -> Error e
                           | Ok () ->
                               Ok
                                 { arms; reject_message; other_line = lineno }))))
          else
            (match current with
             | None ->
                 Error
                   (error ~origin:Cabol_backend.Diagnostic.Parser
                      ~code:"KARD-E2626" ~span:(span_of_line lineno)
                      "Constr-case body must begin with `on <ConstrName>:`")
             | Some (c, buf, line) ->
                 Buffer.add_string buf raw;
                 Buffer.add_char buf '\n';
                 scan (i + 1) acc (Some (c, buf, line)))
  in
  scan 0 [] None

type leaf =
  | Datum_field of Narrowing.rfield * int
  | Redeemer_field of Narrowing.constr_field * int

let resolve_path ~datum_bind ~(datum_record : Narrowing.record_decl)
    ~(arm_constr : Narrowing.constr_decl) (path : string list) =
  match path with
  | [ bind; field ] when String.equal bind datum_bind -> (
      match
        List.find_mapi
          (fun i (f : Narrowing.rfield) ->
            if String.equal f.name field then Some (f, i) else None)
          datum_record.fields
      with
      | Some (f, i) -> Ok (Datum_field (f, i))
      | None -> Error (Printf.sprintf "unknown datum field `%s`" field))
  | [ field ] -> (
      match
        List.find_mapi
          (fun i (f : Narrowing.constr_field) ->
            if String.equal f.name field then Some (f, i) else None)
          arm_constr.constr_fields
      with
      | Some (f, i) -> Ok (Redeemer_field (f, i))
      | None -> Error (Printf.sprintf "unknown Constr field `%s`" field))
  | _ -> Error "unsupported path"

let rec resolve_expr env fuel (e : S.expr S.located) =
  match e.S.node with
  | S.Name n -> (
      match List.assoc_opt n env with
      | Some v when fuel > 0 -> resolve_expr env (fuel - 1) v
      | _ -> Some e)
  | _ -> Some e

(* {1 R-K payload-bind equality operands}

   An [on]-arm require may compare one redeemer payload bind with the datum or
   a literal ([amount = d`expected], [choice = 1], [approver = d`beneficiary],
   [token = "pol"]). Exactly one side must be a redeemer field of the arm's
   declared Constr; the other side is a datum field or a compile-time
   literal. The classifier below resolves operand spellings; it never
   refuses — unrecognized spellings fall back to the pre-existing
   "unsupported conjunct" refusals so every previously rejected program keeps
   its diagnostic. *)

type payload_side =
  | P_redeemer of Narrowing.constr_field * int
  | P_datum of Narrowing.rfield * int
  | P_int_literal of Z.t
  | P_bytes_literal of string
  | P_other

let payload_side env fuel ~datum_bind ~datum_record ~arm_constr
    (e : S.expr S.located) : payload_side =
  let resolved path =
    match resolve_path ~datum_bind ~datum_record ~arm_constr path with
    | Ok (Redeemer_field (f, index)) -> P_redeemer (f, index)
    | Ok (Datum_field (f, index)) -> P_datum (f, index)
    | Error _ -> P_other
  in
  match resolve_expr env fuel e with
  | Some { S.node = S.Projection path; _ } -> resolved path
  | Some { S.node = S.Name name; _ } -> resolved [ name ]
  | Some { S.node = S.Integer_literal z; _ } -> P_int_literal z
  | Some { S.node = S.String_literal s; _ } -> P_bytes_literal s
  | _ -> P_other

let is_payload_operand = function
  | P_datum _ | P_int_literal _ | P_bytes_literal _ -> true
  | P_redeemer _ | P_other -> false

let field_of_leaf ~arm_tag path leaf =
  match leaf with
  | Datum_field (f, index) -> (
      match datum_element_of f.element with
      | None -> Error (Printf.sprintf "unsupported datum element for `%s`" f.name)
      | Some element ->
          Ok
            { D.index; element;
              site =
                { stable_name =
                    Printf.sprintf "%s-datum-%s" arm_tag f.name;
                  loc =
                    { filename = path; line_start = f.line; line_end = f.line;
                      col_start = f.column;
                      col_end = f.column + String.length f.name } };
              reject = "karda: datum field unreadable" })
  | Redeemer_field (f, index) -> (
      match datum_element_of f.element with
      | None ->
          Error
            (Printf.sprintf "unsupported Constr field element for `%s`" f.name)
      | Some element ->
          Ok
            { D.index; element;
              site =
                { stable_name =
                    Printf.sprintf "%s-redeemer-%s" arm_tag f.name;
                  loc =
                    { filename = path; line_start = f.line; line_end = f.line;
                      col_start = f.column;
                      col_end = f.column + String.length f.name } };
              reject = "karda: redeemer field unreadable" })

let rec conjuncts env fuel (e : S.expr S.located) =
  match resolve_expr env fuel e with
  | Some { S.node = S.Boolean_and (l, r); _ } ->
      conjuncts env fuel l @ conjuncts env fuel r
  | Some e -> [ e ]
  | None -> [ e ]

(** Exact paid shape:
    [lovelace' (+/ (outputs.value where (credential' outputs.address = datum.ben)))]
    Bound names are followed; no global program scan. *)
let match_paid_beneficiary ~datum_bind ~datum_record ~arm_constr
    ~outputs_address_path ~outputs_value_path env fuel
    (left : S.expr S.located) : leaf option =
  let projection_path e =
    match resolve_expr env fuel e with
    | Some { S.node = S.Projection p; _ } -> Some p
    | _ -> None
  in
  let credential_of_address e =
    match resolve_expr env fuel e with
    | Some { S.node = S.Credential_each inner; _ } -> (
        match projection_path inner with
        | Some p when exact_path p outputs_address_path -> true
        | _ -> false)
    | _ -> false
  in
  let datum_beneficiary e =
    match projection_path e with
    | Some p -> (
        match resolve_path ~datum_bind ~datum_record ~arm_constr p with
        | Ok (Datum_field _ as leaf) -> Some leaf
        | _ -> None)
    | None -> None
  in
  let mask_beneficiary mask =
    match resolve_expr env fuel mask with
    | Some { S.node = S.Equality_each (l, r); _ } -> (
        match credential_of_address l, datum_beneficiary r with
        | true, Some leaf -> Some leaf
        | _ -> (
            match credential_of_address r, datum_beneficiary l with
            | true, Some leaf -> Some leaf
            | _ -> None))
    | _ -> None
  in
  let filtered_value e =
    match resolve_expr env fuel e with
    | Some { S.node = S.Mask_where (values, mask); _ } -> (
        match projection_path values with
        | Some p when exact_path p outputs_value_path -> mask_beneficiary mask
        | _ -> None)
    | _ -> None
  in
  let summed e =
    match resolve_expr env fuel e with
    | Some { S.node = S.Reduction (S.Sum, inner); _ } -> filtered_value inner
    | _ -> None
  in
  match resolve_expr env fuel left with
  | Some { S.node = S.Lovelace_of inner; _ } -> summed inner
  | _ -> None

let analyse_arm ~path ~sp ~datum_bind ~datum_record
    ~signatories_path ~validity_from_path ~outputs_address_path
    ~outputs_value_path (arm : arm_source) =
  let arm_tag = arm.constr.constr_name in
  let arm_site kind span = site path (Printf.sprintf "%s-%s" arm_tag kind) span in
  (* Pad so Syntax.parse line numbers match the original source. The `on`
     header is at [header_line]; body statements begin on the next line.
     Blank/comment lines inside the arm are already represented as newlines
     in [body_text]. *)
  let padded =
    let pad = String.make arm.header_line '\n' in
    pad ^ arm.body_text
  in
  let* program =
    match S.parse padded with
    | Error pe ->
        (* Padding makes [pe.span] absolute in the original source. *)
        let span =
          if String.equal pe.message "unexpected character" then
            expand_unexpected_character_span padded pe.span
          else pe.span
        in
        Error
          (error ~origin:Cabol_backend.Diagnostic.Parser
             ~code:"KARD-E2626" ~span pe.message)
    | Ok p -> Ok p
  in
  let* () =
    match
      Narrowing.typecheck_program ~redeemer_fields:arm.constr.constr_fields sp
        program
    with
    | Ok () -> Ok ()
    | Error detail ->
        Error { detail; origin = Cabol_backend.Diagnostic.Typing }
  in
  let* require =
    let requires_and_rest =
      List.mapi
        (fun i (st : S.statement S.located) -> (i, st))
        program
    in
    let require_idxs =
      List.filter_map
        (fun (i, (st : S.statement S.located)) ->
          match st.S.node with
          | S.Require r -> Some (i, r, st.S.span)
          | _ -> None)
        requires_and_rest
    in
    match require_idxs with
    | [] ->
        Error
          (error ~code:"KARD-E2626" ~span:(span_of_line arm.header_line)
             "each `on` arm needs exactly one terminal require")
    | _ :: _ :: _ ->
        Error
          (error ~code:"KARD-E2626" ~span:(span_of_line arm.header_line)
             "each `on` arm must have exactly one require")
    | [ (idx, r, _) ] ->
        if idx <> List.length program - 1 then
          Error
            (error ~code:"KARD-E2626" ~span:r.S.message.S.span
               "the require must be the final statement of the arm; trailing \
                statements are refused")
        else Ok r
  in
  let env =
    List.filter_map
      (fun (st : S.statement S.located) ->
        match st.S.node with
        | S.Binding b -> Some (b.S.name.S.node, b.S.value)
        | _ -> None)
      program
  in
  let fuel = List.length env + 2 in
  let parts = conjuncts env fuel require.S.predicate in
  let ops = ref [] in
  let fail span message = Error (error ~code:"KARD-E2626" ~span message) in
  let add op = ops := op :: !ops in
  (* Source-map names must be unique per arm; an arm may bind several
     payload equalities, so each op's site name carries the compared
     redeemer field and its source-order ordinal. *)
  let payload_eq_seq = ref 0 in
  (* R-K: lower one payload-bind equality ([r`field = d`field|literal]). The
     redeemer side was selected by the caller; element agreement with the
     other side is checked here, so a mismatch is a located source diagnostic
     (KARD-E2627) rather than a runtime surprise. *)
  let payload_eq span (redeemer_leaf : leaf) (other : payload_side) =
    let element_name_of_leaf = function
      | Redeemer_field (f, _) | Datum_field (f, _) -> L.element_name f.element
    in
    let mismatch right_name =
      Error
        (error ~code:"KARD-E2627" ~span
           (Printf.sprintf "payload equality compares %s with %s"
              (element_name_of_leaf redeemer_leaf)
              right_name))
    in
    match field_of_leaf ~arm_tag path redeemer_leaf with
    | Error msg -> fail span msg
    | Ok redeemer -> (
        let site =
          let seq = !payload_eq_seq in
          payload_eq_seq := seq + 1;
          arm_site
            (Printf.sprintf "%s-payload-eq-%d" redeemer.site.stable_name seq)
            span
        in
        let reject = "karda: redeemer payload mismatch" in
        let datum_operand ~wants dleaf =
          match field_of_leaf ~arm_tag path dleaf with
          | Error msg -> fail span msg
          | Ok ({ D.element = actual; _ } as operand) when actual = wants ->
              add (D.Payload_eq { redeemer; operand = D.Datum_field operand;
                                  site; reject });
              Ok ()
          | Ok _ -> mismatch (element_name_of_leaf dleaf)
        in
        match (redeemer.element, other) with
        | F.Datum_int, P_datum (df, di) ->
            datum_operand ~wants:F.Datum_int (Datum_field (df, di))
        | F.Datum_bytes, P_datum (df, di) ->
            datum_operand ~wants:F.Datum_bytes (Datum_field (df, di))
        | F.Datum_int, P_int_literal z ->
            if Z.fits_int z then (
              add
                (D.Payload_eq
                   { redeemer; operand = D.Int_literal (Z.to_int z);
                     site; reject });
              Ok ())
            else
              Error
                (error ~code:"KARD-E2615" ~span
                   "the payload literal is outside the host integer domain")
        | F.Datum_bytes, P_bytes_literal s ->
            add
              (D.Payload_eq
                 { redeemer; operand = D.Bytes_literal (Bytes.of_string s);
                   site; reject });
            Ok ()
        | F.Datum_int, P_bytes_literal _ -> mismatch "a byte-string literal"
        | F.Datum_bytes, P_int_literal _ -> mismatch "an integer literal"
        (* The arm selector admits only [is_payload_operand] others; the
           residual cases are unreachable and fail closed. *)
        | _, (P_other | P_redeemer _) ->
            mismatch "an unsupported operand spelling")
  in
  let* () =
    List.fold_left
      (fun acc (part : S.expr S.located) ->
        let* () = acc in
        match resolve_expr env fuel part with
        | Some { S.node = S.Membership (needle, haystack); span; _ } -> (
            match resolve_expr env fuel haystack with
            | Some { S.node = S.Projection hp; _ }
              when exact_path hp signatories_path -> (
                match resolve_expr env fuel needle with
                | Some { S.node = S.Projection np; _ } -> (
                    match
                      resolve_path ~datum_bind ~datum_record
                        ~arm_constr:arm.constr np
                    with
                    | Error msg -> fail span msg
                    | Ok (Datum_field _ as leaf) -> (
                        match field_of_leaf ~arm_tag path leaf with
                        | Error msg -> fail span msg
                        | Ok field ->
                            add
                              (D.Signer_bound
                                 { field;
                                   site = arm_site "signer" span;
                                   reject = "karda: required signer absent" });
                            Ok ())
                    | Ok _ ->
                        fail span "signer membership must name a datum field")
                | _ -> fail span "signer membership needle must be a datum path")
            | _ ->
                fail span
                  "signer membership haystack must be the exact signatories \
                   path")
        | Some { S.node = S.Greater_equal (left, right); span; _ } -> (
            match resolve_expr env fuel left, resolve_expr env fuel right with
            | Some { S.node = S.Projection lp; _ }, Some { S.node = S.Projection rp; _ }
              when exact_path lp validity_from_path -> (
                match
                  resolve_path ~datum_bind ~datum_record ~arm_constr:arm.constr rp
                with
                | Error msg -> fail span msg
                | Ok leaf -> (
                    match field_of_leaf ~arm_tag path leaf with
                    | Error msg -> fail span msg
                    | Ok field ->
                        add
                          (D.Validity_ge
                             { field;
                               site = arm_site "validity-ge" span;
                               reject = "karda: validity starts too early" });
                        Ok ()))
            | _ -> (
                match
                  match_paid_beneficiary ~datum_bind ~datum_record
                    ~arm_constr:arm.constr ~outputs_address_path
                    ~outputs_value_path env fuel left,
                  resolve_expr env fuel right
                with
                | Some ben_leaf, Some { S.node = S.Projection rp; _ } -> (
                    match
                      resolve_path ~datum_bind ~datum_record
                        ~arm_constr:arm.constr rp
                    with
                    | Error msg -> fail span msg
                    | Ok (Datum_field _ as min_leaf) -> (
                        match
                          field_of_leaf ~arm_tag path ben_leaf,
                          field_of_leaf ~arm_tag path min_leaf
                        with
                        | Ok beneficiary, Ok minimum ->
                            add
                              (D.Paid_bound
                                 { beneficiary; minimum;
                                   site = arm_site "paid" span;
                                   reject =
                                     "karda: claim minimum payout not met" });
                            Ok ()
                        | Error msg, _ | _, Error msg -> fail span msg)
                    | Ok _ -> fail span "paid threshold must name a datum field")
                | None, _ ->
                    fail span
                      "paid threshold must be lovelace of the sum of \
                       outputs.value filtered by credential of \
                       outputs.address equal to a datum field"
                | _, _ ->
                    fail span "unsupported greater-equal conjunct in Constr arm"))
        | Some { S.node = S.Greater_than (left, right); span; _ } -> (
            match resolve_expr env fuel left, resolve_expr env fuel right with
            | Some { S.node = S.Projection lp; _ }, Some { S.node = S.Projection rp; _ }
              when exact_path lp validity_from_path -> (
                match
                  resolve_path ~datum_bind ~datum_record ~arm_constr:arm.constr rp
                with
                | Error msg -> fail span msg
                | Ok leaf -> (
                    match field_of_leaf ~arm_tag path leaf with
                    | Error msg -> fail span msg
                    | Ok field ->
                        add
                          (D.Validity_gt
                             { field;
                               site = arm_site "validity-gt" span;
                               reject =
                                 "karda: validity not strictly after deadline"
                             });
                        Ok ()))
            | _ -> fail span "unsupported greater-than conjunct in Constr arm")
        | Some { S.node = S.Equality_each (left, right); span; _ } -> (
            let sides = (resolve_expr env fuel left, resolve_expr env fuel right) in
            match sides with
            | Some { S.node = S.Sha256_of pre; _ }, Some { S.node = S.Projection dp; _ }
            | Some { S.node = S.Projection dp; _ }, Some { S.node = S.Sha256_of pre; _ }
              -> (
                let pre_path =
                  match resolve_expr env fuel pre with
                  | Some { S.node = S.Projection p; _ } -> Ok p
                  | Some { S.node = S.Name n; _ } -> Ok [ n ]
                  | _ -> Error "preimage path"
                in
                match pre_path with
                | Error msg -> fail span msg
                | Ok pp -> (
                    match
                      resolve_path ~datum_bind ~datum_record
                        ~arm_constr:arm.constr pp,
                      resolve_path ~datum_bind ~datum_record
                        ~arm_constr:arm.constr dp
                    with
                    | Ok (Redeemer_field _ as pre_leaf), Ok (Datum_field _ as dig_leaf)
                      -> (
                        match
                          field_of_leaf ~arm_tag path pre_leaf,
                          field_of_leaf ~arm_tag path dig_leaf
                        with
                        | Ok preimage, Ok digest ->
                            add
                              (D.Sha256_eq
                                 { preimage; digest;
                                   site = arm_site "hashlock" span;
                                   reject = "karda: hashlock mismatch" });
                            Ok ()
                        | Error msg, _ | _, Error msg -> fail span msg)
                    | _ ->
                        fail span
                          "sha256 equality needs a redeemer preimage and a \
                           datum digest field"))
            | _ -> (
                (* R-K payload-bind equality: one redeemer field compared
                   with the datum or a literal. Every spelling without a
                   redeemer payload side keeps the historical refusal —
                   including datum-datum equalities, whose diagnostic is
                   pinned by test_constr_case_review. *)
                let side_of e =
                  payload_side env fuel ~datum_bind ~datum_record
                    ~arm_constr:arm.constr e
                in
                match (side_of left, side_of right) with
                | (P_redeemer (rf, ri), other)
                  when is_payload_operand other ->
                    payload_eq span (Redeemer_field (rf, ri)) other
                | (other, P_redeemer (rf, ri))
                  when is_payload_operand other ->
                    payload_eq span (Redeemer_field (rf, ri)) other
                | P_redeemer _, P_redeemer _ ->
                    Error
                      (error ~code:"KARD-E2628" ~span
                         "payload equality must bind exactly one redeemer \
                          field; both sides are redeemer fields")
                | _ ->
                    fail span
                      "unsupported equality conjunct in Constr arm (only \
                       sha256 preimage = datum digest is lowered)"))
        | Some { span; _ } -> fail span "unsupported conjunct in Constr arm"
        | None -> fail part.S.span "unresolvable conjunct in Constr arm")
      (Ok ()) parts
  in
  let redeemer_fields =
    List.filter_map
      (fun (index, (f : Narrowing.constr_field)) ->
        match datum_element_of f.element with
        | None -> None
        | Some element ->
            Some
              { D.index; element;
                site =
                  { stable_name =
                      Printf.sprintf "%s-redeemer-%s" arm_tag f.name;
                    loc =
                      { filename = path; line_start = f.line; line_end = f.line;
                        col_start = f.column;
                        col_end = f.column + String.length f.name } };
                reject = "karda: redeemer field unreadable" })
      (List.mapi (fun i f -> (i, f)) arm.constr.constr_fields)
  in
  let header_span = span_of_line arm.header_line in
  Ok
    { D.constr_tag = arm.constr.tag;
      constr_arity = List.length arm.constr.constr_fields;
      constr_site = arm_site "constr" header_span;
      redeemer_fields;
      ops = List.rev !ops;
      terminal_site = arm_site "accept" require.S.message.S.span;
      validated_program = program }

let build_plan ~path (sp : Narrowing.split) (case : case_body) =
  match
    List.find_opt
      (fun (n : Narrowing.arg_narrowing) -> n.subject = `Datum)
      sp.arg_narrowings
  with
  | None ->
      Error
        (error ~code:"KARD-E2626" ~span:(span_of_line sp.first_line)
           "Constr-case requires a Spending datum narrowing")
  | Some datum_n ->
      if sp.script_variant <> "Spending" then
        Error
          (error ~code:"KARD-E2626" ~span:(span_of_line sp.script_line)
             "Constr-case currently supports Spending only")
      else
        let signatories_path, validity_from_path, outputs_address_path,
            outputs_value_path =
          ledger_paths sp
        in
        let* arms =
          List.fold_left
            (fun acc arm ->
              let* reversed = acc in
              let* a =
                analyse_arm ~path ~sp ~datum_bind:datum_n.bound
                  ~datum_record:datum_n.record ~signatories_path
                  ~validity_from_path ~outputs_address_path ~outputs_value_path
                  arm
              in
              Ok (a :: reversed))
            (Ok []) case.arms
        in
        let arms = List.rev arms in
        let arity = List.length datum_n.record.fields in
        let proj = span_of_line sp.script_line in
        Ok
          { D.context_var = sp.arg_name;
            scope_id = "karda-constr-case";
            datum_constr_tag = 0;
            datum_constr_arity = arity;
            datum_guard_site = site path "datum-constr" proj;
            datum_guard_reject = "karda: datum constructor shape mismatch";
            projection_site = site path "redeemer-projection" proj;
            dispatch_site =
              site path "constr-dispatch" (span_of_line case.other_line);
            reject = case.reject_message;
            arms }

let outcome_of_staged_error path (error : staged_error) =
  let e = error.detail in
  let primary : Cabol_backend.Diagnostic.loc =
    { filename = path;
      line_start = e.span.S.start_pos.S.line;
      line_end = e.span.S.end_pos.S.line;
      col_start = e.span.S.start_pos.S.column;
      col_end = e.span.S.end_pos.S.column }
  in
  { Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [ Cabol_backend.Diagnostic.error ~code:e.code ~message:e.message ~primary
          ~language_id:"karda" ~origin:error.origin () ] }

let outcome_of_error path (detail : Typed.error) =
  outcome_of_staged_error path
    { detail; origin = Cabol_backend.Diagnostic.Typing }

let compile_for_output_with ?requested_optimization ~path ~output_file (sp : Narrowing.split) =
  match parse_case_body sp with
  | Error e -> outcome_of_staged_error path e
  | Ok case -> (
      match build_plan ~path sp case with
      | Error e -> outcome_of_staged_error path e
      | Ok plan ->
          Constr_dispatch_impl.compile_plan_for_output_with ?requested_optimization ~path ~output_file
            ~name:"karda-constr-case" plan)

let compile_for_output ~path ~output_file __p1 =
  compile_for_output_with ~path ~output_file __p1

let compile_with ?requested_optimization ~path (sp : Narrowing.split) =
  compile_for_output_with ?requested_optimization ~path ~output_file:(path ^ ".uplc") sp

let compile ~path __p1 =
  compile_with ~path __p1

let try_compile_with ?requested_optimization ~path (sp : Narrowing.split) =
  if owns sp then Some (compile_with ?requested_optimization ~path sp) else None
let try_compile ~path __p1 =
  try_compile_with ~path __p1

