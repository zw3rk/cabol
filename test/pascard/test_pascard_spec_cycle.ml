(** Review #6: cyclic higher-order specialisation must be refused with a
    located diagnostic instead of diverging, and acyclic specialisation
    must keep compiling and evaluating.

    The cyclic probe is the review's mutually recursive callbacks:
    [ApplyA] calls [ApplyB], which calls [ApplyA] again. Specialisation
    clones a helper body per concrete callback, so re-entering a helper
    that is already being specialised would clone forever; the compiler
    must detect the in-progress specialisation and refuse.

    The acyclic controls pass the callback through one helper to the
    next and finally invoke it; they compile at both levels and accept
    under pluc. A same-helper control (one helper applied via a chain
    and again sequentially at top level) guards against over-rejection:
    only specialisations still in progress form a cycle, completed
    (cached) ones are shared. *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let ctx =
  ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
    ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()

let cyclic_src =
  {|program Probe;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
function Inc(X: Integer): Integer;
begin Inc := X + 1 end;
function ApplyA(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyA := ApplyB(Cb, V) end;
function ApplyB(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyB := ApplyA(Cb, V) end;
var
 Spend : TSpendingScript;
begin
 Spend := Ctx.ScriptInfo as TSpendingScript;
 require(ApplyA(Inc, 1) = 2);
 accept
end.
|}

let acyclic_src =
  {|program Probe;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
function Inc(X: Integer): Integer;
begin Inc := X + 1 end;
function ApplyA(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyA := ApplyB(Cb, V) end;
function ApplyB(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyB := Cb(V) end;
var
 Spend : TSpendingScript;
begin
 Spend := Ctx.ScriptInfo as TSpendingScript;
 require(ApplyA(Inc, 1) = 2);
 accept
end.
|}

(* Same helper specialised twice sequentially (not nested): sharing the
   completed clone is not a cycle. *)
let sequential_src =
  {|program Probe;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
function Inc(X: Integer): Integer;
begin Inc := X + 1 end;
function Apply(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin Apply := Cb(V) end;
var
 Spend : TSpendingScript;
begin
 Spend := Ctx.ScriptInfo as TSpendingScript;
 require(Apply(Inc, 1) = 2);
 require(Apply(Inc, 41) = 42);
 accept
end.
|}

(* Longer cycle A -> B -> C -> A, entered at A. *)
let long_cycle_src =
  {|program Probe;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
function Inc(X: Integer): Integer;
begin Inc := X + 1 end;
function ApplyA(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyA := ApplyB(Cb, V) end;
function ApplyB(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyB := ApplyC(Cb, V) end;
function ApplyC(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyC := ApplyA(Cb, V) end;
var
 Spend : TSpendingScript;
begin
 Spend := Ctx.ScriptInfo as TSpendingScript;
 require(ApplyA(Inc, 1) = 2);
 accept
end.
|}

let test_cyclic_refused _ =
  let errs = compile_error ~filename:"cycle.pascard" cyclic_src in
  assert_bool
    (Printf.sprintf "expected a located cyclic-specialisation refusal, got: %s" errs)
    (includes errs "PASC-E2401" && includes errs "cyclic");
  (* The diagnostic must point at a source location in the probe file. *)
  assert_bool
    (Printf.sprintf "expected cycle.pascard location in: %s" errs)
    (includes errs "cycle.pascard")

let test_long_cycle_refused _ =
  let errs = compile_error ~filename:"cycle3.pascard" long_cycle_src in
  assert_bool
    (Printf.sprintf "expected a located cyclic-specialisation refusal, got: %s" errs)
    (includes errs "PASC-E2401" && includes errs "cyclic")

(* Re-entry with a *different* concrete callback is still a cycle: the
   ancestor clone statically calls the helper again, so no callback
   choice lets either clone finish. *)
let diff_cb_cycle_src =
  {|program Probe;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
function Inc(X: Integer): Integer;
begin Inc := X + 1 end;
function Dec(X: Integer): Integer;
begin Dec := X - 1 end;
function ApplyA(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyA := ApplyB(Cb, V) end;
function ApplyB(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin ApplyB := ApplyA(Dec, V) end;
var
 Spend : TSpendingScript;
begin
 Spend := Ctx.ScriptInfo as TSpendingScript;
 require(ApplyA(Inc, 1) = 2);
 accept
end.
|}

let test_diff_cb_cycle_refused _ =
  let errs = compile_error ~filename:"cycle-diffcb.pascard" diff_cb_cycle_src in
  assert_bool
    (Printf.sprintf "expected a located cyclic-specialisation refusal, got: %s" errs)
    (includes errs "PASC-E2401" && includes errs "cyclic")

let test_acyclic_accepts _ =
  let p = progs ~filename:"acyclic.pascard" acyclic_src in
  check_accept ~label:"acyclic-spec" p ctx

let test_sequential_accepts _ =
  let p = progs ~filename:"sequential.pascard" sequential_src in
  check_accept ~label:"sequential-spec" p ctx

(* A record returned by an inlined identity helper must keep its
   representation when the caller is shared across multiple calls. *)
let rep_src =
  {|program Rep;
uses PlutusV3;
plutus v3;
type
  XY = record
    X: Integer;
  end;
function Mk(N: Integer): XY;
begin
  Mk := XY(N)
end;
function Same(A: XY): XY;
begin
  Same := A
end;
function Outer(N: Integer): XY;
begin
  Outer := Same(Mk(N))
end;
params Ctx: TScriptContext;
var
  Spend: TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Outer(5).X = 5);
  require(Outer(5).X = 5);
  require(Mk(5).X = 5);
  accept
end.
|}

let test_rep_record_helper _ =
  let p = progs ~filename:"Rep.pascard" rep_src in
  check_accept ~label:"rep-record-helper" p ctx

let suite =
  "spec-cycle"
  >:::
    [
      "mutual-cycle-refused" >:: test_cyclic_refused;
      "long-cycle-refused" >:: test_long_cycle_refused;
      "diff-callback-cycle-refused" >:: test_diff_cb_cycle_refused;
      "acyclic-accepts" >:: test_acyclic_accepts;
      "sequential-accepts" >:: test_sequential_accepts;
      "rep-record-helper" >:: test_rep_record_helper;
    ]

let () = run_test_tt_main suite
