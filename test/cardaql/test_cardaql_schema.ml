open OUnit2
open Cardaql_test_support

let bytes_literal b = "X'" ^ (Bytes.to_seq b |> List.of_seq
  |> List.map (fun c -> Printf.sprintf "%02x" (Char.code c)) |> String.concat "") ^ "'"
let source expression =
  "TARGET CARDANO_UPLC_V3; CREATE VALIDATOR Schema (SPENDING) AS ASSERT agrees: " ^ expression ^ ";"
let run name expression cases = run_source ~path:(name ^ ".upql") (source expression) cases
let ctx ?inputs ?reference_inputs ?outputs ?mint ?withdrawals ?certs ?votes
    ?proposals ?datums ?redeemers ?treasury ?donation ?range ?signers () =
  context ?inputs ?reference_inputs ?outputs ?mint ?withdrawals ?certs ?votes
    ?proposals ?datums ?redeemers ?treasury ?donation ?range ?signers (spending (uI 0))

let test_aggregates _ =
  let outputs = [txout (addr_pkh buyer) 2; txout (addr_pkh buyer) 5; txout (addr_pkh buyer) 5] in
  run "aggregates_nonempty"
    "(SELECT COUNT(*) FROM tx_outputs) = 3 AND COALESCE((SELECT SUM(o.lovelace) FROM tx_outputs o), 99) = 12 AND COALESCE((SELECT MIN(o.lovelace) FROM tx_outputs o), 99) = 2 AND COALESCE((SELECT MAX(o.lovelace) FROM tx_outputs o), 99) = 5"
    ["duplicates retained", true, ctx ~outputs (); "empty", false, ctx ()];
  run "aggregates_empty"
    "(SELECT COUNT(*) FROM tx_outputs) = 0 AND COALESCE((SELECT SUM(o.lovelace) FROM tx_outputs o), 7) = 7 AND COALESCE((SELECT MIN(o.lovelace) FROM tx_outputs o), 8) = 8 AND COALESCE((SELECT MAX(o.lovelace) FROM tx_outputs o), 9) = 9"
    ["empty defaults", true, ctx (); "nonempty", false, ctx ~outputs ()]

let test_nullable _ =
  let target = bytes_literal buyer in
  let script = txout (addr_script script_hash) 7 in
  let pkh = txout (addr_pkh buyer) 3 in
  run "nullable_equality"
    ("EXISTS (SELECT 1 FROM tx_outputs o WHERE o.address_pkh = " ^ target ^ ")")
    ["script before key", true, ctx ~outputs:[script; pkh] ();
     "script only false", false, ctx ~outputs:[script] ()];
  run "nullable_guard"
    ("EXISTS (SELECT 1 FROM tx_outputs o WHERE o.address_pkh IS NOT NULL AND o.address_pkh <> " ^ target ^ ")")
    ["null excluded", false, ctx ~outputs:[script] ();
     "other key", true, ctx ~outputs:[script; txout (addr_pkh seller) 2] ()];
  run "nullable_coalesce"
    ("EXISTS (SELECT 1 FROM tx_outputs o WHERE COALESCE(o.address_pkh, " ^ target ^ ") = " ^ target ^ ")")
    ["coalesce script to buyer", true, ctx ~outputs:[script] ()];
  run "nullable_columns"
    "EXISTS (SELECT 1 FROM tx_outputs o WHERE o.inline_datum IS NULL AND o.datum_hash IS NULL AND o.reference_script IS NULL AND o.stake_credential IS NULL)"
    ["absent values", true, ctx ~outputs:[pkh] ()]

let test_cte_and_case _ =
  run "cte"
    "EXISTS (WITH paid AS (SELECT o.lovelace AS amount FROM tx_outputs o WHERE o.lovelace >= 3) SELECT 1 FROM paid p WHERE p.amount = 5)"
    ["projected filtered row", true, ctx ~outputs:[txout (addr_pkh buyer) 5] ();
     "filter excludes", false, ctx ~outputs:[txout (addr_pkh buyer) 2] ()];
  run "ordinary_case"
    "CASE WHEN tx_info.fee = 1 THEN NOT EXISTS (SELECT 1 FROM tx_outputs o WHERE o.lovelace < 0) ELSE FALSE END"
    ["case then", true, ctx ()]

let test_tx_info_and_interval _ =
  run "txinfo"
    ("tx_info.tx_id = " ^ bytes_literal tx_id ^ " AND tx_info.fee = 1 AND tx_info.current_treasury_amount IS NULL AND tx_info.treasury_donation IS NULL")
    ["treasury absent", true, ctx (); "treasury present", false, ctx ~treasury:(just (uI 4)) ()];
  run "treasury_present"
    "COALESCE(tx_info.current_treasury_amount, 0) = 4 AND COALESCE(tx_info.treasury_donation, 0) = 2"
    ["treasury values", true, ctx ~treasury:(just (uI 4)) ~donation:(just (uI 2)) ()];
  run "interval_null"
    "tx_valid_range.start_ms IS NULL AND tx_valid_range.end_ms IS NULL"
    ["infinite", true, ctx (); "finite start", false, ctx ~range:(from 10) ()];
  run "interval_finite"
    "COALESCE(tx_valid_range.start_ms, 0) = 10 AND COALESCE(tx_valid_range.end_ms, 0) = 20"
    ["finite", true, ctx ~range:(interval (bound (finite 10) true) (bound (finite 20) true)) ()]

