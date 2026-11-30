(* EP-PASCARD — CPS context-decode builders (M4).

   The generic builders below ([builder] through [un_list_data]) moved
   here from [Value_predicates] (which aliases them back); the strict
   walks after them take every tag and position as parameters, fed
   from the unit ([Ep_schema]). All names are builder-fresh, so
   spliced fragments cannot collide.

   Fail-closed law: every shape check is explicit. Data-constructor
   discrimination goes through [PChooseData] with lazy thunk branches
   (never a bare [PUnBData]/[PUnIData]/[PUnConstrData] whose machine
   fault would carry no source diagnostic); list lengths are proven
   with null checks before any head projection, so a short list runs
   the reject instead of faulting. *)

module C = Cabol_cps.Cps_ast
module B = Cabol_backend

(* ------------------------------------------------------------------ *)
(* Moved from [Value_predicates] (verbatim).                           *)
(* ------------------------------------------------------------------ *)

type builder = {
  sp : B.Cps_builder.span;
  counter : int ref;
  policy : Cabol_common.Check_policy.t;
}

let make_builder_with ~policy ~filename : builder =
  {
    sp = B.Cps_builder.synthetic_span ~filename ();
    counter = ref 0;
    policy;
  }

let make_builder ~filename =
  make_builder_with ~policy:Cabol_common.Check_policy.all_on ~filename

let class_on b klass = Cabol_common.Check_policy.class_on b.policy klass

let span_of (b : builder) : B.Cps_builder.span = b.sp

let fresh b stem =
  incr b.counter;
  Printf.sprintf "%s_%d" stem !(b.counter)

let v b name = B.Cps_builder.var b.sp name
let i b n = B.Cps_builder.int b.sp n
let z b value = B.Cps_builder.integer b.sp value
let bool b value = B.Cps_builder.bool b.sp value
let unit_t b = B.Cps_builder.unit b.sp

let byts b (s : string) =
  B.Cps_builder.value b.sp (C.VByteString (Bytes.of_string s))

let reject_t b message = B.Cps_builder.error b.sp message

(** [fix (λself.λp₁…λpₙ. body ~self) a₁ … aₙ] entered immediately — the
    residual-recursive loop idiom shipped by [Residual_list_rec] and used
    by [Bound_coll.to_recursive_sum_cps]. All names are lane-fresh. *)
let fix_term b ~params ~args ~body =
  let self = fresh b "self" in
  let rec lambda_of = function
    | [] -> body ~self
    | x :: xs -> C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar x; lambda_of xs ])
  in
  let loop = fresh b "loop" in
  C.TLet
    ( loop,
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar self; lambda_of params ]) ]
        ),
      C.TApp (C.TVar loop, List.map (v b) args) )

(** [lc b k vars body rest] — [TLetCont] curried, so nested continuations
    are ordinary application arguments instead of tuple-paren counting. *)
let lc _b k vars body rest = C.TLetCont (k, vars, body, rest)

(** Project field [index] of a constructor fields list into [k]. *)
let proj_field b ~fields ~index (k : string -> C.term) : C.term =
  let rec tails current n =
    if n = 0 then
      let hk = fresh b "hd" in
      let hv = fresh b "fh" in
      C.TLetCont (hk, [ hv ], k hv,
        C.TPrimApp (C.PHeadList, [ v b current ], hk))
    else
      let tk = fresh b "tl" in
      let tv = fresh b "ft" in
      C.TLetCont (tk, [ tv ], tails tv (n - 1),
        C.TPrimApp (C.PTailList, [ v b current ], tk))
  in
  tails fields index

(** Project field [index] reusing a length proof: [tails] parallels
    [check_list_len_tails] output, so field [index > 0] is the head of
    [tails[index - 1]] with no re-walked tails. A missing entry falls
    back to the walking projection. No check is added or removed. *)
let proj_field_from b ~fields ~tails ~index (k : string -> C.term) : C.term =
  if index >= 1 then
    match List.nth_opt tails (index - 1) with
    | Some tail -> proj_field b ~fields:tail ~index:0 k
    | None -> proj_field b ~fields ~index k
  else proj_field b ~fields ~index k

(** Project field [index] reusing a proven-tail alias: [holders] maps a
    field index to a variable bound (by [bind_tail_aliases]) to the
    sublist starting at that index, so the field is its head. Without
    a holder the walking projection runs. Binder and reader must share
    one holder list value, so an unbound holder is unreachable. *)
let proj_field_held b ~fields ~holders ~index (k : string -> C.term) : C.term
    =
  match (index >= 1, List.assoc_opt index holders) with
  | true, Some tail -> proj_field b ~fields:tail ~index:0 k
  | _ -> proj_field b ~fields ~index k

(** Bind [(index, name)] aliases for length-proven tails: [name] becomes
    the sublist of [tails] starting at [index]. Out-of-range entries
    are skipped; the reader consults the same holder list through
    [proj_field_held] and walks when its index has no holder, so binder
    and reader always agree. Pure variable copies: no check moves. *)
let bind_tail_aliases b ~tails ~wants (body : unit -> C.term) : C.term =
  let rec go = function
    | [] -> body ()
    | (index, name) :: rest ->
        if index >= 1 && index <= List.length tails then
          C.TLet (name, v b (List.nth tails (index - 1)), go rest)
        else go rest
  in
  go wants

