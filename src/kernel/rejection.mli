(** KERN-009a — rejection taxonomy subset (C01–C03 style failures).

    Machine-oriented rejection classes shared by CABOL and future frontends.
    Surface languages may emit different prose ([message]) while agreeing on
    [category] and stable [code] strings (ADR-036 observational agreement).

    This is {e not} a compiler diagnostic envelope ([Cabol_backend.Diagnostic]);
    it classifies on-chain / policy rejection outcomes.

    KERN-009b fixed variants include [Schema], [Bounds], [Purpose]; [Other]
    remains the escape hatch. *)

(** Stable rejection category for C01–C06 fixtures (ADR-036).

    - [Auth] — authorization / required signers / credential checks
    - [Value] — multi-asset / lovelace obligation failures
    - [Time] — validity interval / deadline window failures
    - [Datum] — malformed or unexpected datum
    - [Redeemer] — malformed or unexpected redeemer
    - [Phase1] — phase-1 structural / context decode failures
    - [Schema] — schema / lock identity failures
    - [Bounds] — static/param bound violations
    - [Purpose] — ScriptInfo purpose mismatch
    - [Other] — provisional codes not yet promoted *)
type category =
  | Auth
  | Value
  | Time
  | Datum
  | Redeemer
  | Phase1
  | Schema
  | Bounds
  | Purpose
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
