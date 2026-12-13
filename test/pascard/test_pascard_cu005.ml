(** Wave 2a — CU-005 English Auction through PasCard source.

    [examples/pascard/english_auction_cu005.pascard] (the golden of
    OPEN-WORLD-GOLDEN-SPEC.md §2.1) compiles through [Pascard] →
    [Cardano_ir_lower.compile] at [-O3] and [-O1] and runs the Wave 1
    accept/reject wire battery under pinned [pluc]. Each reject is
    discriminating: the program is also built with [~debug_labels:true] at
    [-O1] and the label of the failing check must be the [require] line of
    the PasCard source (or the named shape/ledger check), so a reject that
    fires at the wrong check fails. Also records the -O3/-O1 Flat sizes and
    depth-rescue counts, and checks the Source Map v3. *)

open OUnit2
open Pas_test_support

module Flat = Cabol_uplc.Flat_encode
module SMR = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_uplc.Optimize

let src = read_file "../../examples/pascard/english_auction_cu005.pascard"
let filename = "cu005.pascard"

(** Debug label of the [require] on the line containing [needle]. *)
let site needle =
  Printf.sprintf "cir: require failed @%s:%d" filename (line_of src needle)

let compile level = compile_outcome ~filename level src

(* ------------------------------------------------------------------ *)
(* Fixtures (the Wave 1 golden shapes).                                *)
(* ------------------------------------------------------------------ *)

let bidder_a = Bytes.make 28 'A'
let bidder_b = Bytes.make 28 'B'
let other_script_h = Bytes.make 28 'O'
let random_b = Bytes.make 28 'R'
let deadline = 1000
let min_bid = 100

let bid_d who amt = uC 0 [ uB who; uI amt ]
let top_none = uC 1 []
let top_some who amt = uC 0 [ bid_d who amt ]

let datum_with ?(seller = seller_b) ?(token = token_b) ?(dl = deadline) top =
  uC 0 [ uB seller; uB policy_b; uB token; uI min_bid; uI dl; top ]

let datum_d top = datum_with top
let redeemer_place who amt = uC 0 [ uB who; uI amt ]
let redeemer_close = uC 1 []
let nft = (policy_b, token_b, 1)

let cont_out ?(addr = addr_script script_h) ?(assets = [ nft ]) lovelace datum =
  txout addr lovelace assets (Some datum)

let spend ?(inputs = [ spent_input ]) ~datum ~outputs ~range ~sigs ~redeemer () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

type case = {
  label : string;
  accept : bool;
  expect : string option;
  ctx : U.data;
}

let acc label ctx = { label; accept = true; expect = None; ctx }
let rej label expect ctx = { label; accept = false; expect = Some expect; ctx }

let range_before = interval (bound neginf true) (bound (finite 999) true)
let range_after = interval (bound (finite 1000) true) (bound posinf true)
let range_at = interval (bound neginf true) (bound (finite 1000) true)
let range_posinf = interval (bound neginf true) (bound posinf true)
let range_open_u1000 = interval (bound neginf true) (bound (finite 1000) false)
let range_open_u1001 = interval (bound neginf true) (bound (finite 1001) false)
let range_l999_closed = interval (bound (finite 999) true) (bound posinf true)
let range_l999_open = interval (bound (finite 999) false) (bound posinf true)
let range_l1000_open = interval (bound (finite 1000) false) (bound posinf true)
let range_l998_open = interval (bound (finite 998) false) (bound posinf true)

let first_bid_outputs = [ cont_out 150 (datum_d (top_some bidder_a 150)) ]
let place_a1 = redeemer_place bidder_a 150

let a1_with ?(range = range_before) ?(sigs = [ bidder_a ])
    ?(outputs = first_bid_outputs) ?(datum = datum_d top_none)
    ?(redeemer = place_a1) () =
  spend ~datum ~outputs ~range ~sigs ~redeemer ()

(** Outbid previous top (A,150) with (B,200); refund 100+100 to A. *)
let refund_a = txout (addr_pkh bidder_a) 100 [] None

