(* Forward set-type declarations retire at the product route (lane 88 r22):
   every non-locked shape refuses with ONE located PASC-SURFACE-RETIRED,
   1:1-1:2, artifacts=None. The older-route bridge legs (Surface_bridge
   E004 shapes, Canonical_v2.parse shapes, V2.pretty round-trips) were
   removed in pass-2 — they go with the retired route. Threshold behavior
   itself is covered on locked surface by the FC03 port battery
   ("FC03 exact hex public route" in test_family_fc05_dispatch.ml). *)

open OUnit2

let pkh28_hex = "41" ^ String.make 54 '0'
let pkh_a = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let pkh_b = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let pkh_c = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let forward_set_source =
  Printf.sprintf
    {|program ForwardAuthorizerSet;
params Context
const Authorizers: AuthorizerSet = set("%s", "%s", "%s");
type AuthorizerSet = set of PaymentKeyHash max 3;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
    pkh_a pkh_b pkh_c

let forward_action_as_set_source =
  Printf.sprintf
    {|program ForwardActionNotSet;
params Context
const c: RecoveryAction = set("%s");
type RecoveryAction = (Claim, Cancel);
begin
  accept
end.|}
    pkh28_hex

let unknown_named_as_set_source =
  Printf.sprintf
    {|program UnknownNamedNotSet;
params Context
const c: FutureNominal = set("%s");
begin
  accept
end.|}
    pkh28_hex

(* Lane 88 r22: a non-locked source refuses at [Pascard.compile_source]
   with exactly the single located retirement diagnostic and no
   artifact. *)
let assert_source_retires ~label src =
  let out =
    try Cabol_pascard.Pascard.compile_source src
    with exn ->
      assert_failure
        (label ^ ": unexpected exception " ^ Printexc.to_string exn)
  in
  assert_equal ~msg:(label ^ ": artifacts=None") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Cabol_backend.Diagnostic.code

let test_forward_set_retires _ =
  assert_source_retires ~label:"forward set compile" forward_set_source

let test_forward_action_retires _ =
  assert_source_retires ~label:"forward RecoveryAction as set"
    forward_action_as_set_source

let test_unknown_named_retires _ =
  assert_source_retires ~label:"unknown FutureNominal as set"
    unknown_named_as_set_source

let suite =
  "pascard-forward-set-decl"
  >::: [
         "forward AuthorizerSet retires at the product route"
         >:: test_forward_set_retires;
         "forward RecoveryAction as set retires at the product route"
         >:: test_forward_action_retires;
         "unknown FutureNominal as set retires at the product route"
         >:: test_unknown_named_retires;
       ]

let () = run_test_tt_main suite
