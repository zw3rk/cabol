(* Karda locked surface: checking and static-inlining calls (M2 split;
   M4: the program entry moved to Locked_program, resolution to
   Locked_resolve). *)
open Locked_ast
(* ------------------------------------------------------------------ *)
(* Checking                                                            *)
(* ------------------------------------------------------------------ *)

open Locked_resolve

(** Value provenance for check suppression: [Ledger] when the value is at
    a ledger-built position — the script's raw context argument, a TxInfo
    view of it, or a projection/cast chain from it through PlutusV3 ledger
    decoders — and [User] otherwise. A cast to a user-module target is the
    datum/user boundary: [User], whatever the subject. Unknown names,
    literals, and computed values are [User]: suppression fails closed. *)
type provenance = Ledger | User

(** B2 (lane 90 r15): the check environment maps each source name to its
    current internal binder. Every SBind — and every lambda parameter and
    dispatch arm field — freshens to a unique [$bN] internal (source text
    cannot spell [$], and [$aN]/[$rdN]/[$rawctx] come from disjoint
    supplies), and later references are rewritten to it. A stored
    expression therefore denotes the bindings visible at its definition:
    rebinding a source name later shadows nothing, so the expression is
    invariant under rebinding and may be substituted at any use. The
    emitter binds each internal exactly once, in prefix order, so sharing
    (same internal reads the same variable) is unchanged. *)
type cenv_entry = {
  cname : string;
  cty : ty;
  cexpr : lexpr;
  cintern : string;
}

type cenv = cenv_entry list

(** Lookup by source name or internal binder: checked expressions name
    the current internal ([EName] rewrites to it), while legacy shapes
    (the ambient transaction parameter, [$aN] cells, the bridge, the raw
    context, lambda values) still spell source names. Internals start
    with [$], which source text cannot spell, so the two keys never
    collide; newest-first order keeps shadowing exact. *)
let env_find (env : cenv) (n : string) : cenv_entry option =
  List.find_opt
    (fun (en : cenv_entry) -> en.cname = n || en.cintern = n)
    env

let rec provenance_of_lexpr (env : cenv)
    (seen : string list) (e : lexpr) : provenance =
  match e with
  | LName n when String.equal n rawctx_name -> Ledger
  | LName n -> (
      if List.mem n seen then User
      else
        match env_find env n with
        | None -> User
        | Some en -> provenance_of_lexpr env (n :: seen) en.cexpr)
  | LNominalField (s, _) | LConstrFields s | LFirst s ->
      provenance_of_lexpr env seen s
  | LField (s, _) -> provenance_of_lexpr env seen s
  | LCast { cspelling; csubject; _ } ->
      if is_plutus_ledger_spelling cspelling then
        provenance_of_lexpr env seen csubject
      else User
  | LTxSignatories | LValidityFrom | LValidityTo | LMintAsset _
  | LMintCountAt | LMintCount | LPaidTo _
  | LInputsTxid | LInputsIndex | LMintPolicy | LMintQuantity ->
      Ledger
  | LEqVec (a, b, _, _) | LAndVec (a, b) | LWhere (a, b) ->
      if provenance_of_lexpr env seen a = Ledger
         || provenance_of_lexpr env seen b = Ledger
      then Ledger
      else User
  | LBool _ | LInt _ | LBytes _ | LIn _ | LInVec _ | LCmpInt _ | LEqBytes _
  | LNeBytes _ | LEqBool _ | LNeBool _ | LAnd _ | LOr _ | LAdd _ | LMul _
  | LSumVec _
  | LAllVec _ | LNot _ | LConstrTag _ | LCount _ | LDataKind _ | LByteLen _
  | LByteAt _
  | LByteSlice _ | LByteConcat _ | LByteInt _ | LSha256 _ | LSha3_256 _ ->
      User
  | LBytesList (elems, _) ->
      (* Extension D: a literal is ledger-derived when any element is. *)
      if List.exists
           (fun e -> provenance_of_lexpr env seen e = Ledger)
           elems
      then Ledger
      else User

(** Extension F lockstep domain (lane 90 r9 F1): element-wise [`&`] pairs
    rows of ONE ledger list in walk order — two per-row [`=`] legs over
    tx[`inputs;...], or two over tx[`mint;...] — and [where] keeps the
    masked rows of ONE ledger list. The surface documents per-walk
    composition only (the Inputs-walk row composes per-row [`=`] legs
    with [`&`]; the Mint-walk row masks rows with [where]); rows from
    different lists have no defined pairing, so the checker refuses them
    located instead of pairing silently. A [None] domain (an unreachable
    shape — every admitted vector core resolves to a walk) refuses too:
    pairing is defined only within one known list. *)
type walk_domain = DInputs | DMint

let rec walk_domain_of_lexpr (env : cenv)
    (seen : string list) (e : lexpr) : walk_domain option =
  match e with
  | LInputsTxid | LInputsIndex -> Some DInputs
  | LMintPolicy | LMintQuantity -> Some DMint
  | LEqVec (a, b, _, _) -> (
      (* Exactly one side is the walked list (the checker admits a row
         list only against a scalar); take whichever side resolves to a
         list, refusing a clash. *)
      match (walk_domain_of_lexpr env seen a, walk_domain_of_lexpr env seen b) with
      | Some x, None | None, Some x -> Some x
      | Some x, Some y -> if x = y then Some x else None
      | None, None -> None)
  | LAndVec (a, b) | LWhere (a, b) -> (
      match (walk_domain_of_lexpr env seen a, walk_domain_of_lexpr env seen b) with
      | Some x, Some y -> if x = y then Some x else None
      | _ -> None)
  | LName n ->
      if List.mem n seen then None
      else (
        match env_find env n with
        | None -> None
        | Some en -> walk_domain_of_lexpr env (n :: seen) en.cexpr)
  | _ -> None

(** Extension F lockstep (lane 90 r9 F1): true when the resolved row
    list is a filtered [where] result rather than a full walk. A filtered
    list is shorter than the walk, so masking it again pairs a short
    list against a full-length mask with no defined alignment (the
    reviewer's W1/W2: front-pairing accepts where back-pairing
    rejects). Only full walks mask. *)
let rec list_is_filtered (env : cenv)
    (seen : string list) (e : lexpr) : bool =
  match e with
  | LWhere _ -> true
  | LEqVec (a, b, _, _) | LAndVec (a, b) ->
      (* An element-wise leg filters rows exactly when the row list it
         walks is filtered: the scalar side of a leg never is, so either
         side resolving filtered marks the leg. *)
      list_is_filtered env seen a || list_is_filtered env seen b
  | LName n ->
      if List.mem n seen then false
      else (
        match env_find env n with
        | None -> false
        | Some en -> list_is_filtered env (n :: seen) en.cexpr)
  | _ -> false

(** Fusing alias transparency (lane 90 r9 ITEM 3, FC04 P2b; lane 90 r15
    B2): follow a bare name through the check env to whatever it denotes.
    Sound at any use: every binder freshens to a unique internal (see the
    [cenv_entry] law above), so a stored expression denotes its
    definition's bindings — rebinding a source name later cannot capture
    it, whether the substitution lands on a [where] nest, a scalar, or a
    one-needle literal. Callers substituting a [where] nest keep the
    fusion law (the emitter materializes no where binding, so a name
    denoting one must never reach lowering); every other binding keeps
    its internal name, so memoized sharing is unchanged. *)
let rec resolve_where_alias (env : cenv)
    (seen : string list) (e : lexpr) : lexpr =
  match e with
  | LName n ->
      if List.mem n seen then e
      else (
        match env_find env n with
        | None -> e
        | Some en -> resolve_where_alias env (n :: seen) en.cexpr)
  | _ -> e

(** ADDENDUM 12 (8), lane 90 r30 (review r27 B1/B2): the txid
    comparison as ONE semantic analysis over the checker's
    resolved/normalised form. Every comparison or membership in which
    either side's abstract value includes [Txid] is a txid comparison;
    the ADDENDUM 12(8) strict rule is then applied by ONE function
    ([judge_txid_side]) whose default arm REFUSES located [KARD-E2823].
    The abstract value lattice ([txabs]):
    - [A_Known bytes]: a compile-time-known byte literal (the
      definition-site type decides it: a quoted string decodes only as
      64-hex, a 0x key is never a txid, any other width refuses).
    - [A_Txid]: a pure txid-source read — the per-input spent-txid view
      ([LInputsTxid]), or field 0 of the script's own TxOutRef however
      it is spelled (positional [field], [cast]/[$], [first] over
      [constrFields], through bindings, helper parameters and results,
      dispatch-arm cells) — normalised before matching, so no spelling
      hides it. A pure read IS ledger data and passes the gate; the
      OTHER side's literal-ness is judged strictly.
    - [A_Ledger]: a pure non-txid ledger/datum/redeemer read path
      (bindings, field projections, indexing, first/element selection
      and casts only). Passes the gate.
    - [A_Computed txid_inside]: byte/integer computation over visible
      parts (concat, slice, sha256, lengths, arithmetic, counts,
      data-shape readers, nested comparisons) or a literal list that is
      not a pure read. NEVER passes the gate: with [txid_inside] it is
      a known value derived from the txid; without, it is still not an
      allowed side. There is no txid-typed constant or script-parameter
      spelling in Karda today.
    - [A_Unknown]: a name the checker cannot see (no definition-site
      value) — keep comparing bytewise, as before: the rule judges a
      definition-site value, never a runtime one.
    Transfer rules: projections ([LField]/[LNominalField]), [first],
    [constrFields] and casts propagate their subject's value; every
    other form folds its parts ([txid_inside] when any part hides the
    txid). The normaliser ([norm_txid]) resolves EVERY nested name
    through the check env AND the checked prefixes (lane 90 r24 B1:
    the dispatch-arm chain below) before classification, so an alias
    one step further out still triggers the gate. Helper arguments
    evaluate once into [$aN] cells and caller bindings ([SBind])
    freshen to unique [$bN] internals ([check_call], lane 90 r15 B2);
    every internal is globally unique, so following the links denotes
    the definition-site value at any helper nesting depth. A quoted
    literal is exactly a use-site [TString] value resolving to terminal
    [LBytes] ([EStr] is the only [TString]-typed [LBytes] producer; a
    [0x] key is [TPubKeyHash] and keeps its bytes). *)

(** Lane 90 r24 (review r23 B1): the dispatch-arm prefix chain. An
    [on[...]] arm checks against a fresh prefix, so resolving through
    the arm's own prefix alone cannot reach cells defined before the
    dispatch (caller bindings, helper-argument cells) — short literals
    used to slip through in arms. [check_dispatch] pushes its outer
    prefix here while its arms check and pops it afterwards, so
    resolution searches the current prefix first, then the chain
    innermost-out. Every route reachable inside dispatch arms — nested
    dispatch, helpers called from arms — resolves origins exactly like
    top-level code. The chain is per compile: [check_dispatch] restores
    it under [Fun.protect], so sequential compiles never see a stale
    entry. *)
let outer_prefix_chain : checked_stmt list list ref = ref []

let push_outer_prefix (outer : checked_stmt list) : unit =
  outer_prefix_chain := outer :: !outer_prefix_chain

let pop_outer_prefix () : unit =
  match !outer_prefix_chain with
  | _ :: rest -> outer_prefix_chain := rest
  | [] -> ()

let find_cell_in_chain (n : string)
    (prefixes : checked_stmt list list) : (lexpr * ty) option =
  let rec scan = function
    | [] -> None
    | cells :: rest -> (
        match
          List.find_opt
            (function CBind (m, _, _) -> String.equal m n | _ -> false)
            cells
        with
        | Some (CBind (_, lx, ty)) -> Some (lx, ty)
        | _ -> scan rest)
  in
  scan prefixes

let rec resolve_origin ~env ~(prefix : checked_stmt list ref)
    (seen : string list) : lexpr -> lexpr = function
  | LName n ->
      if List.mem n seen then LName n
      else (
        match env_find env n with
        | Some en -> resolve_origin ~env ~prefix (n :: seen) en.cexpr
        | None -> (
            match
              find_cell_in_chain n (!prefix :: !outer_prefix_chain)
            with
            | Some (lx, _) -> resolve_origin ~env ~prefix (n :: seen) lx
            | None -> LName n))
  | e -> e

(** Typed twin of [resolve_origin]: bindings and cells carry the
    definition-site type, so a resolved literal is judged by what its
    definition produced (a quoted string is [TString], a 0x key is
    [TPubKeyHash]) rather than by the use-site assumption. The returned
    term is the resolved one; callers keep the original term when the
    gate changes nothing (lane 90 r24 B2). *)
let rec resolve_origin_typed ~env ~(prefix : checked_stmt list ref)
    (seen : string list) : lexpr * ty -> lexpr * ty = function
  | LName n, ty ->
      if List.mem n seen then (LName n, ty)
      else (
        match env_find env n with
        | Some en ->
            resolve_origin_typed ~env ~prefix (n :: seen)
              (en.cexpr, en.cty)
        | None -> (
            match
              find_cell_in_chain n (!prefix :: !outer_prefix_chain)
            with
            | Some lx_ty ->
                resolve_origin_typed ~env ~prefix (n :: seen) lx_ty
            | None -> (LName n, ty)))
  | e -> e

(** Lane 90 r24: the cell a [sp`txOutRef] read is rooted at. The
    [Spending $ ...] desugar binds its shape-cast cell (a
    [PlutusV3.SpendingScript] ledger cast); the Spending view exposes
    the outref at field 0 as raw data ([datum] lives at field 1, so an
    index-0 match never mistakes it for the txid). *)
let is_spending_script_cell ~env ~(prefix : checked_stmt list ref)
    (e : lexpr) : bool =
  match resolve_origin ~env ~prefix [] e with
  | LCast c -> String.equal c.cspelling "PlutusV3.SpendingScript"
  | _ -> false

(** Lane 90 r25 (review r24 B4): the spent-output-reference read
    [[sp`txOutRef]] through the Spending view — [LNominalField (cell, 0)]
    over the SpendingScript shape-cast cell, through bindings. The
    Spending view exposes the outref at field 0 as raw data (the lane 90
    r24 law above), so this is exactly the cell the TxOutRef cast reads. *)
let is_spending_outref ~env ~(prefix : checked_stmt list ref)
    (e : lexpr) : bool =
  match resolve_origin ~env ~prefix [] e with
  | LNominalField (cell, 0)
    when is_spending_script_cell ~env ~prefix cell ->
      true
  | _ -> false

(** Lane 90 r30 (review r27 B1/B2): the normalised txid-source
    matchers. These run on NORMALISED terms ([norm_txid] below has
    already resolved every nested name through the check env and the
    checked prefixes), so a bound outref ([ref: sp`txOutRef]), a helper
    parameter cell ([$aN]), or a dispatch-arm rebinding is already its
    definition-site value before matching — no spelling hides the own
    txid. One expression IS a transaction-id read: the per-row
    spent-input txid view, or field 0 of the script's own TxOutRef —
    positional [field[sp`txOutRef; 0]] (or [field] of that, the raw 32
    bytes), [cast[PlutusV3.TxOutRef; sp`txOutRef]] then [r`id], or
    [PlutusV3.TxOutRef $ sp`txOutRef] then [r`id] (lane 90 r25 N1: the
    [$] form lowers to the same cast), or [first[constrFields[outref]]]
    (field 0 of the outref Constr is the txid). Lane 90 r33 (review r30
    B1): the cast spelling is irrelevant — the runtime cast checks only
    the Constr tag and arity, both of which the spending outref
    satisfies (tag 0, two fields), so field 0 of ANY cast (or nominal
    view) whose subject normalises to the spending outref is the txid,
    whatever the target type's name ([StakeDatumV1.StakeDatum],
    [PlutusV3.TxOutRef] alike). The decision is by origin (the subject
    chain), never by the spelling. *)
let norm_is_spending_cell (cell : lexpr) : bool =
  match cell with
  | LCast c -> String.equal c.cspelling "PlutusV3.SpendingScript"
  | _ -> false

(** The normalised script's-own-output-reference data: the Spending
    view's outref field, or a checked cast cell over it (the lane 90 r27
    direct-cast form, or the [$]/[cast] desugar). Lane 90 r33 (review
    r30 B1): any cast spelling counts — the match recurses into the
    cast subject, so a user-module cast over outref data is outref
    data; a cast over user data (a datum or redeemer cell, N8) is
    not. *)
let rec norm_is_outref_data (n : lexpr) : bool =
  match n with
  | LNominalField (cell, 0) -> norm_is_spending_cell cell
  | LCast c -> norm_is_outref_data c.csubject
  | _ -> false

(** ADDENDUM 10 gate shared by both txid comparison shapes: a quoted
    literal reaching the input-txid slot refuses located [KARD-E2823]
    unless it is exactly 64 hex characters, which decode to 32 bytes
    exactly as the direct form does. *)
let refuse_or_decode_txid ~span (raw : bytes) : lexpr =
  let s = Bytes.to_string raw in
  let len = String.length s in
  if len = 64 then
    (match Cabol_common.Hex.decode s with
    | Some b when Bytes.length b = 32 -> LBytes b
    | _ ->
        refuse code_cmp_types span
          (Printf.sprintf
             "quoted authority TxId must be exactly 64 \
              hexadecimal characters (32 bytes), got a \
              64-character string that does not decode"))
  else
    refuse code_cmp_types span
      (Printf.sprintf
         "quoted authority TxId must be exactly 64 \
          hexadecimal characters (32 bytes), got %d characters"
         len)

(** Lane 90 r35 (review r33 B1), lane 90 r37 (review r36 B1), lane 90
    r38 (review r37 B1): the width the checker sees for
    compile-time-known bytes. [Known z] is an exact width; [Fault] is a
    value the builtin faults on at runtime — a slice whose start or take
    length lies outside the builtin's 64-bit integer range (verified
    against the pinned pluc: [sliceByteString] faults with "Start index
    does not fit in a 64-bit integer" / "Length does not fit in a 64-bit
    integer" — 2^63 and -2^63-1 fault, 2^63-1 and -2^63 pass, a
    negative take length takes nothing). A faulting value never matches
    at runtime, so every gate below treats [Fault] like a wrong width
    (refuse located), never like unknown. [Unknown] is a value the
    checker cannot see — a ledger or datum read, a name with no
    definition-site value, a computed value with unknown inputs. Those
    keep comparing bytewise, as before. *)
type known_width =
  | Known of Z.t
  | Fault
  | Unknown

(** Lane 90 r38 (review r37 B1): the builtin's integer range. The
    emitter lowers [bytes[`slice(x;from;to_)]] to [sliceByteString from
    (to-from) x], so exactly [from] and the take length [to-from] must
    fit a signed 64-bit integer — [to_] itself is never passed to the
    builtin. *)
let builtin_int_min = Z.of_string "-9223372036854775808"
let builtin_int_max = Z.of_string "9223372036854775807"

let fits_builtin_int (z : Z.t) : bool =
  Z.leq builtin_int_min z && Z.leq z builtin_int_max

(** Lane 90 r35 (review r33 B1), lane 90 r37 (review r36 B1), lane 90
    r38 (review r37 B1): the width of [bytes[`slice(x;from;to_)]]. ONE
    definition shared by the checker ([known_byte_len] below) and the
    closed folder ([Locked_program.r1_slice]): the emitter lowers slice
    as [from,to) — [sliceByteString from (to-from) x] — and pluc
    evaluates the builtin as take-after-drop (verified against the
    pinned pluc on every sign combination: a negative start drops
    nothing, a negative take length takes nothing, an over-long take
    clamps to the operand). A start or take length outside the builtin's
    integer range is a FAULT (pluc rejects), never a clamp. So a
    total slice holds [max 0 (min (to-from) (n - max 0 from))] bytes when
    the operand is [n] bytes, for every sign of the bounds — for
    non-negative bounds this equals the r35 formula. All arithmetic is
    in [Z]: native-int folding wrapped [MAXI - -2] to a negative width
    and folded [2147483648 * 2147483648 * 2] to 0. Callers pass through
    negative bounds as well as non-negative ones. *)
let slice_result_len ~n ~from ~to_ : known_width =
  let len = Z.sub to_ from in
  if not (fits_builtin_int from) || not (fits_builtin_int len) then Fault
  else Known (Z.max Z.zero (Z.min len (Z.sub n (Z.max Z.zero from))))