let outbid ?outputs ?(sigs = [ bidder_b ]) () =
  let outputs =
    match outputs with
    | Some o -> o
    | None ->
        [ refund_a; refund_a; cont_out 200 (datum_d (top_some bidder_b 200)) ]
  in
  spend ~datum:(datum_d (top_some bidder_a 150)) ~outputs ~range:range_before
    ~sigs ~redeemer:(redeemer_place bidder_b 200) ()

let close_win ?(range = range_after) ?(sigs = [ seller_b ])
    ?(outputs =
      [
        txout (addr_pkh seller_b) 200 [] None;
        txout (addr_pkh bidder_b) 0 [ nft ] None;
      ]) () =
  spend ~datum:(datum_d (top_some bidder_b 200)) ~outputs ~range ~sigs
    ~redeemer:redeemer_close ()

let close_nobid ?(range = range_after) ?(sigs = [ seller_b ])
    ?(outputs = [ txout (addr_pkh seller_b) 0 [ nft ] None ]) () =
  spend ~datum:(datum_d top_none) ~outputs ~range ~sigs
    ~redeemer:redeemer_close ()

let tampered_datum top ?seller ?dl () =
  a1_with ~outputs:[ cont_out 150 (datum_with ?seller ?dl top) ] ()

let s_signed = "require(SignedBy(Ctx.TxInfo, NewBidder))"
let s_before = "require(EndsBefore("
let s_minbid = "require(NewAmt >= Datum.MinBid)"
let s_outbid = "require(NewAmt > Prev.Amount)"
let s_refund = "require(LovelacePaidTo(Ctx.TxInfo, Prev.Bidder)"
let s_count = "require(ContCount = 1)"
let s_lovelace = "require(ContOut.Lovelace >= NewAmt)"
let s_nft = "require(AssetOf(ContOut.Value"
let s_datum = "require((ContOut.InlineDatum"
let s_after = "require(StartsAtOrAfter("
let s_auth = "require(SignedBy(Ctx.TxInfo, Datum.Seller) or"
let s_seller_paid = "require(LovelacePaidTo(Ctx.TxInfo, Datum.Seller) >= Win.Amount)"
let s_nft_winner = "require(AssetPaidTo(Ctx.TxInfo, Win.Bidder"
let s_seller_signed = "require(SignedBy(Ctx.TxInfo, Datum.Seller));"
let s_nft_returned = "require(AssetPaidTo(Ctx.TxInfo, Datum.Seller"

