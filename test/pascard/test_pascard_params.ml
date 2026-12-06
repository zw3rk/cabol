(** Wave 2a — the family contracts FC00–FC07 and SUB-PARAM-1 sidecars.

    FC00–FC07 are the family PasCard ports (examples/family/contracts); each
    compiles through the single route and its verdicts run under pluc.
    SUB-PARAM-1: [params] script parameters lower to
    [Cardano_ir.program.script_params] (typed leading binders); a deployment
    sidecar values them (hash-after-apply), no sidecar leaves the curried
    audit form with [BE-PARAM-AUDIT], and a sidecar that does not fit the
    declared types is refused with a located [BE-PARAM-*] error. *)

open OUnit2
open Pas_test_support

let fc name = read_file ("../../examples/family/contracts/" ^ name)

let hex_decode s =
  Bytes.init (String.length s / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2)))

let hex_of_bytes b =
  String.concat "" (List.map (fun c -> Printf.sprintf "%02x" (Char.code c)) (List.of_seq (Bytes.to_seq b)))

let sha256 b = Cabol_common.Sha256.sha256_bytes b

let anywhen = interval (bound neginf true) (bound posinf true)
let from_t t = interval (bound (finite t) true) (bound posinf true)
let from_open t = interval (bound (finite t) false) (bound posinf true)

let spend_ctx ?(range = anywhen) ?(sigs = []) ?(redeemer = uI 0)
    ?(outputs = []) ?(datum = uI 0) () =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

(* ------------------------------ FC00-FC07 ------------------------------ *)

let test_fc00 _ =
  let name = "FC00-always-accept/pascard/port.pascard" in
  let p = progs ~filename:"fc00.pascard" (fc name) in
  check_accept ~label:"fc00-any-spend" p (spend_ctx ());
  check_reject ~expect:"cir: wrong purpose" ~label:"fc00-minting" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:anywhen ~sigs:[] ~redeemer:(uI 0)
       ~scriptinfo:(uC 0 [ uB policy_b ]) ())

let ben = hex_decode "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let cust = hex_decode "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"
let owner = hex_decode "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"
let a1 = hex_decode "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2 = hex_decode "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3 = hex_decode "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let stranger = Bytes.make 28 'x'

let test_fc01_vesting _ =
  List.iter
    (fun file ->
      let src = fc ("FC01-vesting/pascard/" ^ file) in
      let p = progs ~filename:"fc01.pascard" src in
      let datum dl = uC 0 [ uB ben; uI dl ] in
      check_accept ~label:(file ^ "-claim") p
        (spend_ctx ~datum:(datum 1000) ~sigs:[ ben ] ~range:(from_t 1000) ());
      check_reject ~label:(file ^ "-too-early") p
        (spend_ctx ~datum:(datum 1000) ~sigs:[ ben ] ~range:(from_t 999) ());
      check_reject ~label:(file ^ "-unsigned") p
        (spend_ctx ~datum:(datum 1000) ~sigs:[ stranger ] ~range:(from_t 2000) ());
      check_reject ~label:(file ^ "-bad-datum-shape") p
        (spend_ctx ~datum:(uC 0 [ uB ben ]) ~sigs:[ ben ] ~range:(from_t 2000) ()))
    [ "port.pascard"; "claim.pascard" ];
  let p = progs ~filename:"fc01r.pascard" (fc "FC01-vesting/pascard/refund.pascard") in
  check_accept ~label:"fc01-refund" p (spend_ctx ~sigs:[ cust ] ());
  check_reject ~label:"fc01-refund-stranger" p (spend_ctx ~sigs:[ stranger ] ())

let test_fc02_hello _ =
  let src = fc "FC02-hello-owner/pascard/port.pascard" in
  let p = progs ~filename:"fc02.pascard" src in
  let hello = uB (Bytes.of_string "Hello, World!") in
  check_accept ~label:"fc02-hello" p (spend_ctx ~redeemer:hello ~sigs:[ owner ] ());
  check_reject ~label:"fc02-wrong-redeemer" p
    (spend_ctx ~redeemer:(uB (Bytes.of_string "Hello")) ~sigs:[ owner ] ());
  check_reject ~label:"fc02-integer-redeemer" p
    (spend_ctx ~redeemer:(uI 0) ~sigs:[ owner ] ());
  check_reject ~label:"fc02-unsigned" p (spend_ctx ~redeemer:hello ~sigs:[ stranger ] ())