(** Lane 90 r39 (review r38 B1): the integer the checker sees. ONE
    three-valued definition shared by every gate, exactly like
    [known_width] for the byte half: [IKnown z] is an exact value;
    [IFault] is a value whose evaluation faults at runtime — a [len] /
    [at] / [int] view of a faulting byte value (the builtin's argument
    is evaluated before the builtin runs, so a faulting subject faults
    the view), or [+ *] with a faulting side; [IUnknown] is a value the
    checker cannot see — a content-dependent [at] / [int] view, a count
    of a non-literal list, a name with no definition-site value, a
    computed value with unknown inputs. Every gate below treats
    [IFault] like a fault (refuse located — the check can never match),
    never like unknown. *)
type known_int =
  | IKnown of Z.t
  | IFault
  | IUnknown

(** Lane 90 r24: the compile-time-known integer value. Lane 90 r25
    (review r24 B1): integer leaves compute too — the byte views admit
    integer expressions as bounds ([is_int_lowerable]), so a bound
    spelled [1+2], [2*3] or [bytes[`len("abc")]] is still a known
    length. Lane 90 r32: the integer half is a top-level mutual partner
    ([known_int_of]) so the fixed-width gate can judge a known length
    bound without changing this law. Lane 90 r38 (review r37 B1): all
    bound arithmetic is in [Z], never native int — native folding
    wrapped huge products to 0. A huge literal is still known
    ([IKnown v]): the gates below compare it exactly, so
    [bytes[`len(x)]] = 2^63+28] refuses like [... = 29]. Lane 90 r39
    (review r38 B1): [LByteAt] / [LByteInt] of a faulting subject are
    [IFault] (their subject is evaluated first); content-dependent
    views stay [IUnknown]. Lane 90 r40 (review r39 B1): a known
    out-of-range [LByteAt] index is [IFault] too (indexByteString
    faults: a known negative index whatever the subject, a known index
    at or past a known-width subject's end). Lane 90 r41 (review r40
    B1): a known index outside the builtin's integer range is [IFault]
    on an Unknown-width subject as well. *)
