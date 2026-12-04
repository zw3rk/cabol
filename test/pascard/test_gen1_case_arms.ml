(* GEN-1 — case-arm legality is the supported-require conjunction, not
   Claim/Cancel/Refund English labels (Lane 88 r22).

   The dispatch behavior lives on the locked route:
   test_ep_dispatch_case.ml (same batch) keeps the whole battery against
   its expected table. The older-route Go/Stop spellings below are
   retired: they fail at the product route with located 1:1
   [PASC-SURFACE-RETIRED] and no artifact (pinned by the
   [test_go_stop_*_retired] cells). *)

open OUnit2

module Diag = Cabol_backend.Diagnostic

let consts_block =
  "const ben: PaymentKeyHash = \
   \"b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1b1\";\n\
   const cust: PaymentKeyHash = \
   \"c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1c1\";\n"

let go_stop_source =
  {|program GoStop;
params Context
type Action = (Go, Stop);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end
  end
end.|}

let unsupported_arm_source =
  {|program GoStopUnsupported;
params Context
type Action = (Go, Stop);
|}
  ^ consts_block
  ^ {|begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(ben);
    require Context.Tx.MintsExactlyOne();
    accept
  end;
  Stop: begin
    require Context.Tx.SignedBy(cust);
    accept
  end
  end
end.|}

let compile src = Cabol_pascard.Pascard.compile_source src

(* Lane 88 r22: [src] is an older-route program. It must refuse at the
   product route with exactly the single located retirement diagnostic
   and no artifact. *)
let retired_code = "PASC-SURFACE-RETIRED"

let retired_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_retired ~label src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code") ~printer:(fun s -> s) retired_code
    d.Diag.code;
  assert_equal ~msg:(label ^ ": message") ~printer:(fun s -> s)
    retired_message d.Diag.message;
  (match d.Diag.primary with
  | None -> assert_failure (label ^ ": retirement unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line_start") 1 loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": line_end") 1 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": col_start") 1 loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": col_end") 2 loc.Diag.col_end)

(* Lane 88 r22: the canonical-v2 Go/Stop case-arm program is retired
   (located 1:1 PASC-SURFACE-RETIRED, no artifact) — the arms are the
   user's own constructor tags, not Claim/Cancel/Refund labels, but the
   older route no longer admits. *)
let test_go_stop_is_not_claim_cancel_e019 _ =
  assert_retired ~label:"older Go/Stop" go_stop_source

(* + the Go/Stop dispatch behavior lives on the locked route
   (test_ep_dispatch_case.ml keeps the whole battery against its
   expected table); the older-route program retires (pinned above). *)
let test_go_stop_compiles_and_dispatches_on_tags _ =
  assert_retired ~label:"older Go/Stop SignedBy+accept" go_stop_source

(* − the older-route unsupported arm retires with the route (no vault
   residual). *)
let test_unsupported_arm_statement_fail_closes _ =
  assert_retired ~label:"older unsupported arm" unsupported_arm_source

let suite =
  "gen1-case-arms"
  >::: [ "Go/Stop retired, no claim/cancel catalog"
         >:: test_go_stop_is_not_claim_cancel_e019;
         "Go/Stop retired; dispatch lives on the locked route"
         >:: test_go_stop_compiles_and_dispatches_on_tags;
         "older unsupported arm retires, no vault residual"
         >:: test_unsupported_arm_statement_fail_closes ]

let () = run_test_tt_main suite
