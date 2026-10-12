(** Lower PasCard host IR to CPS via [Cabol_backend.Cps_builder].

    No [TSelect] is ever produced (safe under [Backend_input.No_fields]).
    Spans use [Cps_builder.synthetic_span] with filename
    ["pascard:<name>"].

    {1 Rules}

    - [Accept] → [THalt] unit; when the program body is bare [Accept]
      and [params] contains ["ctx"], rewritten first as
      [Let ("_", Var "ctx", Accept)] so the default accept fixture
      mentions [ctx] at CPS (nested Accept tails are plain halt)
    - [Reject msg] → [TError msg]
    - [If (c, t, e)] → [TIf] with lowered condition and branches
    - [Var x] → [TVar x] if [x] is a program param or [Let]-bound name;
      else [Error] unbound
    - [Let (x, e, body)] → [TLet (x, lower e, lower body)] with [x] bound
      in [body]
    - [Eq] in [expr]:
      {ul
       {- both sides constant [Int]/[Bool] → host-fold to [Bool]}
       {- residual [Eq (Var|Int, Var|Int)] with ≥1 [Var] → CPS [PEq]
          via identity-cont ([TLetCont k [r] (TVar r) (TPrimApp …)])}
       {- other mixes (Unit, residual Bool, …) → [Error]}}
    - [Lt]/[Le]: host-fold constant [Int] only; residual [Var] → [Error]
      residual [Lt]/[Le] (Var/Int) → [PLt]/[PLte]
    - [Require (e, msg)] (alone) → fold [e], then desugar to [If]/[Reject]
      with success = [Accept]
      ([Unit] → [Reject "require unit"]; [Int n] truthy iff [n <> 0];
      residual [Eq] → [If (Eq …, Accept, Reject msg)])
    - [RequireLovelaceLeq {need;have;message}] → host [Value.leq] on lovelace
      fixtures; success [Accept], failure [Reject message]
    - [RequireValueLeq {...}] → host multi-asset [Value.leq]
      ([of_lovelace] + [singleton] assets); success [Accept] / [Reject]
    - [Seq (a, b)]:
      {ul
       {- [Require*] left: success continues as [b], failure rejects}
       {- [Accept] left: ignore [b], emit accept}
       {- [Reject m] left: ignore [b], emit reject}
       {- [If]/[Seq]/[Let] left: [Error] for now}}

    Returns [Error] for empty program name, unbound [Var], unsupported
    comparisons, or unsupported [Seq] left. *)

type cardano_plan =
  | Scalar of {
      signers : string list;
      deadline : int option;
      paid : (string * int) option;
    }
  | Threshold of { threshold : int; authorized : string list }
  | Always_accept
  | Redeemer of {
      message : string option;
      sha256 : string option;
      signers : string list;
    }
      (** FC02 / FC06: exactly one redeemer leg, optionally conjoined with
          signer membership. Kept apart from [Scalar] because the redeemer
          route composes with signers only -- validity and paid-to are not
          wired to it -- so folding it into [Scalar] would let a source state
          a combination the backend cannot build. *)
  | Minting of { authority : (string * int) option; mints_one : bool }
      (** FC04: a MINTING validator, unlike every other plan here. Kept
          separate because its ScriptInfo purpose differs, so it cannot share
          the Spending gate the others carry. *)
  | Datum_bound of {
      beneficiary : (string * int) option;
          (** (field name, 0-based datum index), decoded as bytes. *)
      deadline : (string * int) option;
          (** (field name, 0-based datum index), decoded as an integer. *)
    }
      (** The vesting operands are read from the V3 spending datum
          ([Constr 0 [B beneficiary; I deadline]]) at run time instead of
          being baked into the artifact, so one compiled script serves every
          agreement. Datum-bound legs compose with each other only. *)
  | Param_bound of {
      signer : string option;
          (** [Some fee] — a PaymentKeyHash script parameter: the required
              signer is the parameter's sidecar value ([unBData] on the
              leading binder). *)
      validity : string option;
          (** [Some deadline] — an Integer script parameter: the validity
              lower bound is the parameter's sidecar value ([unIData]). *)
    }
      (** PAS-26 (residual-closure 2026-10-05): the vesting operands are
          compile-time script parameters (SUB-PARAM-1) — the deployment
          sidecar supplies their values, the compiler substitutes the
          LEADING binders (declaration order, [ctx] last) and emits the
          applied instance, whose hash is the deployment hash. The same
          signer/validity walks as {!Datum_bound} consume the decoded
          values; parameter legs compose with each other only. *)
  | Script_record of {
      purpose : Cabol_kernel.Script_context.purpose;
          (** The declared purpose; on the narrowing surface this is the
              variant [with <ctx>.script as … do] proved. *)
      target : Ast.target_version;
          (** The declared [plutus …] target, carried to the backend seam. *)
      redeemer : Ast.script_redeemer;
          (** [Redeemer_ignored] or the binding the source declared. *)
      signer : bound_operand;
      validity : bound_operand;
      gated : bool;
          (** True iff this plan came from the narrowing surface, whose
              compile wraps the composition in [declare_purpose] of the
              narrowed variant. *)
    }
      (** The script-argument record surface and its m8 narrowing twin:
          the signer and validity operands are read from the script
          argument (datum projection or the bound redeemer), never written
          as literals. *)

(** Where a [Script_record] leg's operand comes from; at most one signer
    and one validity leg compose. *)
and bound_operand =
  | Op_none
  | Op_datum of string * int
      (** (field name, 0-based index). *)
  | Op_datum_subrange of string * int * datum_subrange
      (** Additive: datum int field with inclusive subrange decoder. *)
  | Op_datum_record of {
      field : string;
      index : int;
      record_shape : datum_record_shape;
      subrange : datum_subrange option;
    }
      (** Datum field resolved from a declared record, with its exact Data
          constructor shape and optional Integer subrange. *)
  | Op_redeemer
      (** The value bound by [redeemer <name>: bytes|int]. *)

and datum_record_shape = {
  record_name : string;
  constr_tag : int;
  field_count : int;
}

and datum_subrange = {
  lower : Z.t;
  upper : Z.t;
  type_name : string;
  filename : string;
  line : int;
  lower_col_start : int;
  lower_col_end : int;
  upper_col_start : int;
  upper_col_end : int;
  use_filename : string;
  use_line : int;
  use_col_start : int;
  use_col_end : int;
  (** Params-selected declared record field count (Constr 0 arity). *)
  record_field_count : int;
}

type lowered_program =
  | Cps of Cabol_cps.Cps_ast.program
  | Cardano of cardano_plan

val lower_program : Ast.program -> (lowered_program, string) result
(** Lower either an ordinary scalar program to CPS or a strict canonical
    Cardano requirement sequence to a typed residual plan. *)

val to_cps : Ast.program -> (Cabol_cps.Cps_ast.program, string) result
(** Compatibility wrapper for ordinary scalar callers. *)