let rec known_int_of ~env ~(prefix : checked_stmt list ref)
    (seen : string list) ((e', _) : lexpr * ty) : known_int =
  match resolve_origin_typed ~env ~prefix seen (e', TInt) with
  | LInt v, _ -> IKnown v
  | LAdd (a, b), _ -> (
      match
        (known_int_of ~env ~prefix seen (a, TInt), known_int_of ~env ~prefix seen (b, TInt))
      with
      | IKnown x, IKnown y -> IKnown (Z.add x y)
      | IFault, _ | _, IFault -> IFault
      | _ -> IUnknown)
  | LMul (a, b), _ -> (
      match
        (known_int_of ~env ~prefix seen (a, TInt), known_int_of ~env ~prefix seen (b, TInt))
      with
      | IKnown x, IKnown y -> IKnown (Z.mul x y)
      | IFault, _ | _, IFault -> IFault
      | _ -> IUnknown)
  | LByteLen x, _ -> (
      match known_byte_len ~env ~prefix seen (x, TBytes) with
      | Known z -> IKnown z
      | Fault -> IFault
      | Unknown -> IUnknown)
  | LByteAt (s, i), _ -> (
      match
        ( known_byte_len ~env ~prefix seen (s, TBytes),
          known_int_of ~env ~prefix seen (i, TInt) )
      with
      | Fault, _ | _, IFault -> IFault
      (* Lane 90 r40 (review r39 B1): ONE fault rule for every byte/int
         operator — a faulting input faults the view before any other
         judgement. indexByteString faults on an out-of-range index, so
         a known negative index faults whatever the subject, and a known
         index at or past a known-width subject's end is [IFault].
         Lane 90 r41 (review r40 B1): the index itself reaches the
         builtin, so a known index outside the builtin's integer range
         is [IFault] on an Unknown-width subject too (matching the
         slice-start rule) — the dead check refuses instead of
         compiling. *)
      | _, IKnown j when Z.lt j Z.zero -> IFault
      | _, IKnown j when not (fits_builtin_int j) -> IFault
      | Known n, IKnown j when Z.geq j n -> IFault
      | _ -> IUnknown)
  | LByteInt s, _ -> (
      match known_byte_len ~env ~prefix seen (s, TBytes) with
      | Fault -> IFault
      | Known _ | Unknown -> IUnknown)
  | LCount s, _ -> (
      match resolve_origin ~env ~prefix [] s with
      | LBytesList (elems, _) -> IKnown (Z.of_int (List.length elems))
      | _ -> IUnknown)
  | _ -> IUnknown

and known_byte_len ~env ~(prefix : checked_stmt list ref)
    (seen : string list) ((e, ty) : lexpr * ty) : known_width =
  match resolve_origin_typed ~env ~prefix seen (e, ty) with
  | LBytes raw, _ -> Known (Z.of_int (Bytes.length raw))
  | LByteConcat (a, b), _ -> (
      match
        ( known_byte_len ~env ~prefix seen (a, TBytes),
          known_byte_len ~env ~prefix seen (b, TBytes) )
      with
      | Known x, Known y -> Known (Z.add x y)
      | Fault, _ | _, Fault -> Fault
      | Unknown, _ | _, Unknown -> Unknown)
  | LByteSlice (x, f, t), _ -> (
      (* Lane 90 r37 (review r36 B1): every sign of the bounds resolves
         through [slice_result_len], whose definition matches pluc's
         take-after-drop law (a negative start drops nothing, a negative
         take length takes nothing) — so a dead check with a negative
         bound refuses exactly like its non-negative twin. Lane 90 r38
         (review r37 B1): a bound the checker cannot see is [Unknown]
         (the slice may be live); a bound outside the builtin's integer
         range is [Fault] (pluc rejects, so the slice never matches) —
         never a wrapped width. Lane 90 r40 (review r39 B1): ONE fault
         rule for every byte/int operator — the operand is judged FIRST:
         a faulting subject is itself a fault whatever the bounds are
         (sliceByteString evaluates its subject before the bounds), and
         a known start outside the builtin's integer range faults by
         itself (the [from] argument reaches the builtin directly),
         whatever the other bound is. *)
      match known_byte_len ~env ~prefix seen (x, TBytes) with
      | Fault -> Fault
      | xw -> (
          match
            ( known_int_of ~env ~prefix seen (f, TInt),
              known_int_of ~env ~prefix seen (t, TInt) )
          with
          | IFault, _ | _, IFault -> Fault
          | IKnown from, _ when not (fits_builtin_int from) -> Fault
          | IKnown from, IKnown to_ -> (
              match xw with
              | Fault -> Fault
              | Known n -> slice_result_len ~n ~from ~to_
              | Unknown ->
                  let len = Z.sub to_ from in
                  if not (fits_builtin_int len) then Fault else Unknown)
          | _ -> Unknown))
  | LSha256 x, _ | LSha3_256 x, _ -> (
      match known_byte_len ~env ~prefix seen (x, TBytes) with
      | Known _ -> Known (Z.of_int 32)
      | Fault -> Fault
      | Unknown -> Unknown)
  | _ -> Unknown

let byte_view_key : lexpr -> string = function
  | LByteConcat _ -> "concat"
  | LByteSlice _ -> "slice"
  | LSha256 _ -> "sha256"
  | LSha3_256 _ -> "sha3_256"
  | _ -> "bytes"

(** Lane 90 r30 (review r27 B1/B2): the txid abstract value
    lattice. The trigger and the gate share ONE analysis over the
    normalised form — every comparison or membership in which either
    side's abstract value includes [Txid] is a txid comparison, and the
    strict rule below is applied by ONE function whose default arm
    REFUSES. Transfer rules:
    - projections ([LField]/[LNominalField]), [first], [constrFields]
      and casts propagate their subject's value;
    - every other form folds its parts ([A_Computed true] when any part
      hides the txid, [A_Computed false] for clean computations);
    - a literal byte list is a computation for gate purposes (its
      elements are judged individually at membership), so it never
      classifies as a pure read even when an element hides the txid. *)
type txabs =
  | A_Known of bytes  (** a compile-time-known byte literal *)
  | A_Txid  (** a pure txid-source read (per-input view or own-txid read) *)
  | A_Ledger  (** a pure non-txid ledger/datum/redeemer read path *)
  | A_Computed of bool  (** computation; flag = hides a txid read *)
  | A_Unknown  (** invisible to the checker: no definition-site value *)

(** A comparison or membership side (or haystack element) makes the
    whole comparison a txid comparison exactly when its abstract value
    includes [Txid]: a pure read, or a computation hiding one. *)
let txid_inside (v : txabs) : bool =
  match v with A_Txid | A_Computed true -> true | _ -> false

(** Lane 90 r30 (review r27 B1): normalise before classifying. EVERY
    nested name resolves through the check env AND the checked prefixes
    (lane 90 r24 B1: the dispatch-arm chain), so a bound outref, a
    helper-parameter cell ([$aN]), a caller-rebinding internal ([$bN])
    or a dispatch-arm field is already its definition-site value before
    the matchers run. Terminates: every binder freshens to a unique
    internal denoting its definition ([check_call], lane 90 r15 B2),
    so definition-site values never cycle back through the name being
    resolved; the [seen] guard closes the loop defensively. *)
let rec norm_txid ~env ~(prefix : checked_stmt list ref)
    (seen : string list) (e : lexpr) : lexpr =
  let self = norm_txid ~env ~prefix in
  match e with
  | LName n ->
      if List.mem n seen then e
      else (
        match env_find env n with
        | Some en -> self (n :: seen) en.cexpr
        | None -> (
            match
              find_cell_in_chain n (!prefix :: !outer_prefix_chain)
            with
            | Some (lx, _) -> self (n :: seen) lx
            | None -> e))
  | LField (s, i) -> LField (self seen s, i)
  | LNominalField (s, i) -> LNominalField (self seen s, i)
  | LFirst s -> LFirst (self seen s)
  | LConstrFields s -> LConstrFields (self seen s)
  | LCast c -> LCast { c with csubject = self seen c.csubject }
  | LBytesList (elems, kind) ->
      LBytesList (List.map (self seen) elems, kind)
  | LIn (a, b, k) -> LIn (self seen a, self seen b, k)
  | LInVec (a, b, k) -> LInVec (self seen a, self seen b, k)
  | LEqVec (a, b, f, w) -> LEqVec (self seen a, self seen b, f, w)
  | LAndVec (a, b) -> LAndVec (self seen a, self seen b)
  | LWhere (a, b) -> LWhere (self seen a, self seen b)
  | LAdd (a, b) -> LAdd (self seen a, self seen b)
  | LMul (a, b) -> LMul (self seen a, self seen b)
  | LAnd (a, b) -> LAnd (self seen a, self seen b)
  | LOr (a, b) -> LOr (self seen a, self seen b)
  | LEqBytes (a, b) -> LEqBytes (self seen a, self seen b)
  | LNeBytes (a, b) -> LNeBytes (self seen a, self seen b)
  | LEqBool (a, b) -> LEqBool (self seen a, self seen b)
  | LNeBool (a, b) -> LNeBool (self seen a, self seen b)
  | LCmpInt (op, a, b) -> LCmpInt (op, self seen a, self seen b)
  | LByteConcat (a, b) -> LByteConcat (self seen a, self seen b)
  | LByteAt (a, b) -> LByteAt (self seen a, self seen b)
  | LByteSlice (x, f, t) ->
      LByteSlice (self seen x, self seen f, self seen t)
  | LSha256 s -> LSha256 (self seen s)
  | LSha3_256 s -> LSha3_256 (self seen s)
  | LSumVec s -> LSumVec (self seen s)
  | LAllVec s -> LAllVec (self seen s)
  | LNot s -> LNot (self seen s)
  | LConstrTag s -> LConstrTag (self seen s)
  | LCount s -> LCount (self seen s)
  | LDataKind s -> LDataKind (self seen s)
  | LByteLen s -> LByteLen (self seen s)
  | LByteInt s -> LByteInt (self seen s)
  | LMintAsset _ as leaf -> leaf
  | LPaidTo k -> LPaidTo (self seen k)
  | ( LBool _ | LInt _ | LBytes _ | LTxSignatories | LValidityFrom
    | LValidityTo | LMintCountAt | LMintCount | LInputsTxid
    | LInputsIndex | LMintPolicy | LMintQuantity ) as leaf ->
      leaf

(** Lane 90 r30 (review r27 B1/B2): classify the NORMALISED form. The
    own-txid leaves ([norm_is_own_txid_read]) and the per-input view
    match first; projections and casts propagate; every other form
    folds. A literal byte list folds too: as a whole it is never a pure
    read (membership judges its elements one by one), so a list hiding
    the txid triggers as a computation and refuses as a whole. *)
let rec txabs_of_norm (n : lexpr) : txabs =
  let self = txabs_of_norm in
  let fold2 a b =
    if txid_inside (self a) || txid_inside (self b) then A_Computed true
    else A_Computed false
  in
  let fold1 a = if txid_inside (self a) then A_Computed true else A_Computed false in
  match n with
  | LInputsTxid -> A_Txid
  | LField (s, 0) when norm_is_outref_data s -> A_Txid
  | LNominalField (s, 0) when norm_is_outref_data s -> A_Txid
  | LFirst (LConstrFields s) when norm_is_outref_data s -> A_Txid
  | LBytes b -> A_Known b
  | LName _ -> A_Unknown
  | LTxSignatories | LValidityFrom | LValidityTo | LMintCountAt
  | LMintCount | LInputsIndex | LMintPolicy | LMintQuantity ->
      A_Ledger
  | LField (s, _) | LNominalField (s, _) | LFirst s | LConstrFields s ->
      self s
  | LCast c -> self c.csubject
  | LBytesList (elems, _) ->
      if List.exists (fun e -> txid_inside (self e)) elems then
        A_Computed true
      else A_Computed false
  | LIn (a, b, _) | LInVec (a, b, _) | LEqVec (a, b, _, _)
  | LAndVec (a, b) | LWhere (a, b) | LAdd (a, b) | LMul (a, b)
  | LAnd (a, b) | LOr (a, b) | LEqBytes (a, b) | LNeBytes (a, b)
  | LEqBool (a, b) | LNeBool (a, b) | LCmpInt (_, a, b)
  | LByteConcat (a, b) | LByteAt (a, b) ->
      fold2 a b
  | LByteSlice (x, f, t) ->
      if txid_inside (self x) || txid_inside (self f)
         || txid_inside (self t) then A_Computed true
      else A_Computed false
  | LSha256 s | LSha3_256 s | LSumVec s | LAllVec s | LNot s | LConstrTag s | LCount s
  | LDataKind s | LByteLen s | LByteInt s | LPaidTo s ->
      fold1 s
  | LBool _ | LInt _ | LMintAsset _ -> A_Computed false

(** The abstract value of a CHECKED expression: normalise, then
    classify. *)
let txabs_of ~env ~(prefix : checked_stmt list ref) (e : lexpr) : txabs =
  txabs_of_norm (norm_txid ~env ~prefix [] e)

(** Lane 90 r30 (review r27 B1/B2/B4): the txid comparison's closed
    rule, shared by every diagnostic below. A txid comparison takes a
    64-hex literal (32 bytes) or a value read from the ledger — a
    ledger, datum or redeemer cell reached only by bindings, field
    projections, indexing, first/element selection and casts. Computed
    bytes (concat, slice, sha256, arithmetic-dependent widths) are not
    allowed, even when every leaf is ledger-read, and even in the shape
    of the script's own txid. There is no txid-typed constant or
    script-parameter spelling in Karda today. *)
let txid_slot_rule =
  "a txid comparison takes a 64-hex literal (32 bytes) or a value \
   read from the ledger (Karda has no txid-typed constant or \
   script-parameter spelling); computed bytes (concat, slice, sha256, \
   arithmetic-dependent widths) are not allowed"

(** Lane 90 r30 (review r27 B1/B2): the ONE judge for every value
    reaching a txid comparison. Returns the term to lower: the decoded
    bytes for a 64-hex literal — directly, or as the head of [first]
    over a literal list — otherwise the ORIGINAL term when the abstract
    value is a pure txid read ([A_Txid]: ledger data, judged strictly
    on the other side), a pure ledger read ([A_Ledger]), or invisible
    ([A_Unknown]: bytewise, as before). The default arm REFUSES located
    [KARD-E2823]: a computed value (concat, slice, sha256,
    arithmetic-dependent widths) refuses even when every leaf is read
    from the ledger, and so does any other known non-txid value.
    Callers substitute the result only when the judge changes it (lane
    90 r24 B2). *)
let rec judge_txid_side ~env ~(prefix : checked_stmt list ref) ~span
    ((e, ty) : lexpr * ty) : lexpr =
  let refuse_computed (resolved : lexpr) =
    match resolved with
    | LByteConcat _ | LByteSlice _ | LSha256 _ | LSha3_256 _ as view -> (
        match known_byte_len ~env ~prefix [] (view, TBytes) with
        | Known n ->
            refuse code_cmp_types span
              (Printf.sprintf
                 "a compile-time-known bytes[`%s] result (%s bytes) is \
                  not a transaction id: %s" (byte_view_key view)
                 (Z.to_string n) txid_slot_rule)
        | Fault ->
            refuse code_cmp_types span
              (Printf.sprintf
                 "a compile-time-known bytes[`%s] result faults at runtime \
                  (a slice bound outside the builtin's integer range) \
                  and is not a transaction id: %s" (byte_view_key view)
                 txid_slot_rule)
        | Unknown ->
            refuse code_cmp_types span
              ("a compile-time-known value is not a transaction id: "
              ^ txid_slot_rule))
    | _ ->
        refuse code_cmp_types span
          ("a compile-time-known value is not a transaction id: "
          ^ txid_slot_rule)
  in
  match resolve_origin_typed ~env ~prefix [] (e, ty) with
  | LBytes raw, TString -> refuse_or_decode_txid ~span raw
  | LBytes _, TPubKeyHash ->
      refuse code_cmp_types span
        ("a payment-key literal (0x followed by 56 hex characters, 28 \
          bytes) is not a transaction id: " ^ txid_slot_rule)
  | LBytes raw, _ ->
      refuse code_cmp_types span
        (Printf.sprintf "a %d-byte literal is not a transaction id: %s"
           (Bytes.length raw) txid_slot_rule)
  | LFirst subj, _ -> (
      (* Lane 90 r25 (review r24 B2): [first] over a literal list is
         its head element — a 64-hex head decodes to the same 32 bytes
         as the direct form (one literal, one meaning), a key head
         refuses as a key, any other known head refuses. A non-literal
         list is judged by its abstract value below. *)
      match resolve_origin ~env ~prefix [] subj with
      | LBytesList (head :: _, kind) -> (
          let assumed =
            match kind with
            | BEHash28 -> TPubKeyHash
            | BEPlain | BERow -> TString
          in
          let g = judge_txid_side ~env ~prefix ~span (head, assumed) in
          if g == head then e else g)
      | _ -> (
          match txabs_of ~env ~prefix e with
          | A_Txid | A_Ledger | A_Unknown -> e
          | A_Known _ | A_Computed _ -> refuse_computed e))
  | resolved, _ -> (
      match txabs_of ~env ~prefix e with
      | A_Txid | A_Ledger | A_Unknown -> e
      | A_Known _ | A_Computed _ -> refuse_computed resolved)

(** ADDENDUM 12 (1), lane 90 r32: the fixed-width ledger field gate.
    The r30 txid lattice stays exactly as it is (same trigger, same
    judge, same messages): the txid slot is a strict allow-list (only a
    64-hex literal or a pure ledger read passes). Every OTHER
    fixed-width ledger field the locked surface reads is a pure width
    rule instead: a comparison or membership between the field and
    compile-time-known bytes of a DIFFERENT width can never match and
    refuses located [KARD-E2823]; known bytes of the RIGHT width, a
    ledger-vs-ledger pair, and a computed-from-ledger side of unknown
    width keep compiling unchanged, byte-identical to before. One
    analysis ([ledger_field_width_of] below, over the same normalised
    form), one code, applied at every comparison and membership shape
    after the txid gate. Key slots already strict by FAM-2 (a quoted
    string against a key, the signatory-needle slot) keep their codes:
    this gate never fires where FAM-2 already refused.

    Widths, checked against the Plutus V3 ledger types (TxId and
    DatumHash are Blake2b-256, 32 bytes; PubKeyHash, ScriptHash,
    credentials, DRep/committee credentials and pool ids are
    Blake2b-224, 28 bytes; AssetName is at most 32 bytes):
    - input-txid rows and the script's own TxOutRef id: 32 (owned by
      the r30 txid gate; reported here only so [bytes[`len]]] views
      over the own txid judge the same 32);
    - mint-policy rows ([tx[`mint;`policy]], currency symbols of minted
      assets — the empty Ada symbol cannot be minted, so every minted
      row is a 28-byte script hash): 28;
    - signatory elements ([tx`signatories], PubKeyHashes): 28;
    - declared [PlutusV3.PubKeyHash] field reads (datum, credential and
      voter records, e.g. [cred`beneficiary]): 28 by definition-site
      type ([Locked_prim.pub_key_hash_bytes]) when the value is
      ledger-built.
    No datum-hash byte view exists on the locked surface (inline datums
    only), and DRep/committee credentials and pool ids reach the
    surface only inside user-typed cells — their declared-PubKeyHash
    subfields are covered above; anything else has unknown width and
    keeps comparing. Token names are already capped at 32 bytes at the
    mint-view argument (even-length hex up to 64 characters,
    [KARD-E2827]), so no gate is needed there. Lane 90 r33 (review r30
    B3): paid-to filter keys and list-left needles against key lists
    are key slots too — a quoted string there ([paid_to("ben")],
    [["ben"]] in signatories) is a dead check and refuses with the
    FAM-2 key-slot code, exactly like the scalar slot. *)

(** The known fixed width of a ledger field read: the field name for
    the diagnostic and its width in bytes. Runs on the normalised form
    (every nested binding resolved through the check env and the
    dispatch-arm prefix chain, as in the r30 lattice), so a bound mint
    walk, a helper-passed policy list, or an arm-rebinding resolves
    before matching. The declared-key-hash fallback recovers the
    definition-site type through bindings, helper cells and dispatch
    arms ([resolve_origin_typed]); a direct (unbound) nominal read
    keeps its use-site type, and a quoted/0x literal or user value is
    never a field (they are the KNOWN side, judged by width). *)
let ledger_field_width_of ~env ~(prefix : checked_stmt list ref)
    ((e, ty) : lexpr * ty) : (string * int) option =
  let n = norm_txid ~env ~prefix [] e in
  match n with
  | LMintPolicy -> Some ("a mint policy id", 28)
  | LTxSignatories -> Some ("a transaction signatory", 28)
  | (LField (s, 0) | LNominalField (s, 0)) when norm_is_outref_data s ->
      Some ("the transaction id", 32)
  | LFirst (LConstrFields s) when norm_is_outref_data s ->
      Some ("the transaction id", 32)
  | _ -> (
      match resolve_origin_typed ~env ~prefix [] (e, ty) with
      | _, TPubKeyHash -> (
          (* A non-literal key-hash value is exactly 28 bytes on every
             path that does not fault: a 0x literal by parse, a declared
             [PlutusV3.PubKeyHash] field by the runtime Shape_bytes28
             check — through bindings, helper cells and dispatch arms,
             and across the user-cast datum boundary (the cast enforces
             the width; the r30 datum/user provenance law is about the
             txid allow-list, not about widths). A literal normalises to
             [LBytes]: it is the KNOWN side, judged by width instead, so
             pure user-literal pairs keep comparing as before. *)
          match n with
          | LBytes _ -> None
          | _ -> Some ("a declared key hash", 28))
      | _ -> None)

(** The known width of the KNOWN side of a width comparison: what
    [known_byte_len] sees, plus a [first] head over a literal list
    (the r30 first-head law — one literal, one meaning: [first[["ab"]]]
    IS the 2-byte "ab"). Lane 90 r37 (review r36 B2): the [first]/list
    walk recurses on the abstract value — bindings, helper results and
    [first] heads resolve at every level, so nesting depth cannot hide
    a dead width ([first[[first[["ben"]]]]] judges like ["ben"]).
    Terminates: each step either resolves a name (the threaded [seen]
    closes cycles, as in [norm_txid]) or strips one [LFirst]/head
    constructor off the resolved form. Never used by the txid judge, so
    r30 messages do not move. *)
let rec known_gate_width_seen ~env ~(prefix : checked_stmt list ref)
    (seen : string list) ((e, ty) : lexpr * ty) : known_width =
  match known_byte_len ~env ~prefix seen (e, ty) with
  | (Known _ | Fault) as m -> m
  | Unknown -> (
      match resolve_origin ~env ~prefix seen e with
      | LFirst subj -> known_gate_width_seen ~env ~prefix seen (subj, ty)
      | LBytesList (head :: _, _) ->
          known_gate_width_seen ~env ~prefix seen (head, ty)
      | _ -> Unknown)

let known_gate_width ~env ~(prefix : checked_stmt list ref)
    ((e, ty) : lexpr * ty) : known_width =
  known_gate_width_seen ~env ~prefix [] (e, ty)

(** Lane 90 r35 (review r33 B2): whether a key-slot value is dead on
    arrival. Runs on the ABSTRACT value, never the literal syntax: every
    binding, helper result, dispatch-arm rebinding, [first] head and byte
    computation resolves through [resolve_origin_typed] before judging
    (one default-refuse analysis, as r30's txid lattice). [Dead_string]
    is a quoted string (bytes, never a key, FAM-2, whatever its width);
    [Dead_width m] is compile-time-known bytes of width [m] other than
    28. [Live_key] is anything that may be a key: a 0x literal, a
    declared key, a ledger read, invisible (unknown) bytes, or computed
    bytes of exactly 28 (which still filter bytewise, as before). *)
type key_slot_value =
  | Dead_string
  | Dead_width of Z.t
  | Dead_fault
      (** Lane 90 r38 (review r37 B1): a faulting computation in a key
          slot — a slice whose start or length lies outside the builtin's
          integer range. pluc rejects, so the membership never matches. *)
  | Live_key

let key_slot_value_of ~env ~(prefix : checked_stmt list ref)
    ((e, ty) : lexpr * ty) : key_slot_value =
  match resolve_origin_typed ~env ~prefix [] (e, ty) with
  | LBytes _, TString -> Dead_string
  | _ -> (
      match known_gate_width ~env ~prefix (e, ty) with
      | Known m when not (Z.equal m (Z.of_int 28)) -> Dead_width m
      | Fault -> Dead_fault
      | _ -> Live_key)

(** Lane 90 r35 (review r33 B2): the declared type of a nominal
    field read. A direct [LNominalField (se, i)] keeps the use-site dummy
    type ([TBytes] under [bytes[`len]]), so the width gates cannot see it.
    The subject's definition-site type (a lambda parameter or binding
    holding the declared record) names the record, and field [i]'s
    declared meaning is the definition-site type of the read — the same
    projection the checker uses at [EKey]. *)
let nominal_field_declared_ty ~env ~(prefix : checked_stmt list ref)
    (se : lexpr) (i : int) : ty option =
  let rse, sty = resolve_origin_typed ~env ~prefix [] (se, TUnknown) in
  match sty with
  | TNominal n -> (
      match List.nth_opt n.nfields i with
      | Some (_, NFChecked ty) -> Some ty
      | Some (_, NFShape Shape_bytes28) -> Some TPubKeyHash
      | Some (_, NFShape Shape_bytes) -> Some TBytes
      | Some (_, NFShape Shape_int) -> Some TInt
      | _ -> None)
  | _ -> (
      (* The definition-site chain degrades to [TUnknown] where it crosses
         the library application boundary (the policy parameter carries
         the argument's use-site type), but the resolved value is the
         library's cast cell, whose [cshapes] are index-aligned with the
         declared fields — a [Shape_bytes28] field reads exactly 28 bytes
         on every path that does not fault, so it judges like a declared
         key. Fields the cast does not shape stay unknown. *)
      match rse with
      | LCast c -> (
          match List.nth_opt c.cshapes i with
          | Some (Some Shape_bytes28) -> Some TPubKeyHash
          | Some (Some Shape_bytes) -> Some TBytes
          | Some (Some Shape_int) -> Some TInt
          | _ -> None)
      | _ -> None)

(** Lane 90 r35 (review r33 B2), lane 90 r37 (review r36 B2): a
    declared-key haystack — a key list every element of which is a
    28-byte key: a declared (non-literal) key read (a datum, credential
    or voter field, or a name, helper result or dispatch-arm rebinding
    resolving to one) or a 28-byte literal (a 0x literal is exactly 28
    bytes by parse, so it can only ever hold a key; a quoted string of
    another width can never match it). A non-28-byte literal element can
    never be a key, and an unresolvable name keeps the haystack
    comparing bytewise, as does anything the checker cannot see. *)
let declared_key_haystack ~env ~(prefix : checked_stmt list ref)
    (elems : lexpr list) : bool =
  List.for_all
    (fun e ->
      match resolve_origin_typed ~env ~prefix [] (e, TPubKeyHash) with
      | LName _, _ -> false
      | LBytes b, _ when Bytes.length b = 28 -> true
      | LBytes _, _ -> false
      | _, TPubKeyHash -> true
      | _ -> false)
    elems

(** Refuse a width-dead byte check with the one KARD code. *)
let refuse_width_mismatch ~span (fname : string) (w : int) (m : Z.t) =
  refuse code_cmp_types span
    (Printf.sprintf
       "%s is %d bytes; this compile-time-known value is %s bytes, so \
        the check can never match" fname w (Z.to_string m))

(** Lane 90 r38 (review r37 B1): a faulting computation where a
    fixed-width ledger field is expected — pluc rejects, so the check
    can never match. *)
let refuse_fault_mismatch ~span (fname : string) (w : int) =
  refuse code_cmp_types span
    (Printf.sprintf
       "%s is %d bytes; this compile-time-known value faults at runtime \
        (a slice start or length outside the builtin's integer range), \
        so the check can never match" fname w)

(** Gate one pair of byte-comparison sides: when exactly one side is a
    fixed-width ledger field and the other is compile-time-known bytes
    of a different width, refuse; right-width, ledger-vs-ledger and
    unknown-width pairs pass through untouched. *)
let gate_width_pair ~env ~(prefix : checked_stmt list ref) ~span
    (((le, lty) as l : lexpr * ty)) (((re, rty) as r : lexpr * ty)) : unit =
  match
    ( ledger_field_width_of ~env ~prefix l,
      ledger_field_width_of ~env ~prefix r )
  with
  | Some _, Some _ | None, None -> ()
  | Some (fname, w), None -> (
      match known_gate_width ~env ~prefix (re, rty) with
      | Known m when not (Z.equal m (Z.of_int w)) ->
          refuse_width_mismatch ~span fname w m
      | Fault -> refuse_fault_mismatch ~span fname w
      | _ -> ())
  | None, Some (fname, w) -> (
      match known_gate_width ~env ~prefix (le, lty) with
      | Known m when not (Z.equal m (Z.of_int w)) ->
          refuse_width_mismatch ~span fname w m
      | Fault -> refuse_fault_mismatch ~span fname w
      | _ -> ())

(** Gate an integer comparison between a [bytes[`len]]] view and a
    known bound: when the view reads a fixed-width ledger field and
    the bound is a different width, the check is statically decided
    and refuses ([=] can never match; [<>] can never fail, so the
    clause it guards is silently ignored — both are ADDENDUM 12 (1)
    dead checks). A bound equal to the width, an unknown bound, and a
    non-field subject keep compiling. Ordering comparisons are out of
    scope and unchanged. *)
let gate_len_pair ~env ~(prefix : checked_stmt list ref) ~span
    ((l : lexpr * ty)) ((r : lexpr * ty)) : unit =
  let width_of_len_side (e, _) =
    (* The len view itself may arrive bound: resolve one name layer to
       the view, then judge its ORIGINAL subject — normalising the
       subject first would erase the name its definition-site type
       lives under. A direct nominal subject keeps the dummy type and
       stays unknown (a recorded limitation). *)
    let s0 =
      match e with
      | LByteLen s0 -> Some s0
      | LName _ -> (
          match resolve_origin ~env ~prefix [] e with
          | LByteLen s0 -> Some s0
          | _ -> None)
      | _ -> None
    in
    match s0 with
    | None -> None
    | Some s0 ->
        let ns0 = norm_txid ~env ~prefix [] s0 in
        let _, sty = resolve_origin_typed ~env ~prefix [] (s0, TBytes) in
        (* Lane 90 r35 (review r33 B2): a direct nominal read keeps the
           use-site dummy type, so recover its declared type — a
           [bytes[`len]] view of a declared key against a wrong bound is
           statically decided, exactly like the bound spelling. *)
        let sty =
          match ns0, sty with
          | LNominalField (se, i), (TBytes | TUnknown) -> (
              match nominal_field_declared_ty ~env ~prefix se i with
              | Some ty -> ty
              | None -> sty)
          | _ -> sty
        in
        ledger_field_width_of ~env ~prefix (ns0, sty)
  in
  let check (fname, w) (other_e, other_ty) =
    match known_int_of ~env ~prefix [] (other_e, other_ty) with
    | IKnown n when not (Z.equal n (Z.of_int w)) ->
        refuse code_cmp_types span
          (Printf.sprintf
             "%s is %d bytes; this compile-time-known length is %s, so \
              the check can never match" fname w (Z.to_string n))
    | IFault ->
        refuse code_cmp_types span
          "this compile-time-known length faults at runtime (a slice \
           bound or `at` index outside the builtin's integer range), so \
           the check can never match"
    | _ -> ()
  in
  (* Lane 90 r38 (review r37 B1): a [bytes[`len]]] view over a faulting
     value faults too — the comparison never matches, on either side. *)
  let len_subject_faults (e, _) =
    let s0 =
      match e with
      | LByteLen s0 -> Some s0
      | LName _ -> (
          match resolve_origin ~env ~prefix [] e with
          | LByteLen s0 -> Some s0
          | _ -> None)
      | _ -> None
    in
    match s0 with
    | Some s0 -> (
        match known_byte_len ~env ~prefix [] (s0, TBytes) with
        | Fault -> true
        | Known _ | Unknown -> false)
    | None -> false
  in
  (* The fault check runs before the width gates: a len view over a
     faulting value faults on either side of the comparison. *)
  if len_subject_faults l || len_subject_faults r then
    refuse code_cmp_types span
      "this compile-time-known length faults at runtime (a slice start \
       or length outside the builtin's integer range), so the check can \
       never match"
  else
    match (width_of_len_side l, width_of_len_side r) with
    | Some fw, _ -> check fw r
    | _, Some fw -> check fw l
    | None, None -> ()

(** Shape mirrors of the emitter's normalizers (DEBT-RC-KARDA-RAW-INTERNAL):
    the checker admits only operand shapes the emitter lowers, so a
    checked program never reaches an [invalid_arg] in code generation.
    - [is_bytes_lowerable] mirrors [emit_as_rawbytes]: a quoted-string
      byte operand, another byte view's byte result, a bound name, or a
      nominal field (decode-at-the-use). Anything else that types as a
      byte value today is [`first[…]`] (the head of a data list).
    - [is_int_lowerable] mirrors [emit_as_int]: integer-valued
      expressions, bound names, and nominal fields (decode-at-the-use).
      Again the only check-passing gap is [`first[…]`]. *)
let is_bytes_lowerable = function
  | LBytes _ | LByteSlice _ | LByteConcat _ | LSha256 _ | LSha3_256 _ | LName _
  | LNominalField _ ->
      true
  | _ -> false

let is_int_lowerable = function
  | LInt _ | LAdd _ | LMul _ | LSumVec _ | LInVec _ | LMintAsset _
  | LMintCountAt
  | LMintCount | LPaidTo _ | LValidityFrom | LValidityTo | LConstrTag _
  | LCount _ | LDataKind _ | LByteLen _ | LByteAt _ | LByteInt _ | LName _
  | LNominalField _ ->
      true
  | _ -> false

(** How a non-lowerable operand reads, for refusal messages. Only
    [`first[…]`] and [`field[…]`] reach these refusals today; anything
    else reports its checked type. *)
let shape_note = function
  | LFirst _ -> "`first[…]` (the head of a data list)"
  | LField _ -> "`field[…]` (a positional Constr field)"
  | _ -> "a non-lowerable shape"

(* [check_expr] → (lowered, type).
    [noun] is the checked second parameter's name — "datum" under
    spendingValidator, "credential" under rewardingValidator (the X-R
    lane's datum-declared reward credential); the symbol-key refusals word
    themselves after it.  [env] carries each name's type AND lowered shape
    (so a reduction fuses through a bound vector: `count:+/signed;` with
    signed:(datum`sigs) in tx`signatories lowers as ONE count walk — a
    Boolean vector is only ever consumed by a reduction, KRD-08).  Every
    refusal is a located structured error citing the register law it
    enforces. *)

(** Extension C: redeemer Constr declarations in scope for the body being
    checked. Statement-level: a declaration precedes its uses in the same
    body, arms included. Reset per program ([reset_constr_decls], called by
    the program entry alongside its fresh inlining table) and saved/restored
    across inlined calls like that table, so a helper's declarations never
    leak to its caller. *)
type constr_entry = {
  centry : constr_decl;
  cfields_typed : (string * ty * int) list;
}

let constr_decls : constr_entry list ref = ref []

let reset_constr_decls () = constr_decls := []

let field_ty_of_decl = function
  | FTBytes -> TBytes
  | FTInt -> TInt
  | FTBool -> TBool

let lookup_constr (name : string) : constr_entry option =
  List.find_opt (fun e -> String.equal e.centry.cdname name) !constr_decls

let rec check_expr ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : cenv)
    ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : lexpr * ty =
  match e with
  | EBool (b, _) -> (LBool b, TBool)
  | EInt (v, _) -> (LInt v, TInt)
  (* FAM-2: a quoted string carries its own type so the key slots can
     refuse it — even through a binding — while every other position
     reads it as bytes. *)
  | EStr (s, _) -> (LBytes (Bytes.of_string s), TString)
  (* FAM-2: the validated 28-byte literal is the only key-hash literal.
     It lowers as its bytes; only key slots accept its type. *)
  | EHash (b, _) -> (LBytes b, TPubKeyHash)
  | EName (name, span) -> (
      match env_find env name with
      | Some en -> (LName en.cintern, en.cty)
      | None -> (
          (* M2: a lambda name in value position is a static lambda value
             (it can be passed and applied, never computed with). *)
          match resolve_in_scope ~stack ~lambdas ~statetbl name with
          | SNone ->
              if Locked_prim.is_expression_prim name then
                refuse code_name span
                  (Printf.sprintf
                     "primitive `%s` is not a value: call it, as in %s[...]"
                     name name)
              else
                refuse code_name span
                  (Printf.sprintf
                     "unknown name `%s`: the locked surface resolves names only \
                      through the lambda's parameters and bindings; there is no \
                      fallback to a global name (KRD-06)" name)
          | _ -> (LName name, TStatic)))
  | EKey (subject, key, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl subject in
      match sty with
      | TTx ->
          tx_view ~lib:scope.lib ~code:code_tx_view ~span ~spelling:("tx`" ^ key) [ key ]
      | TNominal sctx when ctx_shape_of sctx <> None -> (
          (* M4: the raw context keys resolve through the ScriptContext
             declaration in the PlutusV3 library (never hardcoded): the
             arity-only-typed field reads as the checked TxInfo, the Data
             field as raw redeemer data, the opaque field as the
             unnarrowed script info. *)
          let keys = String.concat ", " (List.map fst sctx.nfields) in
          let rec index_of i = function
            | [] -> None
            | (fname, meaning) :: rest ->
                if fname = key then Some (i, meaning) else index_of (i + 1) rest
          in
          match index_of 0 sctx.nfields with
          | None ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "unknown context key `%s`: the raw context carries \
                    exactly %s (R2); unknown keys fail checking and there is \
                    no fallback to a global name (KRD-06)" key keys)
          | Some (_, NFTx _) -> (LName "$ctx_tx", TTx)
          | Some (i, NFRaw) -> (LNominalField (se, i), TBytes)
          | Some (i, NFOpaque) -> (LNominalField (se, i), TScriptInfo)
          | Some (_, (NFChecked _ | NFNominal _ | NFShape _)) ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "context key `%s` is not readable here: only the TxInfo, \
                    redeemer-data and opaque script-info fields of the \
                    ScriptContext read through a context (R2)" key))
      | TNominal n -> (
          (* M4: a nominal cell reads through its declared fields. *)
          let rec field_at index = function
            | [] -> None
            | (fname, meaning) :: rest ->
                if fname = key then Some (index, meaning)
                else field_at (index + 1) rest
          in
          match field_at 0 n.nfields with
          | None when n.nnoun = Some "datum" ->
              refuse code_datum_key span
                (Printf.sprintf
                   "unknown datum key `%s`: the declared datum type %s \
                    declares no such field (KRD-06: unknown keys fail \
                    checking; there is no fallback)" key ctor_name)
          | None when n.nnoun <> None ->
              let noun = Option.get n.nnoun in
              refuse code_datum_key span
                (Printf.sprintf
                   "unknown %s key `%s`: the declared %s record %s \
                    declares no such field (KRD-06: unknown keys fail \
                    checking; there is no fallback)" noun key noun ctor_name)
          | None ->
              refuse code_datum_key span
                (Printf.sprintf
                   "unknown %s key `%s`: the declared type %s declares no \
                    such field (KRD-06: unknown keys fail checking; there is \
                    no fallback)" n.nspelling key n.nspelling)
          | Some (index, meaning) -> (
              match meaning with
              | NFChecked ty -> (LNominalField (se, index), ty)
              (* FAM-2: a declared PubKeyHash field projects its key type,
                 so key slots accept it and plain-bytes positions refuse it
                 with the key message. *)
              | NFShape Shape_bytes28 ->
                  (LNominalField (se, index), TPubKeyHash)
              | NFTx _ -> (LNominalField (se, index), TTx)
              | NFRaw -> (LNominalField (se, index), TUnknown)
              | NFNominal m -> (LNominalField (se, index), TNominal m)
              | NFOpaque -> (LNominalField (se, index), TScriptInfo)
              | NFShape Shape_bytes -> (LNominalField (se, index), TBytes)
              | NFShape Shape_int -> (LNominalField (se, index), TInt)))
      | TScriptInfo ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TUnknown ->
          refuse code_tx_view span
            (if noun = "datum" then
               "key lookup on the locked surface reads the checked tx and \
                datum parameters (KRD-06); this subject is not one of them"
             else
               Printf.sprintf
                 "key lookup on the locked surface reads the checked tx and \
                  %s parameters (KRD-06); this subject is not one of them"
                 noun)
      | _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "symbol-key lookup reads the checked tx or %s parameter; \
                this subject is %s"
               noun
               (ty_name sty)))
  | EIndex (subject, keys, span) -> (
      let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl subject in
      ignore se;
      match sty, keys with
      | TTx, keys ->
          tx_view ~lib:scope.lib ~code:code_tx_view ~span
            ~spelling:
              ("tx["
              ^ String.concat ";" (List.map (fun k -> "`" ^ k) keys)
              ^ "]")
            keys
      | TNominal sctx, first :: rest when ctx_shape_of sctx <> None -> (
          (* M4: the first key resolves through the ScriptContext
             declaration; the TxInfo sub-path through view declarations. *)
          let keys = String.concat ", " (List.map fst sctx.nfields) in
          match List.find_opt (fun (fname, _) -> fname = first) sctx.nfields with
          | None ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "unknown context key `%s`: the raw context carries \
                    exactly %s (R2)" first keys)
          | Some (_, NFOpaque) ->
              refuse code_unnarrowed span
                "the script info is unnarrowed under anyValidator (R2): \
                 narrow it to one purpose before reading below it"
          | Some (_, NFRaw) ->
              refuse code_ctx_path span
                (Printf.sprintf "ctx`%s is raw data: it takes no sub-reads"
                   first)
          | Some (_, NFTx _) ->
              tx_view ~lib:scope.lib ~code:code_ctx_path ~span
                ~spelling:
                  ("ctx["
                  ^ String.concat ";" (List.map (fun k -> "`" ^ k) (first :: rest))
                  ^ "]")
                rest
          | Some (_, (NFChecked _ | NFNominal _ | NFShape _)) ->
              refuse code_ctx_path span
                (Printf.sprintf
                   "context key `%s` is not readable here: only the TxInfo, \
                    redeemer-data and opaque script-info fields of the \
                    ScriptContext read through a context (R2)" first))
      | TScriptInfo, _ ->
          refuse code_unnarrowed span
            "the script info is unnarrowed under anyValidator (R2): narrow \
             it to one purpose before reading below it"
      | TNominal n, _ ->
          refuse code_tx_view span
            (Printf.sprintf
               "index-at-depth reads views on the checked tx parameter \
                (KRD-06); this subject is %s" n.nspelling)
      | _ ->
          refuse code_tx_view span
            "index-at-depth reads the checked tx parameter (KRD-06); this \
             subject is not the TxInfo parameter")
  | EMintAsset (slot, tn, span) -> (
      (* R1 policies take no context, so the mint view — a transaction
         read — refuses there. (Whether a tx/ctx parameter is in scope is
         exact: structural values can never be bound, see the SBind law.) *)
      let tx_in_scope =
        List.exists (fun (en : cenv_entry) -> en.cty = TTx || (match en.cty with TNominal n -> ctx_shape_of n <> None | _ -> false)) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the mint view reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      (* M4: the mint view is available only when the library declares a
         view lowering through the mint prim (the argument-carrying syntax
         stays grammar; availability is declared). *)
      let mint_declared =
        List.exists
          (fun (v : Locked_lib.view_decl) ->
            Locked_prim.view_prim_of_name v.Locked_lib.vprim
            = Some Locked_prim.V_mint_asset)
          scope.lib.Locked_lib.lviews
      in
      if not mint_declared then
        refuse code_lib span
          "the PlutusV3 library declares no mint view: the \
           tx[`mint;`asset(`script;\"<token-name>\")] view is unavailable";
      (* The mint view (R3-MK's policy leg).  Policy slot: identity from
         context ONLY (FAM-2) — the symbolic `script; KRD-12 leaves identity
         literals unspelled on this surface, so any other slot refuses. *)
      (match slot with
       | SlotScript _ -> ()
       | SlotSym (spelling, sspan) | SlotBytes (spelling, sspan) ->
           refuse code_tx_view sspan
             (Printf.sprintf
                "the mint view's policy slot is the symbolic `script — the \
                 minted value is read under the transaction context's own \
                 policy id (FAM-2: identity from context only); KRD-12 \
                 leaves identity literals unspelled on the locked surface, \
                 and `%s` in the policy slot would fabricate one" spelling));
      (* Token name: even-length hex up to 32 bytes, possibly empty (the
         KRD-20 value-view identity law; empty = the NFT's empty name). *)
      let hex_digit = function
        | '0' .. '9' as c -> Some (Char.code c - Char.code '0')
        | 'a' .. 'f' as c -> Some (Char.code c - Char.code 'a' + 10)
        | 'A' .. 'F' as c -> Some (Char.code c - Char.code 'A' + 10)
        | _ -> None
      in
      let hex_bytes (text : string) : Bytes.t option =
        let n = String.length text in
        if n mod 2 <> 0 || n > 64 then None
        else
          let buffer = Bytes.create (n / 2) in
          let rec fill i =
            if i = n then Some buffer
            else
              match (hex_digit text.[i], hex_digit text.[i + 1]) with
              | Some hi, Some lo ->
                  Bytes.set buffer (i / 2) (Char.chr ((hi * 16) + lo));
                  fill (i + 2)
              | _ -> None
          in
          fill 0
      in
      (match hex_bytes tn with
       | Some bytes -> (LMintAsset bytes, TInt)
       | None ->
           refuse code_tx_view span
             (Printf.sprintf
                "the mint view's token name is even-length hex up to 32 \
                 bytes, possibly empty (KRD-20's value-view identity law); \
                 `%s` is not" tn)))
  | EMintCountAt (slot, span) -> (
      (* The per-policy mint census (R4MV): a transaction read like the
         mint view, so the same in-scope and availability laws, then the
         FAM-2 identity law on the policy slot. *)
      let tx_in_scope =
        List.exists (fun (en : cenv_entry) -> en.cty = TTx || (match en.cty with TNominal n -> ctx_shape_of n <> None | _ -> false)) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the mint census reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      let census_declared =
        List.exists
          (fun (v : Locked_lib.view_decl) ->
            Locked_prim.view_prim_of_name v.Locked_lib.vprim
            = Some Locked_prim.V_mint_count_at)
          scope.lib.Locked_lib.lviews
      in
      if not census_declared then
        refuse code_lib span
          "the PlutusV3 library declares no mint census: the \
           tx[`mint;`count_at(`script)] census is unavailable";
      (* Identity from context ONLY (FAM-2), exactly the mint view's law. *)
      match slot with
      | SlotScript _ -> (LMintCountAt, TInt)
      | SlotSym (spelling, sspan) | SlotBytes (spelling, sspan) ->
          refuse code_tx_view sspan
            (Printf.sprintf
               "the mint census's policy slot is the symbolic `script — \
                the census reads under the transaction context's own \
                policy id (FAM-2: identity from context only); KRD-12 \
                leaves identity literals unspelled on the locked surface, \
                and `%s` in the policy slot would fabricate one" spelling))
  | EMintCount span ->
      (* The whole-mint census (R4MV): a transaction read like the mint
         view, so the same in-scope and availability laws; it reads the
         whole mint map and takes no policy slot. *)
      let tx_in_scope =
        List.exists (fun (en : cenv_entry) -> en.cty = TTx || (match en.cty with TNominal n -> ctx_shape_of n <> None | _ -> false)) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the mint census reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      let census_declared =
        List.exists
          (fun (v : Locked_lib.view_decl) ->
            Locked_prim.view_prim_of_name v.Locked_lib.vprim
            = Some Locked_prim.V_mint_count)
          scope.lib.Locked_lib.lviews
      in
      if not census_declared then
        refuse code_lib span
          "the PlutusV3 library declares no mint census: the \
           tx[`mint;`count] census is unavailable";
      (LMintCount, TInt)
  | EPaidTo (key, span) -> (
      (* R1 policies take no context, so the paid-to view — a transaction
         read — refuses there (same scope law as the mint views). *)
      let tx_in_scope =
        List.exists (fun (en : cenv_entry) -> en.cty = TTx || (match en.cty with TNominal n -> ctx_shape_of n <> None | _ -> false)) env
      in
      if not tx_in_scope then
        refuse code_ctx_path span
          "the paid-to view reads the transaction, but this policy takes no \
           context (an R1 validator policy takes no parameters)";
      (* M4: the paid-to view is available only when the library declares a
         view lowering through the paid-to prim (the argument-carrying
         syntax stays grammar; availability is declared). *)
      let paid_declared =
        List.exists
          (fun (v : Locked_lib.view_decl) ->
            Locked_prim.view_prim_of_name v.Locked_lib.vprim
            = Some Locked_prim.V_paid_to)
          scope.lib.Locked_lib.lviews
      in
      if not paid_declared then
        refuse code_lib span
          "the PlutusV3 library declares no outputs paid-to view: the \
           tx[`outputs;`paid_to(KEY)] view is unavailable";
      (* Lane 90 r33 (review r30 B3, FAM-2): the paid-to filter key is
         a key slot — a 0x literal (0x followed by 56 hex characters, 28
         bytes), a declared PubKeyHash field or param, a name bound to
         one, or a value read from the ledger (declared plain bytes and
         computed byte values still filter bytewise, as before). A quoted
         string is bytes, never a key: it can never match a payment
         credential and refuses located (ADDENDUM 12 (1)). *)
      let (ke, kty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl key in
      let quoted_string_key_refusal () =
        refuse code_tx_view span
          "the paid-to view filters on a payment key hash (KRD-10): \
           the key here is a quoted string, not a key. A key is a 0x \
           literal (0x followed by 56 hex characters, 28 bytes), a \
           declared PubKeyHash field (as in datum`beneficiary), a name \
           bound to one, or a value read from the ledger — a quoted \
           string is bytes, never a key (FAM-2)"
      in
      (match kty with
       | TPubKeyHash | TUnknown | TBytes -> (
           (* Lane 90 r35 (review r33 B2): the key slot judges the abstract
              value — a bound name, helper result, [first] head or computed
              bytes reaching the filter refuses exactly like the literal:
              a quoted string is never a key, and known bytes of another
              width can never match a payment credential (ADDENDUM 12
              (1)). Real keys, declared key params and ledger reads keep
              filtering bytewise, as does 28-byte computed bytes. *)
           match key_slot_value_of ~env ~prefix (ke, kty) with
           | Dead_string -> quoted_string_key_refusal ()
           | Dead_fault ->
               refuse code_tx_view span
                 "the paid-to view filters on a payment key hash (KRD-10): \
                  this compile-time-known key faults at runtime (a slice \
                  start or length outside the builtin's integer range), so \
                  it can never match a payment credential"
           | Dead_width m ->
               refuse code_tx_view span
                 (Printf.sprintf
                    "the paid-to view filters on a payment key hash (KRD-10): \
                     this compile-time-known key is %s bytes, not 28, so it \
                     can never match a payment credential. A key is a 0x \
                     literal (0x followed by 56 hex characters, 28 bytes), \
                     a declared PubKeyHash field (as in datum`beneficiary), \
                     a name bound to one, or a value read from the ledger \
                     (FAM-2)"
                    (Z.to_string m))
           | Live_key -> (LPaidTo ke, TInt))
       | TString -> quoted_string_key_refusal ()
       | _ ->
           refuse code_tx_view span
             "the paid-to view's key is a payment key hash (a 0x literal, \
              a declared key field, or a ledger read); this key is not a \
              byte value"))
  | EList (elems, span) -> (
      (* Extension D: every element checks as data; the elements share one
         contract — all payment-key literals or names (BEHash28) or all
         plain byte values (BEPlain) — mirroring the older array route's
         homogeneity rule ("array literal elements must be homogeneous
         strings, integers, or names"). TUnknown elements unify with
         either side (an all-unknown list reads plain, like an unchecked
         haystack). Anything else refuses: only byte scalars list. *)
      let checked =
        List.map
          (check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
             ~stack ~prefix ~statetbl)
          elems
      in
      let fits_key = function
        | (_, (TPubKeyHash | TUnknown)) -> true
        | _ -> false
      in
      let fits_plain = function
        | (_, (TString | TBytes | TUnknown)) -> true
        | _ -> false
      in
      let all_key = List.for_all fits_key checked
      and all_plain = List.for_all fits_plain checked in
      if all_key && not all_plain then
        (LBytesList (List.map fst checked, BEHash28), TBytesList BEHash28)
      else if all_plain then
        (LBytesList (List.map fst checked, BEPlain), TBytesList BEPlain)
      else
        refuse code_membership span
          (Printf.sprintf
             "a list literal holds one kind of element — all payment-key \
              literals or names (0x followed by 56 hex characters), or all \
              quoted-string byte operands; this list mixes %s"
             (String.concat " with "
                (List.map (fun (_, ty) -> ty_name ty) checked))))
  | EIn (left, right, span) ->
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      (* The element contract travels with the list's type, including
         through a binding or an alias. A raw Data list is [BEPlain]. *)
      let elem =
        match rty with
        | TBytesList elem -> elem
        | TUnknown -> BEPlain
        | _ ->
            refuse code_membership span
              "membership's right side is the signatory list (tx`signatories, \
               KRD-10) or another byte list"
      in
      (match elem with
       | BERow ->
           refuse code_membership span
             "membership's right side is the signatory list (tx`signatories, \
              KRD-10) or another byte list; a per-row ledger list (input \
              txids, mint policies) is not a haystack — it compares \
              element-wise with `=`"
       | _ -> ());
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      (* ADDENDUM 12 (8), lane 90 r30 (review r27 B1/B2): the txid
         comparison as membership needle or haystack. The comparison
         is a txid comparison when either side's abstract value — or
         any haystack element's — includes [Txid] ([txid_inside] over
         the normalised form: the input txid view, the own TxOutRef id
         in any spelling, a name/helper/dispatch cell resolving to
         one, even inside byte computations). Then EACH side is judged
         by the ONE judge: the needle, and every haystack element (or
         the haystack itself when it is not a list); any other value
         refuses located KARD-E2823, and a 64-hex literal decodes to 32
         bytes exactly as the direct form does. The span is the
         membership operator, as in the direct route. Lane 90 r24 B2:
         the original haystack (or needle) term is kept when the judge
         changes nothing, so programs untouched by the rule lower
         exactly as before. *)
      let gate_haystack_elems elems kind =
        let assumed =
          match kind with
          | BEHash28 -> TPubKeyHash
          | BEPlain | BERow -> TString
        in
        let changed = ref false in
        let gated =
          List.map
            (fun e ->
              let g =
                judge_txid_side ~env ~prefix ~span (e, assumed)
              in
              if g != e then changed := true;
              g)
            elems
        in
        (gated, kind, !changed)
      in
      let txid_side e = txid_inside (txabs_of ~env ~prefix e) in
      let haystack_elems =
        match resolve_origin ~env ~prefix [] re with
        | LBytesList (elems, kind) -> Some (elems, kind)
        | _ -> None
      in
      let haystack_derives =
        match haystack_elems with
        | Some (elems, _) -> List.exists txid_side elems
        | None -> false
      in
      let (le, re) =
        if txid_side le || txid_side re || haystack_derives then
          let needle' =
            match resolve_origin ~env ~prefix [] le with
            | LBytesList (elems, kind)
              when elems <> []
                   && List.for_all
                        (fun e ->
                          match txabs_of ~env ~prefix e with
                          | A_Known _ -> true
                          | _ -> false)
                        elems ->
                (* Lane 90 r33 (review r30 N3): a needle list of fully
                   compile-time-known bytes decodes element-wise — one
                   literal, one meaning, exactly like the haystack side
                   and [first] over a literal list — so a 64-hex needle
                   against a txid haystack decodes to 32 bytes instead
                   of refusing with the wrong message. A list hiding a
                   txid read, a ledger read or a computation keeps the
                   whole-list judge below, so [o] (or [o; "abc"]) in
                   the signatories still refuses as before. *)
                let gated, kind, changed = gate_haystack_elems elems kind in
                if changed then LBytesList (gated, kind) else le
            | _ -> judge_txid_side ~env ~prefix ~span (le, lty)
          in
          match haystack_elems with
          | Some (elems, kind) ->
              let gated, kind, changed =
                gate_haystack_elems elems kind
              in
              let re' =
                if changed then LBytesList (gated, kind) else re
              in
              (needle', re')
          | None ->
              (needle', judge_txid_side ~env ~prefix ~span (re, rty))
        else (le, re)
      in
      (* FAM-2: a payment-key list (the signatories, or a declared PubKeyHash
         list) never tests a quoted string — even when its characters are
         hex, and even through a binding. Computed or declared plain bytes
         still test bytewise, as before. Lane 90 r33 (review r30 B3): the
         same rule covers list-left needles — every element of a needle
         list against a key list is a key slot too. *)
      let key_slot_refusal () =
        let needle =
          match left with
          | EStr _ -> "a quoted string"
          | EList _ -> "a quoted string in this list"
          | EName (n, _) -> Printf.sprintf "the value bound to `%s`" n
          | _ -> "this value"
        in
        refuse code_membership span
          (Printf.sprintf
             "membership in a payment-key list tests a payment key hash \
              (KRD-10): the needle here is %s, not a key. A key is a 0x \
              literal (0x followed by 56 hex characters, 28 bytes), a \
              declared PubKeyHash field (as in datum`beneficiary), or a \
              name bound to one — a quoted string is bytes, never a key \
              (FAM-2)" needle)
      in
      (* Lane 90 r10 ITEM 2 (single-needle count), fixed lane 90 r11
         B1; lane 90 r15 B2: a one-element needle list resolves to the
         literal at build time (every binder freshens to a unique
         internal, so a later rebinding of a source name cannot smuggle
         a different binding in later). The emitter lowers a literal
         one-needle LInVec as a single membership (0/1) walk — no
         needle-list materialization, no outer needle walk.
         Multi-element lists and non-literals keep the name (and the
         legacy nested fold); substituting only the tiny one-element
         literal never duplicates a large nest. *)
      let le_vec =
        match resolve_where_alias env [] le with
        | LBytesList ([ _ ], _) as lit -> lit
        | _ -> le
      in
      (* ADDENDUM 12 (1), lane 90 r32: a scalar needle against the
         signatory list is a 28-byte slot — compile-time-known bytes of
         another width can never match a signatory and refuse located
         KARD-E2823. Quoted-string needles keep the FAM-2 key-slot code
         (they never reach here). Lane 90 r33 (review r30 B3): a
         list-left needle against a payment-key list is a key slot too —
         a needle list of fully compile-time-known bytes holds no key
         (a 0x key list checks BEHash28, never here) and no ledger read,
         so it is a dead check and refuses located; lists holding a
         name, a computation or a ledger read keep comparing, and
         right-width, ledger and unknown needles pass through
         untouched. *)
      (match lty with
       | TPubKeyHash | TUnknown | TBytes -> (
           match norm_txid ~env ~prefix [] re with
           | LTxSignatories -> (
               match known_gate_width ~env ~prefix (le, lty) with
               | Known m when not (Z.equal m (Z.of_int 28)) ->
                   refuse_width_mismatch ~span "a transaction signatory" 28
                     m
               | Fault ->
                   refuse_fault_mismatch ~span "a transaction signatory" 28
               | _ -> ())
           | _ -> ())
       | _ -> ());
      (* Lane 90 r35 (review r33 B2): a declared-key haystack is a 28-byte
         slot like the signatories — a scalar needle of known bytes of
         another width can never match a declared key and refuses located
         KARD-E2823. Quoted-string needles keep the FAM-2 key-slot code
         (they never reach here); right-width, ledger and unknown needles
         pass through untouched. *)
      (match lty with
       | TPubKeyHash | TUnknown | TBytes -> (
           match resolve_origin ~env ~prefix [] re with
           | LBytesList (elems, BEHash28)
             when declared_key_haystack ~env ~prefix elems -> (
               match known_gate_width ~env ~prefix (le, lty) with
               | Known m when not (Z.equal m (Z.of_int 28)) ->
                   refuse_width_mismatch ~span "a declared key hash" 28 m
               | Fault ->
                   refuse_fault_mismatch ~span "a declared key hash" 28
               | _ -> ())
           | _ -> ())
       | _ -> ());
      (* Lane 90 r35 (review r33 B2): the list-left key-slot rule runs on
         the abstract value, not the literal syntax. Every element of a
         BEPlain needle list against a BEHash28 (payment-key) haystack is
         judged like a key-slot value — a bound name, helper result,
         dispatch-arm rebinding, [first] head or computed bytes that is a
         quoted string or known bytes of another width is dead. The list
         refuses only when every element is dead (a live element — a real
         key, a declared key, a ledger read, unknown bytes — may still
         match, so the membership keeps comparing). A dead list of quoted
         strings keeps the FAM-2 key-slot code; a dead list of computed
         bytes names the first wrong width. *)
      (match lty with
       | TBytesList _ when elem = BEHash28 -> (
           match resolve_origin ~env ~prefix [] le with
           | LBytesList (elems, BEPlain) -> (
               (* Elements of a BEPlain list are quoted-string or
                  plain-bytes values: assume TString so an unresolved
                  literal keeps its stringness (a quoted string is dead
                  whatever its width); resolved names carry their stored
                  type. *)
               let verdicts =
                 List.map
                   (fun e -> key_slot_value_of ~env ~prefix (e, TString))
                   elems
               in
               let dead v =
                 match v with
                 | Live_key -> false
                 | Dead_string | Dead_width _ | Dead_fault -> true
               in
               if List.for_all dead verdicts then
                 if List.exists (( = ) Dead_string) verdicts then
                   key_slot_refusal ()
                 else (
                   match verdicts with
                   | Dead_fault :: _ ->
                       refuse code_membership span
                         "membership in a payment-key list tests a payment \
                          key hash (KRD-10): this compile-time-known needle \
                          faults at runtime (a slice start or length outside \
                          the builtin's integer range), so it can never match \
                          a payment key"
                   | Dead_width m :: _ ->
                       refuse code_membership span
                         (Printf.sprintf
                            "membership in a payment-key list tests a payment \
                             key hash (KRD-10): this compile-time-known needle \
                             is %s bytes, not 28, so it can never match a \
                             payment key. A key is a 0x literal (0x followed \
                             by 56 hex characters, 28 bytes), a declared \
                             PubKeyHash field (as in datum`beneficiary), or a \
                             name bound to one (FAM-2)"
                            (Z.to_string m))
                   | _ -> key_slot_refusal ()))
           | _ -> ())
       | _ -> ());
      (match lty with
       | TPubKeyHash | TUnknown | TBytes -> (LIn (le, re, elem), TBool)
       | TString when elem = BEPlain -> (LIn (le, re, elem), TBool)
       | TString -> key_slot_refusal ()
       | TBytesList _ -> (LInVec (le_vec, re, elem), TBoolVec)
       | _ ->
           refuse code_membership span
             "membership tests a byte key (a signatory hash) against the \
              signatory list (KRD-10); this left side is not a byte value")
  | ECmp (op, left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      (* FAM-2: a quoted string never meets a payment key hash — even a
         56-hex string, and even through a binding. A key meets a key,
         unchecked bytes, or computed plain bytes bytewise. *)
      (match op, lty, rty with
       | (Eq | Ne), TPubKeyHash, TString
       | (Eq | Ne), TString, TPubKeyHash ->
           refuse code_cmp_types span
             "this comparison joins a payment key hash with a quoted \
              string; the locked surface compares like units only. A key \
              is a 0x literal (0x followed by 56 hex characters, 28 \
              bytes), a declared PubKeyHash field, or a name bound to \
              one — a quoted string is bytes, never a key (FAM-2)"
       | _ -> ());
      (* Extension F: element-wise equality of a per-row ledger list
         against a scalar (the older input-axis txid/index and mint-row
         policy legs). The row widths are bytes (input txids, mint
         policies) and integers (input indexes, mint quantities); any
         other row pairing refuses here, before the like-units rule, so
         row lists never meet ordering comparisons or foreign widths. *)
      (* ADDENDUM 12 (8), lane 90 r30 (review r27 B1/B2): the
         txid slot is a strict allow-list by abstract value. A row
         triggers when EITHER the row list or the scalar includes
         [Txid] — a scalar computed from the own txid against the mint
         policy rows is a txid comparison even though the list is
         clean. When it fires, the scalar is judged by the ONE judge
         (a 64-hex literal decodes to 32 bytes, a ledger/datum/redeemer
         read passes through, any other value refuses located
         KARD-E2823), and the row list must itself be a ledger read —
         a computed row list is not a walk. Values the checker cannot
         see keep comparing as before. Hoisted out of the arms: both
         orders share one gate. *)
      let decode_txid_scalar ~list_e ~scalar_e ~scalar_ty =
        let list_abs = txabs_of ~env ~prefix list_e
        and scalar_abs = txabs_of ~env ~prefix scalar_e in
        if txid_inside list_abs || txid_inside scalar_abs then begin
          (match list_abs with
          | A_Ledger | A_Txid | A_Unknown -> ()
          | A_Known _ | A_Computed _ ->
              refuse code_cmp_types span
                ("the row list of an element-wise txid comparison is not \
                  a value read from the ledger: " ^ txid_slot_rule));
          judge_txid_side ~env ~prefix ~span (scalar_e, scalar_ty)
        end else begin
          (* ADDENDUM 12 (1), lane 90 r32: mint-policy rows are 28-byte
             ledger reads — a compile-time-known scalar of another width
             can never match a row and refuses located KARD-E2823. The
             list side is always a genuine row list here (the element-wise
             arms fix it to [TBytesList BERow]); a right-width, ledger or
             unknown-width scalar passes through untouched. *)
          match ledger_field_width_of ~env ~prefix (list_e, TBytes) with
          | Some (fname, w) -> (
              match known_gate_width ~env ~prefix (scalar_e, scalar_ty) with
              | Known m when not (Z.equal m (Z.of_int w)) ->
                  refuse_width_mismatch ~span fname w m
              | Fault -> refuse_fault_mismatch ~span fname w
              | _ -> scalar_e)
          | None -> scalar_e
        end
      in
      let elem_eq =
        match op, lty, rty with
        | (Eq | Ne), TBytesList BERow, (TBytes | TString | TUnknown | TPubKeyHash) ->
            (* ADDENDUM 12 (8), lane 90 r30: the scalar is judged by the
               ONE judge when either side includes [Txid]
               ([decode_txid_scalar] above — the row list must be a
               ledger read, the scalar a 64-hex literal or a ledger
               read). Lane 90 r10 F-A: a bare name denoting a where
               nest resolves to the nest (the emitter materializes no
               where binding, so the A2b inline path is the only sound
               lowering). *)
            let list_e = resolve_where_alias env [] le in
            let scalar_e = resolve_where_alias env [] re in
            let scalar_e' =
              decode_txid_scalar ~list_e ~scalar_e ~scalar_ty:rty
            in
            Some (LEqVec (list_e, scalar_e', op = Eq, WBytes), TBoolVec)
        | (Eq | Ne), (TBytes | TString | TUnknown | TPubKeyHash), TBytesList BERow ->
            (* Lane 90 r10 N3: scalar-left legs normalize list-first — the
               emitter's eq fold lowers the first side as the row list, so
               a scalar left is an unlocated crash. Equality is symmetric,
               so both orders take the same path with the same verdicts. *)
            let list_e = resolve_where_alias env [] re in
            let scalar_e = resolve_where_alias env [] le in
            let scalar_e' =
              decode_txid_scalar ~list_e ~scalar_e ~scalar_ty:lty
            in
            Some (LEqVec (list_e, scalar_e', op = Eq, WBytes), TBoolVec)
        | (Eq | Ne), TIntList, (TInt | TUnknown) ->
            (* Lane 90 r10 F-A: resolve the where-bound name to the nest. *)
            let list_e = resolve_where_alias env [] le in
            let scalar_e = resolve_where_alias env [] re in
            Some (LEqVec (list_e, scalar_e, op = Eq, WInt), TBoolVec)
        | (Eq | Ne), (TInt | TUnknown), TIntList ->
            (* Lane 90 r10 N3: scalar-left normalizes list-first (as above);
               F-A resolve applies to both sides. *)
            let list_e = resolve_where_alias env [] re in
            let scalar_e = resolve_where_alias env [] le in
            Some (LEqVec (list_e, scalar_e, op = Eq, WInt), TBoolVec)
        | (Eq | Ne), (TBytesList BERow | TIntList), _
        | (Eq | Ne), _, (TBytesList BERow | TIntList) ->
            refuse code_cmp_types span
              "element-wise equality compares a per-row ledger list against \
               a scalar of the row width — bytes for input txids and mint \
               policies, an integer for input indexes and mint quantities; \
               these sides do not share a row width"
        | _ -> None
      in
      (match elem_eq with
       | Some ok -> ok
       | None when known_mismatch lty rty ->
           refuse code_cmp_types span
             (Printf.sprintf
                "this comparison joins %s with %s; the locked surface \
                 compares like units only — Lovelace and PosixTime are \
                 units rather than widths, and byte arrays have only \
                 bytewise equality (KRD-09)"
                (ty_name lty) (ty_name rty))
       | None -> (
        (* A validity fence compares one endpoint against an integer bound
           (DEBT-RC-KARDA-RAW-INTERNAL): the emitter walks one endpoint
           against the bound and has no two-endpoint lowering. *)
        let is_endpoint = function
          | LValidityFrom | LValidityTo -> true
          | _ -> false
        in
        if is_endpoint le && is_endpoint re then
          refuse code_cmp_types span
            "a validity fence compares one endpoint against an integer \
             bound (as in tx[`validity;`from] >= 1790000000); two endpoints \
             do not compare with each other: compare one endpoint against \
             an integer bound instead (KRD-09)";
        (* Shape mirror of emit_as_int (DEBT-RC-KARDA-RAW-INTERNAL): an
           integer comparison side that types as an integer width must
           also lower as one — [`first[…]`] reads a data-list head. *)
        let check_int_shape () =
          match List.find_opt (fun e -> not (is_int_lowerable e)) [ le; re ]
          with
          | None -> ()
          | Some bad ->
              refuse code_cmp_types span
                (Printf.sprintf
                   "integer comparisons hold between integer widths \
                    (PosixTime and integer); this side reads %s, not an \
                    integer: bind the integer first, or read it through a \
                    declared integer field (KRD-09)"
                   (shape_note bad))
        in
        (match op with
        | Eq | Ne -> (
            match lty, rty with
            | TBool, TBool ->
                ((if op = Eq then LEqBool (le, re) else LNeBool (le, re)), TBool)
            | TBytesList _, _ | _, TBytesList _ ->
                refuse code_cmp_types span
                  "a byte list compares only through membership (KRD-10); \
                   use `in` instead"
            | TDataList, _ | _, TDataList ->
                refuse code_cmp_types span
                  "a data list is not a scalar: count it or read its head \
                   first (count[...] / first[...])"
            | TNominal _, _ | _, TNominal _ ->
                refuse code_cmp_types span
                  "a nominal value is not a scalar: read its fields first"
            | TBoolVec, _ | _, TBoolVec ->
                refuse code_cmp_types span
                  "a Boolean vector is not a scalar: reduce it first (KRD-08)"
            | (TBool, TUnknown) | (TUnknown, TBool) ->
                refuse code_cmp_types span
                  "this comparison joins a Boolean with an unchecked datum \
                   field; no Boolean wire encoding is pinned for unchecked \
                   fields (T_bool/T_data/T_value), so the locked surface \
                   refuses the equality instead of guessing a shape at \
                   runtime (KRD-09: like units only)"
            (* A quoted string reads as bytes outside the key slots —
               except at the txid slot (ADDENDUM 12 (8), lane 90 r30,
               review r27 B1/B2): when either side's abstract value
               includes [Txid], EACH side is judged by the ONE judge —
               a 64-hex literal or a pure read passes, anything else
               (including a computed form of the script's own txid)
               refuses located KARD-E2823. *)
            | (TBytes | TString | TUnknown), (TBytes | TString | TUnknown) ->
                let (le, re) =
                  if txid_inside (txabs_of ~env ~prefix le)
                     || txid_inside (txabs_of ~env ~prefix re)
                  then
                    ( judge_txid_side ~env ~prefix ~span (le, lty),
                      judge_txid_side ~env ~prefix ~span (re, rty) )
                  else (le, re)
                in
                (* ADDENDUM 12 (1), lane 90 r32: after the txid gate, a
                   fixed-width ledger field against known bytes of another
                   width refuses located KARD-E2823. *)
                gate_width_pair ~env ~prefix ~span (le, lty) (re, rty);
                ((if op = Eq then LEqBytes (le, re) else LNeBytes (le, re)),
                 TBool)
            (* FAM-2: key-to-key (or key-to-unchecked) equality stays
               bytewise equality, and so does key-to-computed-bytes: only
               a quoted string in a key slot refuses — except at the
               txid slot, where a key literal is a known non-txid byte
               value and refuses like any other (ADDENDUM 12 (8), lane
               90 r30: either side including [Txid] triggers the ONE
               judge). *)
            | (TPubKeyHash, TPubKeyHash)
            | (TPubKeyHash, TUnknown)
            | (TUnknown, TPubKeyHash)
            | (TPubKeyHash, TBytes)
            | (TBytes, TPubKeyHash) ->
                let (le, re) =
                  if txid_inside (txabs_of ~env ~prefix le)
                     || txid_inside (txabs_of ~env ~prefix re)
                  then
                    ( judge_txid_side ~env ~prefix ~span (le, lty),
                      judge_txid_side ~env ~prefix ~span (re, rty) )
                  else (le, re)
                in
                (* ADDENDUM 12 (1), lane 90 r32: after the txid gate, a
                   declared key hash (28 bytes, ledger-built) against
                   known bytes of another width refuses located
                   KARD-E2823. Quoted strings never reach here (FAM-2
                   refuses them first); right-width, ledger-vs-ledger and
                   unknown-width pairs pass through untouched. *)
                gate_width_pair ~env ~prefix ~span (le, lty) (re, rty);
                ((if op = Eq then LEqBytes (le, re) else LNeBytes (le, re)),
                 TBool)
            | _ ->
                check_int_shape ();
                (* ADDENDUM 12 (1), lane 90 r32: integer views of
                   fixed-width fields — [bytes[`len(x)]] against a known
                   bound of another width refuses located KARD-E2823. *)
                gate_len_pair ~env ~prefix ~span (le, lty) (re, rty);
                (if op = Eq then (LCmpInt (IEq, le, re), TBool)
                 else (LNot (LCmpInt (IEq, le, re)), TBool)))
        | Ge | Gt | Le | Lt ->
            if
              not
                ((is_int_family lty || lty = TUnknown)
                && (is_int_family rty || rty = TUnknown))
            then
              refuse code_cmp_types span
                "ordering comparisons hold between integer widths (PosixTime \
                 and integer); byte arrays have no locked ordering comparison \
                 — only bytewise equality is attested";
            check_int_shape ();
            let node =
              match op with
              | Ge -> LCmpInt (IGe, le, re)
              | Gt -> LCmpInt (IGt, le, re)
              | Le -> LCmpInt (ILe, le, re)
              | Lt -> LCmpInt (ILt, le, re)
              | _ -> assert false
            in
            (node, TBool))))
  | EWhere (list, mask, span) ->
      (* Extension F: LIST where MASK — the masked integer list (the older
         masked-quantity leg). The list is a per-row integer list, the mask
         a Boolean vector; the result feeds +/ like any integer list. *)
      let (llx, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl list in
      let (mlx, mty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl mask in
      let rec mask_core env e =
        match e with
        | LName n -> (
            match env_find env n with
            | Some en -> mask_core env en.cexpr
            | None -> false)
        | LEqVec _ | LAndVec _ -> true
        | _ -> false
      in
      (match lty, mty with
       | TIntList, TBoolVec when mask_core env mlx ->
           (* Vector bindings materialize nothing: resolve the mask to the
              fused walk, as in EAnd. *)
           let rec resolve_name env e =
             match e with
             | LName n -> (
                 match env_find env n with
                 | Some en -> resolve_name env en.cexpr
                 | None -> e)
             | _ -> e
           in
           let mask = resolve_name env mlx in
           (* Fusing (lane 90 r9 ITEM 3, FC04 P2b): the list side is
              resolved like the mask, so the emitter sees a whole
              [where] nest (a named quantity list resolves to its mint
              walk). Walk lists carry RList (preferred_repr), and the
              walk materializes once through the view memo either way,
              so the resolved form lowers byte-identical. *)
           let llist = resolve_name env llx in
           (* Extension F lockstep (lane 90 r9 F1): LIST where MASK keeps
              the masked rows of ONE ledger list — the list and the mask
              walk the same list. Cross-list masking refuses located. *)
           (if list_is_filtered env [] llist then
              (* A filtered where result is shorter than the walk, so
                 masking it again pairs a short list against a
                 full-length mask with no defined alignment (W1/W2:
                 front-pairing accepts where back-pairing rejects).
                 Conjoin the masks and filter the walk once. *)
              refuse code_cmp_types span
                "where masks a full per-row ledger list: masking a \
                 filtered where result pairs a short list against a \
                 full-length mask, so no row pairing is defined. \
                 Conjoin the masks and filter the walk once, as in \
                 qty where ((qty <> 7) & (qty = 5)) (KRD-08)"
            else
              match
                (walk_domain_of_lexpr env [] llist, walk_domain_of_lexpr env [] mask)
              with
              | (Some DInputs, Some DInputs) | (Some DMint, Some DMint) ->
                  (LWhere (llist, mask), TIntList)
              | _ ->
                  refuse code_cmp_types span
                    "where keeps the masked rows of one ledger list: an \
                     integer row list masked by an element-wise Boolean \
                     vector over the same list (both tx[`inputs;...], or \
                     both tx[`mint;...]). These sides walk different \
                     ledger lists, so no row pairing is defined (KRD-08)")
       | TIntList, TBoolVec ->
           refuse code_cmp_types span
             "where masks by an element-wise Boolean vector (a per-row \
              walk, as in tx[`mint;`quantity] where mask); a membership \
              vector does not fuse into a mask — reduce it first (KRD-08)"
       | _ ->
           refuse code_cmp_types span
             (Printf.sprintf
                "where selects from an integer list (a per-row quantity \
                 list, as in tx[`mint;`quantity] where mask) by a Boolean \
                 vector; this selects %s by %s"
                (ty_name lty) (ty_name mty)))
  | EAnd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      (* Extension F: element-wise & composes element-wise equalities
         (per-row walks); a membership vector does not fuse into one, so
         mixing kinds refuses located — reduce each side first. Vector
         bindings materialize nothing (CBind skips them), so the operands
         resolve through the check env to the fused walks — a stored name
         would meet an unbound variable at lowering. *)
      let rec vec_core env e =
        match e with
        | LName n -> (
            match env_find env n with
            | Some en -> vec_core env en.cexpr
            | None -> `Other)
        | LEqVec _ | LAndVec _ -> `Elem
        | LInVec _ -> `Memb
        | _ -> `Other
      in
      let rec resolve_name env e =
        match e with
        | LName n -> (
            match env_find env n with
            | Some en -> resolve_name env en.cexpr
            | None -> e)
        | _ -> e
      in
      if lty = TBoolVec && rty = TBoolVec then
        match vec_core env le, vec_core env re with
        | `Elem, `Elem -> (
            (* Extension F lockstep (lane 90 r9 F1): element-wise & pairs
               rows of ONE ledger list in walk order — two per-row `=`
               legs over the same walk. Cross-list pairing refuses
               located. A filtered where result is shorter than the
               walk, so pairing it against another vector (a second
               filter, or a full-length leg) has no defined alignment
               either (front-pairing accepts where back-pairing
               rejects): conjoin the legs over the full walk and
               filter once. *)
            (if list_is_filtered env [] le || list_is_filtered env [] re then
               refuse code_cmp_types span
                 "element-wise & pairs full per-row walks in walk order: \
                  a filtered where result is shorter than the walk, so \
                  pairing it against another vector has no defined \
                  row alignment. Conjoin the legs over the full walk \
                  and filter once, as in ((qty = 5) & m1 & m2) (KRD-08)");
            match
              (walk_domain_of_lexpr env [] le, walk_domain_of_lexpr env [] re)
            with
            | (Some DInputs, Some DInputs) | (Some DMint, Some DMint) ->
                (LAndVec (resolve_name env le, resolve_name env re), TBoolVec)
            | _ ->
                refuse code_cmp_types span
                  "element-wise & pairs rows of one ledger list in walk \
                   order: two per-row `=` legs over tx[`inputs;...], or \
                   two over tx[`mint;...] (as in (tx[`inputs;`txid] = t) \
                   & (tx[`inputs;`index] = i)). These sides walk different \
                   ledger lists, so no row pairing is defined — reduce \
                   each side first (KRD-08)")
        | _ ->
            refuse code_cmp_types span
              "element-wise & composes element-wise equalities (per-row \
               walks, as in (tx[`inputs;`txid] = t) & (tx[`inputs;`index] = \
               i)); membership vectors and other Boolean vectors do not \
               fuse into one — reduce each side first (KRD-07, KRD-08)"
      else if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LAnd (le, re), TBool)
      else
        refuse code_cmp_types span
          "this conjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EOr (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      if (lty = TBool || lty = TUnknown) && (rty = TBool || rty = TUnknown)
      then (LOr (le, re), TBool)
      else
        refuse code_cmp_types span
          "this disjunction composes Booleans; a Boolean vector is not a \
           scalar — reduce it first (KRD-07, KRD-08)"
  | EAdd (left, right, span) ->
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      let addable ty = is_int_family ty || ty = TUnknown in
      if not (addable lty && addable rty) then
        refuse code_cmp_types span
          "addition holds between integer widths (PosixTime, integer; the \
           CU-039 waitTime+lockTime fence); these operands are not integer \
           widths"
      else
        (* Shape mirror of emit_as_int (DEBT-RC-KARDA-RAW-INTERNAL): an
           addition operand that types as an integer width must also lower
           as one — [`first[…]`] reads a data-list head. *)
        (match List.find_opt (fun e -> not (is_int_lowerable e)) [ le; re ] with
        | Some bad ->
            refuse code_cmp_types span
              (Printf.sprintf
                 "addition holds between integer widths (PosixTime, integer; \
                  the CU-039 waitTime+lockTime fence); this operand reads \
                  %s, not an integer width: bind the integer first, or \
                  read it through a declared integer field (KRD-09)"
                 (shape_note bad))
        | None ->
            (LAdd (le, re), (if lty = TPosix || rty = TPosix then TPosix else TInt)))
  | EMul (left, right, span) ->
      (* B4: integer multiplication (the KRD-42 view-arithmetic twin).
         Like the older WO-M-K rule: both operands are integers;
         PosixTime never multiplies. *)
      let (le, lty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl left in
      let (re, rty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl right in
      let mulable ty = ty = TInt || ty = TUnknown in
      if not (mulable lty && mulable rty) then
        refuse code_cmp_types span
          "multiplication holds between integers (PosixTime never \
           multiplies, like the older WO-M-K rule); these operands are \
           not integers"
      else
        (* Shape mirror of emit_as_int (DEBT-RC-KARDA-RAW-INTERNAL): a
           multiplication operand that types as an integer width must
           also lower as one. *)
        (match List.find_opt (fun e -> not (is_int_lowerable e)) [ le; re ] with
        | Some bad ->
            refuse code_cmp_types span
              (Printf.sprintf
                 "multiplication holds between integers; this operand reads \
                  %s, not an integer width: bind the integer first, or \
                  read it through a declared integer field (KRD-09)"
                 (shape_note bad))
        | None -> (LMul (le, re), TInt))
  | EReduce (rop, operand, span) ->
      let (oe, oty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack ~prefix ~statetbl operand in
      (* Fuse through bound vectors transitively (see check_expr's env law
         above): an alias chain (`b:a; +/b`) follows every LName link to the
         underlying LInVec.  Every chain link materializes nothing (CBind
         skips TBoolVec bindings), so an unfused link would leave the
         reduction reading a name that was never bound — an unlocated
         emission crash.  The check env is built sequentially (a binding
         only sees earlier names), so the walk terminates. *)
      let rec vector_of (e : lexpr) : lexpr option =
        match e with
        | LName n -> (
            match env_find env n with
            | Some en -> vector_of en.cexpr
            | None -> None)
        (* Fusing (lane 90 r9 ITEM 3, FC04 P2b): a named filtered list
           fuses through to its where nest at the reduction (the CBind
           for a where value materializes nothing — see the emitter —
           so every consumer sees the nest, never a dangling name). *)
        | LInVec _ | LEqVec _ | LAndVec _ | LWhere _ -> Some e
        | _ -> None
      in
      let oe = match vector_of oe with Some v -> v | None -> oe in
      let oty =
        match oe with
        | LInVec _ -> TBoolVec
        | _ -> oty
      in
      (* Shape mirror of emit_reduce (DEBT-RC-KARDA-RAW-INTERNAL): the
         reduction lowers fused membership vectors and unknown-width
         lists. A data-list head is neither (it reads one element), and
         a Boolean vector passed through a name — a lambda parameter —
         does not fuse to the underlying test, so the emitter would meet
         an unbound name. Both refuse located instead of reaching an
         internal failure in code generation. *)
      (match oe with
      | LFirst _ when oty = TUnknown ->
          refuse code_reduce span
            (Printf.sprintf
               "the %s reduction reduces a Boolean vector or an integer \
                list; `first[…]` reads a data-list head, not a vector: \
                reduce a vector (as in &/signed) or count an unknown list \
                (as in +/datum`field) — a list head is neither (KRD-08)"
               (if rop = RSum then "+/" else "&/"))
      | LName n when oty = TBoolVec ->
          refuse code_reduce span
            (Printf.sprintf
               "this reduction's operand is a Boolean vector passed through \
                the name `%s`: a vector passed through a lambda parameter \
                (or any name the checker cannot fuse) does not fuse to the \
                underlying membership test — reduce the vector where it is \
                built (as in &/signed), or apply the helper to the \
                membership test directly (as in \
                allHold[(datum`signers) in tx`signatories]) (KRD-08)" n)
      | _ -> ());
      (match rop, oty with
      | RSum, (TBoolVec | TUnknown) -> (LSumVec oe, TInt)
      | RAll, (TBoolVec | TUnknown) -> (LAllVec oe, TBool)
      (* Extension F: reductions over a per-row integer list (as in
         +/ tx[`mint;`quantity] where mask) — the general integer walk. *)
      | RSum, TIntList -> (LSumVec oe, TInt)
      | RAll, TIntList -> (LAllVec oe, TBool)
      | RSum, TBool ->
          refuse code_reduce span
            "+/ reduces a Boolean vector (the KRD-08 threshold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | RAll, TBool ->
          refuse code_reduce span
            "&/ reduces a Boolean vector (the KRD-08 all-hold idiom), not a \
             scalar Boolean; this operand is already a scalar"
      | _ ->
          refuse code_reduce span
            (Printf.sprintf
               "the %s reduction reduces a Boolean vector or an integer list; \
                this operand is %s (KRD-08)"
               (if rop = RSum then "+/" else "&/")
               (ty_name oty)))
  | EByteView (key, args, span) ->
      (* The byte views (R4BS re-base): computations over byte values.
         Operands split by key — byte-shaped operands type as bytes (a
         declared bytes-shaped datum field, a quoted-string byte operand,
         or another byte view's byte result; an unchecked field stays
         admissible and decodes fail-closed at the use, the same
         decode-at-the-use law as the integer reads); Integer-shaped
         arguments (the `at` index, the `slice` from/to) type as Integer
         or unchecked — a PosixTime is a UNIT, not a width (KRD-09), and
         refuses.  The byte-shaped results carry TBytes (bytewise
         equality and nesting), the integer-shaped ones TInt. *)
      let byte_args =
        match key with
        | "len" | "int" | "at" | "slice" -> [ 0 ]
        | "concat" -> [ 0; 1 ]
        | _ -> []
      in
      let int_args =
        match key with "at" -> [ 1 ] | "slice" -> [ 1; 2 ] | _ -> []
      in
      let checked =
        List.map
          (fun a ->
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
              ~stack ~prefix ~statetbl a)
          args
      in
      let tyname = function
        | TUnknown -> "an unchecked value"
        | other -> ty_name other in
      List.iteri
        (fun i (xe, aty) ->
          if
            List.mem i byte_args && aty <> TBytes && aty <> TString
            && aty <> TPubKeyHash && aty <> TUnknown
          then
            refuse code_byte_view span
              (Printf.sprintf
                 "the byte views consume byte values — a declared \
                  bytes-shaped datum field (bytes / pub_key_hash / \
                  script_hash), a quoted-string byte operand, or another \
                  byte view's byte result; argument %d of bytes[`%s(…)] is %s \
                  (the byte domain is not an integer width, KRD-09)"
                 (i + 1) key (tyname aty))
          else if List.mem i int_args && aty <> TInt && aty <> TUnknown then
            refuse code_byte_view span
              (Printf.sprintf
                 "a byte view's index/length argument is an Integer width; \
                  argument %d of bytes[`%s(…)] is %s (a byte index is a \
                  width, not a unit — PosixTime and Boolean refuse, KRD-09)"
                 (i + 1) key (tyname aty))
          else if List.mem i byte_args && not (is_bytes_lowerable xe) then
            refuse code_byte_view span
              (Printf.sprintf
                 "bytes[`%s(…)] reads a byte value — a declared \
                  bytes-shaped datum field (bytes / pub_key_hash / \
                  script_hash), a quoted-string byte operand, or another \
                  byte view's byte result; this operand reads %s, not a \
                  byte value: read the bytes through a declared \
                  bytes-shaped field (cast the cell and read the field) \
                  instead of `first` (KRD-09)"
                 key (shape_note xe))
          else if List.mem i int_args && not (is_int_lowerable xe) then
            refuse code_byte_view span
              (Printf.sprintf
                 "a byte view's index/length argument is an Integer width; \
                  argument %d of bytes[`%s(…)] reads %s, not an integer (a \
                  byte index is a width, not a unit — bind the integer \
                  first, or read it through a declared integer field, \
                  KRD-09)"
                 (i + 1) key (shape_note xe))
          else ())
        checked;
      (match (key, checked) with
      | "len", [ (xe, _) ] -> (LByteLen xe, TInt)
      | "int", [ (xe, _) ] -> (LByteInt xe, TInt)
      | "at", [ (xe, _) ; (ie, _) ] -> (LByteAt (xe, ie), TInt)
      | "concat", [ (xe, _) ; (ye, _) ] -> (LByteConcat (xe, ye), TBytes)
      | "slice", [ (xe, _) ; (fe, _) ; (te, _) ] ->
          (LByteSlice (xe, fe, te), TBytes)
      | _ ->
          (* unreachable: the parser fixes each view's arity *)
          refuse code_byte_view span
            (Printf.sprintf
               "bytes[`%s(…)] takes %d argument(s)" key
               (match key with
                | "len" | "int" -> 1
                | "at" | "concat" -> 2
                | _ -> 3)))
  | ECall (name, args, span) ->
      (* M2: a value binding shadows every lambda of the same name. *)
      if List.exists (fun (en : cenv_entry) -> en.cname = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas, \
              projections and types apply" name)
      else
        let callee =
          match resolve_in_scope ~stack ~lambdas ~statetbl name with
          | SLambda lam -> `Inline (lam, [])
          | SProj (lam, fixed) -> `Inline (lam, fixed)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              (* No lambda of that name is in this scope, so a primitive
                 applies. Program code still shadows a primitive with its
                 own lambda (KRD-06): that lambda is visible here only
                 outside a library body. A library body has already
                 dropped program lambdas in [resolve_in_scope]. *)
              if Locked_prim.is_expression_prim name then `Prim
              else
                refuse code_call_misuse span
                  (Printf.sprintf
                     "unknown function `%s`: calls apply a lambda defined in \
                      this artifact (KRD-06: no fallback to a global name)"
                     name)
        in
        (match callee with
         | `Prim ->
             check_prim_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas
               ~scope ~stack ~prefix ~statetbl ~span name args
         | `Inline (lam, fixed) ->
             let (lx, ty, st) =
               check_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas
                 ~scope ~stack ~prefix ~statetbl ~callee:lam ~fixed
                 ~span args
             in
             (match st with
              | SNone -> (lx, ty)
              | s ->
                  (* A static result re-enters the table under a fresh name:
                     the helper's own table is restored on return. *)
                  let c = fresh_static scope "c" in
                  statetbl := (c, s) :: !statetbl;
                  (LName c, ty)))
  | EProj (name, fixed_exprs, span) ->
      if List.exists (fun (en : cenv_entry) -> en.cname = name) env then
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` is bound to data, not a function: only lambdas and \
              projections project" name)
      else
        let (lam, prev) =
          match resolve_in_scope ~stack ~lambdas ~statetbl name with
          | SLambda lam -> (lam, [])
          | SProj (lam, prev) -> (lam, prev)
          | SType (_, spelling) ->
              refuse code_call_misuse span
                (Printf.sprintf "`%s` is the type %s, not a function" name
                   spelling)
          | SNone ->
              refuse code_call_misuse span
                (Printf.sprintf
                   "unknown function `%s`: projections project a lambda \
                    defined in this artifact" name)
        in
        let total =
          prev
          @ List.map
              (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
                 ~scope ~stack ~prefix ~statetbl)
              fixed_exprs
        in
        if List.length total >= List.length lam.lparams then
          refuse code_call_misuse span
            (Printf.sprintf
               "`%s` takes %d parameters; the projection fixes %d and leaves \
                no parameter open — apply it instead"
               name (List.length lam.lparams) (List.length total));
        let p = fresh_static scope "p" in
        statetbl := (p, SProj (lam, total)) :: !statetbl;
        (LName p, TStatic)
  | ECast (target, subject, span) -> (
      (* Extension E: T $ x desugars to the combinator's own decode steps —
         the tag require, the shape cast, and the TxOutRef / Maybe-unwrap
         checks — so verdicts match the older narrowing and datum casts by
         construction. The effects (requires, cells) prefix the binding;
         the uses lower through the bound name. *)
      let (slx, sty) =
        check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
          ~stack ~prefix ~statetbl subject
      in
      let bind_cell lx ty =
        let cell = fresh_static scope "cs" in
        prefix := CBind (cell, lx, ty) :: !prefix;
        (LName cell, ty)
      in
      let require message cond =
        let origin =
          if in_library_body stack && scope.lib_trusted then Adapter_require
          else User_require
        in
        prefix := CRequire (message, cond, span, origin) :: !prefix
      in
      let require_adapter message cond =
        (* B3 (lane 90 r4): the narrow desugars to the combinator's own
           decode steps (see ECast), so its unread-payload validations
           carry the adapter origin and drop under ledger-context off
           (ruling 18); every user require stays. *)
        prefix := CRequire (message, cond, span, Adapter_require) :: !prefix
      in
      (* A declared datum type resolves exactly like a combinator's
         declared type (KRD-14); the fresh static it registers is inert. *)
      let nominal_of_ref mname tname mspan tspan =
        let (tlx, tty) =
          check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
            ~stack ~prefix ~statetbl
            (ETypeRef ((mname, mspan), (tname, tspan)))
        in
        match tlx, tty with
        | LName key, TStatic -> (
            match List.find_opt (fun (k, _) -> k = key) !statetbl with
            | Some (_, SType (n, _)) -> n
            | _ ->
                invalid_arg
                  "locked_surface: a resolved type reference without a value")
        | _ ->
            invalid_arg
              "locked_surface: a resolved type reference without a name"
      in
      match target with
      | CastSpending pspan -> (
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Spending \
                    $ ctx`script); this cell is %s" (ty_name other)));
          (* Mirror spendingValidatorApply: the purpose tag, the Spending
             shape, and the spent-output-reference shape. *)
          require "Not a spending script"
            (LCmpInt (IEq, LInt (Z.of_int 1), LConstrTag slx));
          (* B3: the unread Maybe node is validated as on the older
             route (ruling 18) — a well-formed Nothing passes (the
             datum-less-spend rule; ignorers accept), a malformed node is
             a named reject. The checks read the raw field BEFORE the
             shape cast, whose walk faults bare on a wrong-kind node;
             the adapter requires drop under --unchecked=ledger-context
             like the adapter's own decode steps. *)
          (* Lane 90 r4: the spent-output reference is validated the same
             way — Constr kind, integer index — as the older route's
             TxOutRef walk (field 0's bytes stay proved by the TxOutRef
             cast below). The kind-first requires guard the tag
             and field reads, which fault bare on a non-Constr node. *)
          require_adapter
            "karda locked surface: spending script arity is not 2"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 2)));
          let raw_outref = LField (slx, 0) in
          require_adapter
            "karda locked surface: spending outref is not a constructor"
            (LCmpInt (IEq, LDataKind raw_outref, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: spending outref arity is not 2"
            (LCmpInt
               (IEq, LCount (LConstrFields raw_outref), LInt (Z.of_int 2)));
          require_adapter
            "karda locked surface: spending outref index is not an integer"
            (LCmpInt
               (IEq, LDataKind (LField (raw_outref, 1)), LInt (Z.of_int 3)));
          let raw_datum = LField (slx, 1) in
          require_adapter
            "karda locked surface: spending datum is not a constructor"
            (LCmpInt (IEq, LDataKind raw_datum, LInt (Z.of_int 0)));
          let datum_tag = LConstrTag raw_datum in
          let datum_arity = LCount (LConstrFields raw_datum) in
          let just_tag = LCmpInt (IEq, datum_tag, LInt (Z.of_int 0)) in
          let nothing_tag = LCmpInt (IEq, datum_tag, LInt (Z.of_int 1)) in
          require_adapter
            "karda locked surface: spending datum is not a Maybe node"
            (LOr (just_tag, nothing_tag));
          require_adapter
            "karda locked surface: spending datum arity is not the Maybe arity"
            (LOr
               ( LAnd
                   ( just_tag,
                     LCmpInt (IEq, datum_arity, LInt (Z.of_int 1)) ),
                 LAnd
                   ( nothing_tag,
                     LCmpInt (IEq, datum_arity, LInt (Z.of_int 0)) ) ));
          let spending = nominal_of_ref "PlutusV3" "SpendingScript" pspan pspan in
          let (cast_lx, cast_ty) = cast_cells ~narrow:true ~scope ~stack ~env spending slx in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let txoutref = nominal_of_ref "PlutusV3" "TxOutRef" pspan pspan in
          let (out_lx, out_ty) =
            cast_cells ~narrow:true ~scope ~stack ~env txoutref
              (LNominalField (cell_lx, 0))
          in
          let _ = bind_cell out_lx out_ty in
          (* The Spending view mirrors the SpendingScript layout
             ([txOutRef; maybeDatum]), so `datum` projects the raw Maybe
             at index 1; the output reference stays checked but unread. *)
          let view =
            { nspelling = "Spending";
              ntag = 1;
              nnoun = Some "spending";
              nfields = [ ("txOutRef", NFRaw); ("datum", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastMinting pspan -> (
          (* Extension F: the Minting narrow mirrors the mintingValidator
             adapter: the purpose tag, the MintingScript shape, and the
             currency-symbol field. The view exposes `currencySymbol` as
             raw data (the policy id the per-row mint legs compare). *)
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Minting \
                    $ ctx`script); this cell is %s" (ty_name other)));
          require "Not a minting script"
            (LCmpInt (IEq, LInt (Z.of_int 0), LConstrTag slx));
          require_adapter
            "karda locked surface: minting script arity is not 1"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 1)));
          (* B3: the unread currency node is validated as on the older
             route (ruling 18) — a non-bytes currency is a named reject.
             The check reads the raw field BEFORE the shape cast. *)
          let raw_currency = LField (slx, 0) in
          require_adapter "karda locked surface: minting currency is not bytes"
            (LCmpInt (IEq, LDataKind raw_currency, LInt (Z.of_int 4)));
          let minting = nominal_of_ref "PlutusV3" "MintingScript" pspan pspan in
          let (cast_lx, cast_ty) = cast_cells ~narrow:true ~scope ~stack ~env minting slx in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let view =
            { nspelling = "Minting";
              ntag = 0;
              nnoun = Some "minting";
              nfields = [ ("currencySymbol", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastCertifying pspan -> (
          (* Extension H: the Certifying narrow mirrors the
             certifyingValidator adapter: the purpose tag and the
             CertifyingScript shape (tag 3, exact arity 2). Lane 90 r5:
             the subject fields are validated as on the older route
             (ruling 18 ledger-context class) — the index is an integer,
             the certificate a constructor with tag < 11 (TxCert 0..10,
             as the older route's tag bound); deeper certificate fields
             stay raw, as on the older route. The adapter requires drop
             under --unchecked=ledger-context. *)
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Certifying \
                    $ ctx`script); this cell is %s" (ty_name other)));
          require "Not a certifying script"
            (LCmpInt (IEq, LInt (Z.of_int 3), LConstrTag slx));
          require_adapter
            "karda locked surface: certifying script arity is not 2"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 2)));
          require_adapter
            "karda locked surface: certifying index is not an integer"
            (LCmpInt
               (IEq, LDataKind (LField (slx, 0)), LInt (Z.of_int 3)));
          let raw_cert = LField (slx, 1) in
          require_adapter
            "karda locked surface: certifying certificate is not a constructor"
            (LCmpInt (IEq, LDataKind raw_cert, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: certifying certificate has an unexpected tag"
            (LCmpInt (ILt, LConstrTag raw_cert, LInt (Z.of_int 11)));
          let certifying =
            nominal_of_ref "PlutusV3" "CertifyingScript" pspan pspan
          in
          let (cast_lx, cast_ty) =
            cast_cells ~narrow:true ~scope ~stack ~env certifying slx
          in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let view =
            { nspelling = "Certifying";
              ntag = 3;
              nnoun = Some "certifying";
              nfields = [ ("index", NFRaw); ("certificate", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastVoting pspan -> (
          (* Extension H: the Voting narrow mirrors the votingValidator
             adapter: the purpose tag and the VotingScript shape (tag 4,
             exact arity 1). Lane 90 r5: the voter is validated as on the
             older route (ruling 18 ledger-context class) — a constructor
             with tag < 3 (Voter 0..2, as the older route's tag bound);
             deeper voter fields stay raw, as on the older route. The
             adapter requires drop under --unchecked=ledger-context. *)
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Voting \
                    $ ctx`script); this cell is %s" (ty_name other)));
          require "Not a voting script"
            (LCmpInt (IEq, LInt (Z.of_int 4), LConstrTag slx));
          require_adapter
            "karda locked surface: voting script arity is not 1"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 1)));
          let raw_voter = LField (slx, 0) in
          require_adapter
            "karda locked surface: voting voter is not a constructor"
            (LCmpInt (IEq, LDataKind raw_voter, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: voting voter has an unexpected tag"
            (LCmpInt (ILt, LConstrTag raw_voter, LInt (Z.of_int 3)));
          let voting = nominal_of_ref "PlutusV3" "VotingScript" pspan pspan in
          let (cast_lx, cast_ty) = cast_cells ~narrow:true ~scope ~stack ~env voting slx in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let view =
            { nspelling = "Voting";
              ntag = 4;
              nnoun = Some "voting";
              nfields = [ ("voter", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastProposing pspan -> (
          (* Extension H: the Proposing narrow mirrors the proposingValidator
             adapter: the purpose tag and the ProposingScript shape (tag 5,
             exact arity 2). Lane 90 r5: the procedure is validated as on
             the older route (ruling 18 ledger-context class) — Constr
             tag 0 with exact arity 3, an integer deposit, a Constr
             credential of exact arity 1 with tag in {0,1} and a bytes key
             hash, and a Constr action with tag < 7 (GovernanceAction
             0..6, as the older route's tag bound); deeper action fields
             stay raw, as on the older route. The adapter requires drop
             under --unchecked=ledger-context. *)
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Proposing \
                    $ ctx`script); this cell is %s" (ty_name other)));
          require "Not a proposing script"
            (LCmpInt (IEq, LInt (Z.of_int 5), LConstrTag slx));
          require_adapter
            "karda locked surface: proposing script arity is not 2"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 2)));
          require_adapter
            "karda locked surface: proposing index is not an integer"
            (LCmpInt
               (IEq, LDataKind (LField (slx, 0)), LInt (Z.of_int 3)));
          let raw_proc = LField (slx, 1) in
          require_adapter
            "karda locked surface: proposing procedure is not a constructor"
            (LCmpInt (IEq, LDataKind raw_proc, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: proposing procedure has an unexpected tag"
            (LCmpInt (IEq, LConstrTag raw_proc, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: proposing procedure arity is not 3"
            (LCmpInt
               (IEq, LCount (LConstrFields raw_proc), LInt (Z.of_int 3)));
          require_adapter
            "karda locked surface: proposing deposit is not an integer"
            (LCmpInt
               (IEq, LDataKind (LField (raw_proc, 0)), LInt (Z.of_int 3)));
          let raw_cred = LField (raw_proc, 1) in
          require_adapter
            "karda locked surface: proposing credential is not a constructor"
            (LCmpInt (IEq, LDataKind raw_cred, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: proposing credential has an unexpected tag"
            (LOr
               ( LCmpInt (IEq, LConstrTag raw_cred, LInt (Z.of_int 0)),
                 LCmpInt (IEq, LConstrTag raw_cred, LInt (Z.of_int 1)) ));
          require_adapter
            "karda locked surface: proposing credential arity is not 1"
            (LCmpInt
               (IEq, LCount (LConstrFields raw_cred), LInt (Z.of_int 1)));
          require_adapter
            "karda locked surface: proposing credential key is not bytes"
            (LCmpInt
               (IEq, LDataKind (LField (raw_cred, 0)), LInt (Z.of_int 4)));
          let raw_action = LField (raw_proc, 2) in
          require_adapter
            "karda locked surface: proposing action is not a constructor"
            (LCmpInt (IEq, LDataKind raw_action, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: proposing action has an unexpected tag"
            (LCmpInt (ILt, LConstrTag raw_action, LInt (Z.of_int 7)));
          let proposing =
            nominal_of_ref "PlutusV3" "ProposingScript" pspan pspan
          in
          let (cast_lx, cast_ty) =
            cast_cells ~narrow:true ~scope ~stack ~env proposing slx
          in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let view =
            { nspelling = "Proposing";
              ntag = 5;
              nnoun = Some "proposing";
              nfields = [ ("index", NFRaw); ("procedure", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastRewarding pspan -> (
          (* Extension I (lane 90 r4, relay B1; lane 90 r5 F2): the
             Rewarding narrow mirrors the rewardingValidator adapter: the
             purpose tag and the RewardingScript shape (tag 2, exact arity
             1). The credential is validated as on the older route
             (ruling 18 ledger-context class) — Constr kind, tag in {0,1}
             (PubKeyCredential/ScriptCredential, as the older route's tag
             set), exact arity 1, bytes key hash. The adapter requires
             drop under --unchecked=ledger-context. *)
          (match sty with
          | TScriptInfo -> ()
          | other ->
              refuse code_unnarrowed span
                (Printf.sprintf
                   "purpose narrowing reads the script info (as in Rewarding \
                    $ ctx`script); this cell is %s" (ty_name other)));
          require "Not a rewarding script"
            (LCmpInt (IEq, LInt (Z.of_int 2), LConstrTag slx));
          require_adapter
            "karda locked surface: rewarding script arity is not 1"
            (LCmpInt
               (IEq, LCount (LConstrFields slx), LInt (Z.of_int 1)));
          let raw_cred = LField (slx, 0) in
          require_adapter
            "karda locked surface: rewarding credential is not a constructor"
            (LCmpInt (IEq, LDataKind raw_cred, LInt (Z.of_int 0)));
          require_adapter
            "karda locked surface: rewarding credential has an unexpected tag"
            (LOr
               ( LCmpInt (IEq, LConstrTag raw_cred, LInt (Z.of_int 0)),
                 LCmpInt (IEq, LConstrTag raw_cred, LInt (Z.of_int 1)) ));
          require_adapter
            "karda locked surface: rewarding credential arity is not 1"
            (LCmpInt
               (IEq, LCount (LConstrFields raw_cred), LInt (Z.of_int 1)));
          require_adapter
            "karda locked surface: rewarding credential key is not bytes"
            (LCmpInt
               (IEq, LDataKind (LField (raw_cred, 0)), LInt (Z.of_int 4)));
          let rewarding =
            nominal_of_ref "PlutusV3" "RewardingScript" pspan pspan
          in
          let (cast_lx, cast_ty) =
            cast_cells ~narrow:true ~scope ~stack ~env rewarding slx
          in
          let (cell_lx, _) = bind_cell cast_lx cast_ty in
          let view =
            { nspelling = "Rewarding";
              ntag = 2;
              nnoun = Some "rewarding";
              nfields = [ ("credential", NFRaw) ] }
          in
          (cell_lx, TNominal view))
      | CastNominal ((mname, mspan), (tname, tspan)) -> (
          (match sty with
          | TBytes | TString | TPubKeyHash | TUnknown | TScriptInfo -> ()
          | other ->
              refuse code_call_misuse span
                (Printf.sprintf
                   "a datum cast checks a data cell against the declared \
                    type %s.%s (as in HtlcDatumV1.HtlcDatum $ s`datum); this \
                    cell is %s" mname tname (ty_name other)));
          let nominal = nominal_of_ref mname tname mspan tspan in
          (* Lane 90 r27 (review r25 B3): the direct (no-unwrap)
             cast applies when the subject is the ledger-built non-Maybe
             spending outref ([is_spending_outref]), whatever the target
             type's spelling (lane 90 r33, review r30 B1: a user-module
             cast over the outref binds the outref Constr exactly as
             [cast[M.T; sp`txOutRef]] does — the runtime cast checks only
             tag and arity). Every other subject, including a datum or
             redeemer cell under a PlutusV3 ledger-typed target
             ([PlutusV3.TxOutRef $ s`datum]), takes the datum cast with
             the Just unwrap, exactly as on BASE: the Maybe wrap is a
             datum-pipeline shape, and unwrapping a ledger-typed datum
             is the BASE behaviour. *)
          if is_spending_outref ~env ~prefix slx then
            let (cast_lx, cast_ty) =
              cast_cells ~scope ~stack ~env nominal slx
            in
            bind_cell cast_lx cast_ty
          else begin
          (* Mirror unwrapJust: the Just tag, exactly one field, then the
             datum-type cast of the payload. *)
          require "Expected Just"
            (LCmpInt (IEq, LInt (Z.of_int 0), LConstrTag slx));
          let (fields_lx, _) = bind_cell (LConstrFields slx) TDataList in
          require "Expected exactly one Just field"
            (LCmpInt (IEq, LInt (Z.of_int 1), LCount fields_lx));
          let (cast_lx, cast_ty) =
            cast_cells ~scope ~stack ~env nominal (LFirst fields_lx)
          in
          bind_cell cast_lx cast_ty
          end))
  | ETypeRef ((module_name, module_span), (type_name, type_span)) -> (
      (* M2: a static type argument resolves like a combinator's declared
         type (KRD-14); M4: PlutusV3.* resolves through the adapter
         library's own nominal declarations. *)
      let bind_nominal (n : nominal) (spelling : string) =
        let t = fresh_static scope "t" in
        statetbl := (t, SType (n, spelling)) :: !statetbl;
        (LName t, TStatic)
      in
      if module_name = "PlutusV3" then
        let lib = scope.lib in
        (
            match
              List.find_opt
                (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = type_name)
                lib.Locked_lib.ltypes
            with
            | None ->
                refuse code_combinator type_span
                  (Printf.sprintf
                     "type %s is not declared by the PlutusV3 adapter library \
                      (KRD-14)" type_name)
            | Some td -> (
                match td.Locked_lib.ttag, td.Locked_lib.tarity_only with
                | Some _, None ->
                    bind_nominal
                      (nominal_of_typedef ~lib ~stack:[] td)
                      ("PlutusV3." ^ type_name)
                | Some _, Some _ ->
                    refuse code_call_misuse type_span
                      (Printf.sprintf
                         "`PlutusV3.%s` is an arity-only view type: it reads \
                          through declared views on the checked tx, never as \
                          a cast target" type_name)
                | None, _ ->
                    refuse code_call_misuse type_span
                      (Printf.sprintf "`PlutusV3.%s` is opaque: it has no \
                                      checkable shape" type_name)))
      else
        match scope.find_module module_name with
        | None ->
            refuse code_import module_span
              (Printf.sprintf
                 "unknown datum module `%s: the installed module set does not \
                  declare it; datum types come from imported modules, never \
                  inline declarations (KRD-14)" module_name)
        | Some schema -> (
            match
              List.find_opt
                (fun (c : FD.constructor) -> c.FD.cname = type_name)
                schema.FD.constructors
            with
            | None ->
                refuse code_combinator type_span
                  (Printf.sprintf
                     "type %s is not declared by the imported module %s (%s) \
                      (KRD-14)" type_name module_name schema.FD.module_name)
            | Some ctor ->
                let spelling = module_name ^ "." ^ type_name in
                bind_nominal (nominal_of_ctor ctor spelling) spelling))

(** M4: apply one expression prim from the primitive table
    ([Locked_prim.is_expression_prim] gated the call): [constrTag] and
    [constrFields] read one Constr data cell; [count] and [first] consume a
    data list (a signatory list, Constr fields, or an unchecked list
    field — never a scalar). A static argument refuses: lambdas,
    projections and types never flow into a prim. *)
and check_prim_call ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : cenv)
    ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(span : S.span) (name : string)
    (arg_exprs : expr list) : lexpr * ty =
  if name = "cast" then
    check_cast ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope ~stack
      ~prefix ~statetbl ~span arg_exprs
  else if name = "field" then (
    (* 3G: positional Constr-field projection for per-arm subset reads.
       The cell must be raw data (an unwrapped datum cell; never the
       script info — R2 narrowing still gates purpose reads — and never
       a key list or a nominal record, which keep their own readers);
       the index must be a static non-negative literal (bounded so the
       lowering unrolls). *)
    match arg_exprs with
    | [ list_e; idx_e ] -> (
        let (llx, lty) =
          match
            check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~scope ~stack ~prefix ~statetbl list_e
          with
          | AStatic _ ->
              refuse code_call_misuse span
                "`field` takes data, not a static value: lambdas, \
                 projections and types never flow into a primitive"
          | AVal (lx, ty) -> (lx, ty)
        in
        (match lty with
        | TBytes | TString | TPubKeyHash | TUnknown -> ()
        | other ->
            refuse code_call_misuse span
              (Printf.sprintf
                 "`field` projects a raw Constr data cell (unwrap the \
                  datum first); it never reads key lists, nominal \
                  records, or unnarrowed script info; this argument is %s"
                 (ty_name other)));
        let (ilx, ity) =
          match
            check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~scope ~stack ~prefix ~statetbl idx_e
          with
          | AStatic _ ->
              refuse code_call_misuse (span_of_expr idx_e)
                "`field` index must be a non-negative integer literal"
          | AVal (lx, ty) -> (lx, ty)
        in
        match ilx, ity with
        | LInt v, TInt
          when Z.fits_int v && Z.to_int v >= 0 && Z.to_int v <= 255 ->
            (LField (llx, Z.to_int v), TUnknown)
        | _ ->
            refuse code_call_misuse (span_of_expr idx_e)
              "`field` index must be a non-negative integer literal \
               (0-255); bind nothing, compute nothing")
    | _ ->
        refuse code_call_misuse span
          (Printf.sprintf
             "`field` takes 2 arguments (a raw Constr data cell and a \
              literal index); this call supplies %d"
             (List.length arg_exprs)))
  else (
    if List.length arg_exprs <> 1 then
    refuse code_call_misuse span
      (Printf.sprintf "`%s` takes 1 argument; this call supplies %d" name
         (List.length arg_exprs));
  let arg =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
      ~stack ~prefix ~statetbl (List.hd arg_exprs)
  in
  let (lx, ty) =
    match arg with
    | AStatic _ ->
        refuse code_call_misuse span
          (Printf.sprintf
             "`%s` takes data, not a static value: lambdas, projections and \
              types never flow into a primitive" name)
    | AVal (lx, ty) -> (lx, ty)
  in
  (match name with
   | "constrTag" -> (
       match ty with
       | TBytes | TString | TPubKeyHash | TUnknown | TScriptInfo ->
           (LConstrTag lx, TInt)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`constrTag` reads a Constr data cell; this argument is %s"
                (ty_name other)))
   | "constrFields" -> (
       match ty with
       | TBytes | TString | TPubKeyHash | TUnknown | TScriptInfo ->
           (LConstrFields lx, TDataList)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`constrFields` reads a Constr data cell; this argument is %s"
                (ty_name other)))
   | "count" -> (
       match ty with
       | TBytesList _ | TDataList | TUnknown -> (LCount lx, TInt)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`count` counts a data list (a signatory list, Constr fields, \
                 or an unchecked list field); this argument is %s"
                (ty_name other)))
   | "first" -> (
       match ty with
       (* FAM-2: the head of a payment-key list is itself a key. *)
       | TBytesList BEHash28 -> (LFirst lx, TPubKeyHash)
       | TBytesList BEPlain -> (LFirst lx, TBytes)
       | TDataList | TUnknown -> (LFirst lx, TUnknown)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`first` reads the head of a data list; this argument is %s"
                (ty_name other)))
   | "sha256" -> (
       (* Extension B: SHA-256. The operand gate mirrors the byte
          views' byte domain (a declared bytes-shaped datum field, a
          quoted-string byte operand, a key hash, or another byte view's
          byte result; unchecked decodes fail-closed at the use). The
          result is raw 32-byte-digest bytes (TBytes, repr RBytes),
          compared bytewise like any byte view result. *)
       match ty with
       | TBytes | TString | TPubKeyHash | TUnknown -> (LSha256 lx, TBytes)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`sha256` hashes a byte value — a declared bytes-shaped \
                 datum field, a quoted-string byte operand, or another \
                 byte view's byte result; this argument is %s"
                (ty_name other)))
   | "sha3_256" -> (
       (* Lane 90 r37 (review r36 B4, CU-022): SHA3-256 (FIPS-202), the
          htlc hash leg — Plutus V3 exposes sha3_256 on chain and the
          backend lowers it, so the locked surface exposes it as a byte
          view twin of sha256 with the same operand gate and the same
          raw 32-byte-digest result. *)
       match ty with
       | TBytes | TString | TPubKeyHash | TUnknown -> (LSha3_256 lx, TBytes)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`sha3_256` hashes a byte value — a declared bytes-shaped \
                 datum field, a quoted-string byte operand, or another \
                 byte view's byte result; this argument is %s"
                (ty_name other)))
   | "int" -> (
       (* Extension D: the older `int'` step as a bracket call. The
          operand is a membership vector (the list-left `in` walk); the
          result feeds the count fold. The fold fuses the map — counting
          matches — so the lowering is the operand itself: verdicts are
          identical to map-then-sum by construction (each true counts
          one, the empty vector counts zero). *)
       match ty with
       | TBoolVec -> (lx, TBoolVec)
       | other ->
           refuse code_call_misuse span
             (Printf.sprintf
                "`int` maps a membership vector to counts (the older \
                 `int'` step over the authorized list); this argument is \
                 %s"
                (ty_name other)))
   | _ -> assert false (* the caller gates on is_expression_prim *)))

(** Extension E: the checked Constr cast of an already-checked Data cell
    against a resolved nominal — the shared core of the [cast] prim and
    the [$] casts. The caller checks the subject and resolves the target;
    only the record build (tag, arity, shapes, ledger mark) is shared. *)
and cast_cells ?(narrow = false) ~(scope : scope) ~(stack : string list)
    ~(env : cenv) (nominal : nominal) (lx : lexpr) :
    lexpr * ty =
  let shape_of = function
    | NFShape kind -> Some kind
    (* POSIXTime projects as TPosix. The cast still checks the integer. *)
    | NFChecked TPosix -> Some Shape_int
    | NFChecked _ | NFTx _ | NFRaw | NFNominal _ | NFOpaque -> None
  in
  (* The ledger-decoder mark: written in the trusted adapter, targeting a
     PlutusV3 ledger type, over a ledger-built value. Anything else — user
     code, a user-module target, a ledger-named target over user Data — is
     the program's own check and stays under every class. *)
  let cledger =
    in_library_body stack && scope.lib_trusted
    && is_plutus_ledger_spelling nominal.nspelling
    && provenance_of_lexpr env [] lx = Ledger
  in
  ( LCast
      { ctag = nominal.ntag;
        carity = List.length nominal.nfields;
        cspelling = nominal.nspelling;
        csubject = lx;
        cctx = ctx_shape_of nominal;
        cshapes =
          List.map (fun (_, field) -> shape_of field) nominal.nfields;
        cledger;
        cnarrow = narrow },
    TNominal nominal )

(** M4: [cast[Type; value]] checks one Constr data cell against a declared
    nominal type (an imported datum-module constructor or an explicit-field
    PlutusV3 nominal) and reads it as a nominal value. *)
and check_cast ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : cenv)
    ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(span : S.span)
    (arg_exprs : expr list) : lexpr * ty =
  if List.length arg_exprs <> 2 then
    refuse code_call_misuse span
      (Printf.sprintf
         "`cast` takes the declared type and the cell (2 arguments); this \
          call supplies %d" (List.length arg_exprs));
  let targ =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
      ~stack ~prefix ~statetbl (List.nth arg_exprs 0)
  in
  let nominal =
    match targ with
    | AStatic (SType (n, _)) -> n
    | AStatic _ ->
        refuse code_call_misuse span
          "`cast`'s first argument is the declared type, as in \
           cast[Module.Type; value]: a lambda or projection is not a type"
    | AVal _ ->
        refuse code_call_misuse span
          "`cast`'s first argument is the declared type, as in \
           cast[Module.Type; value]"
  in
  let carg =
    check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
      ~stack ~prefix ~statetbl (List.nth arg_exprs 1)
  in
  let lx =
    match carg with
    | AStatic _ ->
        refuse code_call_misuse span
          "`cast` checks data, not a static value: lambdas, projections and \
           types never flow into a primitive"
    | AVal (lx, ty) -> (
        match ty with
        | TBytes | TString | TPubKeyHash | TUnknown | TScriptInfo -> lx
        | other ->
            refuse code_call_misuse span
              (Printf.sprintf
                 "`cast` checks a Constr data cell against the declared type \
                  %s; this cell is %s" nominal.nspelling (ty_name other)))
  in
  cast_cells ~scope ~stack ~env nominal lx

(** M2: check one static argument (shared by calls and projections). *)
and check_static_arg ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : cenv)
    ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) (e : expr) : static_arg =
  let (lx, ty) =
    check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
      ~stack ~prefix ~statetbl e
  in
  match ty with
  | TStatic -> (
      match lx with
      | LName m -> (
          match resolve_in_scope ~stack ~lambdas ~statetbl m with
          | SNone ->
              invalid_arg "locked_surface: a static argument without a value"
          | s -> AStatic s)
      | _ -> invalid_arg "locked_surface: a static argument without a name")
  | (TTx | TScriptInfo) when in_library_body stack -> AVal (lx, ty)
  | TTx | TScriptInfo ->
      let what =
        match ty with
        | TTx -> "the tx parameter"
        | TScriptInfo -> "the script info"
        | _ -> assert false
      in
      refuse code_call_misuse (span_of_expr e)
        (Printf.sprintf
           "%s is a checked value, not data: it cannot be passed as a call \
            argument — read its views first (KRD-06)" what)
  | _ -> (
      (* A filtered where result does not cross a combinator boundary: it
         is shorter than the walk, so a callee parameter cannot pair its
         rows — and the emitter materializes no binding for a where
         value, so the inlined parameter would read an unbound name.
         Reduce it where it is built (as in +/ selected), then pass
         the scalar (KRD-08). *)
      match resolve_where_alias env [] lx with
      | LWhere _ ->
          refuse code_call_misuse (span_of_expr e)
            "a filtered where result does not cross a combinator \
             boundary: it is shorter than the walk, so a callee \
             parameter cannot pair its rows. Reduce it where it is \
             built (as in +/ selected), then pass the scalar (KRD-08)"
      | _ -> AVal (lx, ty))

(** M2: inline one full application. Returns the result shape, type and
    static value ([SNone] for data). *)
and check_call ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(env : cenv)
    ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref) ~(callee : lambda)
    ~(fixed : static_arg list) ~(span : S.span) (arg_exprs : expr list) :
    lexpr * ty * static =
  let new_args =
    List.map
      (check_static_arg ~ctor_name ~ctor_fields ~noun ~env ~lambdas
         ~scope ~stack ~prefix ~statetbl)
      arg_exprs
  in
  let all = fixed @ new_args in
  let want = List.length callee.lparams and got = List.length all in
  if got <> want then
    refuse code_call_misuse span
      (Printf.sprintf "`%s` takes %d parameter%s; this call supplies %d"
         callee.lname want
         (if want = 1 then "" else "s")
         got);
  if List.mem (stack_name callee) stack then
    refuse code_call_misuse span
      (Printf.sprintf
         "recursive call of `%s`: calls lower by static inlining, so a \
          lambda cannot apply itself, directly or through another lambda"
         callee.lname);
  (* Bind the parameters and inline the body (typed where applied). The
     inlining table is restored afterwards: helper-internal static
     bindings must not leak into the caller. *)
  let saved = !statetbl in
  let saved_constrs = !constr_decls in
  Fun.protect
    ~finally:(fun () ->
      statetbl := saved;
      constr_decls := saved_constrs)
    (fun () ->
      (* A body sees its own parameters only: the caller's names never
         leak into an inlined body. *)
      let env = ref [] in
      statetbl := (if callee.lrole = RoleLibrary then library_statics scope.lib else []);
      List.iter2
        (fun pname arg ->
          match arg with
          | AVal (_, TTx) ->
              (* The checked transaction is ambient: it never lowers, the
                 parameter only carries the type. *)
              env :=
                { cname = pname; cty = TTx; cexpr = LName pname; cintern = pname }
                :: !env
          | AVal (lx, ty) ->
              let ty =
                (* The policy's subject parameter words its diagnostics
                   after the combinator's noun. *)
                match ty with
                | TNominal n when callee.lrole = RolePolicy ->
                    TNominal { n with nnoun = Some noun }
                | _ -> ty
              in
              (* The argument evaluates once into [$aN]; the parameter
                 freshens to a unique [$bN] internal over it (lane 90 r15
                 B2: a source-named parameter is a rebinding site like an
                 SBind — a second call, or later caller code reusing the
                 name, must not capture uses inside this body, and this
                 body's parameter must not capture the caller's later
                 uses of the same name). *)
              let a = fresh_static scope "a" in
              let b = fresh_static scope "b" in
              prefix := CBind (a, lx, ty) :: !prefix;
              prefix := CBind (b, LName a, ty) :: !prefix;
              env :=
                { cname = a; cty = ty; cexpr = lx; cintern = a }
                :: { cname = pname; cty = ty; cexpr = LName a; cintern = b }
                :: !env
          | AStatic s -> statetbl := (pname, s) :: !statetbl)
        callee.lparams all;
      let stack = stack_name callee :: stack in
      let lambdas = lambdas_for callee lambdas in
      let (body_env, last) =
        check_body ~ctor_name ~ctor_fields ~noun ~lambdas ~scope ~stack
          ~prefix ~statetbl !env callee.lbody
      in
      let (flx, fty) =
        match callee.lfinal with
        | Some (final_expr, _) ->
            check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env ~lambdas
              ~scope ~stack ~prefix ~statetbl final_expr
        | None -> (
            match last with
            | Some (lx, ty) -> (lx, ty)
            | None when callee.lrole = RolePolicy ->
                refuse code_bool_result callee.lspan
                  "the policy lambda must end with a Boolean value: a \
                   require sequence followed by 1b/0b, a name, or a \
                   comparison (KRD-03, KRD-07"
            | None ->
                refuse code_call_misuse callee.lspan
                  (Printf.sprintf
                     "`%s` must end with a value: a final expression or a \
                      trailing binding" callee.lname))
      in
      (if callee.lrole = RolePolicy then
         let (what, at) =
           match callee.lfinal with
           | Some (_, final_span) -> ("result", final_span)
           | None -> ("trailing binding", callee.lspan)
         in
         match fty with
         | TBool -> ()
         | TBoolVec ->
             refuse code_bool_result at
               (Printf.sprintf
                  "the policy's %s is a Boolean vector: reduce it first \
                   (KRD-04: the adapter statically rejects a policy function \
                   with a non-Boolean result; KRD-08 for the reduction)" what)
         | other ->
             refuse code_bool_result at
               (Printf.sprintf
                  "the policy's %s must be a scalar Boolean (KRD-04: the \
                   adapter statically rejects a policy function with a \
                   non-Boolean result); this %s is %s" what what
                  (ty_name other)));
      let fst =
        if fty = TStatic then
          match flx with
          | LName m -> resolve_in_scope ~stack ~lambdas ~statetbl m
          | _ -> SNone
        else SNone
      in
      (flx, fty, fst))

(** M2: check one body, accumulating checked statements into [prefix] in
    reverse (the caller reverses once). Returns the grown environment and
    the trailing binding, if any. *)
and check_body ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref)
    (env : cenv) (body : (stmt * S.span) list) :
    cenv * (lexpr * ty) option =
  List.fold_left
    (fun (env, last) (stmt, span) ->
      match stmt with
      | SRequire (message, cond, kw_span) ->
          let (ce, cty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~scope ~stack ~prefix ~statetbl cond
          in
          (match cty with
           | TBool -> ()
           | TBoolVec ->
               refuse code_require kw_span
                 "require takes one scalar Boolean (KRD-07); this condition \
                  is a Boolean vector — reduce it first (KRD-08: +/ or &/)"
           | other ->
               refuse code_require kw_span
                 (Printf.sprintf
                    "require takes one scalar Boolean (KRD-07); this \
                     condition is %s" (ty_name other)));
          let origin =
            if in_library_body stack && scope.lib_trusted then
              Adapter_require
            else User_require
          in
          prefix := CRequire (message, ce, span, origin) :: !prefix;
          (env, last)
      | SBind (name, value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~scope ~stack ~prefix ~statetbl value
          in
          (* A bare-name binding denoting a where nest stores the nest
             itself (resolve_where_alias): the emitter materializes no
             binding for a where value, so the alias must not leave a
             name that was never bound — every consumer fuses through
             to the nest. Non-where values keep their internal names. *)
          let ve =
            match resolve_where_alias env [] ve with
            | LWhere _ as w -> w
            | _ -> ve
          in
          (* The SBind structural law: checked values never lower, so
             binding one refuses located instead of reaching an unbound
             name at lowering. Static bindings live in the inlining table
             only (never the value environment); a data binding removes
             any static of the same name (rebinding shadows). *)
          let (env, cbind_name) =
            match vty with
            | TStatic -> (
                let st =
                  match ve with
                  | LName m -> resolve_in_scope ~stack ~lambdas ~statetbl m
                  | _ -> SNone
                in
                statetbl := (name, st) :: List.remove_assoc name !statetbl;
                (env, name))
            | _ ->
                statetbl := List.remove_assoc name !statetbl;
                let structural_noun =
                  match vty with
                  | TScriptInfo when ve <> LName "$script_info" ->
                      (* a real script-info cell (a field read of the cast
                         context) binds as data; reads below it still
                         refuse until it is narrowed *)
                      None
                  | TTx -> Some "the tx parameter"
                  | TScriptInfo -> Some "the script info"
                  | _ -> None
                in
                (match structural_noun with
                 | Some what ->
                     refuse code_structural_bind span
                       (Printf.sprintf
                          "%s is a checked value, not data: it cannot be \
                           bound to a name — read its views directly \
                           (KRD-06)" what)
                 | None -> ());
                (* Lane 90 r15 B2: the binding freshens to a unique
                   [$bN] internal (see the [cenv_entry] law): the stored
                   expression denotes this definition, and a later
                   rebinding of [name] shadows nothing. The emitter binds
                   the internal once; uses lower through it. *)
                let internal = fresh_static scope "b" in
                ( { cname = name; cty = vty; cexpr = ve; cintern = internal }
                  :: env,
                  internal )
          in
          prefix := CBind (cbind_name, ve, vty) :: !prefix;
          (env, Some (ve, vty))
      | SExpr (value, _) ->
          let (ve, vty) =
            check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
              ~scope ~stack ~prefix ~statetbl value
          in
          (match vty with
           | TTx | TScriptInfo ->
               let what =
                 match vty with
                 | TTx -> "the tx parameter"
                 | TScriptInfo -> "the script info"
                 | _ -> assert false
               in
               refuse code_structural_bind span
                 (Printf.sprintf
                    "%s is a checked value, not data: it cannot stand alone \
                     as a statement (KRD-06)" what)
           | _ -> ());
          prefix := CExpr (ve, span) :: !prefix;
          (env, last)
      | SConstrDecl decl ->
          check_constr_decl ~span decl;
          prefix := CConstrDecl decl :: !prefix;
          (env, last)
      | SOn { on_scrut = scrut, scrut_span;
              on_arms = arms;
              on_reject = reject, reject_span;
              on_span } ->
          let con =
            check_dispatch ~ctor_name ~ctor_fields ~noun ~lambdas ~scope
              ~stack ~prefix ~statetbl ~env scrut_span scrut arms reject
              reject_span on_span
          in
          prefix := con :: !prefix;
          (env, last))
    (env, None) body

(** Extension C: check one [Name: Constr TAG [f: TYPE; …]] declaration and
    register it for the [on[…]] arms below it in the same body. *)
and check_constr_decl ~(span : S.span) (decl : constr_decl) : unit =
  let { cdname = name; cdtag = _; cdfields = fields; cdspan = _ } = decl in
  (match name with
   | "on" | "other" ->
       refuse code_call_misuse span
         (Printf.sprintf
            "`%s` is reserved for dispatch: a Constr variant cannot take a \
             statement keyword" name)
   | _ -> ());
  (match lookup_constr name with
   | Some _ ->
       refuse code_call_misuse span
         (Printf.sprintf
            "`%s` already declares a Constr variant: each variant is \
             declared once" name)
   | None -> ());
  let seen = ref [] in
  let typed =
    List.mapi
      (fun i (fname, fty, fspan) ->
        if List.mem fname !seen then
          refuse code_call_misuse fspan
            (Printf.sprintf
               "`%s` declares field `%s` twice: fields are named once" name
               fname);
        seen := fname :: !seen;
        (fname, field_ty_of_decl fty, i))
      fields
  in
  constr_decls := { centry = decl; cfields_typed = typed } :: !constr_decls

(** Extension C: check one [on[SCRUT; Name: [stmts]; …; other: reject "m"]]
    dispatch. The scrutinee is a Constr data cell (the redeemer); each arm
    names a declared variant and runs with its typed fields in scope; the
    reject errors when no arm matches. Returns the checked dispatch node;
    the caller appends it to the prefix. *)
and check_dispatch ~(ctor_name : string) ~(ctor_fields : FD.field list)
    ~(noun : string) ~(lambdas : lambda list)
    ~(scope : scope) ~(stack : string list)
    ~(prefix : checked_stmt list ref)
    ~(statetbl : (string * static) list ref)
    ~(env : cenv) (scrut_span : S.span)
    (scrut : expr)
    (arms : (string * (stmt * S.span) list * S.span) list)
    (reject : string) (reject_span : S.span) (on_span : S.span)
    : checked_stmt =
  let _ = reject_span in
  let (se, sty) = check_expr ~ctor_name ~ctor_fields ~noun ~env ~lambdas
      ~scope ~stack ~prefix ~statetbl scrut in
  (match sty with
   | TBytes | TUnknown -> ()
   | other ->
       refuse code_call_misuse scrut_span
         (Printf.sprintf
            "`on[…]` dispatches over a Constr data cell (the redeemer); \
             this scrutinee is %s" (ty_name other)));
  if arms = [] then
    refuse code_call_misuse on_span
      "`on[…]` needs at least one arm: `on[scrut; Name: [stmts; …]; \
       other: reject \"message\"]`";
  (* The scrutinee evaluates once into a fresh cell; arms and their tag /
     arity tests read through it. This is the check-time twin of the M2
     argument binding: the uses lower through the bound name. *)
  let bridge = fresh_static scope "rd" in
  prefix := CBind (bridge, se, sty) :: !prefix;
  let seen_arms = ref [] in
  let declared () =
    match !constr_decls with
    | [] -> "no Constr variant is declared"
    | ds ->
        "the declared variants are "
        ^ String.concat ", "
            (List.map (fun e -> "`" ^ e.centry.cdname ^ "`") ds)
  in
  let checked_arms =
    List.map
      (fun (aname, astmts, aspan) ->
        if List.mem aname !seen_arms then
          refuse code_call_misuse aspan
            (Printf.sprintf
               "`on[…]` dispatches each variant once: `%s` already has an \
                arm" aname);
        seen_arms := aname :: !seen_arms;
        match lookup_constr aname with
        | None ->
            refuse code_call_misuse aspan
              (Printf.sprintf
                 "unknown Constr variant `%s`: %s (KRD-06: unknown names \
                  fail checking)" aname (declared ()))
        | Some entry ->
            (* Lane 90 r15 B2: each arm field freshens to a unique [$bN]
               internal, like an SBind — an arm field is a rebinding site
               for its source name (a same-named outer alias, or the
               same field of another arm, or code after the dispatch,
               must neither capture nor be captured). The freshened
               fields flow into the checked arm (the emitter binds them
               off the bridge cell) and the arm env. *)
            let arm_binds =
              List.map
                (fun (fname, fty, idx) ->
                  let fi = fresh_static scope "b" in
                  ( { cname = fname; cty = fty;
                      cexpr = LNominalField (LName bridge, idx); cintern = fi },
                    (fi, fty, idx) ))
                entry.cfields_typed
            in
            let arm_env = List.map fst arm_binds @ env in
            let fields = List.map snd arm_binds in
            (* Lane 90 r24 (review r23 B1): the arm resolves origins
               through the outer prefix chain, so caller bindings and
               helper-argument cells defined before the dispatch stay
               visible. The arm's own cells still land in its private
               prefix. *)
            push_outer_prefix !prefix;
            let arm_prefix = ref [] in
            Fun.protect ~finally:pop_outer_prefix (fun () ->
                let (_, _) =
                  check_body ~ctor_name ~ctor_fields ~noun ~lambdas
                    ~scope ~stack ~prefix:arm_prefix ~statetbl arm_env
                    astmts
                in
                (aname, entry.centry.cdtag, fields, List.rev !arm_prefix)))
      arms
  in
  COn
    {
      con_scrut = se;
      con_bridge = bridge;
      con_arms = checked_arms;
      con_reject = reject;
      con_span = on_span;
    }
