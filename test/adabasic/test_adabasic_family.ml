(** Family contracts FC00-FC07 and the SUB-PARAM-1 sidecar law, through the
    [adabasic] frontend and pluc.

    Each port under examples/adabasic/family compiles at -O3 and -O1 and
    runs accept and reject verdicts for every policy conjunct on real
    Spending contexts. Parameterised validators (FC01, FC05, FC07) are
    checked in both deployment shapes: values applied at compile time
    (hash-after-apply) and the curried audit form applied by the evaluator.
    FC04 reads the mint through the [TxMintFlattened] walk. *)

open OUnit2
open Ab_support

let dir = "../../examples/adabasic/family"
let load name = (name, read_file (Filename.concat dir name))

let ben = Bytes.make 28 'B'
let cust = Bytes.make 28 'C'
let stranger = Bytes.make 28 'X'

let range_from lo = interval (bound (finite lo) true) (bound posinf true)
let range_any = interval (bound neginf true) (bound posinf true)

let spend ?(range = range_any) ?(outputs = []) ?(sigs = []) ?(datum = uI 0)
    ?(redeemer = uI 0) () =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let wrong_purpose =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[ ben ]
    ~redeemer:(uI 0) ~scriptinfo:(uC 0 [ uB policy_b ]) ()

let pays who lovelace = txout (addr_pkh who) lovelace [] None

let test_fc00 _ =
  let file, src = load "fc00_always_accept.abas" in
  let p = progs ~filename:file src in
  check_accept ~label:"fc00 accept" p (spend ());
  check_accept ~label:"fc00 accept signed" p (spend ~sigs:[ ben ] ());
  check_reject ~expect:"cir: wrong purpose" ~label:"fc00 wrong purpose" p
    wrong_purpose

(* ---- FC01: SUB-PARAM-1 in both deployment shapes ------------------- *)

let test_fc01_sidecar _ =
  let file, src = load "fc01_vesting.abas" in
  let claim_ctx ~sigs ~lo = spend ~sigs ~range:(range_from lo) () in
  (* Applied: values baked in; the artifact is the deployable instance. *)
  let applied =
    progs ~validator:"Claim"
      ~params:[ ("beneficiary", uB ben); ("deadline", uI 1000) ]
      ~filename:file src
  in
  check_accept ~label:"fc01 claim" applied (claim_ctx ~sigs:[ ben ] ~lo:2000);
  check_accept ~label:"fc01 claim at deadline" applied
    (claim_ctx ~sigs:[ ben ] ~lo:1000);
  check_reject ~label:"fc01 claim bad sig" applied
    (claim_ctx ~sigs:[ stranger ] ~lo:2000);
  check_reject ~label:"fc01 claim early" applied
    (claim_ctx ~sigs:[ ben ] ~lo:500);
  check_reject ~expect:"cir: wrong purpose" ~label:"fc01 claim wrong purpose"
    applied wrong_purpose;
  (* Audit: curried leading binders, applied by the evaluator. *)
  let audit = progs ~validator:"Claim" ~filename:file src in
  let args ctx = [ uB ben; uI 1000; ctx ] in
  check_accept_args ~label:"fc01 audit claim" audit
    (args (claim_ctx ~sigs:[ ben ] ~lo:2000));
  check_reject_args ~label:"fc01 audit early" audit
    (args (claim_ctx ~sigs:[ ben ] ~lo:500));
  (* Stamps. *)
  (match
     (snd
        (compile_source ~validator:"Claim"
           ~params:[ ("beneficiary", uB ben); ("deadline", uI 1000) ]
           ~filename:file O.O3 src))
       .Cabol_backend.Backend_artifacts.script_params_info
   with
  | Some { params_mode = Params_applied; params_names; params_digest } ->
      assert_equal ~printer:(String.concat ",") [ "beneficiary"; "deadline" ]
        params_names;
      assert_bool "digest" (params_digest <> "")
  | _ -> assert_failure "expected Params_applied");
  (match
     (snd (compile_source ~validator:"Claim" ~filename:file O.O3 src))
       .Cabol_backend.Backend_artifacts.script_params_info
   with
  | Some { params_mode = Params_audit; _ } -> ()
  | _ -> assert_failure "expected Params_audit");
  (* Unknown sidecar names are a hard error. *)
  (match
     Cabol_adabasic.Adabasic.compile ~validator:"Claim"
       ~params:[ ("nope", uB ben) ] ~filename:file src
   with
  | Error ds ->
      assert_bool "CIR-E-PARAM"
        (List.exists (fun (d : D.t) -> d.D.code = "CIR-E-PARAM") ds)
  | Ok _ -> assert_failure "unknown parameter must be rejected");
  (* Refund: a separate validator of the same contract. *)
  let refund =
    progs ~validator:"Refund" ~params:[ ("custodian", uB cust) ] ~filename:file src
  in
  check_accept ~label:"fc01 refund" refund (spend ~sigs:[ cust ] ());
  check_reject ~label:"fc01 refund bad sig" refund (spend ~sigs:[ ben ] ())

