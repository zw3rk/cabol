(** CU-005 English Auction through CardaLog (Wave 2c).

    The golden source [examples/cardalog/english_auction_cu005.clog]
    (OPEN-WORLD-GOLDEN-SPEC §2.3, byte-identical to the spec listing) is
    compiled by the [cardalog] pipeline (parse -> check -> Cardano_ir ->
    [Cardano_ir_lower.compile]) at [-O3], [-O1] and [-O1 --debug-labels],
    and run under pinned [pluc] against the Wave 1 accept/reject wire
    battery (same Data fixtures, same cases).

    Every reject is discriminating: the labelled build traces
    ["<check> @<file>:<line>"] and each reject asserts the exact check
    that fires. Check labels are resolved from the .clog text (the line
    of the goal), so a reject that passes for the wrong reason fails.

    The two identical refund UTXOs (A2-higher-bid) must sum: the refund
    check [Refunded >= PrevAmt] needs both 100-lovelace outputs. *)

open OUnit2
open Clog_support

module Flat = Cabol_uplc.Flat_encode
module SMR = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_uplc.Optimize
module IR = Cabol_backend.Cardano_ir

let filename = "english_auction_cu005.clog"
let src = read_file (example "english_auction_cu005.clog")

(** Debug label of the check written on the [nth] line containing [needle]. *)
let label_at ?nth needle =
  Printf.sprintf "cir: require failed @%s:%d" filename (line_of ?nth src needle)

(** Named checks of the golden source (goal text -> debug label). *)
let site = function
  | "bidder-signed" -> label_at "tx_signed_by(Tx, Bidder)"
  | "before-deadline" -> label_at "validity_ends_before(Tx, Deadline)"
  | "min-bid" -> label_at "NewAmt >= MinBid"
  | "outbid" -> label_at "NewAmt > PrevAmt"
  | "refund" -> label_at "Refunded >= PrevAmt"
  | "cont-lovelace@first" | "cont-lovelace@outbid" -> label_at "ContAda >= NewAmt"
  | "cont-nft@first" -> label_at "NftQty >= 1"
  | "cont-datum@first" -> label_at "NextDatum = auction("
  | "after-deadline" -> label_at "validity_starts_at_or_after(Tx, Deadline)"
  | "authorized" -> label_at "authorized_closer(Tx, Seller, Winner),"
  | "seller-paid" -> label_at "PaidSeller >= WinAmt"
  | "nft-to-winner" -> label_at ~nth:0 "NftOut >= 1"
  | "seller-signed" -> label_at "    tx_signed_by(Tx, Seller),"
  | "nft-returned" -> label_at ~nth:1 "NftOut >= 1"
  | n -> failwith ("unknown site " ^ n)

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

let cont_out ?(addr = addr_script script_h) ?(assets = [ nft ]) lovelace
    datum =
  txout addr lovelace assets (Some datum)

let spend ?(inputs = [ spent_input ]) ~datum ~outputs ~range ~sigs ~redeemer
    () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

(* ------------------------------------------------------------------ *)
(* Battery cases.                                                      *)
(* ------------------------------------------------------------------ *)