let battery () =
  let site = site in
  [
    (* Accepts. *)
    acc "A1-first-bid" (a1_with ());
    acc "A2-higher-bid-split-refund-100+100" (outbid ());
    acc "A3-close-winner" (close_win ());
    acc "A4-close-no-bids" (close_nobid ());
    acc "A1-open-U1000" (a1_with ~range:range_open_u1000 ());
    acc "A3-open-L999" (close_win ~range:range_l999_open ());
    acc "A3-open-L1000" (close_win ~range:range_l1000_open ());
    (* Purpose / signature / time. *)
    rej "R1-wrong-purpose" "cir: wrong purpose"
      (ctx_of ~inputs:[ spent_input ] ~outputs:first_bid_outputs
         ~range:range_before ~sigs:[ bidder_a ] ~redeemer:place_a1
         ~scriptinfo:(uC 0 [ uB policy_b ]) ());
    rej "R2-missing-sig" (site s_signed) (a1_with ~sigs:[] ());
    rej "R3-at-deadline" (site s_before) (a1_with ~range:range_at ());
    rej "R3b-posinf-upper" (site s_before) (a1_with ~range:range_posinf ());
    rej "R3d-open-U1001" (site s_before) (a1_with ~range:range_open_u1001 ());
    (* Bid amount rules. *)
    rej "R4-not-greater" (site s_outbid)
      (spend ~datum:(datum_d (top_some bidder_a 150))
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 150 (datum_d (top_some bidder_b 150));
           ]
         ~range:range_before ~sigs:[ bidder_b ]
         ~redeemer:(redeemer_place bidder_b 150) ());
    rej "R4b-below-minbid" (site s_minbid)
      (a1_with
         ~outputs:[ cont_out 50 (datum_d (top_some bidder_a 50)) ]
         ~redeemer:(redeemer_place bidder_a 50) ());
    (* Refund. *)
    rej "R5-short-refund" (site s_refund)
      (outbid
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 200 (datum_d (top_some bidder_b 200));
           ]
         ());
    rej "R5b-no-refund" (site s_refund)
      (outbid ~outputs:[ cont_out 200 (datum_d (top_some bidder_b 200)) ] ());
    rej "R5c-refund-wrong-pkh" (site s_refund)
      (outbid
         ~outputs:
           [
             txout (addr_pkh random_b) 150 [] None;
             cont_out 200 (datum_d (top_some bidder_b 200));
           ]
         ());
    (* Continuing output cardinality. *)
    rej "R6-two-continuing" (site s_count)
      (a1_with
         ~outputs:
           [
             cont_out 150 (datum_d (top_some bidder_a 150));
             cont_out 150 (datum_d (top_some bidder_a 150));
           ]
         ());
    rej "R6b-no-continuing" (site s_count) (a1_with ~outputs:[] ());
    (* Continuing output content. *)
    rej "R7-missing-nft" (site s_nft)
      (a1_with
         ~outputs:[ cont_out ~assets:[] 150 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b-underpaid-ada" (site s_lovelace)
      (a1_with
         ~outputs:[ cont_out 100 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b2-underpaid-ada-outbid" (site s_lovelace)
      (outbid
         ~outputs:
           [ refund_a; refund_a; cont_out 150 (datum_d (top_some bidder_b 200)) ]
         ());
    rej "R7c-datum-wrong-bidder" (site s_datum)
      (tampered_datum (top_some bidder_b 150) ());
    rej "R7c-datum-wrong-amount" (site s_datum)
      (tampered_datum (top_some bidder_a 151) ());
    rej "R7c-datum-wrong-deadline" (site s_datum)
      (tampered_datum (top_some bidder_a 150) ~dl:2000 ());
    rej "R7c-datum-wrong-seller" (site s_datum)
      (tampered_datum (top_some bidder_a 150) ~seller:random_b ());
    rej "R7d-datum-hash" "cir: no inline datum"
      (a1_with
         ~outputs:
           [
             uC 0
               [
                 addr_script script_h;
                 value 150 [ nft ];
                 uC 1 [ uB txid_b ];
                 uC 1 [];
               ];
           ]
         ());
    rej "R7e-other-script" (site s_count)
      (a1_with
         ~outputs:
           [
             cont_out ~addr:(addr_script other_script_h) 150
               (datum_d (top_some bidder_a 150));
           ]
         ());
    (* Close timing. *)
    rej "R8-close-early" (site s_after)
      (close_win
         ~range:(interval (bound neginf true) (bound (finite 999) true))
         ());
    rej "R8b-close-closed-L999" (site s_after)
      (close_win ~range:range_l999_closed ());
    rej "R8c-close-open-L998" (site s_after)
      (close_win ~range:range_l998_open ());
    (* Close authorization and payments. *)
    rej "R9-unauthorized-close" (site s_auth) (close_win ~sigs:[ random_b ] ());
    rej "R9b-underpaid-seller" (site s_seller_paid)
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 199 [] None;
             txout (addr_pkh bidder_b) 0 [ nft ] None;
           ]
         ());
    rej "R9c-nft-not-to-winner" (site s_nft_winner)
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 200 [] None;
             txout (addr_pkh bidder_b) 0 [] None;
           ]
         ());
    rej "A4n1-nobid-close-unsigned" (site s_seller_signed)
      (close_nobid ~sigs:[ random_b ] ());
    rej "A4n2-nft-not-returned" (site s_nft_returned)
      (close_nobid ~outputs:[ txout (addr_pkh random_b) 0 [ nft ] None ] ());
    (* Shape. *)
    rej "S1-bad-redeemer-tag" "cir: bad variant shape"
      (a1_with ~redeemer:(uC 2 []) ());
    rej "S2-datum-extra-field" "cir: bad record arity"
      (a1_with
         ~datum:
           (uC 0
              [
                uB seller_b; uB policy_b; uB token_b; uI min_bid; uI deadline;
                top_none; uI 0;
              ])
         ());
    rej "S3-datum-less-spend" "cir: missing datum"
      (ctx_of ~inputs:[ spent_input ] ~outputs:first_bid_outputs
         ~range:range_before ~sigs:[ bidder_a ] ~redeemer:place_a1
         ~scriptinfo:(uC 1 [ spent_ref; nothing ]) ());
    rej "S4-nobid-extra-field" "cir: bad variant shape"
      (a1_with ~datum:(datum_d (uC 1 [ uI 1 ])) ());
    rej "S5-close-extra-field" "cir: bad variant shape"
      (spend ~datum:(datum_d top_none)
         ~outputs:[ txout (addr_pkh seller_b) 0 [ nft ] None ]
         ~range:range_after ~sigs:[ seller_b ] ~redeemer:(uC 1 [ uI 1 ]) ());
    rej "S6-optbid-bad-tag" "cir: bad variant shape"
      (a1_with ~datum:(datum_d (uC 2 [])) ());
  ]

