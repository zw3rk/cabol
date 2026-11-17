(* GEN-1 — case-arm legality is the supported-require conjunction, not
   Claim/Cancel/Refund English labels. Two SignedBy+accept arms dispatch on
   the user's constructor tags. Retirement disarmed (lane 88 r10):
   both sources below are older-route (canonical v2) programs, so both
   admit on the live older route. The dispatch behavior lives on the
   locked route:
   test_ep_dispatch_case.ml (same batch) keeps the whole battery against
   its expected table; the older-route twin admits (retirement
   disarmed). *)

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

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

(* Retirement disarmed: the canonical-v2 Go/Stop case-arm program
   admits on the live older route (no catalog refusal: the arms are
   the user's own constructor tags, not Claim/Cancel/Refund labels). *)
let test_go_stop_is_not_claim_cancel_e019 _ =
  let out = compile go_stop_source in
  assert_bool "older Go/Stop admits"
    (not (Diag.has_error out.Cabol_backend.Compile.diagnostics));
  assert_bool "older Go/Stop produces an artifact"
    (out.Cabol_backend.Compile.artifacts <> None)

(* + the Go/Stop dispatch behavior lives on the locked route
   (test_ep_dispatch_case.ml keeps the whole battery against its
   expected table); the older-route program admits too (pinned above). *)
let test_go_stop_compiles_and_dispatches_on_tags _ =
  let out = compile go_stop_source in
  assert_bool "older Go/Stop SignedBy+accept admits"
    (not (Diag.has_error out.Cabol_backend.Compile.diagnostics));
  assert_bool "older Go/Stop SignedBy+accept produces an artifact"
    (out.Cabol_backend.Compile.artifacts <> None)

(* − unsupported statement in an arm fail-closes; no vault residual. *)
let test_unsupported_arm_statement_fail_closes _ =
  let out = compile unsupported_arm_source in
  assert_equal ~msg:"unsupported arm must not emit artifacts" None
    out.Cabol_backend.Compile.artifacts;
  assert_bool
    ("unsupported arm must error: "
    ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
    (Diag.has_error out.Cabol_backend.Compile.diagnostics);
  let text = diagnostics_text out.Cabol_backend.Compile.diagnostics in
  assert_bool "unsupported arm is not a vault residual"
    (not
       (contains_ci text "unknown vault action"
       || contains_ci text "unknown recovery action"
       || contains_ci text "family-fc05"))

let suite =
  "gen1-case-arms"
  >::: [ "Go/Stop admits (FAM-1 disarmed), no claim/cancel catalog"
         >:: test_go_stop_is_not_claim_cancel_e019;
         "Go/Stop dispatch admits; behavior lives on the locked route"
         >:: test_go_stop_compiles_and_dispatches_on_tags;
         "unsupported arm statement fail-closes, no vault residual"
         >:: test_unsupported_arm_statement_fail_closes ]

let () = run_test_tt_main suite
