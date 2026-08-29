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

let head_name (rule : Checked.rule) = rule.head.predicate

(** Exact residual admission: declaration/fact inventory, single rule, no
    deferred recursion/negation/self-call, exact body goal kinds, and the
    checked term identities that the residual consumes (variable flow,
    aggregate source/target, comparison operands). Predicate/arity slots alone
    are insufficient. *)
let sorted_unique names = List.sort_uniq String.compare names

let declaration_names (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Predicate declaration; _ } ->
          Some declaration.name
      | _ -> None)
    checked
  |> sorted_unique

let fact_predicate_names (checked : Checked.program) =
  List.filter_map
    (function
      | { Checked.form = Checked.Fact atom; _ } -> Some atom.predicate
      | _ -> None)
    checked
  |> sorted_unique

let no_positive_recursion (checked : Checked.program) =
  match Planner.positive_recursion_predicates checked with
  | Ok [] -> true
  | Ok _ | Error _ -> false

let no_negated_goals (body : Checked.goal list) =
  List.for_all (fun (g : Checked.goal) -> not g.negated) body

let no_head_self_call (rule : Checked.rule) =
  let head = head_name rule in
  List.for_all
    (fun (g : Checked.goal) -> not (String.equal g.atom.predicate head))
    rule.body

let exact_name_set actual expected =
  sorted_unique actual = sorted_unique expected

type term_id =
  | Tid_var of string
  | Tid_atom of string
  | Tid_int of Z.t
  | Tid_string of string

let term_id (t : Checked.term) =
  match t.source with
  | Syntax.Variable name -> Some (Tid_var name)
  | Syntax.Atom name -> Some (Tid_atom name)
  | Syntax.Integer_literal n -> Some (Tid_int n)
  | Syntax.String_literal s -> Some (Tid_string s)
  | Syntax.Compound _ -> None

let same_term (a : Checked.term) (b : Checked.term) =
  match term_id a, term_id b with
  | Some x, Some y -> x = y
  | _ -> false

let sole_arg (atom : Checked.atom) =
  match atom.arguments with
  | [ term ] -> Some term
  | _ -> None

let nth_arg (atom : Checked.atom) index =
  match List.nth_opt atom.arguments index with
  | Some term -> Some term
  | None -> None

let key_string (t : Checked.term) =
  match term_id t with
  | Some (Tid_atom name) -> Some name
  | _ -> None

(** Ground a key variable via a unary fact predicate, or accept an atom
    literal that equals that fact. A mismatched atom (e.g. head [attacker]
    with fact [buyer(buyer)]) must refuse — never launder the fact into an
    unrelated residual while the rule names a different key. *)
let resolve_key ~fact_pred (checked : Checked.program) (t : Checked.term) =
  match pkh_atoms (facts checked fact_pred), term_id t with
  | [ fact_name ], Some (Tid_atom name) when String.equal name fact_name ->
      Some name
  | [ fact_name ], Some (Tid_var _) -> Some fact_name
  | _ -> None

type body_slot =
  | Atom_slot of { predicate : string; arity : int }
  | Sum_slot of { relation : string }
  | Count_slot of { relation : string }
  | Comparison_ge_slot
  | Comparison_le_left_int_slot

let matches_slot (goal : Checked.goal) = function
  | Atom_slot { predicate; arity } ->
      Option.is_none goal.aggregate
      && Option.is_none goal.comparison
      && String.equal goal.atom.predicate predicate
      && List.length goal.atom.arguments = arity
  | Sum_slot { relation } -> (
      match goal.aggregate with
      | Some (Checked.Sum _) ->
          Option.is_none goal.comparison
          && String.equal goal.atom.predicate relation
      | _ -> false)
  | Count_slot { relation } -> (
      match goal.aggregate with
      | Some (Checked.Count _) ->
          Option.is_none goal.comparison
          && String.equal goal.atom.predicate relation
      | _ -> false)
  | Comparison_ge_slot -> (
      match goal.comparison with
      | Some { operator = Syntax.Greater_equal; _ } ->
          Option.is_none goal.aggregate
      | _ -> false)
  | Comparison_le_left_int_slot -> (
      match goal.comparison with
      | Some { operator = Syntax.Less_equal; left; _ } ->
          Option.is_none goal.aggregate && Option.is_some (int_literal left)
      | _ -> false)

let exact_body (body : Checked.goal list) (slots : body_slot list) =
  List.length body = List.length slots
  && List.for_all2 matches_slot body slots

