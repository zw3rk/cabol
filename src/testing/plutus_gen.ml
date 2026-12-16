open Cabol_uplc
module U = Uplc_ast
open Rose_tree

let bytes_cmp = Bytes.compare
let bytes_of_int_list xs =
  Bytes.init (List.length xs) (fun i -> Char.chr (List.nth xs i))

let dedup_by eq xs = List.filteri (fun i x -> not (List.exists (eq x) (List.take i xs))) xs
let dedupz xs = dedup_by Z.equal xs

(* ---------------- Value maps ---------------- *)

type value_map = (bytes * (bytes * Z.t) list) list

let value_empty = []

let normalize_tokens toks =
  let toks = List.sort (fun (a, _) (b, _) -> bytes_cmp a b) toks in
  let rec go acc = function
    | [] -> List.rev acc
    | (k, q) :: rest ->
        let same, rest = List.partition (fun (k', _) -> bytes_cmp k k' = 0) rest in
        let total = List.fold_left (fun s (_, q') -> Z.add s q') q same in
        if Z.equal total Z.zero then go acc rest else go ((k, total) :: acc) rest
  in
  go [] toks

let normalize_value entries =
  let entries = List.map (fun (p, toks) -> (p, normalize_tokens toks)) entries in
  let entries = List.sort (fun (a, _) (b, _) -> bytes_cmp a b) entries in
  let rec go acc = function
    | [] -> List.rev acc
    | (p, toks) :: rest ->
        let same, rest = List.partition (fun (p', _) -> bytes_cmp p p' = 0) rest in
        let merged = normalize_tokens (toks @ List.concat (List.map snd same)) in
        if merged = [] then go acc rest else go ((p, merged) :: acc) rest
  in
  go [] entries

let is_canonical_value v =
  let rec sorted_tokens = function
    | [] -> false
    | [ (_, q) ] -> not (Z.equal q Z.zero)
    | (k1, q1) :: ((k2, _) :: _ as tail) ->
        bytes_cmp k1 k2 < 0 && not (Z.equal q1 Z.zero) && sorted_tokens tail
  in
  let rec sorted_pols = function
    | [] -> true
    | [ (_, toks) ] -> sorted_tokens toks
    | (p1, t1) :: ((p2, _) :: _ as tail) ->
        bytes_cmp p1 p2 < 0 && sorted_tokens t1 && sorted_pols tail
  in
  sorted_pols v

let ada_of_value v =
  match List.assoc_opt (Bytes.of_string "") v with
  | None -> Z.zero
  | Some toks -> (
      match List.assoc_opt (Bytes.of_string "") toks with None -> Z.zero | Some q -> q)

let value_with_ada q =
  if Z.equal q Z.zero then value_empty
  else [ (Bytes.of_string "", [ (Bytes.of_string "", q) ]) ]

let value_to_data v =
  U.Map
    (List.map
       (fun (p, toks) -> (U.B p, U.Map (List.map (fun (t, q) -> (U.B t, U.I q)) toks)))
       v)

(* Quantity shrink toward 0 through 1, halving. *)
let rec qty_tree q =
  let cands =
    if Z.equal q Z.zero then []
    else
      [ Z.zero; Z.one; Z.div q (Z.of_int 2); Z.sub q Z.one ]
      |> List.filter (fun c -> Z.compare c Z.zero >= 0 && Z.compare c q < 0)
      |> dedupz
  in
  Node (q, Seq.map qty_tree (List.to_seq cands))

let rec value_tree (v : value_map) =
  let is_ada_pol p = Bytes.length p = 0 in
  let drop_policy p = List.filter (fun (p', _) -> bytes_cmp p p' <> 0) v in
  let drop_token p t =
    v
    |> List.map (fun (p', toks) ->
           if bytes_cmp p p' = 0 then
             (p', List.filter (fun (t', _) -> bytes_cmp t t' <> 0) toks)
           else (p', toks))
    |> List.filter (fun (_, toks) -> toks <> [])
  in
  let with_qty p t qv =
    v
    |> List.map (fun (p', toks) ->
           if bytes_cmp p p' <> 0 then (p', toks)
           else
             (p',
              toks
              |> List.map (fun (t', q') -> if bytes_cmp t t' = 0 then (t', qv) else (t', q'))
              |> List.filter (fun (_, q'') -> not (Z.equal q'' Z.zero))))
    |> List.filter (fun (_, toks) -> toks <> [])
  in
  let drop_children =
    (* non-ADA policies/tokens drop before the ADA entry *)
    let ordered =
      List.filter (fun (p, _) -> not (is_ada_pol p)) v
      @ List.filter (fun (p, _) -> is_ada_pol p) v
    in
    List.concat_map
      (fun (p, toks) ->
        if is_ada_pol p then List.map (fun (t, _) -> drop_token p t) toks
        else drop_policy p :: List.map (fun (t, _) -> drop_token p t) toks)
      ordered
  in
  let qty_children =
    List.concat_map
      (fun (p, toks) ->
        List.concat_map
          (fun (t, q) ->
            let Node (_, qcs) = qty_tree q in
            List.of_seq qcs |> List.map (fun qc -> with_qty p t (root qc)))
          toks)
      v
  in
  Node (v, Seq.map value_tree (List.to_seq (drop_children @ qty_children)))

let gen_value r =
  let ada_qty = Gen.next_int_in_range r ~lo:0 ~hi:2_000_000 in
  let n_pol = Gen.next_int_in_range r ~lo:0 ~hi:2 in
  let mk_pol () =
    let p =
      bytes_of_int_list
        (List.init 28 (fun _ -> Gen.next_int_in_range r ~lo:1 ~hi:255))
    in
    let n_tok = Gen.next_int_in_range r ~lo:1 ~hi:2 in
    let toks =
      List.init n_tok (fun _ ->
          let t =
            bytes_of_int_list
              (List.init 8 (fun _ -> Gen.next_int_in_range r ~lo:1 ~hi:255))
          in
          let q = Gen.next_int_in_range r ~lo:0 ~hi:100 in
          (t, Z.of_int q))
    in
    (p, toks)
  in
  let pols = List.init n_pol (fun _ -> mk_pol ()) in
  let entries =
    normalize_value ((Bytes.of_string "", [ (Bytes.of_string "", Z.of_int ada_qty) ]) :: pols)
  in
  value_tree entries

(* ---------------- hashes ---------------- *)

let gen_hash28 = Gen.bytes_fixed 28
let gen_pkh = gen_hash28
let gen_policy_id = Gen.bytes_fixed 28

(* ---------------- validity ranges ---------------- *)

type bound = Neg_inf | Finite of Z.t * bool | Pos_inf

type validity_range = { lower : bound; upper : bound }

let validity_ok { lower; upper } =
  match (lower, upper) with
  | Finite (l, _), Finite (u, _) -> Z.compare l u <= 0
  | _ -> true

let rec validity_tree target_lo l u =
  (* Lower shrinks toward [target_lo] (never above [u]); upper
     shrinks toward [l] (never below it): [lower <= upper] always. *)
  let lower_cands =
    if Z.equal l target_lo then []
    else
      [ target_lo;
        Z.add target_lo (Z.div (Z.sub l target_lo) (Z.of_int 2));
        Z.sub l Z.one ]
      |> List.filter (fun c ->
             Z.compare c target_lo >= 0 && Z.compare c l < 0 && Z.compare c u <= 0)
      |> dedupz
  in
  let upper_cands =
    if Z.equal u l then []
    else
      [ l; Z.add l (Z.div (Z.sub u l) (Z.of_int 2)); Z.sub u Z.one ]
      |> List.filter (fun c -> Z.compare c l >= 0 && Z.compare c u < 0)
      |> dedupz
  in
  Node
    ( { lower = Finite (l, true); upper = Finite (u, false) },
      Seq.append
        (Seq.map (fun l' -> validity_tree target_lo l' u) (List.to_seq lower_cands))
        (Seq.map (fun u' -> validity_tree target_lo l u') (List.to_seq upper_cands)) )

let gen_validity_range () r =
  let l = Gen.next_int_in_range r ~lo:0 ~hi:2000 in
  let span = Gen.next_int_in_range r ~lo:0 ~hi:2000 in
  validity_tree Z.zero (Z.of_int l) (Z.of_int (l + span))

let gen_validity_range_with_deadline ~deadline r =
  let d = if Z.fits_int deadline then Z.to_int deadline else 0 in
  let l = Gen.next_int_in_range r ~lo:(d - 1000) ~hi:(d + 1000) in
  let span = Gen.next_int_in_range r ~lo:0 ~hi:2000 in
  validity_tree (Z.of_int (d - 1000)) (Z.of_int l) (Z.of_int (l + span))

(* ---------------- tree combinators ---------------- *)

(* ---------------- TxOut ---------------- *)

type tx_out = { address : bytes; value : value_map; datum : U.data option }

let gen_tx_out r =
  let at = gen_hash28 r in
  let vt = gen_value r in
  Rose_tree.map
    (fun (a, v) -> { address = a; value = v; datum = None })
    (pair at vt)

(* ---------------- ScriptContext ---------------- *)

type script_context = {
  tx_id : bytes;
  signatories : bytes list;
  validity : validity_range;
  outputs : tx_out list;
  inputs : tx_out list;
  fee : Z.t;
  mint : value_map;
  datum : U.data option;
  redeemer : U.data;
}

let constr tag fields = (U.Constr (Z.of_int tag, fields) : U.data)
let nothing = constr Cabol_common.Plutus_v3.Maybe.nothing_tag []
let just d = constr Cabol_common.Plutus_v3.Maybe.just_tag [ d ]

let tx_out_to_data o =
  let module P = Cabol_common.Plutus_v3 in
  let addr = constr 0 [ constr 0 [ U.B o.address ]; nothing ] in
  let datum_field =
    match o.datum with
    | None -> constr P.OutputDatum.no_datum_tag []
    | Some d -> constr P.OutputDatum.inline_datum_tag [ d ]
  in
  constr P.TxOut.constr_tag [ addr; value_to_data o.value; datum_field; nothing ]

let bound_to_data = function
  | Neg_inf ->
      constr Cabol_common.Plutus_v3.Interval.Bound.constr_tag
        [ constr Cabol_common.Plutus_v3.Interval.Extended.neg_inf_tag []; constr 0 [] ]
  | Pos_inf ->
      constr Cabol_common.Plutus_v3.Interval.Bound.constr_tag
        [ constr Cabol_common.Plutus_v3.Interval.Extended.pos_inf_tag []; constr 0 [] ]
  | Finite (t, closed) ->
      constr Cabol_common.Plutus_v3.Interval.Bound.constr_tag
        [ constr Cabol_common.Plutus_v3.Interval.Extended.finite_tag [ U.I t ];
          constr (if closed then 1 else 0) [] ]

let context_to_data (c : script_context) =
  let module P = Cabol_common.Plutus_v3 in
  let txin o = constr 0 [ constr 0 [ U.B c.tx_id; U.I Z.zero ]; tx_out_to_data o ] in
  let txinfo =
    constr P.TxInfo.constr_tag
      [ U.DataList (List.map txin c.inputs);
        U.DataList [];
        U.DataList (List.map tx_out_to_data c.outputs);
        U.I c.fee;
        value_to_data c.mint;
        U.DataList [];
        U.Map [];
        constr P.Interval.constr_tag
          [ bound_to_data c.validity.lower; bound_to_data c.validity.upper ];
        U.DataList (List.map (fun s -> U.B s) c.signatories);
        U.Map [];
        U.Map [];
        U.B c.tx_id;
        U.Map [];
        U.DataList [];
        nothing;
        nothing ]
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ U.B c.tx_id; U.I Z.zero ];
        (match c.datum with None -> nothing | Some d -> just d) ]
  in
  constr P.ScriptContext.constr_tag [ txinfo; c.redeemer; script_info ]

(* ---------------- user Constr / Data ---------------- *)

let rec constr_tree tag field_trees =
  Node
    ( constr tag (List.map root field_trees),
      Seq.append
        (if tag > 0 then Seq.return (constr_tree (tag - 1) field_trees)
         else Seq.empty)
        (Seq.concat
           (Seq.map
              (fun (i, t) ->
                Seq.map
                  (fun c ->
                    constr_tree tag
                      (List.mapi (fun j t' -> if j = i then c else t') field_trees))
                  (children t))
              (List.to_seq (List.mapi (fun i t -> (i, t)) field_trees)))) )

let gen_constr ~tag field_gens r =
  constr_tree tag (List.map (fun g -> g r) field_gens)

let gen_variant branches r =
  let branches = List.sort (fun (a, _) (b, _) -> compare a b) branches in
  match branches with
  | [] -> invalid_arg "Plutus_gen.gen_variant: empty"
  | [ (tag, fgens) ] -> gen_constr ~tag fgens r
  | _ ->
      let idx = Gen.next_int_in_range r ~lo:0 ~hi:(List.length branches - 1) in
      let tags = List.mapi (fun i (tag, fgens) -> (i, tag, fgens)) branches in
      let chosen = List.find (fun (i, _, _) -> i = idx) tags in
      let _, ctag, cfgens = chosen in
      let Node (v, cs) = gen_constr ~tag:ctag cfgens r in
      let others =
        tags
        |> List.filter (fun (i, _, _) -> i <> idx)
        |> List.map (fun (_, tag, fgens) -> gen_constr ~tag fgens r)
      in
      Node (v, Seq.append (List.to_seq others) cs)

let rec data_list_tree trees =
  Node
    ( U.DataList (List.map root trees),
      Seq.append
        (Seq.map
           (fun i -> data_list_tree (List.filteri (fun j _ -> j <> i) trees))
           (List.to_seq (List.init (List.length trees) (fun i -> i))))
        (Seq.concat
           (Seq.map
              (fun (i, t) ->
                Seq.map
                  (fun c ->
                    data_list_tree
                      (List.mapi (fun j t' -> if j = i then c else t') trees))
                  (children t))
              (List.to_seq (List.mapi (fun i t -> (i, t)) trees)))) )

let rec gen_data ~depth r =
  if depth <= 0 then
    Gen.one_of
      [ Gen.map (fun n -> U.I (Z.of_int n)) (Gen.int_range ~lo:(-100) ~hi:100);
        Gen.map (fun bs -> U.B bs) (Gen.bytes_range ~lo:0 ~hi:16) ]
      r
  else
    match Gen.next_int_in_range r ~lo:0 ~hi:4 with
    | 0 -> Gen.map (fun n -> U.I (Z.of_int n)) (Gen.int_range ~lo:(-100) ~hi:100) r
    | 1 -> Gen.map (fun bs -> U.B bs) (Gen.bytes_range ~lo:0 ~hi:16) r
    | 2 ->
        let n_fields = Gen.next_int_in_range r ~lo:0 ~hi:3 in
        let tag = Gen.next_int_in_range r ~lo:0 ~hi:2 in
        gen_constr ~tag
          (List.init n_fields (fun _ -> fun rr -> gen_data ~depth:(depth - 1) rr))
          r
    | 3 ->
        let n = Gen.next_int_in_range r ~lo:0 ~hi:3 in
        data_list_tree (List.init n (fun _ -> gen_data ~depth:(depth - 1) r))
    | _ ->
        let n = Gen.next_int_in_range r ~lo:0 ~hi:2 in
        let entries =
          List.init n (fun _ ->
              (root (gen_data ~depth:(depth - 1) r), root (gen_data ~depth:(depth - 1) r)))
        in
        Node (U.Map entries, Seq.empty)