let test_fc03_multisig _ =
  let p = progs ~filename:"fc03.pascard" (fc "FC03-multisig-threshold/pascard/port.pascard") in
  check_accept ~label:"fc03-a1-a2" p (spend_ctx ~sigs:[ a1; a2 ] ());
  check_accept ~label:"fc03-a1-a3" p (spend_ctx ~sigs:[ a3; a1 ] ());
  check_accept ~label:"fc03-a2-a3" p (spend_ctx ~sigs:[ a2; a3; stranger ] ());
  check_reject ~label:"fc03-a1-only" p (spend_ctx ~sigs:[ a1 ] ());
  check_reject ~label:"fc03-none" p (spend_ctx ~sigs:[] ());
  check_reject ~label:"fc03-stranger-pair" p (spend_ctx ~sigs:[ stranger; Bytes.make 28 'y' ] ())

(** FC04 reads the mint through the backend's [TxMintFlattened]. See the
    pin in test_pascard_purposes: the backend currently refuses every such
    program with [BE-CPS-WF]; this cell tracks it so it flips when fixed. *)
let test_fc04_one_shot_mint _ =
  let src = fc "FC04-nft-mint-one-shot/pascard/port.pascard" in
  let out = Pascard.compile_source_with ~filename:"fc04.pascard" src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      let text = diag_text out.Cabol_backend.Compile.diagnostics in
      assert_bool ("FC04: expected the known backend defect, got: " ^ text)
        (includes text "BE-CPS-WF" && includes text "cir_inner_")
  | Some _ ->
      let p = progs ~filename:"fc04.pascard" src in
      let auth =
        uC 0
          [
            uC 0 [ uB (Bytes.make 32 '\x11'); uI 0 ];
            txout (addr_pkh stranger) 5 [] None;
          ]
      in
      let mint q =
        U.Map [ (uB policy_b, U.Map [ (uB token_b, uI q) ]) ]
      in
      let ctx q inputs =
        ctx_of ~mint:(mint q) ~inputs ~outputs:[] ~range:anywhen ~sigs:[]
          ~redeemer:(uI 0) ~scriptinfo:(uC 0 [ uB policy_b ]) ()
      in
      check_accept ~label:"fc04-one-shot" p (ctx 1 [ auth ]);
      check_reject ~label:"fc04-two-tokens" p (ctx 2 [ auth ]);
      check_reject ~label:"fc04-authority-missing" p (ctx 1 [ spent_input ])

