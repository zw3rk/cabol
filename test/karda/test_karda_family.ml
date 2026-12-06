(** Wave 2d — FC00..FC07 family contracts and SUB-PARAM-1 sidecars.

    Every contract is a shipped [examples/karda/fc0*.karda] program, built
    through the real Karda route and run under pinned pluc at [-O3] and the
    labelled [-O1] build, with a positive context and one negative per
    policy conjunct. Parameterized validators (FC01 refund, FC05) lower via
    [Cardano_ir.program.script_params]; their values arrive only from a
    deployment sidecar ([--params]), with hash-after-apply semantics. *)

open OUnit2
open Karda_test_support

let of_hex h =
  Bytes.init (String.length h / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub h (2 * i) 2)))

let a1 = of_hex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2 = of_hex "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3 = of_hex "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let ben = key28 'B'
let cust = key28 'C'
let other = key28 'X'

let progs_of ?params_sidecar file =
  let path, src = example file in
  progs ?params_sidecar ~path src

type probe = { name : string; ok : bool; label : string list option; ctx : U.data }

let accept name ctx = { name; ok = true; label = None; ctx }

(** A reject fires at exactly one of [label] under the labelled build; the
    default is the validator's final [require]. [~label:[]] is a reject by
    a fail-closed builtin (no trace label to name). *)
let reject ?(label = [ req_fail ]) name ctx =
  { name; ok = false; label = (if label = [] then None else Some label); ctx }

let run ?params_sidecar file probes =
  let p = progs_of ?params_sidecar file in
  List.iter
    (fun pr ->
      let label = Printf.sprintf "%s/%s" file pr.name in
      if pr.ok then check_accept ~label p pr.ctx
      else check_reject ?expect:pr.label ~label p pr.ctx)
    probes

let spend ?(datum = uI 0) ?(redeemer = uC 1 []) ?(outputs = []) ?(inputs = [ spent_input ])
    ~sigs ~range () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(script_info ~datum SC.Spending 2) ()

let wrong_purpose_ctx =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[ ben; cust; a1; a2 ]
    ~redeemer:(uC 1 []) ~scriptinfo:(script_info SC.Minting 1) ()

(* ---- FC00 ----------------------------------------------------------- *)

