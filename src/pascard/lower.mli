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
    - [Eq]/[Lt]/[Le] in [expr]: host-fold when both sides are constant
      [Int]/[Bool] (after recursive fold); residual [Var] or mixed forms
      → [Error] (no comparison prims at Gate 3)
    - [Require (e, msg)] (alone) → fold [e], then desugar to [If]/[Reject]
      with success = [Accept]
      ([Unit] → [Reject "require unit"]; [Int n] truthy iff [n <> 0])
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

    Returns [Error] for empty program name, unbound [Var], non-constant
    comparisons, or unsupported [Seq] left. *)

val to_cps : Ast.program -> (Cabol_cps.Cps_ast.program, string) result
