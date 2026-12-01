(** Narrow adapter from CABOL's checked Midnight lowering into the typed
    first-wave public-Boolean checked input. Unsupported CABOL shapes stay on
    the existing CABOL route; malformed references inside this subset fail. *)

type result =
  | Outside_subset
  | Invalid of Checked_input.diagnostic list
  | Checked of Checked_input.checked

val of_ir : Midnight_ir.t -> result
