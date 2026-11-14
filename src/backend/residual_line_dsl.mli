(** The shared core of the FE residual line DSLs (adversarial review
    2026-08-21, S5 dedup).

    PasCard, AdaBasic and CardaLog each carry a line-oriented "residual SC"
    surface — a small requirement language lowered through
    {!Residual_sc_fragment} and {!Residual_sc_pred} into one residual UPLC
    program. The three forks grew copy-paste duplicates of everything below
    the grammar: hex decoding, mode selection, the mint/purity guards, and
    the fragment plumbing of the shared routes. This module is the ONE place
    that core lives; each FE keeps only its dialect's grammar and a thin
    wrapper that names its own keywords in diagnostics.

    It also owns two policy fixes from the review:

    - S4: the residual-vs-fixture-residual stamp is selected by a PARSED
      [MODE RESIDUAL] / [MODE FIXTURE-RESIDUAL] directive (Karda's model),
      never by sniffing comment substrings.
    - S2/S6: the residual routes refuse exactly what the structured routes
      refuse — a minting leg mixed with a spending leg is a located refusal
      naming both requirements, never a silently dropped requirement, and
      no route may raise [Invalid_argument] past its caller: unsupported
      combinations come back as located diagnostics. *)

(** {2 Token helpers} *)

(** Decode an even-length hex string into bytes; [None] if the length is
    odd, zero, or a pair is not hexadecimal. Previously triplicated verbatim
    in the three FE forks. *)
val decode_hex : string -> bytes option

(** Strip one pair of enclosing double quotes; unchanged otherwise.
    The AdaBasic/CardaLog forks' [strip_q]. *)
val strip_q_double : string -> string

(** Strip one pair of enclosing single OR double quotes; unchanged
    otherwise. The PasCard fork's [strip_q]. *)
val strip_q_any : string -> string

(** {2 The MODE directive (S4)} *)

(** A parsed [MODE …] directive: which residual mode the source declared,
    and on which 1-based line. *)
type mode_directive = {
  directive_mode : Backend_artifacts.residual_mode;
  directive_line : int;
}

(** Interpret a MODE line's argument: [RESIDUAL] or [FIXTURE-RESIDUAL]
    (case-insensitive; hyphen or underscore). Anything else is an [Error]
    message the caller reports at the MODE line. *)
val mode_of_argument :
  string -> (Backend_artifacts.residual_mode, string) result

(** The outcome of scanning a program's numbered lines for MODE directives. *)
type mode_scan =
  | Mode_scan_ok of (int * string) list * mode_directive option
        (** The lines with every MODE line removed (numbering preserved),
            and the single directive found, if any. *)
  | Mode_scan_error of string * int
        (** A malformed or duplicated MODE directive, located at its line. *)

(** Pull the MODE lines out of a numbered line list. [mode_argument]
    recognises one line's dialect spelling and returns its argument text
    ([None] for every other line); the argument is validated by
    {!mode_of_argument}. At most one directive is allowed — a source states
    its mode once. *)
val scan_mode_lines :
  mode_argument:(string -> string option) ->
  (int * string) list ->
  mode_scan

(** Resolve the residual mode Karda-style: the caller's explicit flag wins
    alone, the source's directive alone, the default is [Residual] (today's
    general route), and a flag that DISAGREES with the directive is a
    located error naming both — never a silent pick. *)
val resolve_mode :
  caller:Backend_artifacts.residual_mode option ->
  directive:mode_directive option ->
  (Backend_artifacts.residual_mode, string * int option) result

(** {2 Route identity and route purity} *)

(** How a leg participates in the route-purity rules. The FE wrappers map
    their dialect's legs onto these classes; the messages below name legs
    through {!fe}. *)
type leg_class =
  | Leg_signer
  | Leg_valid
  | Leg_paid
  | Leg_count
  | Leg_mint
  | Leg_redeemer
  | Leg_always_accept
  | Leg_datum_deadline
  | Leg_datum_bound

(** The identity of one FE's residual route: everything the shared routes
    and messages need to vary per frontend. *)
type fe = {
  fe_id : string;
        (** "pascard" / "adabasic" / "cardalog" — scope, program and reject
            message prefix. *)
  fe_language_version : string;
  fe_diag_code : string;
        (** Diagnostic code for this route's refusals, e.g. ["PC-RESIDUAL-SC"]. *)
  fe_filename : string;
        (** Filename stamped into fragment sites, e.g.
            ["pascard-residual-sc.pascard"]. *)
  fe_leg_name : leg_class -> string;
        (** The dialect's spelling of a leg, for diagnostics. *)
}

(** The S2 refusal: a minting leg ([Leg_mint]) cannot be
    mixed with [offending] — it claims the Minting purpose while every
    spending leg gates Spending. The structured routes have always refused
    this ("minting predicates compose with each other only"); this message
    names BOTH requirements so the author knows what disagrees. *)
val mint_mix_message : fe -> offending:leg_class -> string

(** The refusal behind the old [Invalid_argument] crash: an always-accept
    leg states no condition and cannot carry company. *)
val always_accept_mix_message : fe -> string

(** {2 Located refusal outcomes} *)

(** Build the located refusal outcome every route returns instead of
    raising. [line] (1-based) becomes the primary span when the failure is
    about a particular line; columns span the whole line, as in the FE
    scanners. *)
val error_outcome :
  code:string ->
  language_id:string ->
  ?line:int ->
  ?filename:string ->
  string ->
  Compile.compile_outcome

(** Run one compile route, converting an escaping [Invalid_argument] — a
    scanner/compiler disagreement, not a source error — into a located
    refusal outcome instead of a CLI crash (S6). The FE-specific routes
    that still raise internally run under this boundary. *)
val guarding_route :
  code:string ->
  language_id:string ->
  ?filename:string ->
  (unit -> Compile.compile_outcome) ->
  Compile.compile_outcome

(** {2 Shared compile routes}

    The fragment plumbing of the three routes every FE fork duplicated:
    redeemer (FC02 message / FC06 hashlock), datum-deadline, and one-shot
    minting (FC04). The FE wrapper validates its dialect's combinations
    (naming its own keywords) and hands the route clean data; internal
    failures come back as located refusals, never exceptions. The happy
    paths are byte-identical to the previous per-fork builders. *)

(** FC02/FC06: exact redeemer message or sha256 preimage (hex already
    decoded by the wrapper), conjoined with literal signer legs. *)
val compile_redeemer_route :
  fe ->
  residual_mode:Backend_artifacts.residual_mode ->
  signers:string list ->
  ?message:string ->
  ?digest:bytes ->
  unit ->
  Compile.compile_outcome

(** [compile_redeemer_route] with an explicit optimization request for this call. *)
val compile_redeemer_route_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fe ->
  residual_mode:Backend_artifacts.residual_mode ->
  signers:string list ->
  ?message:string ->
  ?digest:bytes ->
  unit ->
  Compile.compile_outcome

(** W10-D008: deadline projected from the Spending datum, conjoined with
    the literal signer legs. [filename] (when [Some]) overrides the site
    filename (the PasCard fork's datum-deadline sites historically carry
    no extension). *)
val compile_datum_deadline_route :
  fe ->
  filename:string option ->
  residual_mode:Backend_artifacts.residual_mode ->
  signers:string list ->
  unit ->
  Compile.compile_outcome

(** [compile_datum_deadline_route] with an explicit optimization request for this call. *)
val compile_datum_deadline_route_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fe ->
  filename:string option ->
  residual_mode:Backend_artifacts.residual_mode ->
  signers:string list ->
  unit ->
  Compile.compile_outcome

(** FC04: one-shot minting, optionally with an authority reference input.
    No author MAX — the mint Value / input list is walked until null. *)
val compile_mint_route :
  fe ->
  residual_mode:Backend_artifacts.residual_mode ->
  mint_one:bool ->
  authority:(string * int) option ->
  unit ->
  Compile.compile_outcome

(** [compile_mint_route] with an explicit optimization request for this call. *)
val compile_mint_route_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  fe ->
  residual_mode:Backend_artifacts.residual_mode ->
  mint_one:bool ->
  authority:(string * int) option ->
  unit ->
  Compile.compile_outcome

(** {2 Source-literal keyhash parity}

    A 56-hex-character source literal is a real Ed25519 keyhash: hex-decode
    it so the on-chain comparison sees the 28 decoded bytes, exactly like
    the CLI route (which enforces 56-hex at its own boundary). A 56-char
    literal that is not hex is unambiguously a mangled keyhash and is a
    located refusal. Any other spelling (a short teaching name such as
    ["ben"]) is kept as raw bytes, as before. Returns the bytes to compare
    with, as a string. Never hashes a label. *)
val normalize_source_keyhash :
  line:int -> string -> (string, string * int) result

(** {2 Strict source-literal keyhash (FAM-2)}

    The FAM-2 key-hash discipline for AdaBasic key slots: only a
    56-hex-character literal is a key (decoded to its 28 bytes). A bare
    label, a quoted short string, or any other non-56-hex spelling is a
    located refusal naming [what] (the leg that wants the key) — it is
    never kept as raw bytes. A 56-character non-hex literal is refused as
    a mangled keyhash. Unlike [normalize_source_keyhash], which the other
    family languages keep using for their teaching-name passthrough, this
    entry point is opt-in per call site. *)
val normalize_source_keyhash_strict :
  line:int -> what:string -> string -> (string, string * int) result

(** {2 Source-literal TxId parity}

    A 64-hex-character source literal is a real transaction id: hex-decode
    it so the on-chain comparison sees the 32 decoded bytes. A 64-char
    literal that is not hex is a located refusal. Any other spelling (a
    short teaching name such as ["auth-tx"]) is kept as raw bytes. Never
    hashes a label. *)
val normalize_source_txid :
  line:int -> string -> (string, string * int) result