let test_fc05_vault _ =
  let src = fc "FC05-vault-claim-cancel/pascard/vault.pascard" in
  let p = progs ~filename:"fc05.pascard" src in
  let datum = uC 0 [ uB ben; uB cust; uI 1000; uI 40 ] in
  let pay amt = [ txout (addr_pkh ben) amt [] None ] in
  let claim = uC 0 [] and cancel = uC 1 [] in
  check_accept ~label:"fc05-claim" p
    (spend_ctx ~datum ~redeemer:claim ~sigs:[ ben ] ~range:(from_t 1000) ~outputs:(pay 40) ());
  check_reject ~label:"fc05-claim-early" p
    (spend_ctx ~datum ~redeemer:claim ~sigs:[ ben ] ~range:(from_t 999) ~outputs:(pay 40) ());
  check_reject ~label:"fc05-claim-underpaid" p
    (spend_ctx ~datum ~redeemer:claim ~sigs:[ ben ] ~range:(from_t 1000) ~outputs:(pay 39) ());
  check_reject ~label:"fc05-claim-unsigned" p
    (spend_ctx ~datum ~redeemer:claim ~sigs:[ cust ] ~range:(from_t 1000) ~outputs:(pay 40) ());
  check_accept ~label:"fc05-cancel" p (spend_ctx ~datum ~redeemer:cancel ~sigs:[ cust ] ());
  check_reject ~label:"fc05-cancel-by-ben" p (spend_ctx ~datum ~redeemer:cancel ~sigs:[ ben ] ());
  check_reject ~label:"fc05-unknown-constructor" p
    (spend_ctx ~datum ~redeemer:(uC 2 []) ~sigs:[ ben; cust ] ());
  (* The two single-purpose ports. *)
  let pc = progs ~filename:"fc05c.pascard" (fc "FC05-vault-claim-cancel/pascard/claim.pascard") in
  check_accept ~label:"fc05-claim-port" pc
    (spend_ctx ~sigs:[ ben ] ~range:(from_t 1000) ~outputs:(pay 40) ());
  check_reject ~label:"fc05-claim-port-underpaid" pc
    (spend_ctx ~sigs:[ ben ] ~range:(from_t 1000) ~outputs:(pay 39) ());
  let px = progs ~filename:"fc05x.pascard" (fc "FC05-vault-claim-cancel/pascard/cancel.pascard") in
  check_accept ~label:"fc05-cancel-port" px (spend_ctx ~sigs:[ cust ] ());
  check_reject ~label:"fc05-cancel-port-unsigned" px (spend_ctx ~sigs:[ ben ] ())

let test_fc06_htlc _ =
  let src = fc "FC06-htlc-hashlock/pascard/port.pascard" in
  let p = progs ~filename:"fc06.pascard" src in
  let seller = Bytes.make 28 'S' and buyer = Bytes.make 28 'B' in
  let preimage = Bytes.of_string "open sesame" in
  let lock = sha256 preimage in
  let datum = uC 0 [ uB seller; uB buyer; uB lock; uI 500 ] in
  let claim pre = uC 0 [ uB pre ] and refund = uC 1 [] in
  check_accept ~label:"fc06-claim" p
    (spend_ctx ~datum ~redeemer:(claim preimage) ~sigs:[ buyer ] ());
  check_reject ~label:"fc06-wrong-preimage" p
    (spend_ctx ~datum ~redeemer:(claim (Bytes.of_string "nope")) ~sigs:[ buyer ] ());
  check_reject ~label:"fc06-claim-unsigned" p
    (spend_ctx ~datum ~redeemer:(claim preimage) ~sigs:[ seller ] ());
  check_accept ~label:"fc06-refund" p
    (spend_ctx ~datum ~redeemer:refund ~sigs:[ seller ] ~range:(from_open 500) ());
  check_reject ~label:"fc06-refund-at-deadline" p
    (spend_ctx ~datum ~redeemer:refund ~sigs:[ seller ] ~range:(from_t 500) ());
  check_reject ~label:"fc06-refund-unsigned" p
    (spend_ctx ~datum ~redeemer:refund ~sigs:[ buyer ] ~range:(from_open 500) ());
  check_reject ~label:"fc06-claim-extra-field" p
    (spend_ctx ~datum ~redeemer:(uC 0 [ uB preimage; uI 1 ]) ~sigs:[ buyer ] ())

let test_fc07_gift _ =
  let p = progs ~filename:"fc07.pascard" (fc "FC07-gift-simple/pascard/port.pascard") in
  let datum = uC 0 [ uB ben ] in
  check_accept ~label:"fc07-beneficiary" p (spend_ctx ~datum ~sigs:[ ben ] ());
  check_reject ~label:"fc07-stranger" p (spend_ctx ~datum ~sigs:[ stranger ] ());
  check_reject ~label:"fc07-bad-datum" p (spend_ctx ~datum:(uC 0 []) ~sigs:[ ben ] ())

(* ----------------------------- SUB-PARAM-1 ----------------------------- *)

let fee_src =
  {|program FeeGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, fee));
  accept
end.
|}

let deadline_src =
  {|program DeadlineGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; deadline: Integer;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
|}

