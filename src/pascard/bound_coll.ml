(** PASC-4 host bounded collections (fixture / reference model).

    Length-capped integer lists using [Cabol_kernel.Bounds] static bounds.
    Host map/filter/fold only — no CPS list decode yet. Threshold-treasury
    helpers produce residual-friendly scalars ([n_signers], sums). *)

module B = Cabol_kernel.Bounds

type t = {
  bound : B.static_bound;
  items : int list;
}

let make ~(name : string) ~(max_len : int) (items : int list) :
    (t, string) result =
  let bound = B.declare ~name ~max_len in
  match B.check_len bound (List.length items) with
  | Error r -> Error (Cabol_kernel.Rejection.to_string r)
  | Ok () -> Ok { bound; items }

let length (c : t) : int = List.length c.items
let items (c : t) : int list = c.items
let max_len (c : t) : int = c.bound.max_len
let bound_name (c : t) : string = c.bound.name

let map (f : int -> int) (c : t) : (t, string) result =
  make ~name:c.bound.name ~max_len:c.bound.max_len (List.map f c.items)

let filter (pred : int -> bool) (c : t) : (t, string) result =
  make ~name:c.bound.name ~max_len:c.bound.max_len (List.filter pred c.items)

let fold (f : int -> int -> int) (init : int) (c : t) : int =
  List.fold_left f init c.items

let sum (c : t) : int = fold ( + ) 0 c

(** Count of items with [x >= threshold] (multi-sig / treasury votes). *)
let count_geq ~(threshold : int) (c : t) : int =
  List.fold_left
    (fun acc x -> if x >= threshold then acc + 1 else acc)
    0 c.items

(** Treasury-style host decision: enough signers above min weight. *)
let threshold_met ~(min_weight : int) ~(need : int) (c : t) : bool =
  count_geq ~threshold:min_weight c >= need

(** Residual program: bind [n_signers = length] then require
    [need <= n_signers] (C02-shaped, no list in CPS). *)
let to_threshold_program ?(name = "PasCard-threshold-treasury")
    ~(need : int) (c : t) : Ast.program =
  let present = length c in
  {
    name;
    params = [ "ctx" ];
    body =
      Ast.Let
        ( "n_signers",
          Ast.Int present,
          Ast.Seq
            ( Ast.Require
                ( Ast.Le (Ast.Int need, Ast.Var "n_signers"),
                  "threshold-treasury: not enough signers" ),
              Ast.Accept ) );
    purpose = Some Cabol_kernel.Script_context.Spending;
    spending_view = None;
    redeemer = None;
    schema = None;
    types = [];
    functions = [];
  }
