(** In-memory CABOL → UPLC compile, used by the LSP's
    [cabol.compileToUplc] executeCommand handler. *)

type ok = {
  uplc : string;
  sourcemap : string;
}

type midnight_ok = {
  backend_mode : string;
  backend_mode_policy : string;
  compact : string;
  midnight_ir : string;
  midnight_abi : string;
  midnight_preview_summary : string;
  proof_plan : string;
  direct_zkir_plan : string;
  direct_zkir_boundary : string;
  direct_zkir_draft : string;
  direct_zkir_wire_program : string;
  direct_zkir_encoder_input : string;
  direct_zkir_official_emitter : string;
  direct_zkir_official_emitter_map : string;
  direct_zkir_official_text : string;
  direct_zkir_raw_preview : string;
  direct_zkir_raw_preview_maps : (string * string) list;
  direct_zkir_raw_preview_programs : (string * string) list;
  direct_zkir_raw_encoder : string;
  direct_zkir_raw_encoder_programs : (string * string) list;
  direct_zkir_raw_text_candidate : string;
  direct_zkir_raw_text_candidate_files : (string * string) list;
  direct_zkir_raw_text_candidate_maps : (string * string) list;
  direct_zkir_raw_artifact : string;
  direct_zkir_raw_artifact_files : (string * string) list;
  direct_zkir_raw_artifact_maps : (string * string) list;
  direct_zkir_comparison : string;
  diagnostics : Cabol_midnight.Midnight_ir.diagnostic list;
  diagnostics_json : string;
}

type error =
  | Parse_error of Cabol_parser.Parse.parse_error
  | Target_error of string
  (** Lowering-stage failure ([Cabol_cir.lower_program] diagnostics).
      The constructor name and its ["cps"] machine stage are retained
      for LSP clients; the payload is the Cardano-IR lowering text. *)
  | Cps_error of string
  | Codegen_error of string
  | Frontend_error of string
  (** Legacy flattened sibling-frontend failure; retained for
      machine-JSON compatibility. Prefer [Frontend_diagnostics]. *)
  | Frontend_diagnostics of Cabol_backend.Diagnostic.t list
  (** Sibling-frontend parse/check/lowering failure, dispatched by
      filename through [Frontend_adapter], as structured backend
      diagnostics (spans, codes, notes, help, related spans
      preserved). Machine stage ["frontend"] with the first
      diagnostic's file/line/column/code populated. *)
  | Midnight_diagnostics_error of
      Cabol_midnight.Checked_input.diagnostic list
  (** Sibling-frontend Midnight admission failure (source claiming
      no MIDNIGHT-ZKIR-V1 target, or failing its family's Midnight
      checker), dispatched by filename through [Frontend_adapter].
      Machine stage ["frontend"] with the first diagnostic's
      file/line/column/code populated. *)

(** The Target_error payload produced when a MIDNIGHT-ZKIR-V1 document is
    compiled through the UPLC path; names the Midnight command to use. *)
val cardano_required_error : string

(** Machine-shaped JSON rendering of an [error] for the LSP errors[] leg
    (MZK-N G3): [stage] + [message] always present, plus structured
    [file]/[line]/[column]/[code] fields — populated for [Parse_error],
    [null] otherwise. Consumers assert fields, never prose. *)
val error_to_machine_json : error -> Yojson.Safe.t

(** Compile the given source content as if it were [filename]. Returns
    the textual UPLC plus the Source Map V3 JSON, or an [error] tagging
    which stage failed. Always uses O1; no validator chain (the LSP
    [Diagnostics.analyze_document] already runs the full chain on
    document changes). Dispatch is by filename extension through
    [Frontend_adapter]: [.cabol] keeps the CABOL route byte-for-byte;
    the sibling extensions compile through their frontend's
    [Cardano_ir] route at the same O1 level with source maps. *)
val compile_to_uplc :
  filename:string -> string -> (ok, error) result

(** Compile a MIDNIGHT-ZKIR-V1 source document to the in-memory
    frontend artifacts useful to editors: the explicit preview backend
    mode and backend policy JSON, rendered Compact, Midnight IR JSON,
    the standalone CABOL-owned Midnight ABI JSON, a compact LSP preview
    summary with artifact names, backend readiness, and machine diagnostics,
    the CABOL-owned
    proof-plan JSON, the CABOL-owned direct-ZKIR plan JSON, the
    CABOL-owned proof-boundary JSON, the CABOL-owned direct-ZKIR draft
    instruction JSON, the CABOL-owned direct-ZKIR wire-program JSON, the
    CABOL-owned typed official-direct emitter model JSON, its
    source-map/reference JSON, the CABOL-owned direct-ZKIR raw-preview JSON, the in-memory raw-preview map/program
    sidecars, the CABOL-owned experimental raw-encoder JSON and sidecars,
    the CABOL-owned experimental raw text candidate JSON and text/map
    sidecars, the CABOL-owned experimental direct raw-artifact JSON and
    sidecars, the CABOL-owned direct-ZKIR comparison JSON, and diagnostics.
    This does not invoke Compact or write ZKIR/key artifacts; [cabol compile]
    owns filesystem/toolchain generation. *)
val compile_to_midnight :
  filename:string -> string -> (midnight_ok, error) result