type case = {
  label : string;
  accept : bool;
  expect : string option;  (** debug label a reject must fire at *)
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
  spend ~datum:(datum_d (top_some bidder_a 150)) ~outputs
    ~range:range_before ~sigs ~redeemer:(redeemer_place bidder_b 200) ()

(** Close with winner (B,200). *)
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
  a1_with
    ~outputs:[ cont_out 150 (datum_with ?seller ?dl top) ]
    ()

let battery =
  [
    (* Accepts. *)
    acc "A1-first-bid" (a1_with ());
    acc "A2-higher-bid" (outbid ());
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
    rej "R2-missing-sig" (site "bidder-signed") (a1_with ~sigs:[] ());
    rej "R3-at-deadline" (site "before-deadline")
      (a1_with ~range:range_at ());
    rej "R3b-posinf-upper" (site "before-deadline")
      (a1_with ~range:range_posinf ());
    rej "R3d-open-U1001" (site "before-deadline")
      (a1_with ~range:range_open_u1001 ());
    (* Bid amount rules. *)
    rej "R4-not-greater" (site "outbid")
      (spend ~datum:(datum_d (top_some bidder_a 150))
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 150 (datum_d (top_some bidder_b 150));
           ]
         ~range:range_before ~sigs:[ bidder_b ]
         ~redeemer:(redeemer_place bidder_b 150) ());
    rej "R4b-below-minbid" (site "min-bid")
      (a1_with
         ~outputs:[ cont_out 50 (datum_d (top_some bidder_a 50)) ]
         ~redeemer:(redeemer_place bidder_a 50) ());
    (* Refund. *)
    rej "R5-short-refund" (site "refund")
      (outbid
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 200 (datum_d (top_some bidder_b 200));
           ]
         ());
    rej "R5b-no-refund" (site "refund")
      (outbid
         ~outputs:[ cont_out 200 (datum_d (top_some bidder_b 200)) ]
         ());
    rej "R5c-refund-wrong-pkh" (site "refund")
      (outbid
         ~outputs:
           [
             txout (addr_pkh random_b) 150 [] None;
             cont_out 200 (datum_d (top_some bidder_b 200));
           ]
         ());
    (* Continuing output cardinality. *)
    rej "R6-two-continuing" "cir: findUnique: not unique"
      (a1_with
         ~outputs:
           [
             cont_out 150 (datum_d (top_some bidder_a 150));
             cont_out 150 (datum_d (top_some bidder_a 150));
           ]
         ());
    rej "R6b-no-continuing" "cir: findUnique: no match"
      (a1_with ~outputs:[] ());
    (* Continuing output content. *)
    rej "R7-missing-nft" (site "cont-nft@first")
      (a1_with
         ~outputs:[ cont_out ~assets:[] 150 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b-underpaid-ada" (site "cont-lovelace@first")
      (a1_with
         ~outputs:[ cont_out 100 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b2-underpaid-ada-outbid" (site "cont-lovelace@outbid")
      (outbid
         ~outputs:
           [ refund_a; refund_a; cont_out 150 (datum_d (top_some bidder_b 200)) ]
         ());
    rej "R7c-datum-wrong-bidder" (site "cont-datum@first")
      (tampered_datum (top_some bidder_b 150) ());
    rej "R7c-datum-wrong-amount" (site "cont-datum@first")
      (tampered_datum (top_some bidder_a 151) ());
    rej "R7c-datum-wrong-deadline" (site "cont-datum@first")
      (tampered_datum (top_some bidder_a 150) ~dl:2000 ());
    rej "R7c-datum-wrong-seller" (site "cont-datum@first")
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
    rej "R7e-other-script" "cir: findUnique: no match"
      (a1_with
         ~outputs:
           [
             cont_out ~addr:(addr_script other_script_h) 150
               (datum_d (top_some bidder_a 150));
           ]
         ());
    (* Close timing. *)
    rej "R8-close-early" (site "after-deadline")
      (close_win ~range:(interval (bound neginf true) (bound (finite 999) true))
         ());
    rej "R8b-close-closed-L999" (site "after-deadline")
      (close_win ~range:range_l999_closed ());
    rej "R8c-close-open-L998" (site "after-deadline")
      (close_win ~range:range_l998_open ());
    (* Close authorization and payments. *)
    rej "R9-unauthorized-close" (site "authorized")
      (close_win ~sigs:[ random_b ] ());
    rej "R9b-underpaid-seller" (site "seller-paid")
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 199 [] None;
             txout (addr_pkh bidder_b) 0 [ nft ] None;
           ]
         ());
    rej "R9c-nft-not-to-winner" (site "nft-to-winner")
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 200 [] None;
             txout (addr_pkh bidder_b) 0 [] None;
           ]
         ());
    rej "A4n1-nobid-close-unsigned" (site "seller-signed")
      (close_nobid ~sigs:[ random_b ] ());
    rej "A4n2-nft-not-returned" (site "nft-returned")
      (close_nobid
         ~outputs:[ txout (addr_pkh random_b) 0 [ nft ] None ]
         ());
    (* Shape. *)
    rej "S1-bad-redeemer-tag" "cir: bad variant shape"
      (a1_with ~redeemer:(uC 2 []) ());
    rej "S2-datum-extra-field" "cir: bad record arity"
      (a1_with
         ~datum:
           (uC 0
              [
                uB seller_b; uB policy_b; uB token_b; uI min_bid;
                uI deadline; top_none; uI 0;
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

(** Only user fields relax their byte lengths. Native TxOut values
    remain canonical even when the datum is decoded leniently. *)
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
    ~inputs:
      [
        txin 0
          (txout (addr_script script_h) 0 [ nft33 ] None);
      ]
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

let compile_art ?check_policy level =
  snd (compile_outcome ?check_policy ~filename level src)

let run_battery ?(debug = false) level =
  let program =
    (snd (compile_outcome ~debug_labels:debug ~filename level src))
      .Cabol_backend.Backend_artifacts.uplc_text
  in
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
    battery

let test_battery_o3 _ = run_battery O.O3
let test_battery_o1 _ = run_battery O.O1

(** Discriminating rejects, built at -O1 (the -O3 optimizer hoists the total
    [trace] calls out of their branches). *)
let test_battery_labels_o1 _ = run_battery ~debug:true O.O1

(** Two byte-identical refund outputs of 100 lovelace each refund the
    previous bidder 150 lovelace only if BOTH count; one of them alone is
    short. Outputs are a list (bag), never a set. *)
let test_identical_refunds_sum _ =
  let p = progs ~filename src in
  check_accept ~label:"two identical 100-lovelace refunds sum to 200" p
    (outbid ~outputs:[ refund_a; refund_a; cont_out 200 (datum_d (top_some bidder_b 200)) ] ());
  check_reject ~expect:(site "refund") ~label:"one 100-lovelace refund is short" p
    (outbid
       ~outputs:[ refund_a; cont_out 200 (datum_d (top_some bidder_b 200)) ]
       ());
  (* Identical settlement payments sum as well. *)
  let pay = txout (addr_pkh seller_b) 100 [] None in
  check_accept ~label:"two identical 100-lovelace seller payments sum" p
    (close_win
       ~outputs:[ pay; pay; txout (addr_pkh bidder_b) 0 [ nft ] None ]
       ());
  check_reject ~expect:(site "seller-paid") ~label:"one seller payment is short" p
    (close_win ~outputs:[ pay; txout (addr_pkh bidder_b) 0 [ nft ] None ] ())

(** FAM-2 byte lengths: reject under [Strict_lengths] (at the expected
    check), accept under [Lenient_lengths]. 28-byte controls accept in both. *)
let test_fam2_lengths _ =
  let strict = progs ~filename src in
  let lenient_of level debug =
    (snd
       (compile_outcome ~check_policy:IR.Lenient_lengths ~debug_labels:debug
          ~filename level src))
      .Cabol_backend.Backend_artifacts.uplc_text
  in
  let lenient = { plain = lenient_of O.O3 false; dbg = lenient_of O.O1 true } in
  check_reject ~expect:"cir: asset name too long"
    ~label:"F3-token33[strict]" strict tok33_ctx;
  List.iter (fun (label, text) ->
      let r = pluc_run_args ~label text [tok33_ctx] in
      assert_equal ~msg:label (Pluc.Exited 6) r.Pluc.status;
      assert_equal ~msg:label ~printer:Fun.id
        "Evaluation error: unValueData: token name exceeds 32 bytes"
        (String.trim (pluc_blob r)))
    [("F3-token33[lenient,O3]", lenient.plain);
     ("F3-token33[lenient,O1]", lenient.dbg)];
  List.iter
    (fun (label, ctx, expect) ->
      check_accept ~label:(label ^ "[lenient]") lenient ctx;
      match expect with
      | None -> check_accept ~label:(label ^ "[strict]") strict ctx
      | Some want -> check_reject ~expect:want ~label:(label ^ "[strict]") strict ctx)
    fam2

let flat_size artifacts =
  let prog = artifacts.Cabol_backend.Backend_artifacts.uplc_program in
  let a, b, c = prog.U.version in
  match Flat.encode_program (a, b, c) prog.U.term with
  | None -> assert_failure "flat encoding failed"
  | Some bytes -> Bytes.length bytes

(** Deployability: [-O3] and [-O1] Flat sizes against the 16,384 B
    [maxTxSize]; [-O1] must not climb the depth rescue ladder; [-O0] node
    count catches continuation copy blow-up. The numbers are recorded in
    the lane receipt (N1: reported as measured). *)
let test_sizes _ =
  let a0 = compile_art O.O0 in
  let a3 = compile_art O.O3 in
  let before = !Opt.depth_rescues in
  let a1 = compile_art O.O1 in
  let rescued_o1 = !Opt.depth_rescues - before in
  let s3 = flat_size a3 and s1 = flat_size a1 in
  let nodes a = U.node_count a.Cabol_backend.Backend_artifacts.uplc_program.U.term in
  Printf.printf
    "CLOG-CU005 sizes: O3 flat=%d O1 flat=%d O1 depth_rescues=%d O0 nodes=%d \
     O3 nodes=%d O1 nodes=%d\n%!"
    s3 s1 rescued_o1 (nodes a0) (nodes a3) (nodes a1);
  assert_bool (Printf.sprintf "O3 flat %d must fit maxTxSize 16384" s3) (s3 < 16384);
  assert_bool (Printf.sprintf "O1 flat %d must fit maxTxSize 16384" s1) (s1 < 16384);
  assert_bool "O1 lowering is genuinely different from O3" (s1 <> s3);
  assert_bool
    (Printf.sprintf "O0 codegen nodes %d: continuation copy blow-up" (nodes a0))
    (nodes a0 < 40_000)

let test_sourcemap _ =
  List.iter
    (fun level ->
      match (compile_art level).Cabol_backend.Backend_artifacts.source_map_v3 with
      | None -> assert_failure "expected Source Map v3"
      | Some json -> (
          match SMR.decode ~empty_policy:SMR.Require_nonempty json with
          | Error e -> assert_failure ("source map decode failed: " ^ e.SMR.message)
          | Ok dec ->
              assert_bool "expected mapped segments" (dec.SMR.stats.SMR.segment_count > 0);
              assert_bool "the map names the .clog source"
                (includes json filename);
              Printf.printf "CLOG-CU005 sourcemap[%s]: segments=%d names=%d\n%!"
                (O.to_string level) dec.SMR.stats.SMR.segment_count
                dec.SMR.stats.SMR.name_count))
    [ O.O3; O.O1 ]

(** The spec listing and the shipped example are the same program. *)
let test_matches_spec _ =
  let spec = read_file "../../lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md" in
  let marker = "% English Auction (CU-005) \xe2\x80\x94 Edinburgh Prolog" in
  let start =
    let n = String.length marker in
    let rec go i = if String.sub spec i n = marker then i else go (i + 1) in
    go 0
  in
  let stop =
    let fence = "\n```" in
    let n = String.length fence in
    let rec go i = if String.sub spec i n = fence then i else go (i + 1) in
    go start
  in
  assert_equal ~printer:(fun s -> s) (String.sub spec start (stop - start + 1)) src

let suite =
  "clog_auction"
  >::: [
         "matches-spec-listing" >:: test_matches_spec;
         "battery-o3" >:: test_battery_o3;
         "battery-o1" >:: test_battery_o1;
         "battery-labels-o1" >:: test_battery_labels_o1;
         "identical-refunds-sum" >:: test_identical_refunds_sum;
         "fam2-lengths" >:: test_fam2_lengths;
         "sizes" >:: test_sizes;
         "sourcemap" >:: test_sourcemap;
       ]

let () = run_test_tt_main suite
