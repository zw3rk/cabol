(** Immutable compatibility metadata for an already checked Karda program.

    This module reports typed tree semantics only.  It does not parse, lower,
    compile, evaluate, mutate schemas, or choose a flagship route. *)

type array_row = {
  span : Syntax.span;
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
}

type bound_row = {
  span : Syntax.span;
  axis : Typed.axis;
  bound : Typed.bound;
}

type guard_row = {
  guard_id : string;
  source : string;
  maximum : Z.t;
  axis : Typed.axis;
  span : Syntax.span;
}

type duplicate_policy = Reject_duplicates

type missing_policy =
  | Return_option
  | Explicit_default of {
      element : Typed.element_type;
      span : Syntax.span;
    }

type lookup_row = {
  span : Syntax.span;
  source_path : string list option;
  key_element : Typed.element_type;
  value_element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  duplicate_policy : duplicate_policy;
  missing_policy : missing_policy;
  result_type : Typed.typ;
}

type location =
  | Span of Syntax.span
  | Path of string

type diagnostic = {
  stage : string;
  code : string;
  location : location;
  message : string;
}

type t

(** Stable statement-order, left-to-right expression-preorder array-like
    occurrences.  A [Keyed_array] row reports its value element, as required
    by the package boundary. *)
val arrays : t -> array_row list

(** The same stable occurrence order as {!arrays}, exposing each exact bound. *)
val bounds : t -> bound_row list

(** Dynamic guards in stable array-expression occurrence order.  Repeated
    uses remain repeated rows, with their own expression spans. *)
val guards : t -> guard_row list

(** One typed lookup policy row per [Typed.Checked_lookup], in stable
    expression-preorder occurrence order.  The duplicate policy is always
    [Reject_duplicates].  Missing behavior is derived independently from the
    checked lookup's optional default. *)
val lookups : t -> lookup_row list

(** Verbatim diagnostic adapters.  Stages are exactly ["typed"],
    ["typed-schema"], and ["reference"]. *)
val of_typed_error : Typed.error -> diagnostic
val of_schema_error : Typed.schema_error -> diagnostic
val of_reference_error : Reference.error -> diagnostic

(** Inspect the immutable checked tree and retain only derived metadata from
    it.  No caller-supplied global lookup policy is accepted. *)
val of_checked_program : Typed.checked_program -> t

(** Deterministic metadata-only renderers.  Neither renderer serializes the
    source program as a replacement language. *)
val to_text : t -> string
val to_compact_json : t -> string
