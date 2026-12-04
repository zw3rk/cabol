(** Constr field projection from Plutus [Data] (S2 substrate; no FE TSelect). *)

module U = Cabol_uplc.Uplc_ast

type error = string

val unconstr : U.data -> (Z.t * U.data list, error) result
val field_at : U.data -> index:int -> (U.data, error) result
val field_int : U.data -> index:int -> (int, error) result
val field_bytes : U.data -> index:int -> (string, error) result
val tag_of : U.data -> (int, error) result
val vesting_deadline_ms : U.data -> (int, error) result
val vesting_beneficiary : U.data -> (string, error) result
