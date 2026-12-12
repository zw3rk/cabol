(** Wave 4d-2 — clean COBOL-85 → [Cabol_backend.Cardano_ir] lowering.

    Opt-in only ([--backend=cardano-ir]); the legacy CPS pipeline remains
    the default for [.cabol] and is untouched. The validated COBOL-85 AST
    (parser walk + [Cabol_cps.Transform_validate] diagnostics preserved by
    the caller) lowers here:

    - LINKAGE records ([01]/[05] groups, [PIC]/[USAGE] leaves, [TAG],
      [OPTIONAL], [OCCURS DYNAMIC], [REDEFINES]) map to [Cardano_ir.ty]
      ([TRecord]/[TVariant]/[TOption]/[TInt]/[THash28]/[THash32]/
      [TAssetName]/[TBytes]/[TList]/[TOpaqueData]) projected from
      [EDatum]/[ERedeemer] and the ledger accessors.
    - Mutable [WORKING-STORAGE] leaves thread through one state tuple
      ([ELet]/[EIf]/[EMatchVariant]/[EFold]/[EForRange] state updates).
    - [PERFORM <paragraph>] lowers to [fn_decl] + [ECall];
      [PERFORM VARYING]/[PERFORM ... TIMES] to [EForRange];
      [EVALUATE]/[EVALUATE MATCHING] to [EIf]/[EMatchVariant].
    - [CALL "<intrinsic>"] lowers the supported Plutus V3 intrinsic
      catalog directly to [Cardano_ir] nodes.

    Any construct this lowering cannot yet map raises
    [CBL-CIR-FALLBACK] — an explicit located diagnostic, never a silent
    miscompile. The fallback root causes are the differential gate's
    recorded remainder. *)

(** Diagnostic code emitted for every unmapped construct. *)
val fallback_code : string

(** Lower a validated CABOL program to a [Cardano_ir.program].
    [Error] carries exactly one [CBL-CIR-FALLBACK] diagnostic (the first
    unmapped construct, with its source location and root cause). *)
val lower_program :
  ?source_path:string ->
  Cabol_common.Ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result

(** Lower and validate ([Cardano_ir.validate]); same fallback contract. *)
val lower_and_validate :
  ?source_path:string ->
  Cabol_common.Ast.program ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t list) result
