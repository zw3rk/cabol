(** Minimal PasCard host IR (Gate 3 product track).

    Not a full language surface — just enough hand AST to lower through
    [Cabol_backend.Cps_builder] under [No_fields] and prove
    [Compile.compile_from_cps] end-to-end.

    [Seq] currently only chains [Require] / [RequireLovelaceLeq] (or
    terminals [Accept]/[Reject]) on the left; see [Lower]. *)

type expr =
  | Unit
  | Bool of bool
  | Int of int

type stmt =
  | Accept
  | Reject of string
  | If of expr * stmt * stmt
  | Seq of stmt * stmt
  | Require of expr * string
  (** If [expr] is [Bool true] (or [Int] ≠ 0), continue as unit success for
      [Seq]; if false/0, [Reject] with [message]. [Unit] expr → reject
      ["require unit"]. Standalone (not in [Seq]) success → [Accept]. *)
  | RequireLovelaceLeq of { need : int; have : int; message : string }
  (** Host-side check using [Cabol_kernel.Value] / [Types.Lovelace] at lower
      time (static fixtures only — not on-chain Value yet).
      [Value.leq need_v have_v]: success continues / [Accept]; else [Reject message]. *)

type program = {
  name : string;
  params : string list;
      (** Parameter names (e.g. [["ctx"]]). *)
  body : stmt;
}
