(** ADDENDUM 13(6) (user decision 2026-11-23, lane 86 r27): the CABOL R1
    always-accept classifier.

    A script that accepts every transaction (the USAGE R1 form: no
    SCRIPT-PURPOSE, no LINKAGE, no USING, PROCEDURE DIVISION with ACCEPT;
    per the controller ruling under ADDENDUM 15, any purpose-agnostic
    script whose artifact accepts every well-formed transaction) compiles
    unchanged (byte-identical artifact, exit 0) with ONE located warning
    [CBL-W87] on stderr: "this script accepts every transaction (no
    purpose declared)".

    The verdict is computed on the real backend artifact, never on source
    text. First leg (the R1 form): strip the outer lambda spine, check
    that no spine binder occurs free in the body (binders carry
    globally-fresh uniques, so structural equality is reference
    equality), then evaluate the program applied to unit argument(s)
    with the in-tree reference evaluator. Second leg (lane 86 r32, the
    controller ruling under ADDENDUM 15): apply the artifact to one
    representative well-formed V3 [ScriptContext] per transaction class
    (spending with/without datum, minting, rewarding, certifying,
    voting, proposing, plus hostile late/signed/minting members,
    plus the lane 86 r35 artifact-constant-driven hostile synthesis:
    the guard's own integer/policy constants are harvested from the
    optimized artifact and well-formed transactions are built around
    them, so a threshold or blacklist guard over a fresh constant
    rejects its synthesized member) and require unit success on every
    one — so a purpose-agnostic script whose envelope reads the
    context but whose body accepts unconditionally still warns. A
    program that rejects on any context classifies [false], so
    purposeful scripts (whose envelope rejects other purposes) are
    never warned. *)

module U = Cabol_uplc.Uplc_ast

let code = "CBL-W87"

let message = "this script accepts every transaction (no purpose declared)"

let rec occurs_free (name : U.name) (term : U.term) : bool =
  match term with
  | U.TLocated (_, t) -> occurs_free name t
  | U.Var name' -> name' = name
  | U.Lambda (bound, body) ->
      if bound = name then false else occurs_free name body
  | U.Apply (f, x) -> occurs_free name f || occurs_free name x
  | U.Delay t -> occurs_free name t
  | U.Force t -> occurs_free name t
  | U.Case (scrutinee, branches) ->
      occurs_free name scrutinee || List.exists (occurs_free name) branches
  | U.Constr (_, fields) -> List.exists (occurs_free name) fields
  | U.Constant _ -> false
  | U.Builtin _ -> false
  | U.Error -> false

(** Lane 86 r32 (review r30 B6; controller ruling under ADDENDUM 15):
    one representative well-formed V3 [ScriptContext] per transaction
    class, plus the lane 86 r34 hostile members (review r33 B4: late
    validity, present signer, non-empty mint), plus the lane 86 r35
    artifact-constant-driven hostile synthesis (review r34 B4', see
    [synthesized_contexts]). The [TxInfo] is the review's full
    16-field value; the redeemer is unit; each [ScriptInfo] carries a
    minimal payload of the right constructor (Minting 0, Spending 1
    with inline datum and with no datum, Rewarding 2, Certifying 3,
    Voting 4, Proposing 5). The envelope keeps payloads raw by
    design, so minimal payloads decide exactly what the on-chain
    check decides. *)
let z i = Z.of_int i

let review_txinfo : U.data =
  (U.Constr
    ( z 0,
      [
        U.DataList [];
        U.DataList [];
        U.DataList [];
        U.I (z 0);
        U.Map [];
        U.DataList [];
        U.Map [];
        U.Constr
          ( z 0,
            [
              (U.Constr (z 0, [ U.Constr (z 1, [ U.I (z 0) ]); U.Constr (z 1, []) ]) : U.data);
              (U.Constr (z 0, [ U.Constr (z 2, []); U.Constr (z 1, []) ]) : U.data);
            ] );
        U.DataList [];
        U.Map [];
        U.Map [];
        (U.Constr (z 0, [ U.B (Bytes.make 1 '\x00') ]) : U.data);
        U.Map [];
        U.DataList [];
        (U.Constr (z 1, []) : U.data);
        U.I (z 0);
      ] ) : U.data)