(** FAM-2 byte lengths: reject under [Strict_lengths], accept under
    [Lenient_lengths]; 28-byte controls accept in both. *)
let bidder27 = Bytes.make 27 'a'
let bidder29 = Bytes.make 29 'b'
let token33 = Bytes.make 33 'T'

let bid_ctx who =
  a1_with ~sigs:[ who ]
    ~outputs:[ cont_out 150 (datum_d (top_some who 150)) ]
    ~redeemer:(redeemer_place who 150) ()

let tok33_ctx =
  let nft33 = (policy_b, token33, 1) in
  spend
    ~datum:(datum_with ~token:token33 top_none)
    ~outputs:
      [
        cont_out ~assets:[ nft33 ] 150
          (datum_with ~token:token33 (top_some bidder_a 150));
      ]
    ~range:range_before ~sigs:[ bidder_a ] ~redeemer:place_a1
    ~inputs:[ txin 0 (txout (addr_script script_h) 0 [ nft33 ] None) ]
    ()

let fam2 =
  [
    ("F0-bidder28-control", bid_ctx bidder_a, None);
    ("F1-bidder27", bid_ctx bidder27, Some "cir: byte length check failed");
    ("F2-bidder29", bid_ctx bidder29, Some "cir: byte length check failed");
  ]

(* ------------------------------------------------------------------ *)
(* Tests.                                                              *)
(* ------------------------------------------------------------------ *)

let run_battery ?(debug = false) level =
  let _, artifacts = compile_outcome ~debug_labels:debug ~filename level src in
  let program = artifacts.Cabol_backend.Backend_artifacts.uplc_text in
  List.iter
    (fun case ->
      let label =
        Printf.sprintf "%s[%s%s]" case.label (O.to_string level)
          (if debug then ",labels" else "")
      in
      if case.accept then assert_pluc_accept ~label program case.ctx
      else
        assert_pluc_reject
          ?expect:(if debug then case.expect else None)
          ~label program case.ctx)
    (battery ())

let test_battery_o3 _ = run_battery O.O3
let test_battery_o1 _ = run_battery O.O1

(** Every reject fires at its expected check, and only there (-O1: the -O3
    optimizer hoists the total [trace] calls out of their branches). *)
let test_battery_labels_o1 _ = run_battery ~debug:true O.O1