(* ---- FC02 ---------------------------------------------------------- *)

let test_fc02 _ =
  let file, src = load "fc02_hello_owner.abas" in
  let p = progs ~filename:file src in
  let hello m = uC 0 [ uB (Bytes.of_string m) ] in
  let datum = uC 0 [ uB ben ] in
  check_accept ~label:"fc02 accept" p
    (spend ~sigs:[ ben ] ~datum ~redeemer:(hello "Hello, World!") ());
  check_reject ~label:"fc02 bad msg" p
    (spend ~sigs:[ ben ] ~datum ~redeemer:(hello "Goodbye") ());
  check_reject ~label:"fc02 owner unsigned" p
    (spend ~sigs:[ stranger ] ~datum ~redeemer:(hello "Hello, World!") ())

(* ---- FC03 ---------------------------------------------------------- *)

let hex_b s =
  Bytes.init (String.length s / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2)))

let a1 = hex_b "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2 = hex_b "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3 = hex_b "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

let test_fc03 _ =
  let file, src = load "fc03_multisig_threshold.abas" in
  let p = progs ~filename:file src in
  check_accept ~label:"fc03 a1+a2" p (spend ~sigs:[ a1; a2 ] ());
  check_accept ~label:"fc03 a2+a3" p (spend ~sigs:[ a2; a3 ] ());
  check_accept ~label:"fc03 all three" p (spend ~sigs:[ a1; a2; a3 ] ());
  check_reject ~label:"fc03 one of three" p (spend ~sigs:[ a1 ] ());
  check_reject ~label:"fc03 duplicate counts once" p
    (spend ~sigs:[ a1; a1; stranger ] ());
  check_reject ~label:"fc03 strangers" p (spend ~sigs:[ stranger; cust ] ());
  let nine = List.init 7 (fun i -> Bytes.make 28 (Char.chr (65 + i))) in
  check_accept ~label:"fc03 eight signatories" p
    (spend ~sigs:(a1 :: a2 :: List.tl nine) ());
  check_reject ~label:"fc03 nine signatories" p
    (spend ~sigs:(a1 :: a2 :: nine) ())

(* ---- FC05 ---------------------------------------------------------- *)

let test_fc05 _ =
  let file, src = load "fc05_vault_claim_cancel.abas" in
  let claim =
    progs ~validator:"Claim"
      ~params:
        [ ("beneficiary", uB ben); ("deadline", uI 1000);
          ("minimumpaid", uI 200) ]
      ~filename:file src
  in
  let go ?(lo = 2000) ?(sigs = [ ben ]) outputs =
    spend ~range:(range_from lo) ~sigs ~outputs ()
  in
  check_accept ~label:"fc05 two identical outputs both count" claim
    (go [ pays ben 100; pays ben 100 ]);
  check_accept ~label:"fc05 one big output" claim (go [ pays ben 250 ]);
  check_reject ~label:"fc05 underpaid" claim (go [ pays ben 100; pays ben 99 ]);
  check_reject ~label:"fc05 paid to someone else" claim
    (go [ pays stranger 500 ]);
  check_reject ~label:"fc05 unsigned" claim
    (go ~sigs:[ stranger ] [ pays ben 300 ]);
  check_reject ~label:"fc05 early" claim (go ~lo:999 [ pays ben 300 ]);
  let cancel =
    progs ~validator:"Cancel" ~params:[ ("custodian", uB cust) ]
      ~filename:file src
  in
  check_accept ~label:"fc05 cancel" cancel (spend ~sigs:[ cust ] ());
  check_reject ~label:"fc05 cancel unsigned" cancel (spend ~sigs:[ ben ] ())

(* ---- FC06 ---------------------------------------------------------- *)

let sha256_abc =
  hex_b "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"

