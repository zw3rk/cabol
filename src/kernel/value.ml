(** KERN-005 — sparse multi-asset Value algebra (implementation).

    Representation:
    - [lovelace] — explicit ADA field ([Z.t] internally)
    - [assets] — [Map] from [asset_class] → [Z.t], zeros omitted

    See [value.mli] for the lovelace encoding decision. *)

type asset_class = {
  policy : Types.Policy_id.t;
  name : Types.Token_name.t;
}

module Asset_class = struct
  type t = asset_class

  let compare a b =
    match Types.Policy_id.compare a.policy b.policy with
    | 0 -> Types.Token_name.compare a.name b.name
    | c -> c

  let equal a b =
    Types.Policy_id.equal a.policy b.policy
    && Types.Token_name.equal a.name b.name
end

module Asset_map = Map.Make (Asset_class)

type t = {
  lovelace : Z.t;
  assets : Z.t Asset_map.t;
}

let zero = { lovelace = Z.zero; assets = Asset_map.empty }

(** Keep only non-zero asset entries. *)
let drop_zero_assets (m : Z.t Asset_map.t) : Z.t Asset_map.t =
  Asset_map.filter (fun _ q -> not (Z.equal q Z.zero)) m

let normalize (v : t) : t =
  { lovelace = v.lovelace; assets = drop_zero_assets v.assets }

let of_lovelace (n : Types.Lovelace.t) : t =
  { lovelace = Types.Lovelace.to_z n; assets = Asset_map.empty }

let singleton (ac : asset_class) (qty : Types.Token_amount.t) : t =
  let z = Types.Token_amount.to_z qty in
  if Z.equal z Z.zero then zero
  else { lovelace = Z.zero; assets = Asset_map.singleton ac z }

let add (a : t) (b : t) : t =
  let lovelace = Z.add a.lovelace b.lovelace in
  let assets =
    Asset_map.merge
      (fun _ xa xb ->
        let qa = Option.value ~default:Z.zero xa in
        let qb = Option.value ~default:Z.zero xb in
        let s = Z.add qa qb in
        if Z.equal s Z.zero then None else Some s)
      a.assets b.assets
  in
  { lovelace; assets }

let scale (v : t) (factor : Types.Token_amount.t) : t =
  let f = Types.Token_amount.to_z factor in
  if Z.equal f Z.zero then zero
  else if Z.equal f Z.one then v
  else
    let lovelace = Z.mul v.lovelace f in
    let assets =
      Asset_map.fold
        (fun ac q acc ->
          let s = Z.mul q f in
          if Z.equal s Z.zero then acc else Asset_map.add ac s acc)
        v.assets Asset_map.empty
    in
    { lovelace; assets }

let negate (v : t) : t =
  let lovelace = Z.neg v.lovelace in
  let assets =
    Asset_map.map Z.neg v.assets
    |> drop_zero_assets
  in
  { lovelace; assets }

let lovelace (v : t) : Types.Lovelace.t =
  Types.Lovelace.of_z v.lovelace

let get (v : t) (ac : asset_class) : Types.Token_amount.t =
  match Asset_map.find_opt ac v.assets with
  | None -> Types.Token_amount.of_z Z.zero
  | Some z -> Types.Token_amount.of_z z

(** Quantity of [ac] in [v] as [Z.t] (missing = 0). *)
let qty (v : t) (ac : asset_class) : Z.t =
  match Asset_map.find_opt ac v.assets with
  | None -> Z.zero
  | Some z -> z

let leq (a : t) (b : t) : bool =
  Z.leq a.lovelace b.lovelace
  &&
  (* Every key in a or b: a[k] ≤ b[k]. Iterate union of domains. *)
  let check_key ac =
    Z.leq (qty a ac) (qty b ac)
  in
  Asset_map.for_all (fun ac _ -> check_key ac) a.assets
  && Asset_map.for_all
       (fun ac _ ->
         (* Keys only in b: a[k]=0 ≤ b[k] always if b[k] ≥ 0; if b negative
            and a missing, 0 ≤ negative is false — must check. *)
         if Asset_map.mem ac a.assets then true else check_key ac)
       b.assets

let contains (available : t) (required : t) : bool =
  leq required available

let equal (a : t) (b : t) : bool =
  Z.equal a.lovelace b.lovelace
  && Asset_map.equal Z.equal a.assets b.assets

(** Assets only (not lovelace), sorted by [Asset_class.compare] via the map. *)
let to_list (v : t) : (asset_class * Types.Token_amount.t) list =
  Asset_map.bindings v.assets
  |> List.map (fun (ac, z) -> (ac, Types.Token_amount.of_z z))

(** Fold over assets only (not lovelace), in [Asset_class.compare] order. *)
let fold (v : t) ~(init : 'a)
    ~(f : asset_class -> Types.Token_amount.t -> 'a -> 'a) : 'a =
  Asset_map.fold
    (fun ac z acc -> f ac (Types.Token_amount.of_z z) acc)
    v.assets init

let pp (fmt : Format.formatter) (v : t) : unit =
  Format.fprintf fmt "{lovelace=%a"
    (fun fmt z -> Format.pp_print_string fmt (Z.to_string z))
    v.lovelace;
  if Asset_map.is_empty v.assets then Format.fprintf fmt "; assets=[]}"
  else begin
    Format.fprintf fmt "; assets=[";
    let first = ref true in
    Asset_map.iter
      (fun ac z ->
        if not !first then Format.fprintf fmt "; ";
        first := false;
        Format.fprintf fmt "(%s,%s)↦%s"
          (Types.Policy_id.to_string ac.policy)
          (Types.Token_name.to_string ac.name)
          (Z.to_string z))
      v.assets;
    Format.fprintf fmt "]}"
  end

let to_string (v : t) : string = Format.asprintf "%a" pp v