let residual_program_ok (checked : Checked.program) (rule : Checked.rule)
    ~declarations ~fact_predicates ~body_slots ~required_head =
  String.equal (head_name rule) required_head
  && exact_name_set (declaration_names checked) declarations
  && exact_name_set (fact_predicate_names checked) fact_predicates
  && List.length (rules checked) = 1
  && no_positive_recursion checked
  && no_negated_goals rule.body
  && no_head_self_call rule
  && exact_body rule.body body_slots

let try_signer_count (checked : Checked.program) =
  (* Frozen FC03-shaped teaching residual with term flow:
     present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).
     threshold_met(Count) :- count(present(_), Count), N <= Count. *)
  let signer_facts = facts checked "authorized_signer" in
  if signer_facts = [] then None
  else
    match authorized_signer_values signer_facts with
    | Error outcome -> Some outcome
    | Ok authorized -> (
        match rules checked with
        | [ rule_a; rule_b ]
          when exact_name_set (declaration_names checked)
                 [
                   "tx_signatory";
                   "authorized_signer";
                   "present";
                   "threshold_met";
                 ]
               && exact_name_set (fact_predicate_names checked)
                    [ "authorized_signer" ]
               && no_positive_recursion checked
               && List.for_all
                    (fun (r : Checked.rule) ->
                      no_negated_goals r.body && no_head_self_call r)
                    [ rule_a; rule_b ] -> (
            let present_rule, threshold_rule =
              if
                String.equal (head_name rule_a) "present"
                && String.equal (head_name rule_b) "threshold_met"
              then rule_a, rule_b
              else if
                String.equal (head_name rule_a) "threshold_met"
                && String.equal (head_name rule_b) "present"
              then rule_b, rule_a
              else rule_a, rule_b
            in
            let present_flow =
              match
                ( sole_arg present_rule.head,
                  present_rule.body,
                  exact_body present_rule.body
                    [
                      Atom_slot { predicate = "authorized_signer"; arity = 1 };
                      Atom_slot { predicate = "tx_signatory"; arity = 1 };
                    ] )
              with
              | Some head_key, [ auth_goal; sig_goal ], true -> (
                  match sole_arg auth_goal.atom, sole_arg sig_goal.atom with
                  | Some auth_key, Some sig_key
                    when same_term head_key auth_key && same_term head_key sig_key
                    ->
                      true
                  | _ -> false)
              | _ -> false
            in
            let threshold_flow =
              match
                ( sole_arg threshold_rule.head,
                  threshold_rule.body,
                  exact_body threshold_rule.body
                    [
                      Count_slot { relation = "present" };
                      Comparison_le_left_int_slot;
                    ] )
              with
              | Some head_count, [ count_goal; cmp_goal ], true -> (
                  match count_goal.aggregate, cmp_goal.comparison with
                  | ( Some (Checked.Count { result; _ }),
                      Some { left; operator = Syntax.Less_equal; right; _ } )
                    when same_term head_count result && same_term result right ->
                      (match int_literal left with
                       | Some n when Z.gt n Z.zero -> Some n
                       | _ -> None)
                  | _ -> None)
              | _ -> None
            in
            if present_flow then
              match threshold_flow with
              | Some n ->
                  Some
                    (Residual_sc_surface.compile_signer_count_ge ~authorized
                       ~threshold:(Z.to_int n) ())
              | None -> None
            else None)
        | _ -> None)

