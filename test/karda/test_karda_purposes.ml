(** Wave 2d — all six Plutus V3 purposes through Karda.

    One shipped example per purpose ([examples/karda/purpose_*.karda]) is
    compiled and run under pluc at [-O3] and the labelled [-O1] build:
    a positive context, semantic negatives (each conjunct of the policy),
    and the wrong-purpose reject ([cir: wrong purpose]) against the next
    purpose's ScriptInfo. *)

open OUnit2
open Karda_test_support

let admin_bb = key28 '\xbb'
let admin_07 =
  Bytes.of_string
    "\x07\x0a\xaa\xd3\x64\xe0\xaa\x33\xe3\xfd\x51\x81\x6c\xcb\x04\xf9\x16\x24\x89\x06\x4a\x9e\x37\x8e\xa5\xaf\xcb\xf3"

let progs_of file =
  let path, src = example file in
  progs ~path src

type probe = { name : string; ok : bool; label : string list; ctx : U.data }

let accept name ctx = { name; ok = true; label = []; ctx }
let reject ?(label = [ req_fail ]) name ctx = { name; ok = false; label; ctx }

let run_probes file purpose probes =
  let p = progs_of file in
  List.iter
    (fun pr ->
      let label = Printf.sprintf "%s/%s" file pr.name in
      if pr.ok then check_accept ~label p pr.ctx
      else check_reject ~expect:pr.label ~label p pr.ctx)
    probes;
  ignore purpose

let wrong_ctx ?(redeemer = uI 1) other =
  ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:range_all ~sigs:[ admin_bb; admin_07 ]
    ~redeemer ~scriptinfo:(script_info other (purpose_arity other)) ()

let spend_ctx ?(datum = uB admin_bb) ?(redeemer = uI 5) ?(sigs = [ admin_bb ])
    ?(range = range_all) () =
  ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range ~sigs ~redeemer
    ~scriptinfo:(script_info ~datum SC.Spending 2) ()

let test_spending _ =
  run_probes "purpose_spend.karda" SC.Spending
    [ accept "owner signs, n>0" (spend_ctx ());
      reject "owner did not sign" (spend_ctx ~sigs:[ admin_07 ] ());
      reject "n = 0" (spend_ctx ~redeemer:(uI 0) ());
      reject "n < 0" (spend_ctx ~redeemer:(uI (-3)) ());
      reject ~label:[ "cir: bad datum"; "cir: byte length check failed" ]
        "datum not a 28-byte key" (spend_ctx ~datum:(uB (Bytes.make 27 'x')) ());
      reject ~label:[ wrong_purpose ] "wrong purpose (Minting)"
        (wrong_ctx SC.Minting) ];
  (* A non-integer redeemer fails closed: the declared codec is `int. *)
  let p = progs_of "purpose_spend.karda" in
  check_reject ~label:"redeemer bytes"
    ~expect:[ "cir: expected integer Data" ] p
    (spend_ctx ~redeemer:(uB (Bytes.make 3 'z')) ())

let nft_name = Bytes.of_string "nft"

let mint_ctx ?(redeemer = uI 0) ?(sigs = [ admin_bb ]) ~outputs () =
  ctx_of ~inputs:[] ~outputs ~range:range_all ~sigs ~redeemer
    ~scriptinfo:(uC (SC.script_info_tag SC.Minting) [ uB policy_b ]) ()

let nft_out ?(pol = policy_b) ?(tok = nft_name) q =
  txout (addr_pkh (key28 'd')) 2 (if q = 0 then [] else [ (pol, tok, q) ]) None

let test_minting _ =
  run_probes "purpose_mint.karda" SC.Minting
    [ accept "admin signs, nft of the own policy paid out"
        (mint_ctx ~outputs:[ nft_out 1 ] ());
      accept "two outputs, the nft counts across all of them"
        (mint_ctx ~outputs:[ nft_out 0; nft_out 1 ] ());
      reject "admin missing" (mint_ctx ~sigs:[] ~outputs:[ nft_out 1 ] ());
      reject "nft of another policy"
        (mint_ctx ~outputs:[ nft_out ~pol:(key28 'Q') 1 ] ());
      reject "another token name"
        (mint_ctx ~outputs:[ nft_out ~tok:(Bytes.of_string "other") 1 ] ());
      reject "no output" (mint_ctx ~outputs:[] ());
      reject ~label:[ wrong_purpose ] "wrong purpose (Spending)"
        (ctx_of ~inputs:[ spent_input ] ~outputs:[ nft_out 1 ] ~range:range_all
           ~sigs:[ admin_bb ] ~redeemer:(uI 0)
           ~scriptinfo:(script_info SC.Spending 2) ()) ]

let gov_ctx ?(sigs = [ admin_bb ]) ?(range = range_all) ?wdrl p =
  ctx_of ?wdrl ~inputs:[] ~outputs:[] ~range ~sigs ~redeemer:(uI 1)
    ~scriptinfo:(script_info p (purpose_arity p)) ()

let test_certifying _ =
  run_probes "purpose_certify.karda" SC.Certifying
    [ accept "admin signs" (gov_ctx SC.Certifying);
      reject "admin missing" (gov_ctx ~sigs:[ admin_07 ] SC.Certifying);
      reject "no signatures" (gov_ctx ~sigs:[] SC.Certifying);
      reject ~label:[ wrong_purpose ] "wrong purpose (Voting)" (gov_ctx SC.Voting);
      reject ~label:[ "cir: bad purpose payload" ] "extra payload field"
        (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[ admin_bb ]
           ~redeemer:(uI 1)
           ~scriptinfo:(script_info SC.Certifying 3) ()) ]

let test_rewarding _ =
  let cred = uC 0 [ uB (key28 'c') ] in
  run_probes "purpose_reward.karda" SC.Rewarding
    [ accept "admin signs, withdrawal 5" (gov_ctx ~wdrl:[ (cred, uI 5) ] SC.Rewarding);
      reject "no withdrawal" (gov_ctx SC.Rewarding);
      reject "zero withdrawal" (gov_ctx ~wdrl:[ (cred, uI 0) ] SC.Rewarding);
      reject "admin missing" (gov_ctx ~sigs:[] ~wdrl:[ (cred, uI 5) ] SC.Rewarding);
      reject ~label:[ wrong_purpose ] "wrong purpose (Certifying)"
        (gov_ctx ~wdrl:[ (cred, uI 5) ] SC.Certifying) ]

let test_voting _ =
  run_probes "purpose_vote.karda" SC.Voting
    [ accept "admin signs" (gov_ctx ~sigs:[ admin_07 ] SC.Voting);
      reject "admin missing" (gov_ctx ~sigs:[ admin_bb ] SC.Voting);
      reject ~label:[ wrong_purpose ] "wrong purpose (Proposing)"
        (gov_ctx ~sigs:[ admin_07 ] SC.Proposing) ]

let test_proposing _ =
  run_probes "purpose_propose.karda" SC.Proposing
    [ accept "admin signs, ends before 5000"
        (gov_ctx ~sigs:[ admin_07 ] ~range:(range_until 4999) SC.Proposing);
      reject "ends at 5000" (gov_ctx ~sigs:[ admin_07 ] ~range:(range_until 5000) SC.Proposing);
      reject "unbounded upper" (gov_ctx ~sigs:[ admin_07 ] SC.Proposing);
      reject "admin missing" (gov_ctx ~sigs:[] ~range:(range_until 10) SC.Proposing);
      reject ~label:[ wrong_purpose ] "wrong purpose (Minting)"
        (gov_ctx ~sigs:[ admin_07 ] ~range:(range_until 10) SC.Minting) ]

let suite =
  "karda_purposes"
  >::: [ "spending" >:: test_spending; "minting" >:: test_minting;
         "certifying" >:: test_certifying; "rewarding" >:: test_rewarding;
         "voting" >:: test_voting; "proposing" >:: test_proposing ]

let () = run_test_tt_main suite
