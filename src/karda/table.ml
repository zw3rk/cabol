(** Karda table / Value-shaped host IR.

    Rows carry [Cabol_kernel.Value.t] (sparse multi-asset). Host checks
    (lovelace leq, map/filter) are pure functions; compile path for the
    prototype smoke remains C00 accept — decision→CPS is a later milestone
    (see [PARALLEL-FE-TRACKS.md] C2).

    Not a full ArrayCore language. *)

open Cabol_kernel

(** One table row: opaque id + sparse Value payload. *)
type row = {
  id : string;
  value : Value.t;
}

type t = row list

let empty : t = []

(** Row with only a lovelace component. *)
let row_of_lovelace ~(id : string) ~(lovelace : int) : row =
  {
    id;
    value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace));
  }

let add_row (tbl : t) (r : row) : t = r :: tbl

(** Host: does [have] cover at least [need] lovelace? Uses [Value.leq]. *)
let lovelace_leq ~(need : int) (have : Value.t) : bool =
  let need_v = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int need)) in
  Value.leq need_v have

(** Same check on a row's value. *)
let row_lovelace_leq ~(need : int) (r : row) : bool =
  lovelace_leq ~need r.value

(** Pure host map over rows (ArrayCore map stub — no UPLC emit). *)
let map_rows (f : row -> row) (tbl : t) : t = List.map f tbl

(** Pure host filter (ArrayCore filter stub — no UPLC emit). *)
let filter_rows (f : row -> bool) (tbl : t) : t = List.filter f tbl

(** Extract lovelace as [int] for fixtures (truncates only if out of int range;
    test fixtures use small amounts). *)
let row_lovelace_int (r : row) : int =
  Z.to_int (Types.Lovelace.to_z (Value.lovelace r.value))
