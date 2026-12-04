(** Narrow adapter from CABOL's checked Midnight lowering into the typed
    privacy input. This is a trusted CABOL compatibility bridge only: it
    re-reads the legacy [compact_checked] strings produced by CABOL's own
    checked lowering (the same established seam as [Cabol_boolean_adapter]),
    never a family adapter. Sub-expressions carry the enclosing statement's
    span — that is the only original provenance available on this bridge,
    and no new AST frontend provenance is claimed; family routes must
    directly construct typed input. Unsupported CABOL shapes (maps,
    arithmetic, loops, private valued returns, unenrolled host calls,
    non-scalar types, unsigned linkage arguments) stay on the existing
    CABOL route; malformed enrolled shapes (callback arguments, missing
    or mistargeted RETURNING, bad references) and existing IR Error
    diagnostics fail as [Invalid]. *)

type result =
  | Outside_subset
  | Invalid of Privacy_input.diagnostic list
  | Checked of Privacy_input.checked

type contract_result =
  | Contract_outside
  | Contract_invalid of Privacy_input.diagnostic list
  | Typed_contract of Privacy_input.contract

(** Preserve CABOL's trusted typed extraction while leaving the privacy
    contract unchecked for a composing boundary. [of_ir] remains the ordinary
    privacy route and still applies [Privacy_input.check]. *)
val of_ir : Midnight_ir.t -> result
val contract_of_ir : Midnight_ir.t -> contract_result
