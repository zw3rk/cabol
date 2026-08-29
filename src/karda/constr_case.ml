(** Constr-case programs on the Narrowing surface.

    Owns sources that declare Constr tags/arities alongside a datum record and
    state arms as [on <ConstrName>:] bodies. Builds a {!Constr_dispatch.plan}
    from declared record order and Constr declarations. *)

module S = Syntax
module F = Cabol_backend.Residual_sc_fragment
module D = Constr_dispatch

let ( let* ) = Result.bind

let error ~code ~span message = ({ Typed.code; span; message } : Typed.error)

let span_of_line line =
  { S.start_pos = { S.line; column = 1 }; S.end_pos = { S.line; column = 1 } }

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

let parse_case_body (sp : Narrowing.split) : (case_body, Typed.error) result =
  let lines = String.split_on_char '\n' sp.body in
  let constr_of name =
    List.find_opt
      (fun (c : Narrowing.constr_decl) -> String.equal c.constr_name name)
      sp.constrs
  in
  let rec scan i acc current =
    if i >= List.length lines then
      match current with
      | None ->
          Error
            (error ~code:"KARD-E2626" ~span:(span_of_line sp.first_line)
               "Constr-case body needs `on <Constr>:` arms and `other: reject`")
      | Some _ ->
          Error
            (error ~code:"KARD-E2626" ~span:(span_of_line (List.length lines))
               "Constr-case body ends without `other: reject \"...\"`")
    else
      let lineno = i + 1 in
      let raw = List.nth lines i in
      match significant raw with
      | None -> scan (i + 1) acc current
      | Some t ->
          if String.length t >= 3 && String.sub t 0 3 = "on " then
            match String.index_opt t ':' with
            | None ->
                Error
                  (error ~code:"KARD-E2626" ~span:(span_of_line lineno)
                     "expected `on <ConstrName>:`")
            | Some colon ->
                let name = trim (String.sub t 3 (colon - 3)) in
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
                   (error ~code:"KARD-E2626" ~span:(span_of_line lineno)
                      "expected `other: reject \"...\"`")
             | Some _, None ->
                 Error
                   (error ~code:"KARD-E2626" ~span:(span_of_line lineno)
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
                      let dup =
                        List.find_opt
                          (fun n ->
                            List.length (List.filter (( = ) n) named) > 1)
                          named
                      in
                      (match dup with
                       | Some n ->
                           Error
                             (error ~code:"KARD-E2603"
                                ~span:(span_of_line lineno)
                                (Printf.sprintf "duplicate `on %s:` arm" n))
                       | None ->
                           Ok { arms; reject_message; other_line = lineno })))
          else
            (match current with
             | None ->
                 Error
                   (error ~code:"KARD-E2626" ~span:(span_of_line lineno)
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

let path_ends_with path suffix =
  match List.rev path with
  | last :: _ -> String.equal last suffix
  | [] -> false

let is_validity_from_path path = path_ends_with path "from"

let is_signatories_path path = path_ends_with path "signatories"

let rec conjuncts env fuel (e : S.expr S.located) =
  match resolve_expr env fuel e with
  | Some { S.node = S.Boolean_and (l, r); _ } ->
      conjuncts env fuel l @ conjuncts env fuel r
  | Some e -> [ e ]
  | None -> [ e ]

let find_paid_beneficiary ~datum_bind ~datum_record ~arm_constr env fuel program =
  List.find_map
    (fun (st : S.statement S.located) ->
      match st.S.node with
      | S.Binding b -> (
          match resolve_expr env fuel b.S.value with
          | Some { S.node = S.Equality_each (l, r); _ } -> (
              let sides = [ resolve_expr env fuel l; resolve_expr env fuel r ] in
              let datum_side =
                List.find_map
                  (function
                    | Some { S.node = S.Projection p; _ } -> (
                        match
                          resolve_path ~datum_bind ~datum_record ~arm_constr p
                        with
                        | Ok (Datum_field _ as leaf) -> Some leaf
                        | _ -> None)
                    | _ -> None)
                  sides
              in
              let address_side =
                List.exists
                  (function
                    | Some { S.node = S.Projection p; _ } ->
                        path_ends_with p "address"
                        || path_ends_with p "credential"
                    | Some { S.node = S.Credential_each _; _ } -> true
                    | Some { S.node = S.Name _; _ } -> true
                    | _ -> false)
                  sides
              in
              if address_side then datum_side else None)
          | _ -> None)
      | _ -> None)
    program

let analyse_arm ~path ~sp ~datum_bind ~datum_record (arm : arm_source) =
  let arm_tag = arm.constr.constr_name in
  let arm_site kind span = site path (Printf.sprintf "%s-%s" arm_tag kind) span in
  (* Pad so Syntax.parse line numbers match the original source. The `on`
     header is at [header_line]; body statements begin on the next line. *)
  let padded =
    let pad = String.make arm.header_line '\n' in
    pad ^ arm.body_text
  in
  let* program =
    match S.parse padded with
    | Error pe ->
        Error
          (error ~code:"KARD-E2626" ~span:(span_of_line (arm.header_line + 1))
             (S.string_of_parse_error pe))
    | Ok p -> Ok p
  in
  let* () =
    Narrowing.typecheck_program ~redeemer_fields:arm.constr.constr_fields sp
      program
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
  let* () =
    List.fold_left
      (fun acc (part : S.expr S.located) ->
        let* () = acc in
        match resolve_expr env fuel part with
        | Some { S.node = S.Membership (needle, haystack); span; _ } -> (
            match resolve_expr env fuel haystack with
            | Some { S.node = S.Projection hp; _ } when is_signatories_path hp -> (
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
                fail span "signer membership haystack must be the signatories path")
        | Some { S.node = S.Greater_equal (left, right); span; _ } -> (
            match resolve_expr env fuel left, resolve_expr env fuel right with
            | Some { S.node = S.Projection lp; _ }, Some { S.node = S.Projection rp; _ }
              when is_validity_from_path lp -> (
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
                let left_lovelace =
                  match resolve_expr env fuel left with
                  | Some { S.node = S.Lovelace_of _; _ } -> true
                  | _ -> false
                in
                match left_lovelace, resolve_expr env fuel right with
                | true, Some { S.node = S.Projection rp; _ } -> (
                    match
                      resolve_path ~datum_bind ~datum_record
                        ~arm_constr:arm.constr rp
                    with
                    | Error msg -> fail span msg
                    | Ok (Datum_field _ as min_leaf) -> (
                        match
                          find_paid_beneficiary ~datum_bind ~datum_record
                            ~arm_constr:arm.constr env fuel program
                        with
                        | None ->
                            fail span
                              "paid threshold needs credential equality to a \
                               datum field"
                        | Some ben_leaf -> (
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
                                         "karda: claim minimum payout not met"
                                     });
                                Ok ()
                            | Error msg, _ | _, Error msg -> fail span msg))
                    | Ok _ -> fail span "paid threshold must name a datum field")
                | _ -> fail span "unsupported greater-equal conjunct in Constr arm"))
        | Some { S.node = S.Greater_than (left, right); span; _ } -> (
            match resolve_expr env fuel left, resolve_expr env fuel right with
            | Some { S.node = S.Projection lp; _ }, Some { S.node = S.Projection rp; _ }
              when is_validity_from_path lp -> (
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
                    | Ok (Redeemer_field _ as pre_leaf), Ok dig_leaf -> (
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
                          "sha256 equality needs a Constr preimage and a \
                           digest field"))
            | _ -> Ok ())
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
      checked_program = program }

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
        let* arms =
          List.fold_left
            (fun acc arm ->
              let* reversed = acc in
              let* a =
                analyse_arm ~path ~sp ~datum_bind:datum_n.bound
                  ~datum_record:datum_n.record arm
              in
              Ok (a :: reversed))
            (Ok []) case.arms
        in
        let arms = List.rev arms in
        let arity = List.length datum_n.record.fields in
        let proj = span_of_line sp.script_line in
        Ok
          { D.context_var = "ctx";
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

let outcome_of_error path (e : Typed.error) =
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
          ~language_id:"karda" ~origin:Cabol_backend.Diagnostic.Typing () ] }

let compile ~path (sp : Narrowing.split) =
  match parse_case_body sp with
  | Error e -> outcome_of_error path e
  | Ok case -> (
      match build_plan ~path sp case with
      | Error e -> outcome_of_error path e
      | Ok plan ->
          Constr_dispatch.compile_plan ~path ~name:"karda-constr-case" plan)

let try_compile ~path (sp : Narrowing.split) =
  if owns sp then Some (compile ~path sp) else None
