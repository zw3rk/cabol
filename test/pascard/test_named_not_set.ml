(* Named types that are not declared bounded sets retire at the product
   route (lane 88 r22): every non-locked shape refuses with ONE located
   PASC-SURFACE-RETIRED, 1:1-1:2, artifacts=None. The older-route bridge
   legs (Surface_bridge PASC-P5-E004 shapes on the named type token) were
   removed in pass-2 — they go with the retired route. The locked surface
   has no set-const syntax, so the E004 refusal has no locked twin (see
   GAP note in the pass-2 report). *)

open OUnit2

let pkh28_hex = "41" ^ String.make 54 '0'

let action_typed_as_set_source =
  Printf.sprintf
    {|program NamedNotSet;
params Context
type RecoveryAction = (Claim, Cancel);
const c: RecoveryAction = set("%s");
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

let test_action_type_retires _ =
  assert_source_retires ~label:"RecoveryAction as set"
    action_typed_as_set_source

let test_unknown_named_retires _ =
  assert_source_retires ~label:"FutureNominal as set"
    unknown_named_as_set_source

let suite =
  "pascard-named-not-set"
  >::: [
         "action type as set retires at the product route"
         >:: test_action_type_retires;
         "unknown named type as set retires at the product route"
         >:: test_unknown_named_retires;
       ]

let () = run_test_tt_main suite