let script_context_of_info (info : U.data) : U.constant =
  U.Data ((U.Constr (z 0, [ review_txinfo; (U.Constr (z 0, []) : U.data); info ]) : U.data))

(** Ten representative well-formed V3 contexts: spending with an
    inline datum and with no datum, minting, rewarding, certifying,
    voting, proposing, plus three hostile members (lane 86 r34, review
    r33 B4). The seven tame members all carry an empty signatory list,
    an empty mint, and a validity lower bound of 0, so a deadline
    guard, a signer blacklist, or a no-mint guard never fires on them
    and its script is misreported as accepting every transaction. The
    hostile members close exactly those gaps: a late spending context
    (validity lower bound 2000000, past both the fp01 1000 and the
    op/w2 1000000 deadline thresholds), a signed spending context
    (signatories [0xaa * 28], the review's canonical hostile signer),
    and a minting context carrying one asset under policy 0xbb * 28
    (the review's canonical hostile mint). A script that rejects on
    any context classifies [false], so deadline, blacklist, and
    no-mint guards stay silent while a script that accepts all ten
    still warns. *)
let hostile_signer : bytes = Bytes.make 28 '\xaa'
let hostile_policy : bytes = Bytes.make 28 '\xbb'

let txinfo_with ?(lower = (U.Constr (z 1, [ U.I (z 0) ]) : U.data)) ?(mint = U.Map [])
    ?(sigs = []) ?(inputs = []) ?(outputs = []) ?(refinputs = [])
    ?(withdrawals = []) () : U.data =
  (U.Constr
    ( z 0,
      [
        U.DataList inputs;
        U.DataList refinputs;
        U.DataList outputs;
        U.I (z 0);
        mint;
        U.DataList [];
        U.Map withdrawals;
        U.Constr
          ( z 0,
            [
              (U.Constr (z 0, [ lower; U.Constr (z 1, []) ]) : U.data);
              (U.Constr (z 0, [ U.Constr (z 2, []); U.Constr (z 1, []) ]) : U.data);
            ] );
        U.DataList (List.map (fun s -> U.B s) sigs);
        U.Map [];
        U.Map [];
        (U.Constr (z 0, [ U.B (Bytes.make 1 '\x00') ]) : U.data);
        U.Map [];
        U.DataList [];
        (U.Constr (z 1, []) : U.data);
        U.I (z 0);
      ] ) : U.data)

(** A well-formed [TxOut] carrying [lovelace] ADA (empty policy/name
    key, the ledger's lovelace entry): address is a plain payment-key
    credential with no staking part, datum is absent, no reference
    script. Element shapes mirror the corpus fixtures (bit-for-bit
    the same constructor skeleton), so any envelope that accepts a
    tame context accepts these. *)
let txout_of_lovelace (lovelace : U.data) : U.data =
  let addr =
    (U.Constr
      ( z 0,
        [
          (U.Constr (z 0, [ U.B (Bytes.make 28 '\x00') ]) : U.data);
          (U.Constr (z 1, []) : U.data);
        ] ) : U.data)
  in
  let value =
    U.Map [ (U.B Bytes.empty, U.Map [ (U.B Bytes.empty, lovelace) ]) ]
  in
  (U.Constr (z 0, [ addr; value; (U.Constr (z 0, []) : U.data); (U.Constr (z 1, []) : U.data) ]) : U.data)

(** A well-formed [TxInInfo] wrapper: outref [i] resolving to a
    [TxOut] carrying [lovelace] ADA. *)
let txin_of_lovelace (i : int) (lovelace : U.data) : U.data =
  let outref =
    (U.Constr
      (z 0, [ U.B (Bytes.make 1 '\x00'); U.I (Z.of_int i) ]) : U.data)
  in
  (U.Constr (z 0, [ outref; txout_of_lovelace lovelace ]) : U.data)

let representative_contexts : U.constant list =
  let outref = (U.Constr (z 0, [ U.B (Bytes.make 1 '\x00'); U.I (z 0) ]) : U.data) in
  let spend_datum =
    (U.Constr (z 1, [ outref; (U.Constr (z 0, [ U.Constr (z 0, [ U.I (z 42) ]) ]) : U.data) ]) : U.data)
  in
  let spend_nodatum = (U.Constr (z 1, [ outref; (U.Constr (z 1, []) : U.data) ]) : U.data) in
  [
    script_context_of_info spend_datum;
    script_context_of_info spend_nodatum;
    script_context_of_info ((U.Constr (z 0, [ U.B (Bytes.make 1 '\xaa') ]) : U.data));
    script_context_of_info
      ((U.Constr (z 2, [ (U.Constr (z 0, [ U.B (Bytes.make 1 '\xbb') ]) : U.data) ]) : U.data));
    script_context_of_info ((U.Constr (z 3, []) : U.data));
    script_context_of_info ((U.Constr (z 4, []) : U.data));
    script_context_of_info ((U.Constr (z 5, []) : U.data));
    (* Hostile: late validity rejects deadline guards. *)
    U.Data
      ((U.Constr
         ( z 0,
           [
             txinfo_with ~lower:((U.Constr (z 1, [ U.I (z 2000000) ]) : U.data)) ();
             (U.Constr (z 0, []) : U.data);
             spend_datum;
           ] ) : U.data));
    (* Hostile: present signer rejects signer blacklists. *)
    U.Data
      ((U.Constr
         ( z 0,
           [
             txinfo_with ~sigs:[ hostile_signer ] ();
             (U.Constr (z 0, []) : U.data);
             spend_datum;
           ] ) : U.data));
    (* Hostile: non-empty mint rejects no-mint guards. *)
    U.Data
      ((U.Constr
         ( z 0,
           [
             txinfo_with
               ~mint:
                 (U.Map
                    [
                      ( U.B hostile_policy,
                        U.Map [ (U.B (Bytes.make 1 '\x01'), U.I (z 1)) ] );
                    ])
               ();
             (U.Constr (z 0, []) : U.data);
             (U.Constr (z 0, [ U.B hostile_policy ]) : U.data);
           ] ) : U.data));
  ]

(** Lane 86 r35 (review r34 B4'): harvest every integer and
    28-byte bytestring constant from the optimized artifact. Guard
    thresholds and blacklist keys appear as term-level [Integer] /
    [ByteString] constants (comparison operands, CONTAINS keys,
    working-storage VALUEs) or as [I]/[B] leaves of embedded Data, so
    this set is exactly the vocabulary a single-ledger-value guard
    can compare against. 28-byte values are the credential/policy
    width; other widths can never match a signatory or mint policy on
    a well-formed transaction, so only they drive signer/mint
    synthesis. *)
let harvest_constants (term : U.term) : Z.t list * bytes list =
  let ints = ref [] and bss = ref [] in
  let add_int n = if not (List.mem n !ints) then ints := n :: !ints in
  let add_bs b =
    if Bytes.length b = 28 && not (List.mem b !bss) then bss := b :: !bss
  in
  let rec walk_data (d : U.data) =
    match d with
    | U.Constr (_, fs) -> List.iter walk_data fs
    | U.Map kvs -> List.iter (fun (k, v) -> walk_data k; walk_data v) kvs
    | U.DataList ds -> List.iter walk_data ds
    | U.I n -> add_int n
    | U.B b -> add_bs b
  in
  let rec walk_const (c : U.constant) =
    match c with
    | U.Integer n -> add_int n
    | U.ByteString b -> add_bs b
    | U.Data d -> walk_data d
    | U.List (_, cs) -> List.iter walk_const cs
    | U.Pair (_, _, a, b) -> walk_const a; walk_const b
    | U.Unit | U.Bool _ | U.String _ -> ()
  in
  let rec walk = function
    | U.TLocated (_, t) -> walk t
    | U.Var _ | U.Error | U.Builtin _ -> ()
    | U.Lambda (_, b) -> walk b
    | U.Apply (f, x) -> walk f; walk x
    | U.Delay t -> walk t
    | U.Force t -> walk t
    | U.Case (s, bs) -> walk s; List.iter walk bs
    | U.Constr (_, fs) -> List.iter walk fs
    | U.Constant c -> walk_const c
  in
  walk term;
  (!ints, !bss)

(** Lane 86 r35 (review r34 B4'): artifact-constant-driven hostile
    synthesis. The r34 finite sample oracle only rejected the exact
    constants its own probes used, so a guard over a fresh constant
    ([count-tx-inputs > 5], [tx-valid-from > 3000000], [TX-SIG
    CONTAINS X"cc..cc"]) evaluated clean on every sample and was
    misreported as accepting everything. The synthesis instead reads
    the guard's own vocabulary out of the optimized artifact
    ([harvest_constants]) and builds well-formed transactions around
    it: for every harvested integer [c], list-count and
    validity-bound variants at [c - 1], [c], [c + 1] (covering [>],
    [<] and [=] guards on input/output/reference-input counts,
    withdrawal counts and lovelace sums, and validity bounds); one
    extreme-count context (64 entries per list) and one far-future
    validity context; one signatory context carrying every harvested
    credential; and one minting context per harvested policy. A
    context-independent guard (bare ACCEPT, dead [IF 1 > 2 REJECT])
    accepts every synthesized member exactly as it accepts the tame
    ones, so those still warn; any guard that rejects a well-formed
    transaction over its own constants rejects the matching member
    and stays silent. Residual: guards relating two ledger values
    with no constant ([inputs + 1 = outputs]) are only caught when a
    tame or synthesized member happens to satisfy them. Lane 86 r36
    (review r35 B4''): the variant lists below must actually reach
    [c + 1], so a threshold guard over a harvested constant [c] sees
    its satisfying member ([count-tx-inputs > 64] and [> 100] warned
    while the cap truncated every list at 64). Variant lists grow to
    a ledger-feasible 256; the extreme-count probe stays at 64.
    Residual: count thresholds at or above 256 still warn. *)
let synthesized_contexts (term : U.term) : U.constant list =
  let ints, bss = harvest_constants term in
  let count_cap = 64 in
  let variant_cap = 256 in
  let counts n = List.init (min n count_cap) (fun i -> i) in
  let counts_variant n = List.init (min n variant_cap) (fun i -> i) in
  let lov n = U.I (Z.of_int (max 0 n)) in
  let spend_info =
    let outref = (U.Constr (z 0, [ U.B (Bytes.make 1 '\x00'); U.I (z 0) ]) : U.data) in
    (U.Constr
      (z 1, [ outref; (U.Constr (z 0, [ U.Constr (z 0, [ U.I (z 42) ]) ]) : U.data) ]) : U.data)
  in
  let spend_of_with count ~n ~lower =
    let ins = List.map (fun i -> txin_of_lovelace i (lov n)) (count n) in
    let outs = List.map (fun _ -> txout_of_lovelace (lov n)) (count n) in
    let cred i =
      let b = Bytes.make 28 '\x00' in
      Bytes.set b 27 (Char.chr (i mod 256));
      (U.Constr (z 0, [ U.B b ]) : U.data)
    in
    let wdrl =
      List.map (fun i -> (cred i, U.I (Z.of_int (max 0 n)))) (counts (min n 16))
    in
    U.Data
      ((U.Constr
         ( z 0,
           [
             txinfo_with ~lower ~inputs:ins ~outputs:outs ~refinputs:ins
               ~withdrawals:wdrl ();
             (U.Constr (z 0, []) : U.data);
             spend_info;
           ] ) : U.data))
  in
  let variant_values =
    List.concat_map
      (fun c ->
        (try
           let c = Z.to_int c in
           List.filter_map
             (fun v -> if v < 0 then None else Some v)
             [ c - 1; c; c + 1 ]
         with Z.Overflow -> []))
      ints
  in
  let spend_of = spend_of_with counts in
  let variants =
    List.map
      (fun v ->
        spend_of_with counts_variant ~n:v
          ~lower:((U.Constr (z 1, [ U.I (Z.of_int v) ]) : U.data)))
      (List.sort_uniq compare variant_values)
  in
  let max_c =
    List.fold_left (fun acc c -> if Z.compare c acc > 0 then c else acc) Z.zero
      ints
  in
  let extreme =
    spend_of
      ~n:count_cap
      ~lower:((U.Constr (z 1, [ U.I (Z.add max_c Z.one) ]) : U.data))
  in
  let far_future =
    spend_of ~n:0
      ~lower:((U.Constr (z 1, [ U.I (Z.of_string "1098079244576") ]) : U.data))
  in
  let signers =
    match bss with
    | [] -> []
    | _ ->
        [
          U.Data
            ((U.Constr
               ( z 0,
                 [
                   txinfo_with ~sigs:bss ();
                   (U.Constr (z 0, []) : U.data);
                   spend_info;
                 ] ) : U.data));
        ]
  in
  let mints =
    List.map
      (fun pol ->
        U.Data
          ((U.Constr
             ( z 0,
               [
                 txinfo_with
                   ~mint:
                     (U.Map [ (U.B pol, U.Map [ (U.B (Bytes.make 1 '\x01'), U.I (z 1)) ]) ])
                   ();
                 (U.Constr (z 0, []) : U.data);
                 (U.Constr (z 0, [ U.B pol ]) : U.data);
               ] ) : U.data)))
      bss
  in
  variants @ [ extreme; far_future ] @ signers @ mints

(** True iff the artifact, applied to one representative context per
    class plus the artifact-constant-driven hostile synthesis,
    returns unit on every one. The envelope pre-applies script
    params, so exactly one argument (the context) remains; a program
    that faults on, or is not a function of, any context classifies
    false (silent). Each probe is a small envelope decode, so the
    runs cost milliseconds per compile. *)
let accepts_on_all_contexts (program : U.program) : bool =
  List.for_all
    (fun ctx ->
      match Cabol_backend.Eval_reference.run_applied program [ ctx ] with
      | outcome -> Cabol_backend.Eval_reference.is_unit_success outcome
      | exception _ -> false)
    (representative_contexts @ synthesized_contexts program.U.term)

let accepts_everything (program : U.program) : bool =
  let rec strip_spine acc term =
    match term with
    | U.TLocated (_, t) -> strip_spine acc t
    | U.Lambda (bound, body) -> strip_spine (bound :: acc) body
    | body -> (List.rev acc, body)
  in
  (match strip_spine [] program.U.term with
  | [], _ -> false
  | spine, body ->
      (not (List.exists (fun name -> occurs_free name body) spine))
      &&
      let args = List.map (fun _ -> U.Unit) spine in
      (match Cabol_backend.Eval_reference.run_applied program args with
      | outcome -> Cabol_backend.Eval_reference.is_unit_success outcome
      | exception _ -> false))
  || accepts_on_all_contexts program

(** Emit the located warning on stderr when [uplc_program] accepts
    everything. Located at the PROCEDURE DIVISION header (cabol style:
    [file:line:col: warning: [CODE] message]); the artifact is untouched
    and the exit status stays 0. *)
let warn_if_always_accept ~file (program : Cabol_common.Ast.program)
    (uplc_program : U.program) : unit =
  if accepts_everything uplc_program then (
    let loc = (program.Cabol_common.Ast.procedure).Cabol_common.Ast.loc in
    Printf.eprintf "%s:%d:%d: warning: [%s] %s\n" file
      loc.Cabol_common.Ast.line_start
      (loc.Cabol_common.Ast.col_start + 1)
      code message)
