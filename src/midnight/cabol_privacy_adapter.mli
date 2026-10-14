(** Narrow adapter from CABOL's checked Midnight lowering into the typed
    privacy input. Unsupported CABOL shapes (maps, arithmetic, loops,
    private valued returns, unenrolled host calls, non-scalar types) stay on
    the existing CABOL route; malformed references inside this subset fail. *)

type result =
  | Outside_subset
  | Invalid of Privacy_input.diagnostic list
  | Checked of Privacy_input.checked

val of_ir : Midnight_ir.t -> result
