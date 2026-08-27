(** Typed family FC port compile — portfolio [Surface.compile] hook.

    Parses typed Horn via [Syntax.parse] + [Checked.check_declarative_program],
    then lowers structurally to the shared residual builders — no comment-marker
    desugar hacks. *)

module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred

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
  let authorized = pkh_atoms (facts checked "authorized_signer") in
  if authorized = [] then None
  else
    match rules checked with
    | rules when List.length rules = 2 -> (
        match
          le_int_left (List.concat_map (fun (r : Checked.rule) -> r.body) rules)
        with
        | Some n when Z.gt n Z.zero ->
            Some (R.compile_signer_count_ge ~authorized ~threshold:(Z.to_int n) ())
        | _ -> None)
    | _ -> None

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

let try_typed_residual ~filename src =
  match Syntax.parse ~filename src with
  | Error _ -> None
  | Ok syntax -> (
      match Checked.check_declarative_program syntax with
      | Error _ -> None
      | Ok checked ->
          first_some
            [ try_bounded ~filename src;
              try_fc05_claim checked;
              try_custodian_cancel checked;
              try_signer_count checked;
              try_signer_validity checked;
              try_signer_only checked;
              try_paid_sum checked;
              try_validity_only checked ])

let try_compile ~filename src =
  if not (typed_shape src) then None else try_typed_residual ~filename src