(** Two parameters used in a helper function and a record field. *)
let multi_src =
  {|program Multi;
uses PlutusV3;
plutus v3;
type
  TBox = record
    Owner : PaymentKeyHash;
    Limit : Integer;
  end;
function Signed(const Tx: TTxInfo; const Who: PaymentKeyHash): Boolean;
begin
  Signed := SignedBy(Tx, Who)
end;
params ctx: PlutusV3.ScriptContext; owner: PaymentKeyHash; limit: Integer;
var
  Spend: PlutusV3.SpendingScript;
  B: TBox;
begin
  Spend := ctx.ScriptInfo as PlutusV3.SpendingScript;
  B := TBox(owner, limit);
  require(Signed(ctx.TxInfo, B.Owner));
  require(B.Limit > 10);
  accept
end.
|}

let sidecar entries =
  Printf.sprintf {|{"params": [%s]}|}
    (String.concat ", "
       (List.map
          (fun (n, d) -> Printf.sprintf {|{"name": "%s", "data": "%s"}|} n d)
          entries))

let cbor_bytes b = "58" ^ Printf.sprintf "%02x" (Bytes.length b) ^ hex_of_bytes b
let cbor_int n = Printf.sprintf "19%04x" n

let compile_with_sidecar ?(level = O.O3) src entries =
  let sc = ("deploy.json", sidecar entries) in
  compile_outcome ~params_sidecar:sc ~filename:"param.pascard" level src

let errors_of_compile src entries =
  let out =
    Pascard.compile_source_with ~requested_optimization:O.O3
      ~params_sidecar:("deploy.json", sidecar entries)
      ~filename:"param.pascard" src
  in
  assert_bool "expected no artifact" (out.Cabol_backend.Compile.artifacts = None);
  diag_text
    (List.filter
       (fun d -> d.D.severity = D.Error)
       out.Cabol_backend.Compile.diagnostics)

let test_param_program_shape _ =
  match Pascard.lower_source ~filename:"p.pascard" multi_src with
  | Error d -> assert_failure (D.to_string d)
  | Ok prog ->
      assert_equal ~msg:"script_params (typed, declaration order)"
        [ ("owner", Cabol_backend.Cardano_ir.THash28); ("limit", Cabol_backend.Cardano_ir.TInt) ]
        prog.Cabol_backend.Cardano_ir.script_params

let test_fee_sidecar_applied _ =
  let fee = Bytes.make 28 'f' in
  let _, a = compile_with_sidecar fee_src [ ("fee", cbor_bytes fee) ] in
  let applied = a.Cabol_backend.Backend_artifacts.uplc_text in
  (* The applied instance takes only the ScriptContext. *)
  assert_pluc_accept ~label:"fee-applied-signed" applied (spend_ctx ~sigs:[ fee ] ());
  assert_pluc_reject ~label:"fee-applied-other-signer" applied
    (spend_ctx ~sigs:[ Bytes.make 28 'g' ] ());
  (* A different sidecar value is a different artifact with its own verdicts. *)
  let other = Bytes.make 28 'g' in
  let _, b = compile_with_sidecar fee_src [ ("fee", cbor_bytes other) ] in
  let applied_b = b.Cabol_backend.Backend_artifacts.uplc_text in
  assert_bool "different sidecar → different artifact" (applied <> applied_b);
  assert_pluc_accept ~label:"fee-applied-b" applied_b (spend_ctx ~sigs:[ other ] ());
  assert_pluc_reject ~label:"fee-applied-b-old-signer" applied_b (spend_ctx ~sigs:[ fee ] ())

let test_fee_sidecar_O1 _ =
  let fee = Bytes.make 28 'f' in
  let _, a = compile_with_sidecar ~level:O.O1 fee_src [ ("fee", cbor_bytes fee) ] in
  let applied = a.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"fee-applied-O1" applied (spend_ctx ~sigs:[ fee ] ())

