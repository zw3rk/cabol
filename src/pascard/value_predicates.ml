(* VP lane (gap-closure 2026-10-03) — pascard value/token predicate lowering.

   Lowers the five sanctioned value predicates ([OutputPaysAssetAtLeast],
   [AssetPaidToAtLeast], [OutputPaysLovelaceAtLeast], [MintsAssetAtLeast],
   [SpendsAssetAtLeast]) from the typed P5 program straight to CPS terms,
   composing the residual with [Cps_builder] exactly the way the backend's
   [Residual_sc_fragment] walks do. This lane lives in pascard because the
   backend fragment module is closed (no raw-term constructor is exposed)
   and [src/backend] is outside the lane's ACL. The walks mirror the
   backend's documented Plutus V3 ledger shapes:

   - ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] (3 fields);
   - TxInfo = Constr 0 [16 fields]; inputs = field 0, outputs = field 2,
     mint = field 4 ([Cabol_common.Plutus_v3.TxInfo]);
   - TxInInfo = Constr 0 [TxOutRef, TxOut];
   - TxOut = Constr 0 [Address, Value, OutputDatum, Maybe ScriptRef];
   - Address = Constr 0 [Credential, Maybe StakingCredential];
   - Credential = Constr 0 [PubKeyHash] | Constr 1 [ScriptHash];
   - Value = Map CurrencySymbol (Map TokenName Integer); Ada is the
     ("", "") entry.

   Malformed shapes fail closed: a non-Constr TxOut/Address/TxInInfo, a
   non-Map Value, a non-bytes symbol/token key, or a non-integer quantity
   errors the UPLC builtin at run time; a WRONG constructor tag (TxOut,
   Address, TxInInfo not Constr 0; Credential tag outside 0/1; ScriptInfo
   not Spending; datum Maybe not Just) is an ordinary reject — the same
   tag-equality-before-projection law the backend walks apply. Absent
   assets count as quantity 0. Duplicate matching entries reject at both
   map levels — a second matching token name within one token map, and a
   second symbol entry identical to the queried symbol (the backend mint
   walk's law: a second entry for the queried policy is a malformed Value,
   rejected rather than merged). Sums dedup byte-identical entries via
   [PEqualsData] (the backend's documented Set semantics for paid
   outputs), so two serialized-identical outputs cannot double-count. *)

module S = Surface_ast
module P = Pascore
module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3

open Cabol_backend

let ( let* ) = Result.bind

let language_id = "pascard"
let language_version = "2"

(* PASC-P5-E025: value-route placement/composition refusals. Case and
   function bodies, and mixing with legacy fragment legs, are not wired on
   this lane; every refusal is fail-closed and located. *)
let placement_code = "PASC-P5-E025"

type builder = {
  sp : Cps_builder.span;
  counter : int ref;
}

let make_builder ~filename : builder =
  { sp = Cps_builder.synthetic_span ~filename (); counter = ref 0 }

let fresh b stem =
  incr b.counter;
  Printf.sprintf "%s_%d" stem !(b.counter)

let v b name = Cps_builder.var b.sp name
let i b n = Cps_builder.int b.sp n
let z b value = Cps_builder.integer b.sp value
let bool b value = Cps_builder.bool b.sp value
let unit_t b = Cps_builder.unit b.sp
let byts b (s : string) =
  Cps_builder.value b.sp (C.VByteString (Bytes.of_string s))
let reject_t b message = Cps_builder.error b.sp message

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