let test_fc06 _ =
  let file, src = load "fc06_htlc_hashlock.abas" in
  let p = progs ~filename:file src in
  let datum = uC 0 [ uB seller_b; uB ben; uB sha256_abc; uI 1000 ] in
  let claim pre = uC 0 [ uB (Bytes.of_string pre) ] in
  let refund = uC 1 [] in
  let go ?(lo = 0) ~sigs redeemer =
    spend ~range:(range_from lo) ~sigs ~datum ~redeemer ()
  in
  check_accept ~label:"fc06 claim" p (go ~sigs:[ ben ] (claim "abc"));
  check_reject ~label:"fc06 claim wrong preimage" p
    (go ~sigs:[ ben ] (claim "abd"));
  check_reject ~label:"fc06 claim buyer unsigned" p
    (go ~sigs:[ seller_b ] (claim "abc"));
  check_accept ~label:"fc06 refund" p (go ~lo:1001 ~sigs:[ seller_b ] refund);
  check_reject ~label:"fc06 refund at deadline (strict)" p
    (go ~lo:1000 ~sigs:[ seller_b ] refund);
  check_reject ~label:"fc06 refund seller unsigned" p
    (go ~lo:1001 ~sigs:[ ben ] refund);
  check_reject ~label:"fc06 unknown constructor" p (go ~sigs:[ ben ] (uC 2 []));
  check_reject ~label:"fc06 claim wrong arity" p (go ~sigs:[ ben ] (uC 0 []));
  check_reject ~label:"fc06 refund wrong arity" p
    (go ~lo:1001 ~sigs:[ seller_b ] (uC 1 [ uI 1 ]));
  check_reject ~expect:"cir: wrong purpose" ~label:"fc06 wrong purpose" p
    wrong_purpose

(* ---- FC07 ---------------------------------------------------------- *)

let test_fc07 _ =
  let file, src = load "fc07_gift_simple.abas" in
  let applied = progs ~params:[ ("beneficiary", uB ben) ] ~filename:file src in
  check_accept ~label:"fc07 accept" applied (spend ~sigs:[ ben ] ());
  check_reject ~label:"fc07 bad sig" applied (spend ~sigs:[ stranger ] ());
  let audit = progs ~filename:file src in
  check_accept_args ~label:"fc07 audit accept" audit
    [ uB ben; spend ~sigs:[ ben ] () ];
  check_reject_args ~label:"fc07 audit reject" audit
    [ uB ben; spend ~sigs:[ stranger ] () ]

(* ---- FC04: one-shot mint ------------------------------------------ *)

let auth_input =
  uC 0 [ uC 0 [ uB (Bytes.make 32 '\x11'); uI 0 ];
         txout (addr_pkh stranger) 5 [] None ]

let test_fc04 _ =
  let file, src = load "fc04_nft_mint_one_shot.abas" in
  let p = progs ~filename:file src in
  let mint_of entries =
    uM (List.map (fun (pol, toks) ->
            (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks))) entries)
  in
  let ctx ?(inputs = [ auth_input ]) m =
    ctx_of ~mint:(mint_of m) ~inputs ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:(uI 0) ~scriptinfo:(uC 0 [ uB policy_b ]) ()
  in
  let one = [ (policy_b, [ (token_b, 1) ]) ] in
  check_accept ~label:"fc04 one-shot" p (ctx one);
  check_accept ~label:"fc04 foreign policy ignored (before own)" p
    (ctx ((Bytes.make 28 'f', [ (token_b, 9) ]) :: one));
  check_accept ~label:"fc04 foreign policy ignored (after own)" p
    (ctx (one @ [ (Bytes.make 28 'f', [ (token_b, 9) ]) ]));
  check_reject ~label:"fc04 quantity two" p
    (ctx [ (policy_b, [ (token_b, 2) ]) ]);
  check_reject ~label:"fc04 two token names" p
    (ctx [ (policy_b, [ (token_b, 1); (Bytes.of_string "Z", 1) ]) ]);
  check_reject ~label:"fc04 nothing minted" p (ctx []);
  check_reject ~label:"fc04 authority not spent" p
    (ctx ~inputs:[ spent_input ] one);
  check_reject ~label:"fc04 authority spent twice" p
    (ctx ~inputs:[ auth_input; auth_input ] one);
  check_reject ~expect:"cir: wrong purpose" ~label:"fc04 wrong purpose" p
    (spend ~sigs:[ ben ] ())

let suite =
  "adabasic_family"
  >::: [
        "fc00" >:: test_fc00;
        "fc01-sub-param-1" >:: test_fc01_sidecar;
        "fc02" >:: test_fc02;
        "fc03" >:: test_fc03;
        "fc04" >:: test_fc04;
        "fc05" >:: test_fc05;
        "fc06" >:: test_fc06;
        "fc07-sub-param-1" >:: test_fc07;
      ]

let () = run_test_tt_main suite
