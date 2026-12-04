(** Private semantic core for {!Family_policy} (FL-W2 topology).

    One recogniser: [recognise_located] returns legs plus the spans of the
    conjuncts it actually selected. The public {!Family_policy} facade projects
    to [legs] only; Surface reads selected-leg spans from this module. Not part
    of the installed public API ([private_modules]).

    The canonical FC01/FC03/FC05 routes recognise richer contracts than the
    family ports state — FC01's recogniser additionally requires
    [paid_enough >= datum.amount], which no family port has and which no
    language can even spell. So a family port could never reach a canonical
    route, and every Karda cell but FC00/FC03/FC07 was stuck on the line
    scanner (L2-D001).

    This module recognises the shape the family ports DO state — a signer
    threshold conjoined with optional validity lower bound and paid-to legs —
    and hands the legs to the shared [Residual_sc_pred] builders, the same ones
    the scanner uses. Same policy, same artifact, different route.

    GEN-6: a sha256-only (or message-only) redeemer policy is the enrolled
    hashlock / exact-message primitive. Binding names stay free; no FC06
    English catalog ([hashlock], [buyer], [htlc], [fc06_*]) is required.
    A literal validity bound beside the redeemer is kept so lowering owns
    both enrolled legs rather than drop a leg.

    GEN-7: minting is inferred from mint/authority legs. Authority-spent is
    the remaining minting primitive without an FC04 catalog ([fc04],
    [oneshot], [nft]). Binding names stay free: a nested [spent] / [ok]
    DAG, or a direct [require] of [|/ (tx.inputs.txid = t & tx.inputs.index
    = i)], lowers to the minting residual. A spending signer conjoined
    with authority is refused rather than dropping a leg.

    GEN-10: an optional first-line [purpose: certifying] header (the six
    Plutus V3 purposes, never [fc00]/[fc05]) purpose-gates always-accept.
    The recogniser still treats [require_always_accept] as the whole
    program, with the header as the only allowed neighbour. Surface
    refuses a declared spending purpose beside mint/authority rather than
    dropping a leg.

    GEN-11: the helper analog is a finite named DAG around the GEN-6
    sha256 primitive (GEN-5 [resolve] then [sha256']): [locked] then
    [ok: locked], or [hashed] then [locked: hashed = "<hex>"] then [ok].
    Extra unexplained conjuncts in [require] are [other] and refuse
    recognition rather than compiling a residual that drops them. Mixed
    sha256 + a literal validity bound, or sha256 + a datum validity
    field, lowers both enrolled legs, never an FC06 name. Paid beside a
    redeemer still refuses. Tautology [x: 1; require x >= 1] is not an SC
    primitive. Do not add general NAF here.

    FC00 is enrolled here as its own leg: [require_always_accept["..."]] as
    the whole program is the unconditional always-accept policy, lowered to
    the same shared purpose-gated accept-all residual the other three family
    languages use. The array language has no vacuous expression to state "no
    condition" with — [()] is not an expression and an empty array literal is
    refused — so the policy is a statement, like [require] but with no
    predicate to state.

    FC05 is enrolled here as a two-arm redeemer-action dispatch: the terminal
    predicate is [(action & claim_guard) | (action & cancel_guard)], the same
    selector spelling the datum-bound flagship uses. The claim arm states the
    frozen literal policy (signer threshold, validity bound, paid fold); the
    cancel arm is its signer threshold alone. The lowering owns the
    CLAIM/CANCEL tag association and the integer tags the teaching ABI gives
    them, and refuses any other selector where it was written.

    Recognition runs only after {!Typed.check_program} has accepted the program
    under {!Typed.family_policy_schema}, so the source really has traversed the
    parser, the checker and the typed IR. What is matched here is the surface
    program: legs are literals the syntax carries, or names that [resolve] to
    those literals (GEN-3 integer bindings on paid minimum and validity bound).
    The typed check is what proves the projections are legal, not this walk. *)

module S = Syntax

type action_branch = {
  tag : string;
  tag_span : S.span;
  authorized : string list;
  threshold : int;
  deadline : int option;
  paid : (string * int) option;
}

type legs = {
  authorized : string list;
  threshold : int;
  deadline : int option;
  signer_datum_field : string option;
      (** [datum.<field> in tx.signatories] -- the signer is read from the
          Spending datum at the Constr 0 index of [field] in [datum_fields].
          Mutually exclusive with [authorized]: a policy with both is refused
          rather than half-lowered. *)
  validity_datum_field : string option;
      (** [tx.validity.from >= datum.<field>] -- exclusive with a literal
          [deadline]. At most one of the two forms may appear. *)
  datum_fields : string list;
      (** First unique [datum.<name>] in the program; Constr 0 index is the
          position in this list. *)
  message : string option;
  sha256 : (string * S.span) option;
      (** Enrolled sha256 hashlock: [sha256' redeemer.message = "<hex>"].
          The literal is paired with its source span so a malformed digest is
          a located diagnostic, never a host [Failure] out of the hex decoder.
          User binding names are free; this is not an FC06 catalog match. *)
  authority : (string * int * S.span) option;
  mints_one : bool;
  paid : (string * int) option;
  always : bool;
      (** [require_always_accept["..."]] — the enrolled unconditional policy.
          Set when that statement is the whole program, optionally with a
          leading [purpose:] header (GEN-10). The recogniser returns [None]
          for anything else around it, and the lowering reports the refusal
          where the source states it. *)
  dispatch : (action_branch * action_branch) option;
      (** FC05: [(claim, cancel)] — the terminal predicate is a two-arm
          redeemer-action dispatch. Every top-level leg field is empty when
          this is set; the arms carry their own. The tag literals travel with
          their spans so the lowering can refuse a non-canonical association
          at the selector that stated it. *)
}

(** Follow [Name] bindings to the expression they stand for.

    Bounded by the binding count: a canonical program is a straight-line list
    of bindings, so a longer chain than that means a cycle. *)
let rec resolve env fuel (expression : S.expr S.located) : S.expr option =
  if fuel < 0 then None
  else
    match expression.S.node with
    | S.Name name -> (
        match List.assoc_opt name env with
        | Some bound -> resolve env (fuel - 1) bound
        | None -> None)
    | node -> Some node

(** Resolve [expression] to its meaning and report the span of the binding it
    arrived from, so a refusal about a named leg points at the binding that
    stated it rather than at the name's use site. *)
let rec resolve_located env fuel (expression : S.expr S.located) :
    (S.expr * S.span) option =
  if fuel < 0 then None
  else
    match expression.S.node with
    | S.Name name -> (
        match List.assoc_opt name env with
        | Some bound -> resolve_located env (fuel - 1) bound
        | None -> None)
    | node -> Some (node, expression.S.span)

(** Integer operand: a literal, or a name that [resolve]s to one.

    GEN-3: a well-typed binding may stand where an integer literal already may
    in enrolled primitive operands (paid minimum, validity bound). Binding
    names stay free; this does not consult an English catalog. *)
let integer_operand env fuel (expression : S.expr S.located) : int option =
  match resolve env fuel expression with
  | Some (S.Integer_literal n) when Z.fits_int n -> Some (Z.to_int n)
  | _ -> None

(** Flatten [a & b & c] into its conjuncts, resolving names as it goes.
    Returns [(node, public_span, native_span)]: [public_span] is the
    expression/name-use site (base [Family_policy.recognise] coordinates);
    [native_span] is the binding-value span via [resolve_located] for
    [compile_located]. *)
let rec conjuncts env fuel (expression : S.expr S.located) :
    (S.expr * S.span * S.span) list option =
  match resolve env fuel expression with
  | None -> None
  | Some (S.Boolean_and (left, right)) -> (
      match (conjuncts env fuel left, conjuncts env fuel right) with
      | Some l, Some r -> Some (l @ r)
      | _ -> None)
  | Some node ->
      let public_span = expression.S.span in
      let native_span =
        match resolve_located env fuel expression with
        | Some (_, s) -> s
        | None -> public_span
      in
      Some [ (node, public_span, native_span) ]

let string_literals (values : S.expr S.located list) : string list option =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | { S.node = S.String_literal value; _ } :: rest -> loop (value :: acc) rest
    | _ -> None
  in
  loop [] values

(** Same-scan: authorized PKH strings with their absolute source spans.
    An array element may name a scalar binding. Resolve it through the same
    bounded environment as the surrounding policy, and retain the literal's
    binding span so diagnostics point at the value that supplied the key. *)
let string_literals_located env fuel (values : S.expr S.located list) :
    (string * S.span) list option =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | expression :: rest -> (
        match resolve_located env fuel expression with
        | Some (S.String_literal value, span) ->
            loop ((value, span) :: acc) rest
        | _ -> None)
  in
  loop [] values

(** [count >= n] where count is [+/ int' (authorized in tx.signatories)].

    Resolved at EVERY step, not just the top: a canonical port names its
    intermediates (`flags: int' signed`, `count: +/ flags`), so the chain is a
    sequence of [Name]s rather than one inlined expression. Matching the
    inlined form recognised nothing at all.

    Returns authorized strings, parallel absolute spans for each string
    literal (located seam), and the threshold. *)
let signer_threshold env fuel left right =
  let step expression = resolve env fuel expression in
  match (step left, right) with
  | Some (S.Reduction (S.Sum, summed)), S.Integer_literal n when Z.fits_int n -> (
      match step summed with
      | Some (S.Int_each counted) -> (
          match step counted with
          | Some (S.Membership (names, haystack)) -> (
              match (step names, step haystack) with
              | ( Some (S.Array_literal values),
                  Some (S.Projection [ "tx"; "signatories" ]) ) -> (
                  match string_literals_located env fuel values with
                  | Some located ->
                      let authorized = List.map fst located in
                      let spans = List.map snd located in
                      Some (authorized, spans, Z.to_int n)
                  | None -> None)
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** [redeemer.message = "..."], and [sha256' redeemer.message = "hex"].

    Returns which of the two it is, so the caller can refuse a program that
    states both -- one redeemer cannot be an exact message AND a preimage. *)
let redeemer_equality env fuel left right =
  let step expression = resolve env fuel expression in
  match (step left, step right) with
  | Some (S.Projection [ "redeemer"; "message" ]), Some (S.String_literal m) ->
      Some (`Message m)
  | Some (S.Sha256_of hashed), Some (S.String_literal h) -> (
      match step hashed with
      | Some (S.Projection [ "redeemer"; "message" ]) -> Some (`Sha256 h)
      | _ -> None)
  | _ -> None

(** [|/ (tx.inputs.txid = t & tx.inputs.index = i)] -- the authority input.

    Both halves must sit under ONE element-wise conjunction: matching the txid
    and the index separately would be satisfied by two different inputs, which
    is weaker than the [minting_authority_input_spent] leg it compiles to.

    The TxId RHS may be a direct string literal or a name that resolves to one
    ([authority_id: "..."; by_txid: tx`inputs`txid = authority_id]). The span
    is always the resolved literal's own span, not the conjunct / [|/] span. *)
let authority_spent env fuel operand =
  let step expression = resolve env fuel expression in
  let txid_literal = function
    | S.Equality_each (left, right) -> (
        match step left, resolve_located env fuel right with
        | Some (S.Projection [ "tx"; "inputs"; "txid" ]),
          Some (S.String_literal t, span) ->
            Some (t, span)
        | _ -> None)
    | _ -> None
  in
  let index_literal = function
    | S.Equality_each (left, right) -> (
        match step left, step right with
        | Some (S.Projection [ "tx"; "inputs"; "index" ]),
          Some (S.Integer_literal i)
          when Z.fits_int i ->
            Some (Z.to_int i)
        | _ -> None)
    | _ -> None
  in
  match step operand with
  | Some (S.Boolean_and (left, right)) -> (
      match (step left, step right) with
      | Some l, Some r ->
          let txid =
            match txid_literal l with
            | Some v -> Some v
            | None -> txid_literal r
          in
          let index =
            match index_literal l with
            | Some v -> Some v
            | None -> index_literal r
          in
          (match (txid, index) with
           | Some (t, span), Some i -> Some (t, i, span)
           | _ -> None)
      | _ -> None)
  | _ -> None

(** [(+/ tx.mint.quantity) = 1] -- exactly one token minted. *)
let mints_one env fuel left right =
  match (resolve env fuel left, right) with
  | Some (S.Reduction (S.Sum, summed)), S.Integer_literal n
    when Z.equal n Z.one -> (
      match resolve env fuel summed with
      | Some (S.Projection [ "tx"; "mint"; "quantity" ]) -> true
      | _ -> false)
  | _ -> false

(** [tx.validity.from >= k], where [k] is an integer literal or a name that
    resolves to one. *)
let validity_bound env fuel left right =
  match (resolve env fuel left, integer_operand env fuel right) with
  | Some (S.Projection [ "tx"; "validity"; "from" ]), Some k -> Some k
  | _ -> None

(** First unique [datum.<name>] appearance in [expression], left-to-right. *)
let rec collect_expr_datum_fields acc (expression : S.expr S.located) =
  match expression.S.node with
  | S.String_literal _ | S.Integer_literal _ | S.Name _ -> acc
  | S.Projection [ "datum"; name ] ->
      if name = "" || List.exists (String.equal name) acc then acc
      else acc @ [ name ]
  | S.Projection _ -> acc
  | S.Array_literal values ->
      List.fold_left collect_expr_datum_fields acc values
  | S.Int_each value
  | S.Credential_each value
  | S.Lovelace_of value
  | S.Sha256_of value
  | S.Scan value
  | S.Reduction (_, value) ->
      collect_expr_datum_fields acc value
  | S.Generic_each (_, values) ->
      List.fold_left collect_expr_datum_fields acc values
  | S.Equality_each (left, right)
  | S.Mask_where (left, right)
  | S.Membership (left, right)
  | S.Greater_equal (left, right)
  | S.Greater_than (left, right)
  | S.Mul (left, right)
  | S.Div (left, right)
  | S.Mod (left, right)
  | S.Boolean_and (left, right)
  | S.Boolean_or (left, right) ->
      collect_expr_datum_fields (collect_expr_datum_fields acc left) right
  | S.Alignment { left; right; on; missing } ->
      List.fold_left collect_expr_datum_fields acc
        [ left; right; on; missing ]
  | S.Value_view _ -> acc
  | S.Lookup (source, key, default) ->
      let acc =
        collect_expr_datum_fields (collect_expr_datum_fields acc source) key
      in
      (match default with
       | None -> acc
       | Some value -> collect_expr_datum_fields acc value)

(** Constr 0 field order: first unique [datum.<name>] in the program. *)
let program_datum_fields (program : S.program) =
  List.fold_left
    (fun acc (statement : S.statement S.located) ->
      match statement.S.node with
      | S.Binding { value; _ } -> collect_expr_datum_fields acc value
      | S.Require { predicate; _ } -> collect_expr_datum_fields acc predicate
      | S.Purpose _ | S.Params _ | S.Require_always_accept _ -> acc)
    [] program

(** [datum.<field> in tx.signatories] -- scalar membership with the needle
    read from the datum. The recogniser works on the surface syntax while
    {!Typed.check_program} is what proves the operands type-check
    (Payment_key_hash against the bounded signer projection), so this only
    decides shape. Any field name is legal; Constr 0 index is first unique
    use, not an English-name table. *)
let datum_signer_field env fuel needle haystack =
  match (resolve env fuel needle, resolve env fuel haystack) with
  | ( Some (S.Projection [ "datum"; field ]),
      Some (S.Projection [ "tx"; "signatories" ]) )
    when field <> "" ->
      Some field
  | _ -> None

(** [tx.validity.from >= datum.<field>] -- the bound is a datum int field
    rather than a source literal. *)
let validity_datum_field env fuel left right =
  match (resolve env fuel left, resolve env fuel right) with
  | Some (S.Projection [ "tx"; "validity"; "from" ]),
    Some (S.Projection [ "datum"; field ])
    when field <> "" ->
      Some field
  | _ -> None

(** One expression as a complete paid-to fold with a literal credential.
    Binding names are free; the chain is matched structurally. Incomplete
    shapes return [None] without implying anything about later bindings. *)
let paid_fold_of env fuel (expression : S.expr S.located) : (string * int) option =
  let step expression = resolve env fuel expression in
  match step expression with
  | Some (S.Greater_equal (left, right)) -> (
      match (step left, integer_operand env fuel right) with
      | Some (S.Lovelace_of summed), Some need -> (
          match step summed with
          | Some (S.Reduction (S.Sum, selected)) -> (
              match step selected with
              | Some (S.Mask_where (source, mask)) -> (
                  match step source with
                  | Some (S.Projection [ "tx"; "outputs"; "value" ]) -> (
                      match step mask with
                      | Some (S.Equality_each (eq_left, eq_right)) -> (
                          match (step eq_left, step eq_right) with
                          | ( Some (S.Credential_each cred_source),
                              Some (S.String_literal addr) ) -> (
                              match step cred_source with
                              | Some
                                  (S.Projection [ "tx"; "outputs"; "address" ])
                                -> Some (addr, need)
                              | _ -> None)
                          | _ -> None)
                      | _ -> None)
                  | _ -> None)
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

let paid_fold_of_ge env fuel left right =
  paid_fold_of env fuel
    { S.node = S.Greater_equal (left, right); S.span = left.S.span }

(** Bind a selected complete paid fold. A second complete fold is a different
    program than one: refuse rather than picking the first. *)
let record_selected_paid paid other found =
  match !paid with
  | None -> paid := Some found
  | Some _ -> other := true

(** Env walk: the first complete paid fold. An incomplete [Greater_equal]
    (signer threshold, validity bound, decoy, …) continues the scan — it must
    never abort the whole walk. Recognition still resolves [(addr, need)] from
    the selected require/dispatch conjunct, not from this scan. *)
let paid_to_leg env fuel : (string * int) option =
  let rec find_paid = function
    | [] -> None
    | (_, value) :: rest -> (
        match paid_fold_of env fuel value with
        | Some found -> Some found
        | None -> find_paid rest)
  in
  find_paid env
[@@warning "-32"]

let empty_legs paid =
  { authorized = []; threshold = 0; deadline = None;
    signer_datum_field = None; validity_datum_field = None; datum_fields = [];
    message = None; sha256 = None; authority = None;
    mints_one = false; paid; always = false; dispatch = None }

(** Additive sidecar: [legs] keep base public spans; [signer_threshold_span],
    [authorized_spans], [validity_span], and [sha256_span] name the binding-
    value expressions / tokens actually selected (for [compile_located] only). *)
type recognition = {
  legs : legs;
  signer_threshold_span : S.span option;
  authorized_spans : S.span list option;
  validity_span : S.span option;
  sha256_span : S.span option;
  claim_tag_literal_span : S.span option;
  cancel_tag_literal_span : S.span option;
}

let recognition ?(signer_threshold_span = None) ?(authorized_spans = None)
    ?(validity_span = None) ?(sha256_span = None)
    ?(claim_tag_literal_span = None) ?(cancel_tag_literal_span = None) legs =
  {
    legs;
    signer_threshold_span;
    authorized_spans;
    validity_span;
    sha256_span;
    claim_tag_literal_span;
    cancel_tag_literal_span;
  }

(** Span of a string-literal tag operand, following [Name] aliases. *)
let rec string_literal_span env fuel (expression : S.expr S.located) :
    S.span option =
  if fuel < 0 then None
  else
    match expression.S.node with
    | S.String_literal _ -> Some expression.S.span
    | S.Name name -> (
        match List.assoc_opt name env with
        | Some bound -> string_literal_span env (fuel - 1) bound
        | None -> None)
    | _ -> None

(** [redeemer`action = "<tag>"] — the FC05 dispatch selector. [tag_span] is the
    full resolved equality (public legacy); [tag_literal_span] is the quoted
    literal token alone (native [compile_located] primary). *)
let action_selector env fuel (expression : S.expr S.located) :
    (string * S.span * S.span) option =
  match resolve_located env fuel expression with
  | Some (S.Equality_each (left, right), span) -> (
      match resolve env fuel left with
      | Some (S.Projection [ "redeemer"; "action" ]) -> (
          match string_literal_span env fuel right with
          | Some literal_span -> (
              match right.S.node with
              | S.String_literal tag -> Some (tag, span, literal_span)
              | _ -> None)
          | None -> None)
      | _ -> None)
  | _ -> None

(** One dispatch arm: [selector & guard]. The guard states a signer threshold,
    and — where [allow_validity] / [allow_paid] admit it — a literal validity
    bound and the paid fold. The frozen FC05 claim arm states all three; the
    cancel arm is the signer threshold alone, so its extras are refused here
    rather than silently dropped. *)
let dispatch_arm env fuel ~allow_validity ~allow_paid (arm : S.expr S.located) :
    (action_branch * S.span) option =
  match resolve env fuel arm with
  | Some (S.Boolean_and (selector, guard)) -> (
      match action_selector env fuel selector with
      | Some (tag, tag_span, tag_literal_span) -> (
          match conjuncts env fuel guard with
          | None -> None
          | Some parts ->
              let signer = ref None and deadline = ref None and paid = ref None in
              let other = ref false in
              List.iter
                (fun (part, _, _) ->
                  match part with
                  | S.Greater_equal (left, right) -> (
                      match signer_threshold env fuel left right.S.node with
                      | Some found when !signer = None -> signer := Some found
                      | Some _ -> other := true
                      | None -> (
                          match validity_bound env fuel left right with
                          | Some found
                            when allow_validity && !deadline = None ->
                              deadline := Some found
                          | Some _ -> other := true
                          | None -> (
                              match paid_fold_of_ge env fuel left right with
                              | Some found when allow_paid ->
                                  record_selected_paid paid other found
                              | Some _ -> other := true
                              | None -> other := true)))
                  | _ -> other := true)
                parts;
              let paid = !paid in
              (match !signer with
               | Some (authorized, _spans, threshold)
                 when not !other && threshold = List.length authorized ->
                   Some
                     ( { tag;
                         tag_span;
                         authorized;
                         threshold;
                         deadline = !deadline;
                         paid },
                       tag_literal_span )
               | _ -> None))
      | None -> None)
  | _ -> None

let recognise_located (program : S.program) : recognition option =
  let env =
    List.filter_map
      (fun (statement : S.statement S.located) ->
        match statement.S.node with
        | S.Binding { name; value } -> Some (name.S.node, value)
        | S.Purpose _ | S.Params _ | S.Require _ | S.Require_always_accept _ ->
          None)
      program
  in
  let fuel = List.length env + 1 in
  let is_purpose_header (s : S.statement S.located) =
    match s.S.node with S.Purpose _ -> true | _ -> false
  in
  (* Exactly one terminal require, and it must be the last statement: a
     canonical family port states one policy and states it at the end. *)
  match List.rev program with
  (* The enrolled always-accept policy IS the whole program. A binding (or a
     second policy) around it is dead code beside "no condition", which says
     something different from "no condition" -- refuse rather than silently
     drop it; the lowering reports the refusal at the statement. GEN-10
     allows a single leading [purpose:] header as the only neighbour. *)
  | { S.node = S.Require_always_accept _; _ } :: rest
    when List.for_all is_purpose_header rest && List.length rest <= 1 ->
      Some (recognition { (empty_legs None) with always = true })
  | { S.node = S.Require { predicate; _ }; _ } :: earlier
    when List.for_all
           (fun (s : S.statement S.located) ->
             match s.S.node with
             | S.Binding _ | S.Purpose _ | S.Params _ -> true
             | S.Require _ | S.Require_always_accept _ -> false)
           earlier -> (
      (* The FC05 shape first: a two-arm redeemer-action dispatch. Tried
         before the plain conjunct walk because that walk fails every OR
         predicate; tried only when the whole predicate IS an OR, so no
         undispatched program can be pulled in here. *)
      match resolve_located env fuel predicate with
      | Some (S.Boolean_or (claim_arm, cancel_arm), _) -> (
          match
            ( dispatch_arm env fuel ~allow_validity:true ~allow_paid:true
                claim_arm,
              dispatch_arm env fuel ~allow_validity:false ~allow_paid:false
                cancel_arm )
          with
          | Some (claim, claim_lit), Some (cancel, cancel_lit)
            when not (String.equal claim.tag cancel.tag) ->
              Some
                (recognition ~claim_tag_literal_span:(Some claim_lit)
                   ~cancel_tag_literal_span:(Some cancel_lit)
                   { (empty_legs None) with dispatch = Some (claim, cancel) })
          | _ -> None)
      | _ -> (
      match conjuncts env fuel predicate with
      | None -> None
      | Some parts ->
          let signer = ref None and deadline = ref None and other = ref false in
          let signer_threshold_span = ref None and validity_span = ref None in
          let authorized_spans = ref None in
          let sha256_native = ref None in
          let signer_field = ref None and validity_field = ref None in
          let message = ref None and sha256 = ref None in
          let authority = ref None and minted_one = ref false in
          let paid = ref None in
          let datum_fields = program_datum_fields program in
          List.iter
            (fun (part, public_span, native_span) ->
              match part with
              | S.Greater_equal (left, right) -> (
                  match signer_threshold env fuel left right.S.node with
                  | Some (auth, spans, th) when !signer = None ->
                      signer := Some (auth, spans, th);
                      signer_threshold_span := Some native_span;
                      authorized_spans := Some spans
                  | Some _ -> other := true
                  | None -> (
                      match validity_bound env fuel left right with
                      | Some found when !deadline = None ->
                          deadline := Some found;
                          validity_span := Some native_span
                      | Some _ -> other := true
                      | None -> (
                          match validity_datum_field env fuel left right with
                          | Some field when !validity_field = None ->
                              validity_field := Some field;
                              validity_span := Some native_span
                          | Some _ -> other := true
                          | None -> (
                              match paid_fold_of_ge env fuel left right with
                              | Some found ->
                                  record_selected_paid paid other found
                              | None -> other := true))))
              | S.Membership (needle, haystack) -> (
                  match datum_signer_field env fuel needle haystack with
                  | Some field when !signer_field = None ->
                      signer_field := Some field
                  | Some _ -> other := true
                  | None -> other := true)
              | S.Equality_each (left, right) -> (
                  match redeemer_equality env fuel left right with
                  | Some (`Message m) when !message = None -> message := Some m
                  | Some (`Sha256 h) when !sha256 = None ->
                      sha256 := Some (h, public_span);
                      sha256_native := Some native_span
                  | Some _ -> other := true
                  | None ->
                      if mints_one env fuel left right.S.node
                         && not !minted_one
                      then minted_one := true
                      else other := true)
              | S.Reduction (S.Any, operand) -> (
                  match authority_spent env fuel operand with
                  | Some found when !authority = None ->
                      authority := Some found
                  | _ -> other := true)
              | _ -> other := true)
            parts;
          let finish legs =
            Some
              (recognition
                 ~signer_threshold_span:!signer_threshold_span
                 ~authorized_spans:!authorized_spans
                 ~validity_span:!validity_span
                 ~sha256_span:!sha256_native legs)
          in
          let same_field_as_bytes_and_int =
            match (!signer_field, !validity_field) with
            | Some a, Some b -> String.equal a b
            | _ -> false
          in
          (* Anything unrecognised means this is not the family shape, and
             falling through beats compiling a policy we only partly understood. *)
          if !other then None
          else if !message <> None && !sha256 <> None then
            (* One redeemer cannot be both an exact message and a preimage. *)
            None
          else if !deadline <> None && !validity_field <> None then
            (* Two lower bounds is a different program than one; refuse rather
               than pick. *)
            None
          else if same_field_as_bytes_and_int then
            None
          else
              if !authority <> None || !minted_one then
                if !signer <> None || !deadline <> None || !message <> None
                   || !sha256 <> None || !signer_field <> None
                   || !validity_field <> None
                   || !paid <> None
                then None
                else
                  finish
                    { (empty_legs None) with authority = !authority;
                      mints_one = !minted_one }
              else if !signer_field <> None then
                (* Datum-bound vesting: a datum field is the signer, optionally
                   with a validity bound from another datum field or a literal.
                   A literal authorized set alongside it is a different policy,
                   so it is refused here rather than being half-lowered. *)
                if !signer <> None || !message <> None || !sha256 <> None
                   || !paid <> None
                then None
                else
                  finish
                    { (empty_legs None) with deadline = !deadline;
                      signer_datum_field = !signer_field;
                      validity_datum_field = !validity_field;
                      datum_fields }
              else
                match !signer with
                | None ->
                    if !message <> None || !sha256 <> None then
                      (* Redeemer-only (exact message or sha256 preimage).
                         Binding names stay free — no FC06 catalog. Keep a
                         literal validity bound so mixed sha256+validity is
                         recognised and lowered as both enrolled legs
                         rather than dropped. A datum validity field beside
                         sha256 is kept the same way so lowering can wrap
                         the hashlock rather than drop a stated leg. Paid
                         beside a redeemer is a different program: refuse
                         recognition rather than compile a hashlock that
                         ignores that leg. *)
                      if !paid <> None then None
                      else
                        finish
                          { (empty_legs None) with deadline = !deadline;
                            validity_datum_field = !validity_field;
                            datum_fields;
                            message = !message; sha256 = !sha256 }
                    else if !deadline <> None && !paid = None
                            && !validity_field = None
                    then
                      finish ({ (empty_legs None) with deadline = !deadline })
                    else if !paid <> None && !deadline = None
                            && !validity_field = None
                    then finish (empty_legs !paid)
                    else None
                | Some (authorized, _spans, threshold) ->
                    if !paid <> None && threshold <> List.length authorized then
                      None
                    else
                      finish
                        { (empty_legs !paid) with authorized; threshold;
                          deadline = !deadline;
                          signer_datum_field = None;
                          validity_datum_field = !validity_field;
                          datum_fields;
                          message = !message; sha256 = !sha256;
                          authority = None; mints_one = false }))

  | _ -> None

let recognise (program : S.program) : legs option =
  Option.map (fun (r : recognition) -> r.legs) (recognise_located program)