let try_fc05_claim (checked : Checked.program) =
  match pkh_atoms (facts checked "beneficiary"), rules checked with
  | [ ben_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declarations:
             [
               "tx_signatory";
               "beneficiary";
               "tx_validity_lower";
               "tx_output";
               "fc05_claim";
             ]
           ~fact_predicates:[ "beneficiary" ]
           ~body_slots:
             [
               Atom_slot { predicate = "beneficiary"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Sum_slot { relation = "tx_output" };
               Comparison_ge_slot;
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc05_claim" -> (
      match rule.head.arguments, rule.body with
      | ( [ head_paid; head_lower ],
          [ ben_goal; sig_goal; sum_goal; paid_cmp; lower_goal; lower_cmp ] ) -> (
          match
            ( sole_arg ben_goal.atom,
              sole_arg sig_goal.atom,
              sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              paid_cmp.comparison,
              sole_arg lower_goal.atom,
              lower_cmp.comparison )
          with
          | ( Some ben_key,
              Some sig_key,
              Some (Checked.Sum { value; result; _ }),
              Some out_payee,
              Some out_amount,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  _;
                },
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term ben_key sig_key
                 && same_term ben_key out_payee
                 && same_term out_amount value
                 && same_term result paid_left
                 && same_term result head_paid
                 && same_term lower_key lower_left
                 && same_term lower_key head_lower -> (
              match
                ( resolve_key ~fact_pred:"beneficiary" checked ben_key,
                  int_literal paid_right,
                  int_literal lower_right )
              with
              | Some ben, Some paid_amt, Some bound
                when String.equal ben ben_fact ->
                  Some
                    (R.compile_residual_sc_legs ~signers:[ ben ]
                       ~deadline:(Z.to_int bound)
                       ~paid:(ben, Z.to_int paid_amt) ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 claim — hashlock + buyer, typed Horn. The hashlock fact carries the
    frozen sha256 digest; the residual recomputes sha256 over the live
    redeemer bytes on chain (W10-D004), so supplying the digest itself as the
    preimage rejects. *)
let try_fc06_claim (checked : Checked.program) =
  match
    ( pkh_atoms (facts checked "buyer"),
      string_literals (facts checked "hashlock"),
      rules checked )
  with
  | [ buyer_fact ], [ (digest_hex, digest_span) ], [ rule ]
    when residual_program_ok checked rule
           ~declarations:
             [ "tx_signatory"; "buyer"; "hashlock"; "fc06_claim" ]
           ~fact_predicates:[ "buyer"; "hashlock" ]
           ~body_slots:
             [
               Atom_slot { predicate = "buyer"; arity = 1 };
               Atom_slot { predicate = "hashlock"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
             ]
           ~required_head:"fc06_claim" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ buyer_goal; hash_goal; sig_goal ] -> (
          match
            ( sole_arg buyer_goal.atom,
              sole_arg hash_goal.atom,
              sole_arg sig_goal.atom )
          with
          | Some buyer_key, Some _digest_var, Some sig_key
            when same_term head_key buyer_key && same_term head_key sig_key -> (
              match resolve_key ~fact_pred:"buyer" checked head_key with
              | Some buyer when String.equal buyer buyer_fact -> (
                  let is_hex c =
                    (c >= '0' && c <= '9')
                    || (c >= 'a' && c <= 'f')
                    || (c >= 'A' && c <= 'F')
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
                               let high =
                                 Option.get (hex_digit digest.[2 * i])
                               in
                               let low =
                                 Option.get (hex_digit digest.[2 * i + 1])
                               in
                               Char.chr ((high * 16) + low)))
                      with _ -> None
                  in
                  match decode digest_hex with
                  | Some digest ->
                      Some
                        (R.compile_redeemer_legs
                           ~scope_name:"cardalog-fc06-claim"
                           ~accept_site:"fc06-accept" ~signer_site:"fc06-signer"
                           ~digest_site:"fc06-hashlock" ~digest
                           ~signers:[ buyer ] ())
                  | None ->
                      Some
                        (refused ~code:"CLOG-E2780" ~span:digest_span
                           (Printf.sprintf
                              "FC06 claim port: the hashlock fact must be a \
                               sha256 digest of 64 hex characters (32 bytes), \
                               found %S"
                              (String.escaped digest_hex))))
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** FC06 refund — after the deadline + seller signed, typed Horn. *)
let try_fc06_refund (checked : Checked.program) =
  match pkh_atoms (facts checked "seller"), rules checked with
  | [ seller_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declarations:
             [
               "tx_signatory";
               "seller";
               "tx_validity_lower";
               "fc06_refund";
             ]
           ~fact_predicates:[ "seller" ]
           ~body_slots:
             [
               Atom_slot { predicate = "seller"; arity = 1 };
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc06_refund" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ seller_goal; sig_goal; lower_goal; cmp_goal ] -> (
          match
            ( sole_arg seller_goal.atom,
              sole_arg sig_goal.atom,
              sole_arg lower_goal.atom,
              cmp_goal.comparison )
          with
          | ( Some seller_key,
              Some sig_key,
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term head_key seller_key
                 && same_term head_key sig_key
                 && same_term lower_key lower_left -> (
              match
                ( resolve_key ~fact_pred:"seller" checked head_key,
                  int_literal lower_right )
              with
              | Some seller, Some bound
                when String.equal seller seller_fact
                     && Z.sign bound >= 0
                     && Z.leq bound (Z.of_int max_int) ->
                  Some
                    (R.compile_residual_sc_legs ~signers:[ seller ]
                       ~deadline:(Z.to_int bound) ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_custodian_cancel (checked : Checked.program) =
  (* Retained fallback positive admits only [cancel]. [fc05_cancel] has its
     dedicated dispatch/cancel route. *)
  match pkh_atoms (facts checked "custodian"), rules checked with
  | [ cust_fact ], [ rule ]
    when residual_program_ok checked rule
           ~declarations:[ "tx_signatory"; "custodian"; "cancel" ]
           ~fact_predicates:[ "custodian" ]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "custodian"; arity = 1 };
             ]
           ~required_head:"cancel" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ sig_goal; cust_goal ] -> (
          match sole_arg sig_goal.atom, sole_arg cust_goal.atom with
          | Some sig_key, Some cust_key
            when same_term head_key sig_key && same_term head_key cust_key -> (
              match resolve_key ~fact_pred:"custodian" checked head_key with
              | Some cust when String.equal cust cust_fact ->
                  Some (R.compile_residual_sc_legs ~signers:[ cust ] ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_validity (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declarations:
             [ "tx_signatory"; "tx_validity_lower"; "fc01_claim" ]
           ~fact_predicates:[]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_signatory"; arity = 1 };
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"fc01_claim" -> (
      match sole_arg rule.head, rule.body with
      | Some head_lower, [ sig_goal; lower_goal; cmp_goal ] -> (
          match
            ( sole_arg sig_goal.atom,
              sole_arg lower_goal.atom,
              cmp_goal.comparison )
          with
          | ( Some sig_key,
              Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term head_lower lower_key
                 && same_term lower_key lower_left -> (
              match key_string sig_key, int_literal lower_right with
              | Some signer, Some bound ->
                  Some
                    (R.compile_residual_sc_legs ~signers:[ signer ]
                       ~deadline:(Z.to_int bound) ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_signer_only (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declarations:[ "tx_signatory"; "fc01_refund" ]
           ~fact_predicates:[]
           ~body_slots:[ Atom_slot { predicate = "tx_signatory"; arity = 1 } ]
           ~required_head:"fc01_refund" -> (
      match sole_arg rule.head, rule.body with
      | Some head_key, [ sig_goal ] -> (
          match sole_arg sig_goal.atom with
          | Some sig_key when same_term head_key sig_key -> (
              match key_string sig_key with
              | Some signer ->
                  Some (R.compile_residual_sc_legs ~signers:[ signer ] ())
              | None -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_paid_sum (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declarations:[ "tx_output"; "shared_paid_to" ]
           ~fact_predicates:[]
           ~body_slots:
             [ Sum_slot { relation = "tx_output" }; Comparison_ge_slot ]
           ~required_head:"shared_paid_to" -> (
      match sole_arg rule.head, rule.body with
      | Some head_paid, [ sum_goal; cmp_goal ] -> (
          match
            ( sum_goal.aggregate,
              nth_arg sum_goal.atom 0,
              nth_arg sum_goal.atom 1,
              cmp_goal.comparison )
          with
          | ( Some (Checked.Sum { value; result; _ }),
              Some payee,
              Some amount_arg,
              Some
                {
                  left = paid_left;
                  operator = Syntax.Greater_equal;
                  right = paid_right;
                  _;
                } )
            when same_term amount_arg value
                 && same_term result paid_left
                 && same_term result head_paid -> (
              match key_string payee, int_literal paid_right with
              | Some payee_name, Some amount ->
                  Some
                    (R.compile_residual_sc_legs
                       ~paid:(payee_name, Z.to_int amount) ())
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_validity_only (checked : Checked.program) =
  match rules checked with
  | [ rule ]
    when residual_program_ok checked rule
           ~declarations:[ "tx_validity_lower"; "shared_valid_from" ]
           ~fact_predicates:[]
           ~body_slots:
             [
               Atom_slot { predicate = "tx_validity_lower"; arity = 1 };
               Comparison_ge_slot;
             ]
           ~required_head:"shared_valid_from" -> (
      match rule.body with
      | [ lower_goal; cmp_goal ] -> (
          match sole_arg lower_goal.atom, cmp_goal.comparison with
          | ( Some lower_key,
              Some
                {
                  left = lower_left;
                  operator = Syntax.Greater_equal;
                  right = lower_right;
                  _;
                } )
            when same_term lower_key lower_left -> (
              match int_literal lower_right with
              | Some bound ->
                  Some
                    (R.compile_residual_sc_legs ~deadline:(Z.to_int bound) ())
              | None -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let rec first_some = function
  | [] -> None
  | (Some _ as ok) :: _ -> ok
  | None :: rest -> first_some rest

let payment_key_hash_literal_error_outcome (error : Checked.error) =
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

let try_typed_residual ~filename src =
  match Syntax.parse ~filename src with
  | Error _ -> None
  | Ok syntax -> (
      match Checked.check_declarative_program syntax with
      | Error error when String.equal error.code "CLOG-E2013" ->
          Some (payment_key_hash_literal_error_outcome error)
      | Error _ -> None
      | Ok checked ->
          first_some
            [ try_bounded ~filename src;
              Fc05_dispatch_family.try_compile ~filename ~source:src checked;
              Fc06_dispatch_family.try_compile ~filename ~source:src checked;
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
