(** Internal capability-by-route ledger for enrolled PasCard public sources. *)

type purpose_claim = Enforced of Cabol_kernel.Script_context.purpose

type enrolled = {
  id : string;
  rel_source : string;
  required_purpose : Cabol_kernel.Script_context.purpose;
  parsed_purposes : Cabol_kernel.Script_context.purpose list;
  claim : purpose_claim;
}

val enrolled : enrolled list