let test_inputs_and_assets _ =
  let input = txin 7 (txout ~assets:[policy_id, token, 3] (addr_pkh buyer) 8) in
  run "reference_inputs"
    ("EXISTS (SELECT 1 FROM tx_reference_inputs i WHERE i.idx = 0 AND i.output_idx = 7 AND i.tx_id = " ^ bytes_literal tx_id ^ " AND i.lovelace = 8)")
    ["reference input", true, ctx ~reference_inputs:[input] (); "no reference input", false, ctx ()];
  run "input_assets"
    ("EXISTS (SELECT 1 FROM tx_inputs i JOIN tx_input_assets a ON a.input_idx = i.idx WHERE i.output_idx = 7 AND a.policy_id = " ^ bytes_literal policy_id ^ " AND a.asset_name = " ^ bytes_literal token ^ " AND a.qty = 3)")
    ["joined input assets", true, ctx ~inputs:[own_input; input] ();
     "no input asset", false, ctx ()];
  run "output_assets_exclude_ada"
    "(SELECT COUNT(*) FROM tx_output_assets) = 1"
    ["one native asset plus ADA", true, ctx ~outputs:[txout ~assets:[policy_id, token, 3] (addr_pkh buyer) 8] ();
     "ADA only", false, ctx ~outputs:[txout (addr_pkh buyer) 8] ()]

let test_governance_maps _ =
  let cred = uC 0 [uB buyer] in
  let script_cred = uC 1 [uB buyer] in
  run "withdrawal_kind"
    ("EXISTS (SELECT 1 FROM tx_withdrawals w WHERE w.credential_kind = 'key' AND w.credential_hash = " ^ bytes_literal buyer ^ " AND w.amount = 5)")
    ["key withdrawal", true, ctx ~withdrawals:[cred, uI 5] ();
     "same hash script withdrawal", false, ctx ~withdrawals:[script_cred, uI 5] ()];
  let cert = uC 0 [cred; just (uI 5)] in
  run "certificates"
    ("EXISTS (SELECT 1 FROM tx_certs c WHERE c.idx = 0 AND c.cert_tag = 0 AND c.credential_hash = " ^ bytes_literal buyer ^ ")")
    ["certificate", true, ctx ~certs:[cert] (); "no certificate", false, ctx ()];
  let voter = uC 1 [cred] in
  let action = uC 0 [uB tx_id; uI 3] in
  run "votes"
    ("EXISTS (SELECT 1 FROM tx_votes v WHERE v.voter_hash = " ^ bytes_literal buyer ^ " AND v.gov_action_tx_id = " ^ bytes_literal tx_id ^ " AND v.gov_action_idx = 3 AND v.vote = 1)")
    ["yes vote", true, ctx ~votes:[voter, uM [action, uC 1 []]] ();
     "no vote", false, ctx ~votes:[voter, uM [action, uC 0 []]] ()];
  let proposal = uC 0 [uI 8; cred; uC 6 []] in
  run "proposals"
    "EXISTS (SELECT 1 FROM tx_proposals p WHERE p.idx = 0 AND p.deposit = 8 AND p.action_tag = 6)"
    ["proposal", true, ctx ~proposals:[proposal] (); "no proposal", false, ctx ()]

let test_datum_redeemer_maps _ =
  let hash = Bytes.make 32 'D' in
  run "datums"
    ("EXISTS (SELECT 1 FROM tx_datums d WHERE d.datum_hash = " ^ bytes_literal hash ^ ")")
    ["datum entry", true, ctx ~datums:[uB hash, uI 7] ();
     "missing datum", false, ctx ()];
  run "redeemers"
    "EXISTS (SELECT 1 FROM tx_redeemers r WHERE r.purpose_tag = 2)"
    ["reward redeemer", true, ctx ~redeemers:[uC 2 [uC 0 [uB buyer]], uI 7] ();
     "missing redeemer", false, ctx ()]

let () = run_test_tt_main ("cardaql_schema" >::: [
  "aggregate empty and bag semantics" >:: test_aggregates;
  "total nullable columns" >:: test_nullable;
  "CTE and searched CASE" >:: test_cte_and_case;
  "singleton transaction and interval" >:: test_tx_info_and_interval;
  "inputs and native assets" >:: test_inputs_and_assets;
  "governance relations" >:: test_governance_maps;
  "datum and redeemer maps" >:: test_datum_redeemer_maps ])