let test_fc00 _ =
  run "fc00_always_accept.karda"
    [ accept "any spending transaction" (spend ~sigs:[] ~range:range_all ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ];
  (* R1: an unconditional accept is compiled with the located warning. *)
  let path, src = example "always_accept.karda" in
  match Cabol_karda.Karda.compile_source ~path src with
  | Error ds -> assert_failure (diag_text ds)
  | Ok out ->
      assert_bool "R1 warning present"
        (List.exists
           (fun d -> d.D.code = "CIR-W-R1R2" && d.D.severity = D.Warning)
           out.Cabol_backend.Compile.diagnostics)

(* ---- FC01 ----------------------------------------------------------- *)

let vest_datum dl = uC 0 [ uB ben; uI dl ]

let test_fc01_claim _ =
  run "fc01_vesting_claim.karda"
    [ accept "claim: ben signed, lower bound 2000 >= 1000"
        (spend ~datum:(vest_datum 1000) ~sigs:[ ben ] ~range:(range_from 2000) ());
      accept "claim: lower bound exactly the deadline"
        (spend ~datum:(vest_datum 1000) ~sigs:[ ben ] ~range:(range_from 1000) ());
      reject "claim: other signer"
        (spend ~datum:(vest_datum 1000) ~sigs:[ other ] ~range:(range_from 2000) ());
      reject "claim: too early (500)"
        (spend ~datum:(vest_datum 1000) ~sigs:[ ben ] ~range:(range_from 500) ());
      reject "claim: unbounded lower bound"
        (spend ~datum:(vest_datum 1000) ~sigs:[ ben ] ~range:range_all ());
      reject ~label:[] "claim: datum arity (one field missing)"
        (spend ~datum:(uC 0 [ uB ben ]) ~sigs:[ ben ] ~range:(range_from 2000) ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ]

let refund_sidecar = ("fc01.json", sidecar_json [ ("custodian", cbor_bytes cust) ])

let test_fc01_refund _ =
  run ~params_sidecar:refund_sidecar "fc01_vesting_refund.karda"
    [ accept "refund: custodian signed" (spend ~sigs:[ cust ] ~range:range_all ());
      reject "refund: beneficiary signed instead" (spend ~sigs:[ ben ] ~range:range_all ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ]

(* ---- FC02 ----------------------------------------------------------- *)

let test_fc02 _ =
  let hello = Bytes.of_string "Hello, World!" in
  run "fc02_hello_owner.karda"
    [ accept "message ok + owner signed"
        (spend ~datum:(uB ben) ~redeemer:(uB hello) ~sigs:[ ben ] ~range:range_all ());
      reject "wrong message"
        (spend ~datum:(uB ben) ~redeemer:(uB (Bytes.of_string "Hello, World")) ~sigs:[ ben ]
           ~range:range_all ());
      reject "owner did not sign"
        (spend ~datum:(uB ben) ~redeemer:(uB hello) ~sigs:[ other ] ~range:range_all ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ]

(* ---- FC03 ----------------------------------------------------------- *)

let test_fc03 _ =
  let extra n = List.init n (fun i -> key28 (Char.chr (0x61 + i))) in
  run "fc03_multisig_threshold.karda"
    [ accept "a1 + a2" (spend ~sigs:[ a1; a2 ] ~range:range_all ());
      accept "a2 + a3 + a1" (spend ~sigs:[ a2; a3; a1 ] ~range:range_all ());
      reject "a1 alone" (spend ~sigs:[ a1 ] ~range:range_all ());
      reject "a1 listed twice counts once" (spend ~sigs:[ a1; a1 ] ~range:range_all ());
      reject "two unauthorized keys" (spend ~sigs:[ other; ben ] ~range:range_all ());
      accept "eight signatories" (spend ~sigs:(a1 :: a2 :: extra 6) ~range:range_all ());
      reject "nine signatories" (spend ~sigs:(a1 :: a2 :: extra 7) ~range:range_all ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ]

(* ---- FC04: needs tx.mint.* (see the blocker note) ------------------- *)

let auth_tx = Bytes.make 32 '\x11'

let in_ref txid ix =
  uC 0 [ uC 0 [ uB txid; uI ix ]; txout (addr_pkh (key28 'k')) 5 [] None ]

(** The Wave 1 backend binds the flattened-mint loops in the wrong order
    ([cir_inner_*] is free in the outer loop: BE-CPS-WF). Until that lands,
    every program that reads [tx.mint.*] fails to build, so the FC04
    battery is skipped with the located blocker — never weakened. *)
let mint_blocked () =
  let path, src = example "fc04_nft_mint_one_shot.karda" in
  match Cabol_karda.Karda.compile_source ~requested_optimization:O.O1 ~path src with
  | Ok { Cabol_backend.Compile.artifacts = Some _; _ } -> None
  | Ok { Cabol_backend.Compile.diagnostics = ds; _ } | Error ds ->
      let t = diag_text ds in
      if includes t "cir_inner" then Some t
      else assert_failure ("FC04 failed for another reason: " ^ t)

let mint_info pol = uC (SC.script_info_tag SC.Minting) [ uB pol ]

let test_fc04 _ =
  (match mint_blocked () with
  | Some why ->
      skip_if true
        ("BLOCKED by the Wave 1 backend (TxMintFlattened loop order, \
          src/backend/cardano_ir_lower.ml bind_mint_flat): " ^ why)
  | None -> ());
  let mctx ?(inputs = [ in_ref auth_tx 0 ]) ~mint () =
    ctx_of ~inputs ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:(uI 0) ~mint
      ~scriptinfo:(mint_info policy_b) ()
  in
  let entry pol toks = (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks)) in
  let nft = Bytes.of_string "nft" and alt = Bytes.of_string "alt" in
  run "fc04_nft_mint_one_shot.karda"
    [ accept "authority spent once, one nft of qty 1"
        (mctx ~mint:[ entry policy_b [ (nft, 1) ] ] ());
      accept "alternate token name"
        (mctx ~mint:[ entry policy_b [ (alt, 1) ] ] ());
      accept "entries of other policies are ignored"
        (mctx ~mint:[ entry (key28 'Q') [ (nft, 7); (alt, 2) ]; entry policy_b [ (nft, 1) ] ] ());
      reject "authority missing" (mctx ~inputs:[] ~mint:[ entry policy_b [ (nft, 1) ] ] ());
      reject "authority index 1"
        (mctx ~inputs:[ in_ref auth_tx 1 ] ~mint:[ entry policy_b [ (nft, 1) ] ] ());
      reject "wrong authority txid"
        (mctx ~inputs:[ in_ref (Bytes.make 32 '\x22') 0 ]
           ~mint:[ entry policy_b [ (nft, 1) ] ] ());
      reject "authority spent twice"
        (mctx ~inputs:[ in_ref auth_tx 0; in_ref auth_tx 0 ]
           ~mint:[ entry policy_b [ (nft, 1) ] ] ());
      reject "second zero-quantity token under the own policy"
        (mctx ~mint:[ entry policy_b [ (nft, 1); (alt, 0) ] ] ());
      reject "quantity 2" (mctx ~mint:[ entry policy_b [ (nft, 2) ] ] ());
      reject "quantity 0" (mctx ~mint:[ entry policy_b [ (nft, 0) ] ] ());
      reject "no mint" (mctx ~mint:[] ());
      reject "only a foreign policy minted"
        (mctx ~mint:[ entry (key28 'Q') [ (nft, 1) ] ] ()) ]

(* ---- FC05: SUB-PARAM-1 ---------------------------------------------- *)

let fc05_sidecar ?(minimum = 60) ?(deadline = 1000) ?(b = ben) ?(c = cust) () =
  ( "fc05.json",
    sidecar_json
      [ ("ben", cbor_bytes b); ("custodian", cbor_bytes c);
        ("minimum", cbor_int minimum); ("deadline", cbor_int deadline) ] )

let claim = uC 0 []
let cancel = uC 1 []
let pay who n = txout (addr_pkh who) n [] None

let test_fc05 _ =
  run ~params_sidecar:(fc05_sidecar ()) "fc05_vault_claim_cancel.karda"
    [ accept "claim: signed, after the deadline, 60 paid"
        (spend ~redeemer:claim ~outputs:[ pay ben 60 ] ~sigs:[ ben ] ~range:(range_from 1000) ());
      accept "claim: two byte-identical outputs both count (30 + 30)"
        (spend ~redeemer:claim ~outputs:[ pay ben 30; pay ben 30 ] ~sigs:[ ben ]
           ~range:(range_from 2000) ());
      reject "claim: one of the identical outputs only (30 < 60)"
        (spend ~redeemer:claim ~outputs:[ pay ben 30 ] ~sigs:[ ben ] ~range:(range_from 2000) ());
      reject "claim: paid to someone else"
        (spend ~redeemer:claim ~outputs:[ pay other 99 ] ~sigs:[ ben ] ~range:(range_from 2000) ());
      reject "claim: before the deadline"
        (spend ~redeemer:claim ~outputs:[ pay ben 60 ] ~sigs:[ ben ] ~range:(range_from 999) ());
      reject "claim: beneficiary did not sign"
        (spend ~redeemer:claim ~outputs:[ pay ben 60 ] ~sigs:[ cust ] ~range:(range_from 2000) ());
      accept "cancel: custodian signed" (spend ~redeemer:cancel ~sigs:[ cust ] ~range:range_all ());
      reject "cancel: custodian did not sign"
        (spend ~redeemer:cancel ~sigs:[ ben ] ~range:range_all ());
      reject ~label:[ "cir: bad variant shape" ] "unknown action"
        (spend ~redeemer:(uC 2 []) ~sigs:[ cust ] ~range:range_all ());
      reject ~label:[ wrong_purpose ] "wrong purpose" wrong_purpose_ctx ]

let compile_fc05 ?params_sidecar () =
  let path, src = example "fc05_vault_claim_cancel.karda" in
  Cabol_karda.Karda.compile_source ~requested_optimization:O.O3 ?params_sidecar ~path src

let has_code code (out : Cabol_backend.Compile.compile_outcome) =
  List.exists (fun d -> d.D.code = code) out.Cabol_backend.Compile.diagnostics

let test_sidecar_semantics _ =
  (* No sidecar: the curried audit form with the BE-PARAM-AUDIT warning. *)
  (match compile_fc05 () with
  | Ok out ->
      assert_bool "unapplied compile warns BE-PARAM-AUDIT" (has_code "BE-PARAM-AUDIT" out)
  | Error ds -> assert_failure (diag_text ds));
  (* Applied: no audit warning; hash-after-apply; deterministic. *)
  let fp sc =
    match compile_fc05 ~params_sidecar:sc () with
    | Ok { Cabol_backend.Compile.artifacts = Some a; diagnostics } ->
        assert_bool "applied instance has no audit warning"
          (not (List.exists (fun d -> d.D.code = "BE-PARAM-AUDIT") diagnostics));
        a.Cabol_backend.Backend_artifacts.build_fingerprint
    | Ok _ -> assert_failure "no artifacts"
    | Error ds -> assert_failure (diag_text ds)
  in
  let f1 = fp (fc05_sidecar ()) and f2 = fp (fc05_sidecar ~minimum:61 ()) in
  assert_bool "different values, different deployment hash" (f1 <> f2);
  assert_equal ~msg:"same sidecar, same fingerprint" ~printer:Fun.id f1 (fp (fc05_sidecar ()));
  (* Sidecar errors are located, fail-closed, and never compile. *)
  let fails ?(code = "") label sc =
    match compile_fc05 ~params_sidecar:sc () with
    | Error ds ->
        assert_bool (label ^ ": expected " ^ code ^ ", got " ^ diag_text ds)
          (code = "" || List.exists (fun d -> d.D.code = code) ds)
    | Ok _ -> assert_failure (label ^ ": expected a sidecar error")
  in
  fails ~code:"BE-PARAM-TYPE" "27-byte key for a pkh param"
    (fc05_sidecar ~b:(Bytes.make 27 'z') ());
  fails ~code:"BE-PARAM-ARITY" "missing parameter"
    ("s.json", sidecar_json [ ("ben", cbor_bytes ben) ]);
  fails ~code:"BE-PARAM-NAME" "unknown parameter"
    ( "s.json",
      sidecar_json
        [ ("ben", cbor_bytes ben); ("custodian", cbor_bytes cust);
          ("minimum", cbor_int 1); ("zzz", cbor_int 2) ] );
  fails "malformed JSON" ("s.json", "{not json");
  (* Values never live in source: the example carries no 28-byte literal. *)
  let _, src = example "fc05_vault_claim_cancel.karda" in
  assert_bool "no hash literal in a parameterized source" (not (includes src "0x"))

let suite =
  "karda_family"
  >::: [ "fc00" >:: test_fc00; "fc01-claim" >:: test_fc01_claim;
         "fc01-refund" >:: test_fc01_refund; "fc02" >:: test_fc02;
         "fc03" >:: test_fc03; "fc04" >:: test_fc04; "fc05" >:: test_fc05;
         "sub-param-1" >:: test_sidecar_semantics ]

let () = run_test_tt_main suite