let test_fam2_lengths _ =
  let strict = progs ~filename src in
  let lenient =
    {
      plain =
        (snd
           (let out =
              Pascard.compile_source_with ~requested_optimization:O.O3
                ~check_lengths:Cabol_backend.Cardano_ir.Lenient_lengths
                ~filename src
            in
            match out.Cabol_backend.Compile.artifacts with
            | Some a -> (out, a)
            | None -> assert_failure "lenient compile failed"))
          .Cabol_backend.Backend_artifacts.uplc_text;
      dbg =
        (let out =
           Pascard.compile_source_with ~requested_optimization:O.O1
             ~debug_labels:true
             ~check_lengths:Cabol_backend.Cardano_ir.Lenient_lengths ~filename
             src
         in
         match out.Cabol_backend.Compile.artifacts with
         | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text
         | None -> assert_failure "lenient compile failed");
    }
  in
  (* Lovelace is read before Datum.Token. Isolate the strict datum
     diagnostic with a canonical output, then pin the original invalid
     Value separately in both modes. *)
  check_reject ~expect:"cir: asset name too long"
    ~label:"F3-datum33[strict]" strict
    (a1_with ~datum:(datum_with ~token:token33 top_none) ());
  List.iter (fun (label, text) ->
      let r = pluc_run_args ~label text [tok33_ctx] in
      assert_equal ~msg:label (Pluc.Exited 6) r.Pluc.status;
      assert_equal ~msg:label ~printer:Fun.id
        "Evaluation error: unValueData: token name exceeds 32 bytes"
        (String.trim (pluc_blob r)))
    [("F3-token33[strict,O3]", strict.plain);
     ("F3-token33[strict,O1]", strict.dbg);
     ("F3-token33[lenient,O3]", lenient.plain);
     ("F3-token33[lenient,O1]", lenient.dbg)];
  List.iter
    (fun (label, ctx, expect) ->
      check_accept ~label:(label ^ "[lenient]") lenient ctx;
      match expect with
      | None -> check_accept ~label:(label ^ "[strict]") strict ctx
      | Some want ->
          check_reject ~expect:want ~label:(label ^ "[strict]") strict ctx)
    fam2

let flat_size artifacts =
  let prog = artifacts.Cabol_backend.Backend_artifacts.uplc_program in
  let a, b, c = prog.U.version in
  match Flat.encode_program (a, b, c) prog.U.term with
  | None -> assert_failure "flat encoding failed"
  | Some bytes -> Bytes.length bytes

(** Deployability gate: the -O3 Flat size must fit the 16,384 B mainnet
    [maxTxSize]. The -O1 size and the depth-rescue count are recorded, not
    gated (carry-forward N1): they are printed for the receipt. *)
let test_sizes _ =
  let _, a3 = compile O.O3 in
  let rescues_before = !Opt.depth_rescues in
  let _, a1 = compile O.O1 in
  let rescued_o1 = !Opt.depth_rescues - rescues_before in
  let s3 = flat_size a3 and s1 = flat_size a1 in
  Printf.printf "PASCARD-CU005 sizes: O3 flat=%d O1 flat=%d O1 depth_rescues=%d\n%!"
    s3 s1 rescued_o1;
  assert_bool (Printf.sprintf "O3 flat %d must fit maxTxSize 16384" s3)
    (s3 < 16384);
  assert_bool "O1 lowering differs from O3" (s1 <> s3)

let test_sourcemap _ =
  let _, artifacts = compile O.O3 in
  match artifacts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "expected Source Map v3"
  | Some json -> (
      match SMR.decode ~empty_policy:SMR.Require_nonempty json with
      | Error e -> assert_failure ("source map decode failed: " ^ e.SMR.message)
      | Ok dec ->
          assert_bool "expected mapped segments"
            (dec.SMR.stats.SMR.segment_count > 0);
          Printf.printf "PASCARD-CU005 sourcemap: segments=%d names=%d\n%!"
            dec.SMR.stats.SMR.segment_count dec.SMR.stats.SMR.name_count)

let test_check_clean _ =
  match Pascard.check_source ~filename src with
  | [] -> ()
  | ds -> assert_failure ("auction should check clean: " ^ diag_text ds)

let suite =
  "pascard_cu005"
  >::: [
         "check-clean" >:: test_check_clean;
         "battery-o3" >:: test_battery_o3;
         "battery-o1" >:: test_battery_o1;
         "battery-labels-o1" >:: test_battery_labels_o1;
         "fam2-lengths" >:: test_fam2_lengths;
         "sizes" >:: test_sizes;
         "sourcemap" >:: test_sourcemap;
       ]

let () = run_test_tt_main suite