(** The shared Value lookup: unique quantity of ([cs_term], [tn_term]) in
    the chain-shaped [Map CurrencySymbol (Map TokenName Integer)] bound to
    [value]. Absent → 0; a duplicate matching token name within one token
    map, and a second symbol entry identical to the queried symbol, run
    [reject] — the backend mint-walk law: a second entry for the queried
    policy is a malformed Value, rejected rather than merged
    ([Residual_sc_fragment.mli]'s documented walk). Non-bytes keys /
    non-integer quantities error the builtin (fail closed). *)
let value_qty b ~value ~cs_term_term ~tn_term_term ~reject
    (k : string -> C.term) : C.term =
  let done_k = fresh b "vqk" in
  let qty = fresh b "vq" in
  (* Outer loop over the symbol map: state (xs, cs_seen, found, matched).
     [cs_seen] is the backend's [found] law at the symbol level: after a
     cs match the walk CONTINUES (the inner loop resumes it on the symbol
     tail), so a second cs-identical entry is examined and rejects instead
     of the first match standing. *)
  let outer_params =
    [ fresh b "vxs"; fresh b "vcs"; fresh b "vfd"; fresh b "vmd" ]
  in
  let build_outer ~self =
    let xs = List.nth outer_params 0 in
    let cs_seen = List.nth outer_params 1 in
    let found = List.nth outer_params 2 in
    let matched = List.nth outer_params 3 in
    let null_k = fresh b "oul" in
    let is_nil = fresh b "oun" in
    let head_k = fresh b "ouh" in
    let entry = fresh b "oue" in
    let tail_k = fresh b "outl" in
    let rest = fresh b "our" in
    let fst_k = fresh b "ouf" in
    let cs_d = fresh b "ouc" in
    let snd_k = fresh b "ous" in
    let inner_d = fresh b "oum" in
    let eq_k = fresh b "oue2" in
    let eq = fresh b "oueq" in
    let um_k = fresh b "ouu" in
    let inner_map = fresh b "ounm" in
    let self_call rest' cs' fd' md' =
      C.TApp (C.TVar self, [ v b rest'; cs'; fd'; md' ])
    in
    (* Inner loop over one symbol's token map: state (ys, found, matched).
       A second matching token name rejects (duplicate within this map);
       at the map's end the walk resumes the OUTER loop on the symbol tail
       with cs_seen = true, so a second cs-identical entry is examined. *)
    let inner_params = [ fresh b "vys"; fresh b "vfd"; fresh b "vmd" ] in
    let build_inner ~iself =
      let ys = List.nth inner_params 0 in
      let ifound = List.nth inner_params 1 in
      let imatched = List.nth inner_params 2 in
      let inull_k = fresh b "inl" in
      let inil = fresh b "inn" in
      let ihead_k = fresh b "inh" in
      let pair = fresh b "inp" in
      let itail_k = fresh b "intl" in
      let irest = fresh b "inr" in
      let ifst_k = fresh b "inf" in
      let tn_d = fresh b "int" in
      let isnd_k = fresh b "ins" in
      let q_d = fresh b "inq" in
      let ieq_k = fresh b "ine" in
      let ieq = fresh b "ineq" in
      let inner_call irest' fd' md' =
        C.TApp (C.TVar iself, [ v b irest'; fd'; md' ])
      in
      let head_case =
        C.TLetCont
          ( ihead_k,
            [ pair ],
            C.TLetCont
              ( itail_k,
                [ irest ],
                C.TLetCont
                  ( ifst_k,
                    [ tn_d ],
                    C.TLetCont
                      ( isnd_k,
                        [ q_d ],
                        un_bytes b ~d:tn_d (fun tn_b ->
                          un_int b ~d:q_d (fun q_v ->
                            C.TLetCont
                              ( ieq_k,
                                [ ieq ],
                                C.TIf (v b ieq,
                                  C.TIf (v b ifound, reject,
                                    inner_call irest (bool b true) (v b q_v)),
                                  inner_call irest (v b ifound) (v b imatched)),
                                C.TPrimApp (C.PEqualsByteString,
                                            [ v b tn_b; tn_term_term ], ieq_k)
                              ))),
                        C.TPrimApp (C.PSndPair, [ v b pair ], isnd_k) ),
                    C.TPrimApp (C.PFstPair, [ v b pair ], ifst_k) ),
                C.TPrimApp (C.PTailList, [ v b ys ], itail_k) ),
            C.TPrimApp (C.PHeadList, [ v b ys ], ihead_k) )
      in
      C.TLetCont
        ( inull_k,
          [ inil ],
          C.TIf (v b inil,
            (* Token map exhausted: resume the outer walk on the symbol
               tail; this symbol has been seen. *)
            self_call rest (bool b true) (v b ifound) (v b imatched),
            head_case),
          C.TPrimApp (C.PNullList, [ v b ys ], inull_k) )
    in
    let inner_fix =
      let iself = fresh b "iself" in
      let rec lambda_of = function
        | [] -> build_inner ~iself
        | x :: xs ->
            C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar x; lambda_of xs ])
      in
      C.TApp
        ( C.TValue (C.VBuiltin "fix"),
          [ C.TApp
              ( C.TValue (C.VBuiltin "lambda"),
                [ C.TVar iself; lambda_of inner_params ] )
          ] )
    in
    let inner_loop = fresh b "vilo" in
    let enter_inner =
      C.TLetCont
        ( um_k,
          [ inner_map ],
          C.TLet
            ( inner_loop,
              inner_fix,
              C.TApp (C.TVar inner_loop,
                      [ v b inner_map; v b found; v b matched ]) ),
          C.TPrimApp (C.PUnMapData, [ v b inner_d ], um_k) )
    in
    let head_case =
      C.TLetCont
        ( head_k,
          [ entry ],
          C.TLetCont
            ( tail_k,
              [ rest ],
              C.TLetCont
                ( fst_k,
                  [ cs_d ],
                  C.TLetCont
                    ( snd_k,
                      [ inner_d ],
                      un_bytes b ~d:cs_d (fun cs_b ->
                        C.TLetCont
                          ( eq_k,
                            [ eq ],
                            C.TIf (v b eq,
                              C.TIf (v b cs_seen, reject, enter_inner),
                              self_call rest (v b cs_seen) (v b found)
                                (v b matched)),
                            C.TPrimApp
                              ( C.PEqualsByteString,
                                [ v b cs_b; cs_term_term ],
                                eq_k ))),
                      C.TPrimApp (C.PSndPair, [ v b entry ], snd_k) ),
                  C.TPrimApp (C.PFstPair, [ v b entry ], fst_k) ),
              C.TPrimApp (C.PTailList, [ v b xs ], tail_k) ),
          C.TPrimApp (C.PHeadList, [ v b xs ], head_k) )
    in
    C.TLetCont
      ( null_k,
        [ is_nil ],
        C.TIf (v b is_nil,
          C.TIf (v b found,
            C.TContApp (done_k, [ v b matched ]),
            C.TContApp (done_k, [ i b 0 ])),
          head_case),
        C.TPrimApp (C.PNullList, [ v b xs ], null_k) )
  in
  let outer_self = fresh b "oself" in
  let rec outer_lambda_of = function
    | [] -> build_outer ~self:outer_self
    | x :: xs ->
        C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar x; outer_lambda_of xs ])
  in
  let outer_loop_name = fresh b "oloop" in
  (* The Value itself is Data: unwrap the top-level map before looping
     (the same PUnMapData entry the backend's mint walk uses). *)
  let umap_k = fresh b "vqu" in
  let map_list = fresh b "vqm" in
  C.TLetCont (done_k, [ qty ], k qty,
    C.TLetCont
      ( umap_k,
        [ map_list ],
        C.TLet
          ( outer_loop_name,
            C.TApp
              ( C.TValue (C.VBuiltin "fix"),
                [ C.TApp
                    ( C.TValue (C.VBuiltin "lambda"),
                      [ C.TVar outer_self; outer_lambda_of outer_params ] )
                ] ),
            C.TApp
              ( C.TVar outer_loop_name,
                [ v b map_list; bool b false; bool b false; i b 0 ] ) ),
        C.TPrimApp (C.PUnMapData, [ v b value ], umap_k) ))

(* ------------------------------------------------------------------ *)
(* Operand terms                                                       *)
(* ------------------------------------------------------------------ *)

(* V-P x R-P integration (2026-10-03): R-P added the typed Constr redeemer
   reads to [P.bytes_operand] / [P.int_operand]. The value predicates route
   has no mixed lowering for them — the lanes' composition posture is that a
   value predicate consuming a redeemer operand is not yet supported and
   refuses (R-P's PASC-P5-E022 "unsupported teaching lowering" posture;
   substrate composition is W2's S-C lane). The message travels each site's
   existing diagnostic channel: the builders' Error string, wrapped located
   by [operand_bytes], and the check-time
   [check_datum_operands] list. *)
let unsupported_redeemer ~(field : int option) : string =
  match field with
  | Some index ->
      Printf.sprintf
        "redeemer field %d is unsupported in this position: value predicates \
         cannot consume redeemer operands (unsupported teaching lowering)"
        index
  | None ->
      "the redeemer tag is unsupported in this position: value predicates \
       cannot consume redeemer operands (unsupported teaching lowering)"

(* D-P (2026-10-03): typed output-datum reads. The value-predicate route
   refuses them the way it refuses redeemer operands — the output-datum
   route owns them (defense-in-depth: the scans route such programs before
   this lowering ever runs). *)
let unsupported_output_datum ~what : string =
  Printf.sprintf
    "the output-datum %s is unsupported in this position: value predicates \
     cannot consume output-datum operands (unsupported teaching lowering)"
    what

type bytes_term = B_lit of string | B_var of string

(* I-P x V-P composition (2026-10-03): the own-credential operand resolves
   to the prologue-decoded binder ([operands.own]); a value predicate
   consuming it without the prologue is a scan/builder disagreement, not a
   user error — refused fail-closed like the redeemer reads above. *)
let unsupported_own_hash : string =
  "the own-credential operand has no decoded binder (internal: the \
   own-hash scan and the leg builder disagree)"

(* XR lane (gap-closure 2026-10-03): the rewarding boundary's stake
   credential read lowers on its own route ([Reward_cred]); it never
   reaches a value-predicate leg — the route scans keep the families
   apart, so this arm is the defensive refusal, wrapped located by
   [operand_bytes] if a scan/builder disagreement ever produces it. *)
let unsupported_reward_cred : string =
  "the reward-credential read is unsupported in this position: rewarding \
   boundary guards lower on their own route (Reward_cred), not on the \
   value-predicate route"

let bytes_operand_term ~bytes_vars ~own (op : P.bytes_operand) :
    (bytes_term, string) result =
  match op with
  | P.Bytes_lit (value, _) -> Ok (B_lit value)
  | P.Bytes_datum field -> (
      match List.assoc_opt field bytes_vars with
      | Some var -> Ok (B_var var)
      | None -> Error (Printf.sprintf "datum field %S was not decoded" field))
  | P.Bytes_redeemer_field { index; _ } ->
      Error (unsupported_redeemer ~field:(Some index))
  | P.Bytes_own_hash _ -> (
      match own with
      | Some var -> Ok (B_var var)
      | None -> Error unsupported_own_hash)
  | P.Bytes_reward_cred _ -> Error unsupported_reward_cred
  | P.Bytes_output_datum_field { output; field; _ } ->
      Error
        (unsupported_output_datum
           ~what:
             (Printf.sprintf "read of output %d field %d" output field))

let bytes_term_of b = function
  | B_lit value -> byts b value
  | B_var var -> v b var

type int_term = I_lit of Z.t | I_var of string

let int_operand_term ~int_vars (op : P.int_operand) :
    (int_term, string) result =
  match op with
  | P.Int_lit value -> Ok (I_lit value)
  | P.Int_datum field -> (
      match List.assoc_opt field int_vars with
      | Some var -> Ok (I_var var)
      | None -> Error (Printf.sprintf "datum field %S was not decoded" field))
  | P.Int_redeemer_field { index; _ } ->
      Error (unsupported_redeemer ~field:(Some index))
  | P.Int_redeemer_tag _ -> Error (unsupported_redeemer ~field:None)
  (* M-P: arithmetic materializes in CPS (below), never as a pure term —
     the zero-divisor guard is an effect. [check_int_operand] has already
     refused arithmetic in every position this pure lookup serves. *)
  | P.Int_arith { span; _ } ->
      Error
        (Printf.sprintf
           "arithmetic operand at %d:%d has no pure integer term (lowering \
            bug: the CPS path should have taken it)"
           span.S.start_pos.line span.S.start_pos.column)
  | P.Int_output_datum_field { output; field; _ } ->
      Error
        (unsupported_output_datum
           ~what:
             (Printf.sprintf "read of output %d field %d" output field))
  | P.Int_output_datum_tag { output; _ } ->
      Error
        (unsupported_output_datum
           ~what:(Printf.sprintf "tag read of output %d" output))

let int_term_of b = function
  | I_lit value -> z b value
  | I_var var -> v b var

(** [have ≥ bound] on integer terms: [bound ≤ have], then [k ok]. *)
let at_least b ~(bound : int_term) ~have (k : string -> C.term) : C.term =
  let k' = fresh b "ge" in
  let ok = fresh b "geok" in
  C.TLetCont (k', [ ok ], k ok,
    C.TPrimApp (C.PLte, [ int_term_of b bound; v b have ], k'))

(** [have = quantity] on integer terms: [quantity = have], then [k ok].
    R4MV: the exact-quantity read — the equality twin of [at_least]; no
    non-negative guard (a negative quantity is a burn). *)
let int_equal b ~(quantity : int_term) ~have (k : string -> C.term) : C.term =
  let k' = fresh b "eq" in
  let ok = fresh b "eqok" in
  C.TLetCont (k', [ ok ], k ok,
    C.TPrimApp (C.PEq, [ int_term_of b quantity; v b have ], k'))

(** Guard a datum-supplied bound against negatives (a negative live
    minimum rejects, mirroring the backend's bound value-paid walk).
    Applied on every leg: the three sum legs at the threshold, the two
    existence legs hoisted before the walk. Literal bounds are refused
    at check time, never here. *)
let guard_non_negative b ~(bound : int_term) ~reject
    (k : unit -> C.term) : C.term =
  match bound with
  | I_lit _ -> k ()
  | I_var var ->
      let k' = fresh b "nn" in
      let neg = fresh b "nnv" in
      C.TLetCont (k', [ neg ],
        C.TIf (v b neg, reject, k ()),
        C.TPrimApp (C.PLt, [ v b var; i b 0 ], k'))

(* ------------------------------------------------------------------ *)
(* Shape constants and projections                                     *)
(* ------------------------------------------------------------------ *)

(** Project TxInfo (ScriptContext field 0, Constr 0) fields:
    [k ti_fields]. A wrong ScriptContext/TxInfo tag rejects. *)
let txinfo_fields b ~context_var ~reject (k : string -> C.term) : C.term =
  expect_constr b ~scrut:context_var
    ~tag:0 (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
    ~reject
    (fun c_fields ->
      proj_field b ~fields:c_fields ~index:0 (fun ti_d ->
        expect_constr b ~scrut:ti_d ~tag:P3.TxInfo.constr_tag ~reject
          (fun ti_fields -> k ti_fields)))

(** [k outputs_list] — TxInfo field 2. *)
let outputs_list b ~ti_fields (k : string -> C.term) : C.term =
  proj_field b ~fields:ti_fields ~index:P3.TxInfo.outputs (fun outs ->
    un_list_data b ~d:outs k)

(** [k mint_value] — TxInfo field 4. *)
let mint_value b ~ti_fields (k : string -> C.term) : C.term =
  proj_field b ~fields:ti_fields ~index:P3.TxInfo.mint (fun m -> k m)

(** [k inputs_list] — TxInfo field 0. *)
let inputs_list b ~ti_fields (k : string -> C.term) : C.term =
  proj_field b ~fields:ti_fields ~index:P3.TxInfo.inputs (fun ins ->
    un_list_data b ~d:ins k)

(** Decode one TxOut and hand [k party_matched value] to the caller.
    [party_term] filters by credential bytes (PubKey tag 0 or Script tag 1
    — either kind matches by raw bytes, so a party may be a key hash or a
    script hash). Wrong TxOut/Address tags or a Credential tag outside
    0/1 reject. *)
let decode_txout b ~party_term ~reject
    (k : string -> string -> C.term) : string -> C.term =
  fun out ->
    expect_constr b ~scrut:out ~tag:P3.TxOut.constr_tag ~reject
      (fun out_fields ->
        proj_field b ~fields:out_fields ~index:P3.TxOut.address
          (fun addr_d ->
            proj_field b ~fields:out_fields ~index:P3.TxOut.value
              (fun value_d ->
                expect_constr
                  b
                  ~scrut:addr_d
                  ~tag:0
                  (* Address = Constr 0 [Credential, Maybe Staking] *)
                  ~reject
                  (fun addr_fields ->
                    proj_field b ~fields:addr_fields ~index:0
                      (fun cred_d ->
                        un_constr b ~scrut:cred_d (fun ctag cfields ->
                          let cred_k = fresh b "crk" in
                          let cred_b = fresh b "crb" in
                          let kbody =
                            equals_bytes_term b ~left:cred_b
                              ~right_term:(bytes_term_of b party_term)
                              (fun pm -> k pm value_d)
                          in
                          let branch () =
                            proj_field b ~fields:cfields ~index:0
                              (fun cd ->
                                un_bytes b ~d:cd (fun cb ->
                                  C.TContApp (cred_k, [ v b cb ])))
                          in
                          let eq0_k = fresh b "ct0" in
                          let eq0 = fresh b "ct0v" in
                          let eq1_k = fresh b "ct1" in
                          let eq1 = fresh b "ct1v" in
                          (* cred_k binds around the dispatch (its rest),
                             so both tag branches can jump to it. *)
                          C.TLetCont (cred_k, [ cred_b ], kbody,
                            C.TLetCont (eq0_k, [ eq0 ],
                              C.TIf (v b eq0, branch (),
                                C.TLetCont (eq1_k, [ eq1 ],
                                  C.TIf (v b eq1, branch (), reject),
                                  C.TPrimApp (C.PEq,
                                              [ v b ctag; i b 1 ], eq1_k))),
                              C.TPrimApp (C.PEq, [ v b ctag; i b 0 ], eq0_k)))
                          ))))))

(** Decode one TxOut with no party filter (input side): only the shape
    gate and the Value projection; [k value]. *)
let decode_txout_value b ~reject (k : string -> C.term) : string -> C.term =
  fun out ->
    expect_constr b ~scrut:out ~tag:P3.TxOut.constr_tag ~reject
      (fun out_fields ->
        proj_field b ~fields:out_fields ~index:P3.TxOut.value
          (fun value_d -> k value_d))

(* ------------------------------------------------------------------ *)
(* Placement scan                                                      *)
(* ------------------------------------------------------------------ *)

let is_value_predicate = function
  | P.V2_output_pays_asset_at_least _
  | P.V2_asset_paid_to_at_least _
  | P.V2_output_pays_lovelace_at_least _
  | P.V2_mints_asset_at_least _
  | P.V2_mints_asset_exactly _
  | P.V2_spends_asset_at_least _
  (* I-P lane (gap-closure 2026-10-03): own-credential equality rides the
     same flat-guard route and the same pascard-side residual builder. *)
  | P.V2_own_hash_is _ -> true
  | _ -> false

type scan =
  | No_value_predicates
  | Route_value
  | Refuse of S.span * string

(** Route decision for the value-predicate lane. Any value predicate
    anywhere in the program claims the program for this route (so a
    misplaced use gets this lane's located refusal instead of a generic
    downstream failure); only a flat body of value guards + accept is
    [Route_value]. *)
let scan_program (program : P.v2_program) : scan =
  let rec first_value_pred = function
    | [] -> None
    | P.V2_require (pred, span) :: rest ->
        if is_value_predicate pred then Some span else first_value_pred rest
    | P.V2_accept _ :: rest -> first_value_pred rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let in_body stmts = first_value_pred stmts in
        let arm_hit =
          List.find_map
            (fun (arm : P.v2_case_arm) -> in_body arm.P.body)
            arms
        in
        (match arm_hit with
         | Some span -> Some span
         | None ->
             match in_body default with
             | Some span -> Some span
             | None -> first_value_pred rest))
  in
  let anywhere = first_value_pred program.P.body in
  match anywhere with
  | None -> No_value_predicates
  | Some _ -> (
      (* The program claims the value route. Refuse anything but a flat
         value-guards-only body. *)
      let nested_hit =
        let rec walk = function
          | [] -> None
          | P.V2_case { arms; default; _ } :: rest -> (
              let in_stmts stmts = first_value_pred stmts in
              let arm_hit =
                List.find_map
                  (fun (arm : P.v2_case_arm) -> in_stmts arm.P.body)
                  arms
              in
              (match arm_hit with
               | Some hit -> Some hit
               | None -> (
                   match in_stmts default with
                   | Some hit -> Some hit
                   | None -> walk rest)))
          | _ :: rest -> walk rest
        in
        walk program.P.body
      in
      match nested_hit with
      | Some span ->
          Refuse
            ( span,
              "value predicates are flat-body require guards: this use \
               sits under case dispatch, which the value route does not \
               wire (PASC-P5-E025); place the require at the program's \
               top level" )
      | None -> (
          let rec offending = function
            | [] -> None
            | P.V2_require (pred, rspan) :: rest ->
                if is_value_predicate pred then offending rest
                else Some (rspan, "a legacy predicate leg")
            | P.V2_case { span = cspan; _ } :: _ ->
                Some (cspan, "a case dispatch")
            | P.V2_accept _ :: rest -> offending rest
          in
          match offending program.P.body with
          | Some (ospan, what) ->
              Refuse
                ( ospan,
                  Printf.sprintf
                    "%s cannot compose with value predicates on this route: \
                     value predicates lower as one pascard-side residual, so \
                     a program carries value predicates only (composition \
                     needs the backend fragment seam — a lane-ACL finding, \
                     not a semantics decision)" what )
          | None -> Route_value))

(* ------------------------------------------------------------------ *)
(* Diagnostics                                                         *)
(* ------------------------------------------------------------------ *)

let diagnostic_loc_of_span (span : S.span) : B.Diagnostic.loc =
  { B.Diagnostic.filename = span.S.filename;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column;
    col_end = span.S.end_pos.column }

let located_diagnostic ~code ~span ~message : B.Diagnostic.t =
  B.Diagnostic.error ~code ~message
    ~primary:(diagnostic_loc_of_span span)
    ~origin:B.Diagnostic.Lowering ~language_id ()

let error_outcome diagnostics : B.Compile.compile_outcome =
  { B.Compile.artifacts = None; diagnostics }

(* ------------------------------------------------------------------ *)
(* Datum operand prologue                                              *)
(* ------------------------------------------------------------------ *)

(** Index of [field] in the single declared record that carries it. *)
let datum_field_index ~(records : P.v2_record list) (field : string) :
    (int, string) result =
  let carrying =
    List.filter
      (fun (r : P.v2_record) ->
        List.exists
          (fun (f : P.v2_record_field) -> String.equal f.P.name field)
          r.P.fields)
      records
  in
  match carrying with
  | [ r ] -> (
      let rec index_of i = function
        | [] ->
            Error
              (Printf.sprintf "datum field %S vanished from its record" field)
        | (f : P.v2_record_field) :: rest ->
            if String.equal f.P.name field then Ok i
            else index_of (i + 1) rest
      in
      index_of 0 r.P.fields)
  | [] ->
      Error
        (Printf.sprintf "datum field %S is not declared by any record type" field)
  | _ ->
      Error
        (Printf.sprintf
           "datum field %S is ambiguous: several declared records carry it" field)

(** Decode every needed datum field once, into fresh binders, mirroring
    the backend's datum route (ScriptInfo Spending → Maybe Just → datum
    constr → field index). Nothing datum → reject; a missing field index
    errors the builtin; an ambiguous/undeclared field is a compile-time
    diagnostic (checked before this builds). *)
let datum_prologue b ~context_var ~records ~bytes_fields ~int_fields ~reject
    (k : bytes_vars:(string * string) list ->
         int_vars:(string * string) list -> C.term) : C.term =
  let decode_one ~dfields ~decode vars field kk =
    match datum_field_index ~records field with
    | Error message -> reject_t b message
    | Ok index ->
        proj_field b ~fields:dfields ~index (fun d ->
          decode ~d (fun value -> kk ((field, value) :: vars)))
  in
  let rec decode_bytes ~dfields fields vars kk =
    match fields with
    | [] -> kk vars
    | field :: rest ->
        decode_one ~dfields ~decode:(fun ~d f -> un_bytes b ~d f) vars field
          (fun vars -> decode_bytes ~dfields rest vars kk)
  in
  let rec decode_ints ~dfields fields vars kk =
    match fields with
    | [] -> kk vars
    | field :: rest ->
        decode_one ~dfields ~decode:(fun ~d f -> un_int b ~d f) vars field
          (fun vars -> decode_ints ~dfields rest vars kk)
  in
  (* ScriptInfo lives in the ScriptContext's own field 2 — decode the
     context constr directly (txinfo_fields would land in TxInfo fields). *)
  expect_constr b ~scrut:context_var
    ~tag:0 (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
    ~reject
    (fun c_fields ->
      proj_field b ~fields:c_fields ~index:2 (* ScriptInfo *) (fun si_d ->
      expect_constr
        b
        ~scrut:si_d
        ~tag:P3.ScriptInfo.spending_tag
        (* Spending = Constr 1 [TxOutRef; Maybe Datum] *)
        ~reject
        (fun si_fields ->
          proj_field b ~fields:si_fields
            ~index:P3.ScriptInfo.Spending.maybe_datum_idx
            (fun maybe_d ->
              expect_constr
                b
                ~scrut:maybe_d
                ~tag:P3.Maybe.just_tag
                (* Just = Constr 0 [datum]; Nothing (Constr 1) rejects —
                   a spending context without a datum cannot supply a
                   datum-bound operand. *)
                ~reject:(reject_t b
                           "pascard-value: the spending context has no \
                            datum (Nothing) — datum-bound operands are \
                            unavailable")
                (fun just_fields ->
                  proj_field b ~fields:just_fields
                    ~index:P3.Maybe.just_value_idx
                    (fun datum_d ->
                      un_constr b ~scrut:datum_d (fun _dtag dfields ->
                        decode_bytes ~dfields bytes_fields [] (fun bytes_vars
                        ->
                          decode_ints ~dfields int_fields [] (fun int_vars ->
                            k ~bytes_vars ~int_vars)))))))))

(* ------------------------------------------------------------------ *)
(* Own-credential prologue (I-P lane, gap-closure 2026-10-03)          *)
(* ------------------------------------------------------------------ *)

(** The running script's own credential payload, derived from the
    transaction context only (never a literal, never a label hash — the
    FAM-2 family law): ScriptContext field 2 is the ScriptInfo; the
    Spending arm (Constr 1 [TxOutRef; Maybe Datum]) carries the script's
    own TxOutRef; that reference is resolved against TxInfo.inputs, and
    the matched TxInInfo's TxOut address credential must be the Script
    variant (tag 1) — its payload bytes are the own script hash.

    Failure modes (all fail closed):
    - wrong ScriptContext / ScriptInfo / TxInInfo / TxOut / Address
      constructor tags, a PubKey (tag 0) credential where the running
      script's own credential belongs, a credential tag outside 0/1, or a
      second identically-keyed input (the backend duplicate law: a second
      entry for the queried key is malformed, rejected rather than
      merged) — ordinary rejects;
    - an unresolved own reference (no input carries it) — ordinary reject;
    - non-Constr / non-bytes / non-integer shapes error the UPLC builtin
      (fail closed), the value lane's law. *)
let own_hash_term b ~context_var ~reject (k : string -> C.term) : C.term =
  let own_k = fresh b "owk" in
  let own = fresh b "own" in
  (* The inputs walk: state (xs, found, acc). [found] is the value lane's
     cs-seen law — after a reference match the walk CONTINUES, so a second
     identically-keyed input is examined and rejects instead of the first
     match standing. *)
  let params = [ fresh b "ows"; fresh b "owf"; fresh b "owh" ] in
  let xs = List.nth params 0 in
  let found = List.nth params 1 in
  let acc = List.nth params 2 in
  let null_k = fresh b "owl" in
  let is_nil = fresh b "ownl" in
  let head_k = fresh b "owhd" in
  let txin = fresh b "owi" in
  let tail_k = fresh b "owt" in
  let rest = fresh b "owr" in
  let loop_body ~self ~rid ~ridx =
    let self_call rest' found' acc' =
      (* [found'] and [acc'] are raw terms (the value_qty convention);
         [rest'] is a variable name. *)
      C.TApp (C.TVar self, [ v b rest'; found'; acc' ])
    in
    (* The resolved TxOut's credential decode: TxOut = Constr 0
       [Address; Value; …]; Address = Constr 0 [Credential; Maybe
       Staking]; the running script's own credential must be the Script
       variant (tag 1) — its payload bytes are the own script hash. A
       PubKey (tag 0) credential cannot be the running script's own
       identity and rejects, as does a credential tag outside 0/1. *)
    let decode_own ~out_d ~continue =
      expect_constr b ~scrut:out_d ~tag:P3.TxOut.constr_tag ~reject
        (fun out_fields ->
          proj_field b ~fields:out_fields ~index:P3.TxOut.address
            (fun addr_d ->
              expect_constr b ~scrut:addr_d ~tag:0 ~reject
                (fun addr_fields ->
                  proj_field b ~fields:addr_fields ~index:0 (fun cred_d ->
                    un_constr b ~scrut:cred_d (fun ctag cfields ->
                      let cred_k = fresh b "owck" in
                      let payload = fresh b "owp" in
                      let eq0_k = fresh b "owc0" in
                      let eq0 = fresh b "owc0v" in
                      let eq1_k = fresh b "owc1" in
                      let eq1 = fresh b "owc1v" in
                      let script_branch () =
                        proj_field b ~fields:cfields ~index:0 (fun cd ->
                          un_bytes b ~d:cd (fun cb ->
                            C.TContApp (cred_k, [ v b cb ])))
                      in
                      (* cred_k binds around the dispatch, so both tag
                         branches can jump to it. *)
                      C.TLetCont
                        ( cred_k,
                          [ payload ],
                          continue (v b payload),
                          C.TLetCont
                            ( eq0_k,
                              [ eq0 ],
                              C.TIf (v b eq0, reject,
                                C.TLetCont
                                  ( eq1_k,
                                    [ eq1 ],
                                    C.TIf (v b eq1, script_branch (), reject),
                                    C.TPrimApp (C.PEq,
                                                [ v b ctag; i b 1 ], eq1_k))),
                              C.TPrimApp (C.PEq, [ v b ctag; i b 0 ], eq0_k))
                        ))))))
    in
    (* The reference match branch: a second identically-keyed input is a
       malformed context — rejected, not merged (the value lane's
       duplicate law). First match: decode the resolved output's script
       credential and continue the walk carrying its payload. *)
    let matched_branch ~in_fields =
      C.TIf (v b found, reject,
        proj_field b ~fields:in_fields ~index:1 (fun out_d ->
          decode_own ~out_d
            ~continue:(fun payload -> self_call rest (bool b true) payload)))
    in
    (* Per input: TxInInfo = Constr 0 [TxOutRef; TxOut]; TxOutRef =
       Constr 0 [TxId bytes; Index int]. The reference matches when BOTH
       the tx id (bytewise) and the index (integer) match the ScriptInfo
       reference. *)
    let ref_case =
      expect_constr b ~scrut:txin ~tag:0 ~reject
        (fun in_fields ->
          proj_field b ~fields:in_fields ~index:0 (fun iref_d ->
            un_constr b ~scrut:iref_d (fun _itag ifields ->
              proj_field b ~fields:ifields ~index:0 (fun iid_d ->
                proj_field b ~fields:ifields ~index:1 (fun iidx_d ->
                  un_bytes b ~d:iid_d (fun iid ->
                    un_int b ~d:iidx_d (fun iidx ->
                      let on_mismatch =
                        self_call rest (v b found) (v b acc)
                      in
                      let eq_idx_k = fresh b "owe2" in
                      let eq_idx = fresh b "owe2v" in
                      let index_gate =
                        C.TLetCont
                          ( eq_idx_k,
                            [ eq_idx ],
                            C.TIf (v b eq_idx,
                              matched_branch ~in_fields,
                              on_mismatch),
                            C.TPrimApp (C.PEq,
                                        [ v b iidx; v b ridx ], eq_idx_k))
                      in
                      let eq_id_k = fresh b "owe1" in
                      let eq_id = fresh b "owe1v" in
                      C.TLetCont
                        ( eq_id_k,
                          [ eq_id ],
                          C.TIf (v b eq_id, index_gate, on_mismatch),
                          C.TPrimApp (C.PEqualsByteString,
                                      [ v b iid; v b rid ], eq_id_k))
                    )))))))
    in
    lc b null_k [ is_nil ]
      (C.TIf (v b is_nil,
         (* Inputs exhausted: the decoded own payload escapes (no match
            left [found] false — an unresolved own reference rejects). *)
         C.TIf (v b found, C.TContApp (own_k, [ v b acc ]), reject),
         lc b head_k [ txin ]
           (lc b tail_k [ rest ] ref_case
              (C.TPrimApp (C.PTailList, [ v b xs ], tail_k)))
           (C.TPrimApp (C.PHeadList, [ v b xs ], head_k))))
      (C.TPrimApp (C.PNullList, [ v b xs ], null_k))
  in
  C.TLetCont (own_k, [ own ], k own,
    expect_constr b ~scrut:context_var
      ~tag:0 (* ScriptContext = Constr 0 [TxInfo; Redeemer; ScriptInfo] *)
      ~reject
      (fun c_fields ->
        proj_field b ~fields:c_fields
          ~index:P3.ScriptContext.script_info_idx (fun si_d ->
          expect_constr
            b
            ~scrut:si_d
            ~tag:P3.ScriptInfo.spending_tag
            (* Spending = Constr 1 [TxOutRef; Maybe Datum] *)
            ~reject
            (fun si_fields ->
              proj_field b ~fields:si_fields
                ~index:P3.ScriptInfo.Spending.tx_out_ref_idx (fun ref_d ->
                un_constr b ~scrut:ref_d (fun _rtag rfields ->
                  proj_field b ~fields:rfields ~index:0 (fun rid_d ->
                  proj_field b ~fields:rfields ~index:1 (fun ridx_d ->
                  un_bytes b ~d:rid_d (fun decoded_rid ->
                  un_int b ~d:ridx_d (fun decoded_ridx ->
                  txinfo_fields b ~context_var ~reject (fun ti_fields ->
                  inputs_list b ~ti_fields (fun ins ->
                  (* Initial walk state as bound variables: nothing found,
                     no payload yet (never observed — [found] gates it). *)
                  let init_found = fresh b "owf0" in
                  let init_acc = fresh b "owh0" in
                  C.TLet (init_found, bool b false,
                  C.TLet (init_acc, byts b "",
                    fix_term b ~params ~args:[ ins; init_found; init_acc ]
                      ~body:(fun ~self ->
                        loop_body ~self ~rid:decoded_rid
                          ~ridx:decoded_ridx)))))))))))))))

(* ------------------------------------------------------------------ *)
(* Legs                                                                *)
(* ------------------------------------------------------------------ *)


type operands = {
  bytes_vars : (string * string) list;
  int_vars : (string * string) list;
  (* I-P lane (gap-closure 2026-10-03): the prologue-decoded own-credential
     binder, when the program uses the [Ctx.OwnHash] operand anywhere. *)
  own : string option;
}

let operand_bytes _b ~span ~operands (op : P.bytes_operand) :
    (bytes_term, B.Diagnostic.t) result =
  match bytes_operand_term ~bytes_vars:operands.bytes_vars ~own:operands.own op with
  | Ok term -> Ok term
  | Error message ->
      Error (located_diagnostic ~code:placement_code ~span ~message)

(* M-P (gap-closure 2026-10-03): the pure [operand_int] lookup is gone —
   integer operands materialize through [int_operand_value], which threads
   the CPS computation an arithmetic tree (div/mod zero-guard) requires.
   Atom operands still resolve through [int_operand_term]; the check-time
   [check_datum_operands] list carries every located refusal before
   building starts. *)

(** A pair of asset operands decoded for a walk. *)
type asset = {
  cs : bytes_term;
  tn : bytes_term;
}

let empty_asset = { cs = B_lit ""; tn = B_lit "" }

let loc_of_span (span : S.span) : Cabol_common.Ast.loc =
  { filename = span.S.filename;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column;
    col_end = span.S.end_pos.column }

(** M-P (gap-closure 2026-10-03): [k value] for an integer operand in CPS.
    Atom operands are already-decoded vars or literals and bind immediately;
    an arithmetic node computes left, then right, then applies the primop,
    binding the result to a lane-fresh variable. Division and modulo guard
    the divisor first: zero runs a LOCATED runtime reject — never a default
    value, never a partial program (the house DIVIDE law). The operator pair
    is the truncating one: [PDiv] lowers to UPLC [quotientInteger] (toward
    zero) and [PRemainder] to [remainderInteger] (sign of the dividend), so
    [(a div b) * b + (a mod b) = a] on all four sign combinations — the
    backend DEF-A-01 law (src/cps/optimize.ml), which also corrects the
    work order's parenthetical: UPLC [divideInteger] floors; it is
    [quotientInteger] that truncates. *)
let rec int_operand_value b ~span ~operands (op : P.int_operand)
    (k : int_term -> C.term) : C.term =
  match op with
  | P.Int_lit _ | P.Int_datum _ | P.Int_redeemer_field _
  | P.Int_redeemer_tag _ | P.Int_output_datum_field _
  | P.Int_output_datum_tag _ -> (
      match int_operand_term ~int_vars:operands.int_vars op with
      | Ok term -> k term
      (* Pre-checked by [check_datum_operands]; fail closed rather than
         guess. *)
      | Error message -> reject_t b message)
  | P.Int_arith { op = aop; lhs; rhs; span = arith_span } ->
      int_operand_value b ~span ~operands lhs (fun l ->
        int_operand_value b ~span ~operands rhs (fun r ->
          let l = int_term_of b l in
          let r = int_term_of b r in
          match aop with
          | P.AMul ->
              let mul_k = fresh b "mma" in
              let product = fresh b "mmv" in
              C.TLetCont
                ( mul_k,
                  [ product ],
                  k (I_var product),
                  C.TPrimApp (C.PMul, [ l; r ], mul_k) )
          | (P.ADiv | P.AMod) as div_op ->
              let prim, what =
                match div_op with
                | P.ADiv -> (C.PDiv, "division")
                | _ -> (C.PRemainder, "modulo")
              in
              let loc = loc_of_span arith_span in
              let zero_k = fresh b "mzk" in
              let is_zero = fresh b "mzv" in
              let op_k = fresh b "mok" in
              let quotient = fresh b "mov" in
              C.TLetCont
                ( zero_k,
                  [ is_zero ],
                  C.TIf
                    ( v b is_zero,
                      reject_t b
                        (Printf.sprintf "pascard-arith: %s by zero at %s:%d:%d"
                           what loc.filename loc.line_start loc.col_start),
                      C.TLetCont
                        ( op_k,
                          [ quotient ],
                          k (I_var quotient),
                          C.TPrimApp (prim, [ l; r ], op_k) ) ),
                  C.TPrimApp (C.PEq, [ r; i b 0 ], zero_k) )))

(** Existence walk — OutputPaysAssetAtLeast / OutputPaysLovelaceAtLeast:
    accept iff SOME output paid to the party carries at least [quantity]
    of the asset. Absent assets count as 0 for that output. The negative-
    bound guard applies here too (hoisted before the walk — one check):
    a negative live minimum rejects instead of holding trivially
    (bound ≤ have with absent-as-0 quantities), matching the sum legs. *)
let output_existence_leg b ~context_var ~operands ~span ~party
    ~(asset : bytes_term * bytes_term) ~quantity ~reject_message ~success :
    (C.term, B.Diagnostic.t) result =
  let cs, tn = asset in
  let* party_term = operand_bytes b ~span ~operands party in
  let reject = reject_t b reject_message in
  let params = [ fresh b "xws" ] in
  let term =
    (* M-P: the quantity may be an arithmetic tree — materialize it in CPS
       (with the zero-divisor guard for div/mod) before the walk. *)
    int_operand_value b ~span ~operands quantity (fun quantity_term ->
      txinfo_fields b ~context_var ~reject (fun ti_fields ->
      outputs_list b ~ti_fields (fun outs ->
        guard_non_negative b ~bound:quantity_term ~reject (fun () ->
          fix_term b ~params ~args:[ outs ] ~body:(fun ~self ->
                    let xs = List.nth params 0 in
          let null_k = fresh b "xwl" in
          let is_nil = fresh b "xwn" in
          let head_k = fresh b "xwh" in
          let out = fresh b "xwo" in
          let tail_k = fresh b "xwt" in
          let rest = fresh b "xwr" in
          let self_call rest' = C.TApp (C.TVar self, [ v b rest' ]) in
          lc b null_k [ is_nil ]
            (C.TIf (v b is_nil, reject,
               lc b head_k [ out ]
                 (lc b tail_k [ rest ]
                    (decode_txout b ~party_term ~reject
                       (fun pm value_d ->
                         value_qty b ~value:value_d
                           ~cs_term_term:(bytes_term_of b cs)
                           ~tn_term_term:(bytes_term_of b tn)
                           ~reject
                           (fun q ->
                             at_least b ~bound:quantity_term ~have:q
                               (fun ok ->
                                 C.TIf (v b pm,
                                   C.TIf (v b ok, success, self_call rest),
                                   self_call rest))))
                       out)
                    (C.TPrimApp (C.PTailList, [ v b xs ], tail_k)))
                 (C.TPrimApp (C.PHeadList, [ v b xs ], head_k))))
            (C.TPrimApp (C.PNullList, [ v b xs ], null_k)))))))
  in
  Ok term

(** Sum walk over DISTINCT outputs — AssetPaidToAtLeast: serialized-
    identical outputs dedup ([PEqualsData] seen-list, the backend's Set
    semantics), the party-matched quantity sums, accept iff ≥ [bound]. *)
let output_sum_leg b ~context_var ~operands ~span ~party
    ~(asset : bytes_term * bytes_term) ~bound ~reject_message ~success :
    (C.term, B.Diagnostic.t) result =
  let cs, tn = asset in
  let* party_term = operand_bytes b ~span ~operands party in
  let reject = reject_t b reject_message in
  let params = [ fresh b "sws"; fresh b "sac"; fresh b "swd" ] in
  let term =
    (* M-P: the bound may be an arithmetic tree — materialize it in CPS
       (with the zero-divisor guard for div/mod) before the walk. *)
    int_operand_value b ~span ~operands bound (fun bound_term ->
      txinfo_fields b ~context_var ~reject (fun ti_fields ->
      outputs_list b ~ti_fields (fun outs ->
        nil_list b (fun seen0 ->
          let acc0 = fresh b "ac0" in
          C.TLet (acc0, i b 0,
            fix_term b ~params ~args:[ outs; acc0; seen0 ]
              ~body:(fun ~self ->
                                let xs = List.nth params 0 in
                                let acc = List.nth params 1 in
                                let seen = List.nth params 2 in
                let null_k = fresh b "swl" in
                let is_nil = fresh b "swn" in
                let head_k = fresh b "swh" in
                let out = fresh b "swo" in
                let tail_k = fresh b "swt" in
                let rest = fresh b "swr" in
                let dup_k = fresh b "swd2" in
                let dup = fresh b "swd3" in
                let self_call rest' acc' seen' =
                  C.TApp (C.TVar self, [ v b rest'; v b acc'; v b seen' ])
                in
                let threshold =
                  guard_non_negative b ~bound:bound_term ~reject (fun () ->
                    at_least b ~bound:bound_term ~have:acc (fun ok ->
                      C.TIf (v b ok, success, reject)))
                in
                (* The seen-walk escapes through [dup_k], which is bound
                   around the walk (bind-before-jump). *)
                let seen_walk =
                  let cparams = [ fresh b "dws" ] in
                  let cbuild ~cself =
                                        let cys = List.nth cparams 0 in
                    let cnull_k = fresh b "dwl" in
                    let cnil = fresh b "dwn" in
                    let chead_k = fresh b "dwh" in
                    let ch = fresh b "dwo" in
                    let ctail_k = fresh b "dwt" in
                    let crest = fresh b "dwr" in
                    lc b cnull_k [ cnil ]
                      (C.TIf (v b cnil,
                         C.TContApp (dup_k, [ bool b false ]),
                         lc b chead_k [ ch ]
                           (lc b ctail_k [ crest ]
                              (equals_data b ~left:ch ~right:out (fun eq ->
                                 C.TIf (v b eq,
                                   C.TContApp (dup_k, [ bool b true ]),
                                   C.TApp (C.TVar cself, [ v b crest ]))))
                              (C.TPrimApp (C.PTailList, [ v b cys ], ctail_k)))
                           (C.TPrimApp (C.PHeadList, [ v b cys ], chead_k))))
                      (C.TPrimApp (C.PNullList, [ v b cys ], cnull_k))
                  in
                  let cself = fresh b "dself" in
                  let rec clambda_of = function
                    | [] -> cbuild ~cself
                    | x :: xs ->
                        C.TApp
                          ( C.TValue (C.VBuiltin "lambda"),
                            [ C.TVar x; clambda_of xs ] )
                  in
                  let cloop = fresh b "dloop" in
                  C.TLet
                    ( cloop,
                      C.TApp
                        ( C.TValue (C.VBuiltin "fix"),
                          [ C.TApp
                              ( C.TValue (C.VBuiltin "lambda"),
                                [ C.TVar cself; clambda_of cparams ] )
                          ] ),
                      C.TApp (C.TVar cloop, [ v b seen ]) )
                in
                lc b null_k [ is_nil ]
                  (C.TIf (v b is_nil, threshold,
                     lc b head_k [ out ]
                       (lc b tail_k [ rest ]
                          (lc b dup_k [ dup ]
                             (C.TIf (v b dup,
                                self_call rest acc seen,
                                decode_txout b ~party_term ~reject
                                  (fun pm value_d ->
                                    value_qty b ~value:value_d
                                      ~cs_term_term:(bytes_term_of b cs)
                                      ~tn_term_term:(bytes_term_of b tn)
                                      ~reject
                                      (fun q ->
                                        C.TIf (v b pm,
                                          prim_add b ~left:acc ~right:q
                                            (fun acc2 ->
                                              prim_cons b ~head:out ~tail:seen
                                                (fun seen2 ->
                                                  self_call rest acc2 seen2)),
                                          self_call rest acc seen)))
                                  out))
                             seen_walk)
                          (C.TPrimApp (C.PTailList, [ v b xs ], tail_k)))
                       (C.TPrimApp (C.PHeadList, [ v b xs ], head_k))))
                  (C.TPrimApp (C.PNullList, [ v b xs ], null_k))))))))
  in
  Ok term

(** Mint-side — MintsAssetAtLeast: the TxInfo mint Value (field 4), the
    spending-context view of the mint field, carries at least [bound] of
    the asset. The bound may be an arithmetic tree (M-P): materialize it
    in CPS before the walk. *)
let mint_leg b ~context_var ~operands ~span ~(asset : bytes_term * bytes_term)
    ~bound ~reject_message ~success : (C.term, B.Diagnostic.t) result =
  let cs, tn = asset in
  let reject = reject_t b reject_message in
  let term =
    (* M-P: the bound may be an arithmetic tree — materialize it in CPS
       (with the zero-divisor guard for div/mod) before the walk. *)
    int_operand_value b ~span ~operands bound (fun bound_term ->
      txinfo_fields b ~context_var ~reject (fun ti_fields ->
        mint_value b ~ti_fields (fun mint_d ->
          value_qty b ~value:mint_d
            ~cs_term_term:(bytes_term_of b cs)
            ~tn_term_term:(bytes_term_of b tn)
            ~reject
            (fun q ->
              guard_non_negative b ~bound:bound_term ~reject (fun () ->
                at_least b ~bound:bound_term ~have:q (fun ok ->
                  C.TIf (v b ok, success, reject)))))))
  in
  Ok term

(* Mint-side — MintsAssetExactly (R4MV): the TxInfo mint Value (field 4),
   the spending-context view, carries EXACTLY [quantity] of the asset
   (any sign; a negative quantity is a burn).  The quantity may be an
   arithmetic tree (M-P): materialize it in CPS before the walk.  No
   non-negative guard: equality is not trivially true on the absent-asset
   zero. *)
let mint_exact_leg b ~context_var ~operands ~span ~(asset : bytes_term * bytes_term)
    ~quantity ~reject_message ~success : (C.term, B.Diagnostic.t) result =
  let cs, tn = asset in
  let reject = reject_t b reject_message in
  let term =
    int_operand_value b ~span ~operands quantity (fun quantity_term ->
      txinfo_fields b ~context_var ~reject (fun ti_fields ->
        mint_value b ~ti_fields (fun mint_d ->
          value_qty b ~value:mint_d
            ~cs_term_term:(bytes_term_of b cs)
            ~tn_term_term:(bytes_term_of b tn)
            ~reject
            (fun q ->
              int_equal b ~quantity:quantity_term ~have:q (fun ok ->
                C.TIf (v b ok, success, reject))))))
  in
  Ok term

(** Input-side — SpendsAssetAtLeast: sum the asset quantity over DISTINCT
    inputs' TxOut Values (TxInInfo = Constr 0 [TxOutRef, TxOut]; dedup by
    serialized TxInInfo), accept iff ≥ [bound]. The bound may be an
    arithmetic tree (M-P): materialize it in CPS before the walk. *)
let input_sum_leg b ~context_var ~operands ~span
    ~(asset : bytes_term * bytes_term) ~bound ~reject_message ~success :
    (C.term, B.Diagnostic.t) result =
  let cs, tn = asset in
  let reject = reject_t b reject_message in
  let params = [ fresh b "iws"; fresh b "iac"; fresh b "iwd" ] in
  let term =
    int_operand_value b ~span ~operands bound (fun bound_term ->
      txinfo_fields b ~context_var ~reject (fun ti_fields ->
      inputs_list b ~ti_fields (fun ins ->
        nil_list b (fun seen0 ->
          let acc0 = fresh b "iac0" in
          C.TLet
            ( acc0,
              i b 0,
              fix_term b ~params ~args:[ ins; acc0; seen0 ]
                ~body:(fun ~self ->
                  let xs = List.nth params 0 in
                  let acc = List.nth params 1 in
                  let seen = List.nth params 2 in
                  let null_k = fresh b "iwl" in
                  let is_nil = fresh b "iwn" in
                  let head_k = fresh b "iwh" in
                  let txin = fresh b "iwo" in
                  let tail_k = fresh b "iwt" in
                  let rest = fresh b "iwr" in
                  let dup_k = fresh b "iwd2" in
                  let dup = fresh b "iwd3" in
                  let self_call rest' acc' seen' =
                    C.TApp (C.TVar self, [ v b rest'; v b acc'; v b seen' ])
                  in
                  let threshold =
                    guard_non_negative b ~bound:bound_term ~reject (fun () ->
                      at_least b ~bound:bound_term ~have:acc (fun ok ->
                        C.TIf (v b ok, success, reject)))
                  in
                  let seen_walk =
                    let cparams = [ fresh b "jws" ] in
                    let cbuild ~cself =
                      let cys = List.nth cparams 0 in
                      let cnull_k = fresh b "jwl" in
                      let cnil = fresh b "jwn" in
                      let chead_k = fresh b "jwh" in
                      let ch = fresh b "jwo" in
                      let ctail_k = fresh b "jwt" in
                      let crest = fresh b "jwr" in
                      lc b cnull_k [ cnil ]
                        (C.TIf (v b cnil,
                           C.TContApp (dup_k, [ bool b false ]),
                           lc b chead_k [ ch ]
                             (lc b ctail_k [ crest ]
                                (equals_data b ~left:ch ~right:txin (fun eq ->
                                   C.TIf (v b eq,
                                     C.TContApp (dup_k, [ bool b true ]),
                                     C.TApp (C.TVar cself, [ v b crest ]))))
                                (C.TPrimApp (C.PTailList, [ v b cys ], ctail_k)))
                             (C.TPrimApp (C.PHeadList, [ v b cys ], chead_k))))
                        (C.TPrimApp (C.PNullList, [ v b cys ], cnull_k))
                    in
                    let cself = fresh b "jself" in
                    let rec clambda_of = function
                      | [] -> cbuild ~cself
                      | x :: xs ->
                          C.TApp
                            ( C.TValue (C.VBuiltin "lambda"),
                              [ C.TVar x; clambda_of xs ] )
                    in
                    let cloop = fresh b "jloop" in
                    C.TLet
                      ( cloop,
                        C.TApp
                          ( C.TValue (C.VBuiltin "fix"),
                            [ C.TApp
                                ( C.TValue (C.VBuiltin "lambda"),
                                  [ C.TVar cself; clambda_of cparams ] )
                            ] ),
                        C.TApp (C.TVar cloop, [ v b seen ]) )
                  in
                  let decode_in =
                    expect_constr b ~scrut:txin
                      ~tag:0
                      (* TxInInfo = Constr 0 [TxOutRef; TxOut] *)
                      ~reject
                      (fun in_fields ->
                        proj_field b ~fields:in_fields ~index:1
                          (fun txout_d ->
                            decode_txout_value b ~reject (fun value_d ->
                              value_qty b ~value:value_d
                                ~cs_term_term:(bytes_term_of b cs)
                                ~tn_term_term:(bytes_term_of b tn)
                                ~reject
                                (fun q ->
                                  prim_add b ~left:acc ~right:q (fun acc2 ->
                                    prim_cons b ~head:txin ~tail:seen
                                      (fun seen2 ->
                                        self_call rest acc2 seen2))))
                              txout_d))
                  in
                  lc b null_k [ is_nil ]
                    (C.TIf (v b is_nil, threshold,
                       lc b head_k [ txin ]
                         (lc b tail_k [ rest ]
                            (lc b dup_k [ dup ]
                               (C.TIf (v b dup,
                                  self_call rest acc seen,
                                  decode_in))
                               seen_walk)
                            (C.TPrimApp (C.PTailList, [ v b xs ], tail_k)))
                         (C.TPrimApp (C.PHeadList, [ v b xs ], head_k))))
                    (C.TPrimApp (C.PNullList, [ v b xs ], null_k))))))))
  in
  Ok term

(* ------------------------------------------------------------------ *)
(* Program assembly                                                    *)
(* ------------------------------------------------------------------ *)

(** Datum fields needed by the legs, dedup'd in use order. *)
let datum_needs (body : (P.v2_predicate * S.span) list) :
    string list * string list =
  let add acc field =
    if List.mem field acc then acc else acc @ [ field ]
  in
  let bytes_fields = ref [] in
  let int_fields = ref [] in
  List.iter
    (fun (pred, _) ->
      let bytes_op = function
        | P.Bytes_lit _ -> ()
        | P.Bytes_datum field -> bytes_fields := add !bytes_fields field
        (* R-P redeemer reads decode from the redeemer, not the datum
           prologue — no datum slot. Their refusal is
           [check_datum_operands]'s, at check time. D-P output-datum reads
           decode from TxInfo.outputs on their own route — no datum slot
           either. *)
        | P.Bytes_redeemer_field _ -> ()
        (* I-P own-credential reads decode in the own-hash prologue — no
           datum slot. *)
        | P.Bytes_own_hash _ -> ()
        | P.Bytes_output_datum_field _ -> ()
        (* XR reward-credential reads decode in the rewarding prologue —
           no datum slot (and they never reach this route's legs). *)
        | P.Bytes_reward_cred _ -> ()
      in
      let rec int_op = function
        | P.Int_lit _ -> ()
        | P.Int_datum field -> int_fields := add !int_fields field
        | P.Int_redeemer_field _ | P.Int_redeemer_tag _ -> ()
        (* M-P: an arithmetic tree needs every datum leaf decoded. *)
        | P.Int_arith { lhs; rhs; _ } -> int_op lhs; int_op rhs
        | P.Int_output_datum_field _ | P.Int_output_datum_tag _ -> ()
      in
      match pred with
      | P.V2_output_pays_asset_at_least { party; symbol; token; quantity; _ }
        ->
          bytes_op party;
          bytes_op symbol;
          bytes_op token;
          int_op quantity
      | P.V2_asset_paid_to_at_least { party; symbol; token; bound; _ } ->
          bytes_op party;
          bytes_op symbol;
          bytes_op token;
          int_op bound
      | P.V2_output_pays_lovelace_at_least { party; lovelace; _ } ->
          bytes_op party;
          int_op lovelace
      | P.V2_mints_asset_at_least { symbol; token; bound; _ } ->
          bytes_op symbol;
          bytes_op token;
          int_op bound
      | P.V2_mints_asset_exactly { symbol; token; quantity; _ } ->
          bytes_op symbol;
          bytes_op token;
          int_op quantity
      | P.V2_spends_asset_at_least { symbol; token; bound; _ } ->
          bytes_op symbol;
          bytes_op token;
          int_op bound
      (* I-P lane (gap-closure 2026-10-03): OwnHashIs's expected operand is
         an ordinary bytes operand (its datum fields ride the datum
         prologue); the own side decodes in the own-hash prologue. *)
      | P.V2_own_hash_is { expected; _ } -> bytes_op expected
      | _ -> ())
    body;
  (!bytes_fields, !int_fields)

(** Whether any predicate consumes the [Ctx.OwnHash] operand — the
    own-hash prologue decodes it once, into a single binder, exactly like
    the datum prologue for datum fields. *)
let predicate_uses_own_hash (pred : P.v2_predicate) : bool =
  let bytes = function
    | P.Bytes_own_hash _ -> true
    | _ -> false
  in
  match pred with
  | P.V2_output_pays_asset_at_least { party; symbol; token; _ } ->
      bytes party || bytes symbol || bytes token
  | P.V2_asset_paid_to_at_least { party; symbol; token; _ } ->
      bytes party || bytes symbol || bytes token
  | P.V2_output_pays_lovelace_at_least { party; _ } -> bytes party
  | P.V2_mints_asset_at_least { symbol; token; _ } ->
      bytes symbol || bytes token
  | P.V2_mints_asset_exactly { symbol; token; _ } ->
      bytes symbol || bytes token
  | P.V2_spends_asset_at_least { symbol; token; _ } ->
      bytes symbol || bytes token
  | P.V2_own_hash_is { expected; _ } -> bytes expected
  | _ -> false

(** Every datum operand used by a leg must index into the declared datum
    record; a compile-time located diagnostic beats a runtime failure. *)
let check_datum_operands ~records (body : (P.v2_predicate * S.span) list) :
    B.Diagnostic.t list =
  List.concat_map
    (fun (pred, span) ->
      let check_bytes (op : P.bytes_operand) =
        match op with
        | P.Bytes_datum field -> (
            match datum_field_index ~records field with
            | Ok _ -> []
            | Error message ->
                [ located_diagnostic ~code:placement_code ~span ~message ])
        | P.Bytes_lit _ -> []
        | P.Bytes_redeemer_field { index; index_span; _ } ->
            [ located_diagnostic ~code:placement_code ~span:index_span
                ~message:(unsupported_redeemer ~field:(Some index)) ]
        (* I-P own-credential reads: the context binding was validated at
           resolve time; the derivation itself fails closed at run time. *)
        | P.Bytes_own_hash _ -> []
        (* XR reward-credential reads: a context read consumes no datum
           slot; the route scans keep it on the rewarding route. *)
        | P.Bytes_reward_cred _ -> []
        | P.Bytes_output_datum_field { output; field; output_span; _ } ->
            [ located_diagnostic ~code:placement_code ~span:output_span
                ~message:
                  (unsupported_output_datum
                     ~what:
                       (Printf.sprintf "read of output %d field %d" output
                          field)) ]
      in
      let rec check_int (op : P.int_operand) =
        match op with
        | P.Int_datum field -> (
            match datum_field_index ~records field with
            | Ok _ -> []
            | Error message ->
                [ located_diagnostic ~code:placement_code ~span ~message ])
        | P.Int_lit _ -> []
        | P.Int_redeemer_field { index; index_span; _ } ->
            [ located_diagnostic ~code:placement_code ~span:index_span
                ~message:(unsupported_redeemer ~field:(Some index)) ]
        | P.Int_redeemer_tag index_span ->
            [ located_diagnostic ~code:placement_code ~span:index_span
                ~message:(unsupported_redeemer ~field:None) ]
        (* M-P: every arithmetic leaf must be a decodable Integer slot. *)
        | P.Int_arith { lhs; rhs; _ } -> check_int lhs @ check_int rhs
        | P.Int_output_datum_field { output; field; output_span; _ } ->
            [ located_diagnostic ~code:placement_code ~span:output_span
                ~message:
                  (unsupported_output_datum
                     ~what:
                       (Printf.sprintf "read of output %d field %d" output
                          field)) ]
        | P.Int_output_datum_tag { output; output_span; _ } ->
            [ located_diagnostic ~code:placement_code ~span:output_span
                ~message:
                  (unsupported_output_datum
                     ~what:(Printf.sprintf "tag read of output %d" output)) ]
      in
      match pred with
      | P.V2_output_pays_asset_at_least { party; symbol; token; quantity; _ }
        ->
          check_bytes party @ check_bytes symbol @ check_bytes token
          @ check_int quantity
      | P.V2_asset_paid_to_at_least { party; symbol; token; bound; _ } ->
          check_bytes party @ check_bytes symbol @ check_bytes token
          @ check_int bound
      | P.V2_output_pays_lovelace_at_least { party; lovelace; _ } ->
          check_bytes party @ check_int lovelace
      | P.V2_mints_asset_at_least { symbol; token; bound; _ } ->
          check_bytes symbol @ check_bytes token @ check_int bound
      | P.V2_mints_asset_exactly { symbol; token; quantity; _ } ->
          check_bytes symbol @ check_bytes token @ check_int quantity
      | P.V2_spends_asset_at_least { symbol; token; bound; _ } ->
          check_bytes symbol @ check_bytes token @ check_int bound
      | P.V2_own_hash_is { expected; _ } -> check_bytes expected
      | _ -> [])
    body

let pretty_predicate_name = function
  | P.V2_output_pays_asset_at_least _ -> "OutputPaysAssetAtLeast"
  | P.V2_asset_paid_to_at_least _ -> "AssetPaidToAtLeast"
  | P.V2_output_pays_lovelace_at_least _ -> "OutputPaysLovelaceAtLeast"
  | P.V2_mints_asset_at_least _ -> "MintsAssetAtLeast"
  | P.V2_mints_asset_exactly _ -> "MintsAssetExactly"
  | P.V2_spends_asset_at_least _ -> "SpendsAssetAtLeast"
  (* T-P lane (gap-closure 2026-10-03): upper-bound fences (the route owns
     its own names; this shared pretty-printer names them honestly). *)
  | P.V2_validity_ends_before _ -> "EndsBefore"
  | P.V2_validity_ends_at_or_before _ -> "EndsAtOrBefore"
  | P.V2_signed_by _ -> "SignedBy"
  | P.V2_validity_starts_at_or_after _ -> "StartsAtOrAfter"
  | P.V2_validity_starts_after _ -> "StartsAfter"
  | P.V2_validity_datum_deadline _ -> "StartsAtOrAfter(deadline)"
  | P.V2_value_paid_to_at_least _ -> "ValuePaidToAtLeast"
  | P.V2_unique_count_at_least _ -> "CountUnique"
  | P.V2_redeemer_message _ -> "Message"
  | P.V2_redeemer_sha256 _ -> "Sha256"
  | P.V2_authority_spent _ -> "AuthoritySpent"
  | P.V2_mints_exactly_one _ -> "MintsExactlyOne"
  | P.V2_own_hash_is _ -> "OwnHashIs"
  (* XR lane (gap-closure 2026-10-03): the rewarding boundary (the route
     owns its own names; this shared pretty-printer names them honestly). *)
  | P.V2_reward_cred_is _ -> "RewardCredIs"
  | P.V2_reward_cred_is_pub_key _ -> "RewardCredIsPubKey"
  | P.V2_withdraws_from _ -> "WithdrawsFrom"
  | P.V2_withdraws_at_least _ -> "WithdrawsAtLeast"
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundaries (the route owns its own names; this shared pretty-printer
     names them honestly). *)
  | P.V2_cert_kind_is _ -> "CertKindIs"
  | P.V2_cert_cred_is _ -> "CertCredIs"
  | P.V2_voter_kind_is _ -> "VoterKindIs"
  | P.V2_voter_cred_is _ -> "VoterCredIs"
  | P.V2_proposal_action_is _ -> "ProposalActionIs"
  | P.V2_proposal_deposit_at_least _ -> "ProposalDepositAtLeast"

exception Leg_error of B.Diagnostic.t

let leg_of_predicate b ~context_var ~operands ~success (pred, span) :
    (C.term, B.Diagnostic.t) result =
  let term_of term = Ok (C.TLocated (loc_of_span span, term)) in
  let lovelace_pair = (B_lit "", B_lit "") in
  match pred with
  | P.V2_output_pays_asset_at_least { party; symbol; token; quantity; _ } -> (
      let* cs = operand_bytes b ~span ~operands symbol in
      let* tn = operand_bytes b ~span ~operands token in
      let* term =
        output_existence_leg b ~context_var ~operands ~span ~party
          ~asset:(cs, tn) ~quantity
          ~reject_message:
            "pascard-value: no output paid to the party carries the \
             required asset quantity (or a malformed ledger shape \
             appeared)"
          ~success
      in
      term_of term)
  | P.V2_asset_paid_to_at_least { party; symbol; token; bound; _ } -> (
      let* cs = operand_bytes b ~span ~operands symbol in
      let* tn = operand_bytes b ~span ~operands token in
      let* term =
        output_sum_leg b ~context_var ~operands ~span ~party
          ~asset:(cs, tn) ~bound
          ~reject_message:
            "pascard-value: asset quantity paid to the party across \
             distinct outputs is below the bound (or a malformed ledger \
             shape appeared)"
          ~success
      in
      term_of term)
  | P.V2_output_pays_lovelace_at_least { party; lovelace; _ } -> (
      let* term =
        output_existence_leg b ~context_var ~operands ~span ~party
          ~asset:lovelace_pair ~quantity:lovelace
          ~reject_message:
            "pascard-value: no output paid to the party carries the \
             required lovelace"
          ~success
      in
      term_of term)
  | P.V2_mints_asset_at_least { symbol; token; bound; _ } -> (
      let* cs = operand_bytes b ~span ~operands symbol in
      let* tn = operand_bytes b ~span ~operands token in
      let* term =
        mint_leg b ~context_var ~operands ~span ~asset:(cs, tn) ~bound
          ~reject_message:
            "pascard-value: minted quantity of the asset is below the \
             bound (or a malformed mint shape appeared)"
          ~success
      in
      term_of term)
  | P.V2_mints_asset_exactly { symbol; token; quantity; _ } -> (
      let* cs = operand_bytes b ~span ~operands symbol in
      let* tn = operand_bytes b ~span ~operands token in
      let* term =
        mint_exact_leg b ~context_var ~operands ~span ~asset:(cs, tn)
          ~quantity
          ~reject_message:
            "pascard-value: minted quantity of the asset deviates from \
             the exact requirement (or a malformed mint shape appeared)"
          ~success
      in
      term_of term)
  | P.V2_spends_asset_at_least { symbol; token; bound; _ } -> (
      let* cs = operand_bytes b ~span ~operands symbol in
      let* tn = operand_bytes b ~span ~operands token in
      let* term =
        input_sum_leg b ~context_var ~operands ~span ~asset:(cs, tn) ~bound
          ~reject_message:
            "pascard-value: asset quantity across spent inputs is below \
             the bound (or a malformed ledger shape appeared)"
          ~success
      in
      term_of term)
  | P.V2_own_hash_is { expected; _ } -> (
      (* I-P lane (gap-closure 2026-10-03): bytewise equality of the
         running script's own credential payload (derived by the prologue
         walk from the transaction context) against the declared
         credential operand. Equality is bytewise on the credential
         payload; every malformed shape fails closed in the walk. *)
      let* expected_term = operand_bytes b ~span ~operands expected in
      let reject =
        reject_t b
          "pascard-identity: the running script's own credential is not \
           the declared credential (or the spending context's own \
           reference did not resolve to a script credential)"
      in
      let term =
        own_hash_term b ~context_var ~reject (fun own ->
          equals_bytes_term b ~left:own
            ~right_term:(bytes_term_of b expected_term)
            (fun eq -> C.TIf (v b eq, success, reject)))
      in
      term_of term)
  | other ->
      Error
        (located_diagnostic ~code:placement_code ~span
           ~message:
             (Printf.sprintf
                "%s is not a value predicate (internal: the scan and the \
                 leg builder disagree over %s)"
                placement_code (pretty_predicate_name other)))

(** The effective purpose under the repo's source-wins convention
    (DEF-H-07): the program's own declaration wins; a caller override
    applies only when the program declares none; neither defaults to
    Spending — exactly [Canonical_v2.admit_canonical_typed]. *)
let effective_purpose
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    (program : P.v2_program) : Cabol_kernel.Script_context.purpose =
  match program.P.purpose, purpose with
  | Some declared, _ -> declared
  | None, Some override -> override
  | None, None -> Cabol_kernel.Script_context.Spending

(** Placement / purpose checks for the value route. An empty list admits
    the program; operand shape checks ran at resolve time, datum-field
    indexability runs in [check_program]. A non-Spending EFFECTIVE purpose
    refuses located (PASC-P5-E013) — including a source-declared
    [purpose minting] with value predicates, which would otherwise compile
    silently into a Spending-gated residual the CLI can never satisfy. *)
let purpose_diagnostics
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    (program : P.v2_program) : B.Diagnostic.t list =
  match effective_purpose ~purpose program with
  | Cabol_kernel.Script_context.Spending -> []
  | _ ->
      [
        located_diagnostic ~code:"PASC-P5-E013" ~span:program.P.span
          ~message:"v2 canonical residuals support only Spending purpose";
      ]

(** [Ok body] — the flat value body as CPS, or the located refusal list. *)
let build_body b ~(program : P.v2_program) :
    (C.term, B.Diagnostic.t list) result =
  let rejects =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_value_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  match program.P.parameters with
  | [] ->
      Error
        [
          located_diagnostic ~code:placement_code ~span:program.P.span
            ~message:"the value route needs the ScriptContext parameter";
        ]
  | context_binding :: _ ->
      let context_var = context_binding.P.spelling in
      let bytes_fields, int_fields = datum_needs rejects in
      let rec chain operands = function
        | [] -> Cps_builder.halt b.sp (unit_t b)
        | leg :: rest -> (
            let success = chain operands rest in
            match leg_of_predicate b ~context_var ~operands ~success leg with
            | Ok term -> term
            | Error diagnostic -> raise (Leg_error diagnostic))
      in
      (* I-P lane (gap-closure 2026-10-03): the own-credential operand
         decodes once (own-hash prologue), then datum operands decode once
         (datum prologue), then the legs chain. Programs without own-hash
         operands keep the previous lowering shape byte for byte. *)
      let own_needed =
        List.exists (fun (pred, _) -> predicate_uses_own_hash pred) rejects
      in
      let finish ~bytes_vars ~int_vars ~own =
        chain { bytes_vars; int_vars; own } rejects
      in
      let datum_stage ~own =
        if bytes_fields = [] && int_fields = [] then
          (* No datum operands: no prologue, no Spending-datum decode. *)
          finish ~bytes_vars:[] ~int_vars:[] ~own
        else
          datum_prologue b ~context_var ~records:program.P.records
            ~bytes_fields ~int_fields
            ~reject:
              (reject_t b
                 "pascard-value: a datum operand could not be decoded \
                  (missing or malformed field)")
            (fun ~bytes_vars ~int_vars -> finish ~bytes_vars ~int_vars ~own)
      in
      let term =
        if own_needed then
          own_hash_term b ~context_var
            ~reject:
              (reject_t b
                 "pascard-identity: the spending context's own reference \
                  did not resolve to the running script's credential")
            (fun own -> datum_stage ~own:(Some own))
        else datum_stage ~own:None
      in
      (try Ok term with Leg_error d -> Error [ d ])

(** Compile the value route: placement + purpose + datum-index checks,
    then CPS assembly, the S-02 purpose gate, and [compile_from_cps]
    under the canonical residual mode. The source map derives from the
    per-leg [TLocated] spans (the backend's derived-locations path). *)
let compile_program ?config
    ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Compile.compile_outcome =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose_checks = purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_value -> []
    | No_value_predicates -> []
    | Refuse (span, message) -> [ located_diagnostic ~code:placement_code ~span ~message ]
  in
  let rejects =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_value_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let datum_checks = check_datum_operands ~records:program.P.records rejects in
  match (purpose_checks, placement, datum_checks) with
  | [], [], [] -> (
      let b = make_builder ~filename in
      match build_body b ~program with
      | Error diagnostics -> error_outcome diagnostics
      | Ok body ->
          let context_var =
            match program.P.parameters with
            | binding :: _ -> binding.P.spelling
            | [] -> "ctx"
          in
          let cps =
            Cps_builder.program
              ~name:program.P.name
              ~params:[ context_var ]
              ~body:(C.TLocated (loc_of_span program.P.span, body))
              ()
          in
          let gated =
            B.Purpose_gate.gate_program
              ~reject:"pascard-value: the ScriptContext purpose does not \
                       match the declared Spending gate"
              ~purpose:
                (B.Purpose_gate.of_kernel_purpose
                   Cabol_kernel.Script_context.Spending)
              cps
          in
          let base =
            Option.value config ~default:(B.Backend_config.default ())
          in
          let config =
            {
              base with
              language_id;
              language_version;
              pretty = true;
              emit_source_map = true;
              residual_mode = Some B.Backend_artifacts.Residual;
            }
          in
          let input : B.Backend_input.t =
            {
              B.Backend_input.program = gated;
              source_files = [ { path = filename; content = Some source } ];
              field_strategy = B.Backend_input.No_fields;
              language_id;
              language_version;
              purpose = Some Cabol_kernel.Script_context.Spending;
              source_map_locs =
                Some
                  {
                    Backend_input.loc_map = [];
                    use_locs = [];
                    use_site_names = [];
                    output_file;
                  };
            }
          in
          B.Compile.compile_from_cps config input)
  | purpose, placement, datum ->
      error_outcome (purpose @ placement @ datum)

(** Check admission without building artifacts. *)
let check_program ~(purpose : Cabol_kernel.Script_context.purpose option)
    ~(filename : string) ?output_file ~source (program : P.v2_program) :
    B.Diagnostic.t list =
  let _ = filename and _ = output_file and _ = source in
  let purpose_checks = purpose_diagnostics ~purpose program in
  let placement =
    match scan_program program with
    | Route_value | No_value_predicates -> []
    | Refuse (span, message) ->
        [ located_diagnostic ~code:placement_code ~span ~message ]
  in
  let rejects =
    List.filter_map
      (function
        | P.V2_require (pred, span) when is_value_predicate pred ->
            Some (pred, span)
        | _ -> None)
      program.P.body
  in
  let datum_checks = check_datum_operands ~records:program.P.records rejects in
  purpose_checks @ placement @ datum_checks
