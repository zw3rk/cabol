(** Regression: nested [Cons] elaboration must be linear (CU-106).

    The [Cons] builtin elaborated its tail argument twice — once to
    type-match the tail, once for the byte-string fallback — so a
    32-deep [Cons] chain (CU-106's decimal-digit window in [Dec])
    took exponential elaboration time and the compile timed out.
    The tail is now elaborated once and reused (likewise the
    [ListAt] index and the [WithdrawalOf] credential).

    This cell builds a 40-deep [Cons] chain over bytes, requires
    its length and last byte, and evaluates the result under
    [pluc] at both [-O3] and labelled [-O1]. With the regression
    the compile would not finish inside the test runner. *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let ctx =
  ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs:[]
    ~redeemer:(uI 0) ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()

let cons_chain_src depth =
  let rec go k acc =
    if k = 0 then acc else go (k - 1) (Printf.sprintf "Cons(97, %s)" acc)
  in
  let chain = go depth "''" in
  Printf.sprintf
    {|program ConsChain;
uses PlutusV3;
plutus v3;
params Ctx: TScriptContext;
var
  B: Bytes;
begin
  B := %s;
  require(Length(B) = %d);
  require(ByteAt(B, %d) = 97);
  accept
end.
|}
    chain depth (depth - 1)

let test_cons_chain _ =
  let src = cons_chain_src 40 in
  let p = progs ~filename:"cons_chain.pascard" src in
  check_accept ~label:"cons-chain" p ctx

let test_cons_chain_small _ =
  let src = cons_chain_src 3 in
  let p = progs ~filename:"cons_chain3.pascard" src in
  (* Length is 3 by construction; the embedded require passes. *)
  check_accept ~label:"cons-chain-3" p ctx

let suite =
  "cons-chain"
  >:::
    [
      "cons-chain-40" >:: test_cons_chain;
      "cons-chain-3" >:: test_cons_chain_small;
    ]

let () = run_test_tt_main suite