(** Decode a Constr Data value: [k tag fields]. *)
let un_constr b ~scrut (k : string -> string -> C.term) : C.term =
  let uc_k = fresh b "uc" in
  let pair = fresh b "cp" in
  let snd_k = fresh b "fs" in
  let fields = fresh b "cfl" in
  let fst_k = fresh b "ft" in
  let tag = fresh b "ct" in
  C.TLetCont
    ( uc_k,
      [ pair ],
      C.TLetCont
        ( snd_k,
          [ fields ],
          C.TLetCont
            ( fst_k,
              [ tag ],
              k tag fields,
              C.TPrimApp (C.PFstPair, [ v b pair ], fst_k) ),
          C.TPrimApp (C.PSndPair, [ v b pair ], snd_k) ),
      C.TPrimApp (C.PUnConstrData, [ v b scrut ], uc_k) )

(** Split an already-unwrapped constr pair: [k tag fields]. This is the
    tail of [un_constr] for a pair bound by [provide_unwrapped]; using it
    instead of unwrapping again keeps exactly one faulting unwrap. *)
let un_constr_pair b ~pair (k : string -> string -> C.term) : C.term =
  let snd_k = fresh b "fs" in
  let fields = fresh b "cfl" in
  let fst_k = fresh b "ft" in
  let tag = fresh b "ct" in
  C.TLetCont
    ( snd_k,
      [ fields ],
      C.TLetCont
        ( fst_k,
          [ tag ],
          k tag fields,
          C.TPrimApp (C.PFstPair, [ v b pair ], fst_k) ),
      C.TPrimApp (C.PSndPair, [ v b pair ], snd_k) )

(** Require Constr [tag], checked before any projection; a wrong tag runs
    [reject] (fail closed, the backend's tag-equality law). *)
let expect_constr b ~scrut ~tag ~reject (k : string -> C.term) : C.term =
  un_constr b ~scrut (fun tag_var fields ->
    let eq_k = fresh b "te" in
    let ok = fresh b "tok" in
    C.TLetCont (eq_k, [ ok ],
      C.TIf (v b ok, k fields, reject),
      C.TPrimApp (C.PEq, [ v b tag_var; i b tag ], eq_k)))

let un_bytes b ~d (k : string -> C.term) : C.term =
  let k' = fresh b "ub" in
  let bs = fresh b "bv" in
  C.TLetCont (k', [ bs ], k bs, C.TPrimApp (C.PUnBData, [ v b d ], k'))

let un_int b ~d (k : string -> C.term) : C.term =
  let k' = fresh b "ui" in
  let n = fresh b "iv" in
  C.TLetCont (k', [ n ], k n, C.TPrimApp (C.PUnIData, [ v b d ], k'))