let test_fee_audit_form _ =
  (* No sidecar: curried audit form (leading binder per parameter) and a
     BE-PARAM-AUDIT warning; behaviour matches the applied instance. *)
  let out, a = compile_outcome ~filename:"param.pascard" O.O3 fee_src in
  assert_bool "audit warning"
    (List.exists
       (fun d -> d.D.code = "BE-PARAM-AUDIT")
       out.Cabol_backend.Compile.diagnostics);
  let fee = Bytes.make 28 'f' in
  let audit = a.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept_args ~label:"fee-audit-signed" audit
    [ uB fee; spend_ctx ~sigs:[ fee ] () ];
  assert_pluc_reject_args ~label:"fee-audit-unsigned" audit
    [ uB fee; spend_ctx ~sigs:[ Bytes.make 28 'g' ] () ]

let test_deadline_sidecar _ =
  let _, a = compile_with_sidecar deadline_src [ ("deadline", cbor_int 1000) ] in
  let applied = a.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"deadline-reached" applied (spend_ctx ~range:(from_t 1000) ());
  assert_pluc_reject ~label:"deadline-early" applied (spend_ctx ~range:(from_t 999) ())

let test_multi_param_sidecar _ =
  let owner = Bytes.make 28 'o' in
  let _, a =
    compile_with_sidecar multi_src
      [ ("owner", cbor_bytes owner); ("limit", cbor_int 50) ]
  in
  let applied = a.Cabol_backend.Backend_artifacts.uplc_text in
  assert_pluc_accept ~label:"multi-ok" applied (spend_ctx ~sigs:[ owner ] ());
  assert_pluc_reject ~label:"multi-unsigned" applied (spend_ctx ~sigs:[] ());
  let _, low =
    compile_with_sidecar multi_src
      [ ("owner", cbor_bytes owner); ("limit", cbor_int 5) ]
  in
  assert_pluc_reject ~label:"multi-limit-too-low"
    low.Cabol_backend.Backend_artifacts.uplc_text (spend_ctx ~sigs:[ owner ] ())

let test_sidecar_refusals _ =
  let has what text = assert_bool (what ^ ": " ^ text) (includes text what) in
  let short = cbor_bytes (Bytes.make 27 'f') in
  has "BE-PARAM-TYPE" (errors_of_compile fee_src [ ("fee", short) ]);
  has "BE-PARAM-TYPE" (errors_of_compile fee_src [ ("fee", cbor_int 7) ]);
  has "BE-PARAM-NAME" (errors_of_compile fee_src [ ("owner", cbor_bytes (Bytes.make 28 'f')) ]);
  has "BE-PARAM-ARITY"
    (errors_of_compile fee_src
       [ ("fee", cbor_bytes (Bytes.make 28 'f')); ("extra", cbor_int 1) ]);
  has "BE-PARAM-TYPE" (errors_of_compile deadline_src [ ("deadline", cbor_bytes (Bytes.make 28 'f')) ]);
  (* A sidecar entry for a program that declares no parameters. *)
  has "BE-PARAM-ARITY"
    (errors_of_compile
       (fc "FC00-always-accept/pascard/port.pascard")
       [ ("fee", cbor_int 1) ])

let suite =
  "pascard_family_and_params"
  >::: [
         "fc00" >:: test_fc00;
         "fc01-vesting" >:: test_fc01_vesting;
         "fc02-hello-owner" >:: test_fc02_hello;
         "fc03-multisig" >:: test_fc03_multisig;
         "fc04-one-shot-mint" >:: test_fc04_one_shot_mint;
         "fc05-vault" >:: test_fc05_vault;
         "fc06-htlc" >:: test_fc06_htlc;
         "fc07-gift" >:: test_fc07_gift;
         "sub-param-1-shape" >:: test_param_program_shape;
         "sub-param-1-fee-applied" >:: test_fee_sidecar_applied;
         "sub-param-1-fee-applied-O1" >:: test_fee_sidecar_O1;
         "sub-param-1-audit-form" >:: test_fee_audit_form;
         "sub-param-1-deadline" >:: test_deadline_sidecar;
         "sub-param-1-multi" >:: test_multi_param_sidecar;
         "sub-param-1-refusals" >:: test_sidecar_refusals;
       ]

let () = run_test_tt_main suite
