(** KERN-009a — rejection taxonomy subset (C01–C03 style failures).

    Machine-oriented rejection classes shared by CABOL and future frontends.
    Surface languages may emit different prose ([message]) while agreeing on
    [category] and stable [code] strings (ADR-036 observational agreement).

    This is {e not} a compiler diagnostic envelope ([Cabol_backend.Diagnostic]);
    it classifies on-chain / policy rejection outcomes.

    Full taxonomy (KERN-009b) may add further fixed variants; [Other] is the
    escape hatch for this subset. *)

(** Stable rejection category for C01–C03 fixtures.

    - [Auth] — authorization / required signers / credential checks
    - [Value] — multi-asset / lovelace obligation failures
    - [Time] — validity interval / deadline window failures
    - [Datum] — malformed or unexpected datum
    - [Redeemer] — malformed or unexpected redeemer
    - [Phase1] — phase-1 style structural / context decode failures
      (malformed ScriptContext, purpose mismatch at the ledger boundary)
    - [Other] — extension / provisional codes not yet promoted to a fixed variant *)
type category =
  | Auth
  | Value
  | Time
  | Datum
  | Redeemer
  | Phase1
  | Other of string

(** A typed rejection: category + machine code + human message. *)
type t = {
  category : category;
  code : string;
  message : string;
}

(** [make cat ~code ~message] builds a rejection record. *)
val make : category -> code:string -> message:string -> t

(** Stable printable form: ["Category:CODE: message"] (or ["Other(tag):…"]). *)
val to_string : t -> string

(** Structural equality on category, code, and message. *)
val equal : t -> t -> bool

(** Category printer (shared with [to_string]). *)
val category_to_string : category -> string

(** Category equality ([Other] compares tags with [String.equal]). *)
val category_equal : category -> category -> bool
