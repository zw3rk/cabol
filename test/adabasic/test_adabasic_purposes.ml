(** All six Plutus V3 purposes through the [adabasic] frontend: one tracked
    example per purpose (examples/adabasic/*.abas) compiled at -O3 and -O1
    (with discriminating labels) and run under pluc on real ScriptContext
    fixtures: accept, semantic rejects, and a wrong-purpose reject. Plus
    the R1 purpose-free always-accept warning. *)

open OUnit2
open Ab_support

let examples = "../../examples/adabasic"
let load name = (name, read_file (Filename.concat examples name))

let owner = Bytes.of_string "\x82\xfd\xbc\x92\x27\xc2\x6b\x0a\xa3\x18\xe0\x46\xcc\xdd\xa1\x32\xb4\xb9\xf8\xd0\xea\x5e\x28\xa8\x78\xb5\x6d\x0b"
let other = Bytes.make 28 'o'
let key_cred k = uC 0 [ uB k ]
let script_cred k = uC 1 [ uB k ]
let range_any = interval (bound neginf true) (bound posinf true)

let ctx ?mint ?certs ?props ?(sigs = []) ~redeemer scriptinfo =
  ctx_of ?mint ?certs ?props ~inputs:[] ~outputs:[] ~range:range_any ~sigs
    ~redeemer ~scriptinfo ()

(* ScriptInfo per purpose (Plutus V3 tags 0..5). *)
let si_spending = scriptinfo_spending spent_ref (uI 0)
let si_minting = uC 0 [ uB policy_b ]
let si_rewarding cred = uC 2 [ cred ]
let si_certifying idx cert = uC 3 [ uI idx; cert ]
let si_voting voter = uC 4 [ voter ]
let si_proposing idx prop = uC 5 [ uI idx; prop ]

let wrong = "cir: wrong purpose"

let purpose_case (file, src) ~accepts ~rejects ~wrong_purpose =
  let p = progs ~filename:file src in
  List.iter (fun (l, c) -> check_accept ~label:(file ^ ":" ^ l) p c) accepts;
  List.iter
    (fun (l, c) -> check_reject ~label:(file ^ ":" ^ l) p c)
    rejects;
  List.iter
    (fun (l, c) -> check_reject ~expect:wrong ~label:(file ^ ":" ^ l) p c)
    wrong_purpose

let test_spending _ =
  purpose_case (load "spending_signer.abas")
    ~accepts:
      [ ("owner-signed",
         ctx ~sigs:[ owner ] ~redeemer:(uI 0) si_spending);
        ("owner-among-others",
         ctx ~sigs:[ other; owner ] ~redeemer:(uI 0) si_spending) ]
    ~rejects:
      [ ("other-signer", ctx ~sigs:[ other ] ~redeemer:(uI 0) si_spending);
        ("no-signers", ctx ~sigs:[] ~redeemer:(uI 0) si_spending) ]
    ~wrong_purpose:
      [ ("minting-ctx", ctx ~sigs:[ owner ] ~redeemer:(uI 0) si_minting) ]

let mint_of entries =
  uM
    (List.map
       (fun (pol, toks) -> (uB pol, uM (List.map (fun (t, q) -> (uB t, uI q)) toks)))
       entries)

let test_minting _ =
  let t1 = Bytes.of_string "T1" in
  let mint = mint_of [ (policy_b, [ (t1, 1) ]) ] in
  purpose_case (load "mint_authorised.abas")
    ~accepts:
      [ ("authority-signed",
         ctx ~mint ~sigs:[ owner ] ~redeemer:(uI 0) si_minting) ]
    ~rejects:
      [ ("unsigned", ctx ~mint ~sigs:[ other ] ~redeemer:(uI 0) si_minting);
        ("other-policy",
         ctx ~mint ~sigs:[ owner ] ~redeemer:(uI 0) (uC 0 [ uB (Bytes.make 28 'Q') ])) ]
    ~wrong_purpose:
      [ ("spending-ctx", ctx ~mint ~sigs:[ owner ] ~redeemer:(uI 0) si_spending) ]

(** Folding [Ctx.Mint] (the nested [TxMintFlattened] walk): exactly one
    own-policy entry of quantity one; entries of other policies, in any
    position, are ignored. *)
let test_mint_fold _ =
  let t1 = Bytes.of_string "T1" and t2 = Bytes.of_string "T2" in
  let foreign = Bytes.make 28 'Q' in
  let run mint = ctx ~mint:(mint_of mint) ~redeemer:(uI 0) si_minting in
  purpose_case (load "mint_once.abas")
    ~accepts:
      [ ("one-token", run [ (policy_b, [ (t1, 1) ]) ]);
        ("foreign-first", run [ (foreign, [ (t2, 9) ]); (policy_b, [ (t1, 1) ]) ]);
        ("foreign-last", run [ (policy_b, [ (t1, 1) ]); (foreign, [ (t1, 5); (t2, 7) ]) ]) ]
    ~rejects:
      [ ("nothing-minted", run []);
        ("only-foreign", run [ (foreign, [ (t1, 1) ]) ]);
        ("quantity-two", run [ (policy_b, [ (t1, 2) ]) ]);
        ("two-token-names", run [ (policy_b, [ (t1, 1); (t2, 1) ]) ]);
        ("burn", run [ (policy_b, [ (t1, -1) ]) ]) ]
    ~wrong_purpose:
      [ ("spending-ctx",
         ctx ~mint:(mint_of [ (policy_b, [ (t1, 1) ]) ]) ~redeemer:(uI 0)
           si_spending) ]

let test_rewarding _ =
  let cred = key_cred owner in
  purpose_case (load "rewarding_credential.abas")
    ~accepts:
      [ ("same-credential",
         ctx ~redeemer:(uC 0 [ cred ]) (si_rewarding cred)) ]
    ~rejects:
      [ ("other-credential",
         ctx ~redeemer:(uC 0 [ key_cred other ]) (si_rewarding cred));
        ("script-vs-key",
         ctx ~redeemer:(uC 0 [ script_cred owner ]) (si_rewarding cred)) ]
    ~wrong_purpose:
      [ ("spending-ctx", ctx ~redeemer:(uC 0 [ cred ]) si_spending) ]

let test_certifying _ =
  let cred = key_cred owner in
  let cert c = uC 0 [ c; nothing ] in
  purpose_case (load "certifying_credential.abas")
    ~accepts:
      [ ("index-0",
         ctx ~certs:[ cert cred ] ~redeemer:(uC 0 [ cred ])
           (si_certifying 0 (cert cred)));
        ("index-1-of-2",
         ctx ~certs:[ cert (key_cred other); cert cred ]
           ~redeemer:(uC 0 [ cred ])
           (si_certifying 1 (cert cred))) ]
    ~rejects:
      [ ("other-credential",
         ctx ~certs:[ cert (key_cred other) ] ~redeemer:(uC 0 [ cred ])
           (si_certifying 0 (cert (key_cred other))));
        ("index-out-of-range",
         ctx ~certs:[ cert cred ] ~redeemer:(uC 0 [ cred ])
           (si_certifying 3 (cert cred)));
        ("index-points-elsewhere",
         ctx ~certs:[ cert (key_cred other); cert cred ]
           ~redeemer:(uC 0 [ cred ])
           (si_certifying 0 (cert cred))) ]
    ~wrong_purpose:
      [ ("spending-ctx",
         ctx ~certs:[ cert cred ] ~redeemer:(uC 0 [ cred ]) si_spending) ]

let test_voting _ =
  let cred = key_cred owner in
  let committee c = uC 0 [ c ] and drep c = uC 1 [ c ] in
  let pool = uC 2 [ uB owner ] in
  purpose_case (load "voting_credential.abas")
    ~accepts:
      [ ("committee", ctx ~redeemer:(uC 0 [ cred ]) (si_voting (committee cred)));
        ("drep", ctx ~redeemer:(uC 0 [ cred ]) (si_voting (drep cred))) ]
    ~rejects:
      [ ("other-credential",
         ctx ~redeemer:(uC 0 [ cred ]) (si_voting (committee (key_cred other))));
        ("pool-voter", ctx ~redeemer:(uC 0 [ cred ]) (si_voting pool));
        ("unknown-voter-tag",
         ctx ~redeemer:(uC 0 [ cred ]) (si_voting (uC 3 [ cred ]))) ]
    ~wrong_purpose:
      [ ("spending-ctx", ctx ~redeemer:(uC 0 [ cred ]) si_spending) ]

let test_proposing _ =
  let cred = key_cred owner in
  let prop deposit = uC 0 [ uI deposit; cred; uC 6 [] ] in
  let one deposit idx =
    ctx ~props:[ prop deposit ] ~redeemer:(uI 0)
      (si_proposing idx (prop deposit))
  in
  purpose_case (load "proposing_deposit.abas")
    ~accepts:
      [ ("large-deposit", one 100_000_000_000 0); ("boundary-deposit", one 5 0) ]
    ~rejects:
      [ ("zero-deposit-index-0", one 0 0); ("below-bound", one 4 0);
        ("zero-deposit-index-7", one 0 7);
        ("big-deposit-wrong-index", one 100_000_000_000 7) ]
    ~wrong_purpose:
      [ ("spending-ctx",
         ctx ~props:[ prop 9 ] ~redeemer:(uI 0) si_spending) ]

let test_r1_warning _ =
  let file, src = load "always_accept.abas" in
  let out, _ = compile_source ~filename:file Cabol_common.Optimization_level.O3 src in
  assert_bool "R1 unconditional-accept warning"
    (List.exists
       (fun (d : D.t) -> d.D.code = "CIR-W-R1R2")
       out.Cabol_backend.Compile.diagnostics);
  let p = progs ~filename:file src in
  check_accept ~label:"R1 spending" p
    (ctx ~redeemer:(uI 0) si_spending);
  check_accept ~label:"R1 minting" p (ctx ~redeemer:(uI 0) si_minting)

let suite =
  "adabasic_purposes"
  >::: [
        "spending" >:: test_spending;
        "minting" >:: test_minting;
        "mint-fold" >:: test_mint_fold;
        "rewarding" >:: test_rewarding;
        "certifying" >:: test_certifying;
        "voting" >:: test_voting;
        "proposing" >:: test_proposing;
        "r1-warning" >:: test_r1_warning;
      ]

let () = run_test_tt_main suite
