open OUnit2
open Cardaql_test_support

(** Independent golden CBOR for TxOutRef Constr 0 [B(T*32), I 0]. *)
let payment_hash =
  let raw = "\xd8\x79\x9f\x58\x20" ^ Bytes.to_string tx_id ^ "\x00\xff" in
  let module Blake = Digestif.Make_BLAKE2B (struct let digest_size = 32 end) in
  Bytes.of_string Blake.(to_raw_string (digest_string raw))

let test_sell_nft _ =
  let datum = uC 0 [uB seller; uB buyer; uI 100; uB policy_id; uB token] in
  let pay ?(hash = payment_hash) n = txout ~datum:(uC 1 [uB hash]) (addr_pkh seller) n in
  let delivery ?(to_ = buyer) ?(pol = policy_id) ?(tok = token) () =
    txout ~assets:[pol, tok, 1] (addr_pkh to_) 2 in
  let ctx ?(inputs = [own_input]) outputs = context ~inputs ~outputs (spending datum) in
  let mixed = txout (addr_script (key 'X')) 3 in
  run_example "sell_nft.upql"
    [ "payment and delivery", true, ctx [pay 100; delivery ()];
      "mixed outputs", true, ctx [mixed; delivery (); pay 100];
      "payment missing", false, ctx [delivery ()];
      "payment low", false, ctx [pay 99; delivery ()];
      "datum hash mismatch", false, ctx [pay ~hash:(Bytes.make 32 'Z') 100; delivery ()];
      "payment without datum hash", false, ctx [txout (addr_pkh seller) 100; delivery ()];
      "delivery missing", false, ctx [pay 100];
      "delivery wrong buyer", false, ctx [pay 100; delivery ~to_:seller ()];
      "delivery wrong policy", false, ctx [pay 100; delivery ~pol:(key 'Q') ()];
      "delivery wrong name", false, ctx [pay 100; delivery ~tok:(Bytes.of_string "OTHER") ()];
      "ADA is not NFT", false, ctx [pay 100; txout (addr_pkh buyer) 2];
      "two own script inputs", false,
        ctx ~inputs:[own_input; txin 1 (txout (addr_script script_hash) 20)] [pay 100; delivery ()] ]

let hex b = Bytes.to_seq b |> List.of_seq |> List.map (fun c -> Printf.sprintf "%02x" (Char.code c)) |> String.concat ""
let sql_bytes b = "X'" ^ hex b ^ "'"
let validator purpose expression =
  Printf.sprintf "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR V (%s) AS ASSERT allowed: %s;" purpose expression

let test_purposes _ =
  let hash = sql_bytes issuer in
  let cred = uC 0 [uB issuer] in
  let cert = uC 0 [cred; just (uI 5)] in
  let voter = uC 1 [cred] in
  let proposal = uC 0 [uI 8; cred; uC 6 []] in
  let cases =
    [ "SPENDING", "own_input.output_idx = 0", spending (uI 0), spending (uI 0);
      "MINTING", "own_mint.policy_id = " ^ sql_bytes policy_id, minting, uC 0 [uB (key 'Q')];
      "REWARDING", "own_reward.credential_kind = 'key' AND own_reward.credential_hash = " ^ hash,
        rewarding issuer, rewarding buyer;
      "CERTIFYING", "own_cert.cert_idx = 2 AND own_cert.cert_tag = 0 AND own_cert.credential_hash = " ^ hash,
        certifying 2 cert, certifying 3 cert;
      "VOTING", "own_vote.voter_hash = " ^ hash, voting voter, voting (uC 1 [uC 0 [uB buyer]]);
      "PROPOSING", "own_proposal.proposal_idx = 2 AND own_proposal.deposit = 8",
        proposing 2 proposal, proposing 3 proposal ] in
  List.iter (fun (purpose, expr, good, bad) ->
    let source = validator purpose expr in
    let positives = ["correct subject", true, context good] in
    let semantic = if purpose = "SPENDING" then [] else ["different subject", false, context bad] in
    run_source ~path:(String.lowercase_ascii purpose ^ ".upql") source (positives @ semantic);
    let artifacts = compile O.O3 source in
    let wrong = if purpose = "MINTING" then spending (uI 0) else minting in
    parity ~label:(purpose ^ "/checked/wrong purpose") artifacts false (context wrong)) cases

let test_asset_fusions _ =
  let pol = sql_bytes policy_id and tok = sql_bytes token
    and who = sql_bytes seller in
  let sum_src =
    "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR V (SPENDING) AS ASSERT s: "
    ^ "COALESCE((SELECT SUM(a.qty) FROM tx_outputs o "
    ^ "JOIN tx_output_assets a ON a.output_idx = o.idx "
    ^ "WHERE PAYS_PKH(o, " ^ who ^ ") AND a.policy_id = " ^ pol
    ^ " AND a.asset_name = " ^ tok ^ "), 0) = 3;"
  in
  let pay n = txout ~assets:[policy_id, token, n] (addr_pkh seller) 2 in
  let ctx outs = context ~outputs:outs (spending (uI 0)) in
  run_source ~path:"asset_sum.upql" sum_src
    [ "two outputs sum to 3", true, ctx [pay 1; pay 2];
      "single output qty 3", true, ctx [pay 3];
      "asset absent", false, ctx [txout (addr_pkh seller) 2];
      "wrong policy ignored", false,
        ctx [txout ~assets:[key 'Q', token, 3] (addr_pkh seller) 2];
      "wrong token ignored", false,
        ctx [txout ~assets:[policy_id, Bytes.of_string "OTHER", 3]
               (addr_pkh seller) 2];
      "paid to someone else", false,
        ctx [txout ~assets:[policy_id, token, 3] (addr_pkh buyer) 2] ];
  let exists_src =
    "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR V (SPENDING) AS ASSERT s: "
    ^ "EXISTS (SELECT 1 FROM tx_outputs o "
    ^ "JOIN tx_output_assets a ON a.output_idx = o.idx "
    ^ "WHERE a.policy_id = " ^ pol ^ " AND a.asset_name = " ^ tok
    ^ " AND a.qty >= 2);"
  in
  run_source ~path:"asset_exists.upql" exists_src
    [ "qty 2 present", true, ctx [pay 2];
      "qty 1 only", false, ctx [pay 1];
      "no outputs", false, ctx [];
      "ada only", false, ctx [txout (addr_pkh buyer) 5] ]

let () = run_test_tt_main ("cardaql_runtime" >::: [
  "sell NFT payment and delivery" >:: test_sell_nft;
  "six purpose subjects" >:: test_purposes;
  "asset join fusions" >:: test_asset_fusions ])