let equals_bytes b ~left ~right (k : string -> C.term) : C.term =
  let k' = fresh b "eb" in
  let eq = fresh b "be" in
  C.TLetCont (k', [ eq ], k eq,
    C.TPrimApp (C.PEqualsByteString, [ v b left; v b right ], k'))

(** [right_term] is an arbitrary byte term (literal or bound variable). *)
let equals_bytes_term b ~left ~right_term (k : string -> C.term) : C.term =
  let k' = fresh b "eb" in
  let eq = fresh b "be" in
  C.TLetCont (k', [ eq ], k eq,
    C.TPrimApp (C.PEqualsByteString, [ v b left; right_term ], k'))

let equals_data b ~left ~right (k : string -> C.term) : C.term =
  let k' = fresh b "ed" in
  let eq = fresh b "de" in
  C.TLetCont (k', [ eq ], k eq,
    C.TPrimApp (C.PEqualsData, [ v b left; v b right ], k'))

let prim_add b ~left ~right (k : string -> C.term) : C.term =
  let k' = fresh b "ad" in
  let sum = fresh b "sum" in
  C.TLetCont (k', [ sum ], k sum,
    C.TPrimApp (C.PAdd, [ v b left; v b right ], k'))

let prim_cons b ~head ~tail (k : string -> C.term) : C.term =
  let k' = fresh b "cs" in
  let lst = fresh b "lst" in
  C.TLetCont (k', [ lst ], k lst,
    C.TPrimApp (C.PMkCons, [ v b head; v b tail ], k'))

let nil_list b (k : string -> C.term) : C.term =
  let k' = fresh b "nl" in
  let nil_v = fresh b "nil" in
  C.TLetCont (k', [ nil_v ], k nil_v,
    C.TPrimApp (C.PMkNilData, [ unit_t b ], k'))

(** Unwrap a Data-carrying list field into a real list: [k list]. A
    non-List Data errors the builtin (fail closed). *)
let un_list_data b ~d (k : string -> C.term) : C.term =
  let k' = fresh b "ul" in
  let lst = fresh b "ls" in
  C.TLetCont (k', [ lst ], k lst, C.TPrimApp (C.PUnListData, [ v b d ], k'))

(* ------------------------------------------------------------------ *)
(* Strict walks (new).                                                 *)
(* ------------------------------------------------------------------ *)

(** Discriminate a Data value: [k tag] with 0 constr, 1 map, 2 list,
    3 int, 4 bytes (the [PChooseData] branch order; the 6th backend
    branch is unreachable). Branch bodies are lazy thunks, so only the
    selected pure value runs. *)
let data_tag b ~d (k : string -> C.term) : C.term =
  let kcd = fresh b "cdt" in
  let tag = fresh b "cdtv" in
  C.TLetCont
    ( kcd,
      [ tag ],
      k tag,
      C.TPrimApp
        ( C.PChooseData,
          [ v b d; i b 0; i b 1; i b 2; i b 3; i b 4; i b 5 ],
          kcd ) )

let if_tag_is b ~tag ~want ~then_ ~else_ : C.term =
  let eq_k = fresh b "tge" in
  let eq = fresh b "tgev" in
  C.TLetCont
    ( eq_k,
      [ eq ],
      C.TIf (v b eq, then_, else_),
      C.TPrimApp (C.PEq, [ v b tag; i b want ], eq_k) )

(** Bind the strict unwrap matching [want] on [d] and pass the unwrapped
    value to [k]. B1 structural rule (2026-11-05): a drop of an
    [~unwraps:true] probe (fault-guards off or the D2 bit) must not
    trust the continuation to unwrap. The helper binds the match itself
    on every path — the named check wraps that same binding, and the
    drop (or field-kinds-off) path emits it bare — and the continuation
    uses the passed value instead of unwrapping the cell again, so there
    is exactly one faulting operation. Every [TPrimApp] may fail, so
    dead-binding elimination (CPS and UPLC, via [Builtin_domain.may_fail])
    keeps it. *)
let provide_unwrapped b ~d ~want (k : string -> C.term) : C.term =
  let op, kk, stem =
    match want with
    | 0 -> (C.PUnConstrData, "uc", "cp")
    | 1 -> (C.PUnMapData, "um", "mp")
    | 2 -> (C.PUnListData, "ul", "ls")
    | 3 -> (C.PUnIData, "ui", "iv")
    | _ -> (C.PUnBData, "ub", "bv")
  in
  (* Name stems match the previous caller-side unwraps ([un_constr]'s
     [cp], [un_bytes]' [bv], [un_int]'s [iv], [un_list_data]'s [ls]), so
     the single faulting unwrap keeps the previous binder names. *)
  let k' = fresh b kk in
  let unwrapped = fresh b stem in
  C.TLetCont (k', [ unwrapped ], k unwrapped, C.TPrimApp (op, [ v b d ], k'))

(** Require Data-constructor [want] (see [data_tag]); anything else runs
    [reject]. [k] always receives the helper-unwrapped value. Lane 57:
    with field-kinds off every kind probe is omitted, whatever guards
    it; the unwrap still faults on the wrong kind. D2 (user decision
    2026-11-05): with the D2 bit set (default/O3 level) an
    [~unwraps:true] probe drops to the bare unwrap, which faults on the
    wrong kind; -O0/-O1 keep every named check. *)
let expect_data_tag ?(unwraps = false) b ~d ~want ~reject (k : string -> C.term)
    : C.term =
  let guard_dropped =
    unwraps
    && (not (class_on b Cabol_common.Check_policy.Fault_guards)
       || Cabol_common.Check_policy.d2_on b.policy)
  in
  if
    guard_dropped || not (class_on b Cabol_common.Check_policy.Field_kinds)
  then provide_unwrapped b ~d ~want k
  else
    data_tag b ~d (fun tag ->
        if_tag_is b ~tag ~want
          ~then_:(provide_unwrapped b ~d ~want k)
          ~else_:reject)

(** Prove a real list has exactly [n] elements, by null checks: short
    and long lists run [reject]. Heads projected afterwards cannot
    fault. The continuation also receives the intermediate tails
    ([tail_after_1] through [tail_after_n]): projecting field [index >
    0] takes the head of [tail_after_index] instead of re-walking
    [index] tails off [xs]. Every null check stays; the tails are only
    bound on the proven path, so reusing them drops no check. *)
let check_list_len_tails b ~xs ~n ~reject (body : string list -> C.term) :
    C.term =
  let rec go current remaining acc =
    let nk = fresh b "xnl" in
    let is_nil = fresh b "xnn" in
    C.TLetCont
      ( nk,
        [ is_nil ],
        (if remaining = 0 then C.TIf (v b is_nil, body (List.rev acc), reject)
         else
           C.TIf
             ( v b is_nil,
               reject,
               (let tk = fresh b "xtl" in
                let tv = fresh b "xtv" in
                C.TLetCont
                  ( tk,
                    [ tv ],
                    go tv (remaining - 1) (tv :: acc),
                    C.TPrimApp (C.PTailList, [ v b current ], tk) )) )),
        C.TPrimApp (C.PNullList, [ v b current ], nk) )
  in
  go xs n []

let check_list_len b ~xs ~n ~reject (body : unit -> C.term) : C.term =
  check_list_len_tails b ~xs ~n ~reject (fun _ -> body ())

(** Require [Constr tag] with exactly [arity] fields: [k fields]. A
    non-Constr, wrong tag, or wrong field count runs [reject]. Heads
    projected from [fields] with [proj_field] cannot fault: the length
    is proven. *)
let expect_constr_exact b ~d ~tag ~arity ~reject
    (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
      un_constr_pair b ~pair (fun tag_var fields ->
          let eq_k = fresh b "xte" in
          let ok = fresh b "xtok" in
          C.TLetCont
            ( eq_k,
              [ ok ],
              C.TIf
                ( v b ok,
                  check_list_len b ~xs:fields ~n:arity ~reject (fun () ->
                      k fields),
                  reject ),
              C.TPrimApp (C.PEq, [ v b tag_var; i b tag ], eq_k) )))

(** Same checks, but [k] also receives the length-proven intermediate
    tails for [proj_field_from]: reusing them drops no check. *)
let expect_constr_exact_tails b ~d ~tag ~arity ~reject
    (k : string -> string list -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
      un_constr_pair b ~pair (fun tag_var fields ->
          let eq_k = fresh b "xte" in
          let ok = fresh b "xtok" in
          C.TLetCont
            ( eq_k,
              [ ok ],
              C.TIf
                ( v b ok,
                  check_list_len_tails b ~xs:fields ~n:arity ~reject
                    (fun tails -> k fields tails),
                  reject ),
              C.TPrimApp (C.PEq, [ v b tag_var; i b tag ], eq_k) )))

(** Require a byte string: [k bytes]. *)
let expect_bytes b ~d ~reject (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:4 ~reject k

(** Require an integer: [k int]. *)
let expect_int b ~d ~reject (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:3 ~reject k

(** Require a 28-byte payment key hash: [k bytes]. *)
let expect_bytes28 b ~d ~reject (k : string -> C.term) : C.term =
  expect_bytes b ~d ~reject (fun bs ->
      let lk = fresh b "bl" in
      let len = fresh b "blv" in
      let eq_k = fresh b "ble" in
      let ok = fresh b "blok" in
      C.TLetCont
        ( lk,
          [ len ],
          C.TLetCont
            ( eq_k,
              [ ok ],
              C.TIf (v b ok, k bs, reject),
              C.TPrimApp (C.PEq, [ v b len; i b 28 ], eq_k) ),
          C.TPrimApp (C.PLengthOfByteString, [ v b bs ], lk) ))

(** Require a Data list: [k list]. *)
let expect_data_list b ~d ~reject (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:2 ~reject k

module P3 = Cabol_common.Plutus_v3

(** Shared prefix of the output-datum walks: project output [output]'s
    inline datum Data from a raw ScriptContext: [k datum_d]. TxOut must
    be a Constr, its datum must be inline ([Constr 2 [Data]] — a
    missing or hash-only datum runs [reject_missing]). A short outputs
    list faults the list builtin (fail-closed). Ledger slot numbers
    come from [Plutus_v3]. *)
let with_output_datum_data b ~ctx_var ~output ~reject_missing
    (k : string -> C.term) : C.term =
  let reject = reject_missing in
  un_constr b ~scrut:ctx_var (fun _ctx_tag ctx_fields ->
      proj_field b ~fields:ctx_fields ~index:0 (fun txinfo_d ->
          un_constr b ~scrut:txinfo_d (fun _ti_tag ti_fields ->
              proj_field b ~fields:ti_fields ~index:P3.TxInfo.outputs
                (fun outputs_d ->
                un_list_data b ~d:outputs_d (fun outs ->
                    proj_field b ~fields:outs ~index:output (fun out_d ->
                        expect_constr_exact b ~d:out_d
                          ~tag:P3.TxOut.constr_tag ~arity:4 ~reject
                          (fun out_fields ->
                            proj_field b ~fields:out_fields
                              ~index:P3.TxOut.datum (fun datum_opt_d ->
                                expect_constr_exact b ~d:datum_opt_d
                                  ~tag:
                                    P3.OutputDatum.inline_datum_tag ~arity:1
                                  ~reject (fun od_fields ->
                                    proj_field b ~fields:od_fields
                                      ~index:
                                        P3.OutputDatum.datum_value_idx
                                      k)))))))))

(** Capability 8: project output [output]'s inline datum fields from a
    raw ScriptContext: [k datum_fields]. The datum Data must be [Constr
    tag] with exactly [arity] fields (the declared record ABI, like
    the spending datum cast — a misshapen datum runs [reject_shape]).
    The walk above mirrors the older route's output-datum residual. *)
let with_output_datum_fields b ~ctx_var ~output ~tag ~arity ~reject_missing
    ~reject_shape (k : string -> C.term) : C.term =
  with_output_datum_data b ~ctx_var ~output ~reject_missing (fun datum_d ->
      expect_constr_exact b ~d:datum_d ~tag ~arity ~reject:reject_shape k)

(** Capability 8 Tag twin (lane 88 r10): read output [output]'s inline
    datum Constr tag as an integer: [k tag]. The tag is never pinned
    (the older route's Tag read accepts any constructor tag — the tag
    IS the value); the field list must hold exactly [arity] fields
    (the bound record's arity, like the field reads — a misshapen
    datum runs [reject_shape]). A Tag-only read binds the empty record,
    so [arity] is 0, exactly the older route's arity-zero Tag gate. *)
let with_output_datum_tag b ~ctx_var ~output ~arity ~reject_missing
    ~reject_shape (k : string -> C.term) : C.term =
  with_output_datum_data b ~ctx_var ~output ~reject_missing (fun datum_d ->
      un_constr b ~scrut:datum_d (fun tag fields ->
          check_list_len b ~xs:fields ~n:arity ~reject:reject_shape
            (fun () -> k tag)))

(** ScriptContext shape: [Constr tag] with the transaction value at
    [tx_idx] and the script-info value at [si_idx]: [k txinfo_d
    scriptinfo_d]. Every other field is accepted as any Data. All
    three numbers resolve from the unit ([Ep_schema]). *)
let with_scriptcontext b ~ctx ~tag ~tx_idx ~si_idx ~reject
    (k : string -> string -> C.term) : C.term =
  (* Lane 57: txinfo-arity off drops the envelope proof the same way
     ledger-context off does. *)
  if
    (not (class_on b Cabol_common.Check_policy.Ledger_context))
    || not (class_on b Cabol_common.Check_policy.Txinfo_arity)
  then
    un_constr b ~scrut:ctx (fun _tag fields ->
        proj_field b ~fields ~index:tx_idx (fun txinfo ->
            proj_field b ~fields ~index:si_idx (fun scriptinfo ->
                k txinfo scriptinfo)))
  else
  expect_constr_exact_tails b ~d:ctx ~tag ~arity:3 ~reject
    (fun fields tails ->
      proj_field_from b ~fields ~tails ~index:tx_idx (fun txinfo ->
          proj_field_from b ~fields ~tails ~index:si_idx (fun scriptinfo ->
              k txinfo scriptinfo)))

(** Transaction shape: [Constr tag] with [arity] fields: [k fields].
    [tails] names proven-tail holders [(index, name)] for readers
    outside the proof scope (see [bind_tail_aliases]); empty by
    default, which keeps the previous term bit-identical. *)
let with_txinfo b ?(tails = []) ~txinfo_d ~tag ~arity ~reject
    (k : string -> C.term) : C.term =
  (* Lane 57: txinfo-arity off drops the envelope proof the same way
     ledger-context off does. *)
  if
    (not (class_on b Cabol_common.Check_policy.Ledger_context))
    || not (class_on b Cabol_common.Check_policy.Txinfo_arity)
  then un_constr b ~scrut:txinfo_d (fun _tag fields -> k fields)
  else
    expect_constr_exact_tails b ~d:txinfo_d ~tag ~arity ~reject
      (fun fields proven ->
        bind_tail_aliases b ~tails:proven ~wants:tails (fun () -> k fields))

(** ScriptInfo purpose shape: [Constr tag] with [arity] fields.
    The [tails] variant also delivers the length-proven intermediate
    tails (empty where no length is proven); reusing them through
    [proj_field_from] drops no check. *)
let with_scriptinfo_tails b ~scriptinfo_d ~tag ~arity ~reject
    (k : string -> string list -> C.term) : C.term =
  let ledger = class_on b Cabol_common.Check_policy.Ledger_context in
  (* Lane 57: purpose-tag off behaves like purpose off for the tag; the
     arity and kind legs still follow their own families. *)
  let purpose =
    class_on b Cabol_common.Check_policy.Purpose
    && class_on b Cabol_common.Check_policy.Purpose_tag
  in
  (* Lane 57: scriptinfo-payload off drops the arity legs; the tag leg
     still follows purpose. *)
  let si_payload =
    class_on b Cabol_common.Check_policy.Scriptinfo_payload
  in
  if ledger && purpose && si_payload then
    expect_constr_exact_tails b ~d:scriptinfo_d ~tag ~arity ~reject k
  else if (not ledger) && (not purpose) then
    un_constr b ~scrut:scriptinfo_d (fun _tag fields -> k fields [])
  else if ledger && (not purpose) && (not si_payload) then
    (* Neither tag nor arity: probe the kind, unwrap, project raw. This
       needs two classes off, so no single-class measurement lands here;
       it keeps the function total. *)
    expect_data_tag ~unwraps:true b ~d:scriptinfo_d ~want:0 ~reject (fun pair ->
        un_constr_pair b ~pair (fun _tag fields -> k fields []))
  else if (not ledger) || (not si_payload) then
    (* Ledger-context off, purpose on: the purpose tag test stays; the
       kind and arity shape checks go. Scriptinfo-payload off with
       ledger and purpose on drops the same legs. *)
    un_constr b ~scrut:scriptinfo_d (fun tag_var fields ->
        let eq_k = fresh b "sit" in
        let ok = fresh b "siok" in
        C.TLetCont
          ( eq_k,
            [ ok ],
            C.TIf (v b ok, k fields [], reject),
            C.TPrimApp (C.PEq, [ v b tag_var; i b tag ], eq_k) ))
  else
    expect_data_tag ~unwraps:true b ~d:scriptinfo_d ~want:0 ~reject (fun pair ->
        un_constr_pair b ~pair (fun _tag fields ->
            check_list_len_tails b ~xs:fields ~n:arity ~reject (fun tails ->
                k fields tails)))

let with_scriptinfo b ~scriptinfo_d ~tag ~arity ~reject
    (k : string -> C.term) : C.term =
  with_scriptinfo_tails b ~scriptinfo_d ~tag ~arity ~reject
    (fun fields _ -> k fields)

(** A record of scalar fields: [Constr tag] with one field per kind,
    each validated ([K_data] needs no check). Bindings ignored. *)
let expect_record b ~d ~tag ~(kinds : Ep_schema.scalar_kind list) ~reject
    (body : unit -> C.term) : C.term =
  expect_constr_exact_tails b ~d ~tag ~arity:(List.length kinds) ~reject
    (fun fields tails ->
      let rec check index = function
        | [] -> body ()
        | kind :: rest ->
            proj_field_from b ~fields ~tails ~index (fun field_d ->
                match kind with
                | Ep_schema.K_bytes ->
                    expect_bytes b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_int ->
                    expect_int b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_bytes28 ->
                    expect_bytes28 b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_data -> check (index + 1) rest)
      in
      check 0 kinds)

(** Lane 48r2 S1/S3: shared-table payload shapes for the ScriptInfo
    gate. Facts come from [Cabol_common.Purpose_payload]. The kind tests
    below guard their unwrap builtin, so they drop with fault-guards off
    (a fault is lawful there); tag and arity still reject. The caller
    ([Ep_lower]) guards the ledger-context-off case. *)

module PP = Cabol_common.Purpose_payload

let scalar_of_pp_kind : PP.kind -> Ep_schema.scalar_kind = function
  | PP.Data_bytes -> Ep_schema.K_bytes
  | PP.Data_int -> Ep_schema.K_int
  | PP.Data_constr | PP.Data_map | PP.Data_list -> Ep_schema.K_data

(** Require [Constr tag] with exactly [arity] fields for one of [tags]:
    [k fields]. Policy treatment mirrors [expect_constr_exact]. *)
let expect_tags_exact b ~d ~tags ~arity ~reject
    (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
      un_constr_pair b ~pair (fun tag_var fields ->
          let rec check = function
            | [] -> reject
            | tag :: rest ->
                let eq_k = fresh b "xte" in
                let ok = fresh b "xtok" in
                C.TLetCont (eq_k, [ ok ],
                  C.TIf
                    ( v b ok,
                      check_list_len b ~xs:fields ~n:arity ~reject
                        (fun () -> k fields),
                      (match rest with [] -> reject | _ -> check rest)),
                  C.TPrimApp (C.PEq, [ v b tag_var; i b tag ], eq_k))
          in
          check tags))

(** A record of scalar fields under one of [tags]. *)
let expect_record_tags b ~d ~tags ~(kinds : Ep_schema.scalar_kind list)
    ~reject (body : unit -> C.term) : C.term =
  expect_tags_exact b ~d ~tags ~arity:(List.length kinds) ~reject
    (fun fields ->
      let rec check index = function
        | [] -> body ()
        | kind :: rest ->
            proj_field b ~fields ~index (fun field_d ->
                match kind with
                | Ep_schema.K_bytes ->
                    expect_bytes b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_int ->
                    expect_int b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_bytes28 ->
                    expect_bytes28 b ~d:field_d ~reject (fun _ ->
                        check (index + 1) rest)
                | Ep_schema.K_data -> check (index + 1) rest)
      in
      check 0 kinds)

(** Require [Constr tag] with [tag < bound] (envelope, no arity walk):
    anything else runs [reject]. The constructor pair is already proven
    (and unwrapped) by the caller. *)
let expect_constr_bound b ~pair ~bound ~reject (k : unit -> C.term) : C.term =
  un_constr_pair b ~pair (fun tag_var _fields ->
      let lt_k = fresh b "xbl" in
      let ok = fresh b "xbok" in
      C.TLetCont (lt_k, [ ok ],
        C.TIf (v b ok, k (), reject),
        C.TPrimApp (C.PLt, [ v b tag_var; i b bound ], lt_k)))

(** Require a Maybe datum: Nothing ([nothing_tag], no fields) or Just
    ([just_tag], exactly one field). *)
let expect_maybe_datum b ~d ~just_tag ~nothing_tag ~reject
    (k : unit -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
      un_constr_pair b ~pair (fun tag_var fields ->
          let eq0_k = fresh b "mje" in
          let is_just = fresh b "mjv" in
          let eq1_k = fresh b "mne" in
          let is_nothing = fresh b "mnv" in
          C.TLetCont (eq0_k, [ is_just ],
            C.TIf (v b is_just,
              check_list_len b ~xs:fields ~n:1 ~reject (fun () -> k ()),
              C.TLetCont (eq1_k, [ is_nothing ],
                C.TIf (v b is_nothing,
                  check_list_len b ~xs:fields ~n:0 ~reject (fun () -> k ()),
                  reject),
                C.TPrimApp (C.PEq, [ v b tag_var; i b nothing_tag ], eq1_k))),
            C.TPrimApp (C.PEq, [ v b tag_var; i b just_tag ], eq0_k))))

(** Require one shared-table payload shape. *)
let rec expect_pp_nested b ~d ~(nested : PP.nested) ~reject
    (k : unit -> C.term) : C.term =
  match nested with
  | PP.Txoutref ->
      (* Lane 57: txoutref-walk off drops just the nested TxOutRef
         walk; the shape is a pure check, so skipping runs [k]. *)
      if not (class_on b Cabol_common.Check_policy.Txoutref_walk) then k ()
      else
        expect_record b ~d ~tag:PP.txoutref_tag
          ~kinds:(List.map scalar_of_pp_kind PP.txoutref_field_kinds)
          ~reject (fun () -> k ())
  | PP.Credential ->
      (* Arity follows the kinds list (one hash); it equals
         [PP.credential_arity]. *)
      expect_record_tags b ~d ~tags:PP.credential_tags
        ~kinds:[ scalar_of_pp_kind PP.credential_field_kind ]
        ~reject (fun () -> k ())
  | PP.Maybe_datum ->
      expect_maybe_datum b ~d ~just_tag:PP.maybe_just_tag
        ~nothing_tag:PP.maybe_nothing_tag ~reject k
  | PP.Txcert ->
      expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
          expect_constr_bound b ~pair ~bound:PP.txcert_tag_bound ~reject k)
  | PP.Voter ->
      expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
          expect_constr_bound b ~pair ~bound:PP.voter_tag_bound ~reject k)
  | PP.Gov_action ->
      expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
          expect_constr_bound b ~pair ~bound:PP.gov_action_tag_bound ~reject k)
  | PP.Proposal_procedure ->
      expect_data_tag ~unwraps:true b ~d ~want:0 ~reject (fun pair ->
          un_constr_pair b ~pair (fun tag_var fields ->
              if_tag_is b ~tag:tag_var ~want:PP.proposal_procedure_tag
                ~then_:
                  (check_list_len_tails b ~xs:fields
                     ~n:PP.proposal_procedure_arity ~reject
                     (fun tails ->
                       proj_field_from b ~fields ~tails ~index:0
                         (fun deposit_d ->
                           expect_int b ~d:deposit_d ~reject (fun _ ->
                               proj_field_from b ~fields ~tails ~index:1
                                 (fun return_d ->
                                   expect_pp_nested b ~d:return_d
                                     ~nested:PP.Credential ~reject
                                     (fun () ->
                                       proj_field_from b ~fields ~tails
                                         ~index:2 (fun action_d ->
                                         expect_pp_nested b ~d:action_d
                                           ~nested:PP.Gov_action ~reject
                                           k)))))))
                ~else_:reject))

(** Datum envelope: the present tag (one field) runs [k payload]; the
   absent tag (no fields) runs [reject_nothing]; anything else runs
    [reject_malformed]. *)
let with_datum_envelope b ~maybe_d ~nothing_tag ~just_tag ~reject_nothing
    ~reject_malformed (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d:maybe_d ~want:0 ~reject:reject_malformed
    (fun pair ->
      un_constr_pair b ~pair (fun tag_var fields ->
          let eq0_k = fresh b "mje" in
          let is_just = fresh b "mjv" in
          let eq1_k = fresh b "mne" in
          let is_nothing = fresh b "mnv" in
          C.TLetCont
            ( eq0_k,
              [ is_just ],
              C.TIf
                ( v b is_just,
                  check_list_len b ~xs:fields ~n:1 ~reject:reject_malformed
                    (fun () -> proj_field b ~fields ~index:0 k),
                  C.TLetCont
                    ( eq1_k,
                      [ is_nothing ],
                      C.TIf
                        ( v b is_nothing,
                          check_list_len b ~xs:fields ~n:0
                            ~reject:reject_malformed (fun () ->
                              reject_nothing),
                          reject_malformed ),
                      C.TPrimApp
                        (C.PEq, [ v b tag_var; i b nothing_tag ], eq1_k) ) ),
              C.TPrimApp (C.PEq, [ v b tag_var; i b just_tag ], eq0_k) )))

(** Datum record = Constr [tag] with [arity] fields: [k fields]. The
    caller projects the checker-resolved field indices and decodes each
    at its scalar type. The [tails] variant also delivers the
    length-proven intermediate tails for [proj_field_from]. *)
let with_datum_record_tails b ~datum_d ~tag ~arity ~reject
    (k : string -> string list -> C.term) : C.term =
  expect_constr_exact_tails b ~d:datum_d ~tag ~arity ~reject k

let with_datum_record b ~datum_d ~tag ~arity ~reject
    (k : string -> C.term) : C.term =
  with_datum_record_tails b ~datum_d ~tag ~arity ~reject
    (fun fields _ -> k fields)

(** Signatory membership with full validation: every element must be a
    28-byte hash — including elements after a match — and [key] must
    occur. No hidden cap: the walk recurses to the list end. *)
let signatories_member b ~sigs_list ~key ~reject_malformed ~reject_absent
    (success : C.term) : C.term =
  let xs = fresh b "sgxs" in
  let found = fresh b "sgfd" in
  let body ~self =
    let nk = fresh b "sgn" in
    let is_nil = fresh b "sgnv" in
    let hk = fresh b "sgh" in
    let head = fresh b "sghv" in
    let tk = fresh b "sgt" in
    let tail = fresh b "sgtv" in
    C.TLetCont
      ( nk,
        [ is_nil ],
        C.TIf
          ( v b is_nil,
            C.TIf (v b found, success, reject_absent),
            C.TLetCont
              ( hk,
                [ head ],
                C.TLetCont
                  ( tk,
                    [ tail ],
                    (if class_on b Cabol_common.Check_policy.Ledger_context then
                       expect_bytes28 b ~d:head ~reject:reject_malformed
                     else un_bytes b ~d:head)
                      (fun head_bs ->
                        equals_bytes b ~left:head_bs ~right:key
                          (fun equal ->
                            (* Lane 88 r9: found' = found || equal in one
                               test. Case split on (found, equal): (T,T)
                               and (F,T) recurse true; (T,F) recurses the
                               true [found]; (F,F) recurses false. The old
                               outer [if found] shortcut saved nothing (the
                               head projection and validation above already
                               ran) and cost an extra branch plus a third
                               self-call. Validation still runs on every
                               element, including after a match. *)
                            C.TIf
                              ( v b equal,
                                C.TApp
                                  ( C.TVar self,
                                    [ v b tail; bool b true ] ),
                                C.TApp
                                  ( C.TVar self,
                                    [ v b tail; v b found ] ) ))),
                    C.TPrimApp (C.PTailList, [ v b xs ], tk) ),
                C.TPrimApp (C.PHeadList, [ v b xs ], hk) ) ),
        C.TPrimApp (C.PNullList, [ v b xs ], nk) )
  in
  (* Seed [found=false]: [fix_term] applies variables, so bind the
     seed with [TLet] first. *)
  let seed = fresh b "sgseed" in
  C.TLet
    ( seed,
      bool b false,
      fix_term b ~params:[ xs; found ] ~args:[ sigs_list; seed ] ~body )

(* Effective finite lower bound of a validity range: closed [t] yields
   [t], open [t] yields [t+1]; a finite bound runs [k eff]. An infinite
   (NegInf) lower bound is a valid ledger shape with no lower endpoint,
   not a malformed range: it runs [infinite], the leg-false continuation
   (the comparison against it is simply false). A degenerate PosInf
   lower bound and unknown tags stay [reject_malformed]. The
   extended/closure decodes follow in the same [let]/[and] chain. *)
(** Ledger shape of the validity range is off. A finite lower point still
    yields an integer. Closure tag 0 is open ([t + 1]); every other tag,
    including a closure [Constr 2 []], is closed ([t]) and is not rejected. *)
(* Lane 88 r33 (A): split an absent lower bound from a malformed one.
   Ledger NegInf (tag 0) means "no lower endpoint": run [infinite].
   Ledger PosInf as a lower bound is degenerate, and any other tag is
   unknown: both stay [reject_malformed]. *)
let neg_inf_tag = Cabol_common.Plutus_v3.Interval.Extended.neg_inf_tag

let if_neg_inf_else_reject b ~ext_tag ~infinite ~reject_malformed : C.term =
  let ni_k = fresh b "vni" in
  let is_neg = fresh b "vnv" in
  C.TLetCont
    ( ni_k,
      [ is_neg ],
      C.TIf (v b is_neg, infinite, reject_malformed),
      C.TPrimApp (C.PEq, [ v b ext_tag; i b neg_inf_tag ], ni_k) )

let project_effective_unchecked b ~range_d ~finite_tag ~reject_malformed
    ~infinite (k : string -> C.term) : C.term =
  un_constr b ~scrut:range_d (fun _tag range_fields ->
      proj_field b ~fields:range_fields ~index:0 (fun lower_d ->
          un_constr b ~scrut:lower_d (fun _tag lb_fields ->
              proj_field b ~fields:lb_fields ~index:0 (fun ext_d ->
                  proj_field b ~fields:lb_fields ~index:1 (fun clos_d ->
                      un_constr b ~scrut:ext_d (fun ext_tag ext_fields ->
                          if_tag_is b ~tag:ext_tag ~want:finite_tag
                            ~then_:
                              (proj_field b ~fields:ext_fields ~index:0
                                 (fun t_d ->
                                   un_int b ~d:t_d (fun t ->
                                       un_constr b ~scrut:clos_d
                                         (fun clos_tag _clos_fields ->
                                           if_tag_is b ~tag:clos_tag ~want:0
                                             ~then_:
                                               (let one = fresh b "vo" in
                                                C.TLet
                                                  ( one,
                                                    i b 1,
                                                    prim_add b ~left:t
                                                      ~right:one k ))
                                             ~else_:(k t)))))
                            ~else_:
                              (if_neg_inf_else_reject b ~ext_tag
                                 ~infinite ~reject_malformed)))))))

let rec with_effective_lower b ~range_d ~range_tag ~bound_tag ~finite_tag
    ~closed_tag ~reject_malformed ~infinite (k : string -> C.term) : C.term =
  (* Lane 57: txinfo-arity off drops the range/bound envelope proof the
     same way ledger-context off does. *)
  if
    (not (class_on b Cabol_common.Check_policy.Ledger_context))
    || not (class_on b Cabol_common.Check_policy.Txinfo_arity)
  then
    project_effective_unchecked b ~range_d ~finite_tag ~reject_malformed
      ~infinite k
  else
  expect_constr_exact b ~d:range_d ~tag:range_tag ~arity:2
    ~reject:reject_malformed (fun range_fields ->
      proj_field b ~fields:range_fields ~index:0 (fun lower_d ->
          expect_constr_exact_tails b ~d:lower_d ~tag:bound_tag ~arity:2
            ~reject:reject_malformed (fun lb_fields lb_tails ->
              proj_field_from b ~fields:lb_fields ~tails:lb_tails ~index:0
                (fun ext_d ->
                  proj_field_from b ~fields:lb_fields ~tails:lb_tails
                    ~index:1 (fun clos_d ->
                      with_finite_lower b ~ext_d ~clos_d ~finite_tag
                        ~closed_tag ~reject_malformed ~infinite k)))))

and with_finite_lower b ~ext_d ~clos_d ~finite_tag ~closed_tag
    ~reject_malformed ~infinite (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d:ext_d ~want:0 ~reject:reject_malformed
    (fun pair ->
      un_constr_pair b ~pair (fun ext_tag ext_fields ->
          let fin_k = fresh b "vfe" in
          let is_finite = fresh b "vfv" in
          C.TLetCont
            ( fin_k,
              [ is_finite ],
              C.TIf
                ( v b is_finite,
                  check_list_len b ~xs:ext_fields ~n:1
                    ~reject:reject_malformed (fun () ->
                      proj_field b ~fields:ext_fields ~index:0 (fun t_d ->
                          expect_int b ~d:t_d ~reject:reject_malformed
                            (fun t ->
                              with_closure b ~clos_d ~t ~closed_tag
                                ~reject_malformed k))),
                  (* Lane 88 r33 (A): an absent (NegInf) lower bound is
                     leg-false, not malformed; a degenerate PosInf lower
                     bound and unknown points still reject. *)
                  if_neg_inf_else_reject b ~ext_tag ~infinite
                    ~reject_malformed ),
              C.TPrimApp
                (C.PEq, [ v b ext_tag; i b finite_tag ], fin_k) )))

and with_closure b ~clos_d ~t ~closed_tag ~reject_malformed
    (k : string -> C.term) : C.term =
  expect_data_tag ~unwraps:true b ~d:clos_d ~want:0 ~reject:reject_malformed
    (fun pair ->
      un_constr_pair b ~pair (fun clos_tag clos_fields ->
          check_list_len b ~xs:clos_fields ~n:0 ~reject:reject_malformed
            (fun () ->
              (* Closure is a Bool with no fields. Constr 0 [] is open
                 (effective [t + 1]); Constr 1 [] is closed (effective
                 [t]). One comparison on the tag [un_constr] already
                 produced admits those two; any other tag is the
                 explicit reject. Ledger tags are non-negative, so
                 [tag < 2] is exactly {0, 1}. *)
              let one = fresh b "vo" in
              C.TLet
                ( one,
                  i b 1,
                  (let rng_k = fresh b "vrn" in
                   let in_range = fresh b "vrg" in
                   let cl_k = fresh b "vce" in
                   let closed = fresh b "vcv" in
                   let closed_or_open =
                     C.TLetCont
                       ( cl_k,
                         [ closed ],
                         C.TIf
                           ( v b closed,
                             k t,
                             prim_add b ~left:t ~right:one k ),
                         C.TPrimApp
                           (C.PEq, [ v b clos_tag; i b closed_tag ], cl_k) )
                   in
                   C.TLetCont
                     ( rng_k,
                       [ in_range ],
                       C.TIf (v b in_range, closed_or_open, reject_malformed),
                       C.TPrimApp (C.PLt, [ v b clos_tag; i b 2 ], rng_k) )) ))))
