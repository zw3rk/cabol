(* GEN-1 — case-arm legality is the supported-require conjunction, not
   Claim/Cancel/Refund English labels. Two SignedBy+accept arms dispatch on
   the user's constructor tags. Retired under FAM-1 (lane 88 r9): both
   sources below are older-route (canonical v2) programs, so both fail at
   the product route with located 1:1 PASC-SURFACE-RETIRED and no
   artifact. The dispatch behavior lives on the locked route:
   test_ep_dispatch_case.ml (same batch) keeps the whole battery against
   its expected table. *)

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

(** FAM-1 retirement (lane 88 r9): [src] is an older-route program. It
    must fail at the product route with located 1:1
    [PASC-SURFACE-RETIRED] naming the locked form, and produce no
    artifact. *)
let assert_retired ~msg src =
  let out = compile src in
  assert_equal ~msg:(msg ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  let diags = out.Cabol_backend.Compile.diagnostics in
  let matching =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-SURFACE-RETIRED")
      diags
  in
  match matching with
  | [] ->
      assert_failure
        (msg ^ ": missing PASC-SURFACE-RETIRED among "
        ^ diagnostics_text diags)
  | d :: _ -> (
      match d.Diag.primary with
      | None -> assert_failure (msg ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": primary line") 1 loc.Diag.line_start;
          assert_equal ~msg:(msg ^ ": primary column") 1 loc.Diag.col_start)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

(* − Go/Stop is retired with the older route: the canonical-v2
   case-arm program fails with located 1:1 PASC-SURFACE-RETIRED and no
   artifact (the pre-retirement E019/E016 catalog pins are moot — the
   retirement gate fires before any catalog check). *)
let test_go_stop_is_not_claim_cancel_e019 _ =
  assert_retired ~msg:"Go/Stop retired" go_stop_source

(* + the Go/Stop dispatch behavior lives on the locked route
   (test_ep_dispatch_case.ml keeps the whole battery against its
   expected table); the older-route program is retired. *)
let test_go_stop_compiles_and_dispatches_on_tags _ =
  assert_retired ~msg:"Go/Stop SignedBy+accept retired" go_stop_source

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
  >::: [ "Go/Stop retired (FAM-1), no claim/cancel catalog"
         >:: test_go_stop_is_not_claim_cancel_e019;
         "Go/Stop dispatch retired; behavior lives on the locked route"
         >:: test_go_stop_compiles_and_dispatches_on_tags;
         "unsupported arm statement fail-closes, no vault residual"
         >:: test_unsupported_arm_statement_fail_closes ]

let () = run_test_tt_main suite
