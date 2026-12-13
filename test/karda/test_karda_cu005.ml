(** Wave 2d — CU-005 English Auction through the Karda frontend.

    [examples/karda/english_auction_cu005.karda] (OPEN-WORLD-GOLDEN-SPEC.md
    §2.4, pure K3/K4) is compiled by the real [Karda] route at [-O3] and
    [-O1] and run under pinned [pluc] against the full Wave 1 CU-005
    accept/reject wire battery (same Data fixtures and cases as
    [test/backend/test_cardano_ir_auction.ml]). Every reject is also run on
    the [-O1] labelled build, which must fire exactly one trace.

    Also records the [-O3]/[-O1] Flat sizes (gate: the 16,384 B
    [maxTxSize]), the [-O1] depth-rescue count, Source Map v3 validity, the
    FAM-2 27/29/33-byte length cases under [Strict_lengths] vs
    [Lenient_lengths], and the static-fusion shape of the lowered IR (one
    pass per reduction, one [EFindUnique], no index-list materialisation). *)

open OUnit2
open Karda_test_support

module Flat = Cabol_uplc.Flat_encode
module SMR = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_uplc.Optimize
module IR = Cabol_backend.Cardano_ir

let req_fail = "cir: require failed"

let cu005_path, cu005_src = example "english_auction_cu005.karda"

(* ------------------------------------------------------------------ *)
(* Auction Data fixtures.                                              *)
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
  expect : string list option;  (** debug labels a reject may fire at *)
  ctx : U.data;
}

let acc label ctx = { label; accept = true; expect = None; ctx }
let rej label expect ctx = { label; accept = false; expect = Some [ expect ]; ctx }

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
    rej "R2-missing-sig" req_fail (a1_with ~sigs:[] ());
    rej "R3-at-deadline" req_fail
      (a1_with ~range:range_at ());
    rej "R3b-posinf-upper" req_fail
      (a1_with ~range:range_posinf ());
    rej "R3d-open-U1001" req_fail
      (a1_with ~range:range_open_u1001 ());
    (* Bid amount rules. *)
    rej "R4-not-greater" req_fail
      (spend ~datum:(datum_d (top_some bidder_a 150))
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 150 (datum_d (top_some bidder_b 150));
           ]
         ~range:range_before ~sigs:[ bidder_b ]
         ~redeemer:(redeemer_place bidder_b 150) ());
    rej "R4b-below-minbid" req_fail
      (a1_with
         ~outputs:[ cont_out 50 (datum_d (top_some bidder_a 50)) ]
         ~redeemer:(redeemer_place bidder_a 50) ());
    (* Refund. *)
    rej "R5-short-refund" req_fail
      (outbid
         ~outputs:
           [
             txout (addr_pkh bidder_a) 100 [] None;
             cont_out 200 (datum_d (top_some bidder_b 200));
           ]
         ());
    rej "R5b-no-refund" req_fail
      (outbid
         ~outputs:[ cont_out 200 (datum_d (top_some bidder_b 200)) ]
         ());
    rej "R5c-refund-wrong-pkh" req_fail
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
    rej "R7-missing-nft" req_fail
      (a1_with
         ~outputs:[ cont_out ~assets:[] 150 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b-underpaid-ada" req_fail
      (a1_with
         ~outputs:[ cont_out 100 (datum_d (top_some bidder_a 150)) ]
         ());
    rej "R7b2-underpaid-ada-outbid" req_fail
      (outbid
         ~outputs:
           [ refund_a; refund_a; cont_out 150 (datum_d (top_some bidder_b 200)) ]
         ());
    rej "R7c-datum-wrong-bidder" req_fail
      (tampered_datum (top_some bidder_b 150) ());
    rej "R7c-datum-wrong-amount" req_fail
      (tampered_datum (top_some bidder_a 151) ());
    rej "R7c-datum-wrong-deadline" req_fail
      (tampered_datum (top_some bidder_a 150) ~dl:2000 ());
    rej "R7c-datum-wrong-seller" req_fail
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
    rej "R8-close-early" req_fail
      (close_win ~range:(interval (bound neginf true) (bound (finite 999) true))
         ());
    rej "R8b-close-closed-L999" req_fail
      (close_win ~range:range_l999_closed ());
    rej "R8c-close-open-L998" req_fail
      (close_win ~range:range_l998_open ());
    (* Close authorization and payments. *)
    rej "R9-unauthorized-close" req_fail
      (close_win ~sigs:[ random_b ] ());
    rej "R9b-underpaid-seller" req_fail
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 199 [] None;
             txout (addr_pkh bidder_b) 0 [ nft ] None;
           ]
         ());
    rej "R9c-nft-not-to-winner" req_fail
      (close_win
         ~outputs:
           [
             txout (addr_pkh seller_b) 200 [] None;
             txout (addr_pkh bidder_b) 0 [] None;
           ]
         ());
    rej "A4n1-nobid-close-unsigned" req_fail
      (close_nobid ~sigs:[ random_b ] ());
    rej "A4n2-nft-not-returned" req_fail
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

let compile_prog level = compile_artifacts ~path:cu005_path level cu005_src

let run_battery ?(debug = false) level =
  let program =
    (compile_artifacts ~debug_labels:debug ~path:cu005_path level cu005_src)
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
let test_battery_labels_o1 _ = run_battery ~debug:true O.O1

let test_fam2_lengths _ =
  let strict = progs ~path:cu005_path cu005_src in
  let lenient =
    progs ~check_policy:IR.Lenient_lengths ~path:cu005_path cu005_src
  in
  check_reject ~expect:[ "cir: asset name too long" ]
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
      | Some want ->
          check_reject ~expect:[ want ] ~label:(label ^ "[strict]") strict ctx)
    fam2

let flat_size artifacts =
  let prog = artifacts.Cabol_backend.Backend_artifacts.uplc_program in
  let a, b, c = prog.U.version in
  match Flat.encode_program (a, b, c) prog.U.term with
  | None -> assert_failure "flat encoding failed"
  | Some bytes -> Bytes.length bytes

(** Deployability gate: Flat below the 16,384 B mainnet [maxTxSize] at both
    levels; -O1 never climbs the depth-rescue ladder. Sizes and rescue
    count are printed so the receipt records them honestly (N1). *)
let record_sizes _ =
  let a3 = compile_prog O.O3 in
  let rescues_before = !Opt.depth_rescues in
  let a1 = compile_prog O.O1 in
  let rescued_o1 = !Opt.depth_rescues - rescues_before in
  let s3 = flat_size a3 and s1 = flat_size a1 in
  Printf.printf "KARDA-CU005 sizes: O3 flat=%d O1 flat=%d O1 depth_rescues=%d\n%!"
    s3 s1 rescued_o1;
  assert_bool (Printf.sprintf "O3 flat %d must fit maxTxSize 16384" s3) (s3 < 16384);
  assert_bool (Printf.sprintf "O1 flat %d must fit maxTxSize 16384" s1) (s1 < 16384);
  assert_equal ~msg:"O1 must not climb the depth rescue ladder"
    ~printer:string_of_int 0 rescued_o1

let test_sourcemap level _ =
  let artifacts = compile_prog level in
  match artifacts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "expected Source Map v3"
  | Some json -> (
      match SMR.decode ~empty_policy:SMR.Require_nonempty json with
      | Error e -> assert_failure ("source map decode failed: " ^ e.SMR.message)
      | Ok dec ->
          assert_bool "expected mapped segments"
            (dec.SMR.stats.SMR.segment_count > 0);
          assert_bool "source map names the .karda source"
            (includes json "english_auction_cu005.karda"))

(* ---- static SoA fusion, observed on the lowered IR ------------------ *)

let program () =
  match Cabol_karda.Karda.program_of_source ~path:cu005_path cu005_src with
  | Ok p -> p
  | Error ds -> assert_failure ("program_of_source: " ^ diag_text ds)

(** Count IR nodes by predicate. *)
let count_nodes pred (e : IR.expr) : int =
  let n = ref 0 in
  let rec go e =
    if pred e then incr n;
    match e with
    | IR.EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ | EOwnTxOutRef _
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptContext _ | EScriptInfo _ | EScriptSubject _
    | EScriptInfoArg _ | ETxFee _ | ETxId _ | ETxCerts _ | ETxVotes _
    | ETxProposals _ | ETxMintData _ | ETxInputs _ | ETxRefInputs _
    | ETxOutputs _ | ETxWithdrawals _ | ETxSignatories _ | ETxRedeemers _
    | ETxDatums _ | EListNil _ | EValidTime _ | EEndpoint _ | EReject _ ->
        ()
    | ELet (_, _, a, b, _) -> go a; go b
    | ECall (_, xs, _) -> List.iter go xs
    | EHalt (a, _) | EUnop (_, a, _) | EProject (a, _, _) | EFence (_, a, _)
    | ETxOutProj (_, a, _) | ETxInProj (_, a, _) | ERequire (a, _)
    | EListLen (a, _) | EDataKind (a, _) | EWithdrawOf (a, _) | ETxDatumLookup (a, _)
    | ETxRedeemerLookup (a, _) | EMapKeys (a, _) | EMapEntries (a, _) ->
        go a
    | EBinop (_, a, b, _) | EMapLookup (a, b, _) | EListMem (a, b, _) ->
        go a;
        go b
    | EMintQty (a, b, _) -> go a; go b
    | ETernop (_, a, b, c, _) -> go a; go b; go c
    | EIf (a, b, c, _) -> go a; go b; go c
    | EMakeRecord (_, xs, _) | EMakeVariant (_, _, xs, _) -> List.iter go xs
    | EMatchVariant (s, arms, _) ->
        go s;
        List.iter (fun (a : IR.match_arm) -> go a.arm_body) arms
    | EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go a.IR.dispatch_body) arms
    | EFold (s, _) ->
        go s.fold_acc_init;
        Option.iter go s.fold_pred;
        go s.fold_body
    | EFindUnique (s, _) -> go s.find_pred; go s.find_body
    | EForRange (s, _) ->
        go s.for_lo;
        go s.for_hi;
        go s.for_acc_init;
        Option.iter (go) s.for_stop;
        go s.for_body
    | EMapFold (s, _) ->
        go s.map_fold_map;
        go s.map_fold_acc_init;
        go s.map_fold_body
    | EValueQty (v, a, b, _) ->
        go v;
        go a;
        go b
    | EValueLovelace (v, _) -> go v
    | EListCons (a, b, _) | EListAt (a, b, _) | EMapAt (a, b, _) ->
        go a; go b
    | EListRev (a, _) -> go a
    | EMatchList (s, _) ->
        go s.ml_list; go s.ml_nil; go s.ml_cons
    | EFoldTree (s, _) ->
        go s.ft_root;
        List.iter (fun (a : IR.tree_arm) -> go a.ta_body) s.ft_arms
  in
  go e;
  !n

let test_fusion_shape _ =
  let p = program () in
  let folds_over coll =
    count_nodes
      (function IR.EFold (s, _) -> s.IR.fold_coll = coll | _ -> false)
      p.IR.body
  in
  let finds =
    count_nodes (function IR.EFindUnique _ -> true | _ -> false) p.IR.body
  in
  (* One [EFindUnique] for the continuing output; every other reduction is a
     single-pass fold over a ledger collection: signatures (membership) and
     outputs (masked sums). Nothing is materialised as a list. *)
  assert_equal ~msg:"exactly one EFindUnique" ~printer:string_of_int 1 finds;
  assert_bool "membership folds over tx.sigs" (folds_over IR.TxSignatories > 0);
  assert_bool "masked sums fold over tx.out" (folds_over IR.TxOutputs > 0);
  assert_equal ~msg:"no fold over anything but sigs and outputs"
    ~printer:string_of_int 0
    (folds_over IR.TxInputs + folds_over IR.TxMintFlattened
    + folds_over IR.TxRefInputs);
  (* Masked sums carry the mask as the fold predicate (OutPaysPkh), never as
     a multiplied body. *)
  let masked =
    count_nodes
      (function
        | IR.EFold (s, _) -> (
            s.IR.fold_coll = IR.TxOutputs
            && match s.IR.fold_pred with
               | Some (IR.ETxOutProj (IR.OutPaysPkh _, _, _)) -> true
               | _ -> false)
        | _ -> false)
      p.IR.body
  in
  assert_bool "masked sums use OutPaysPkh as the fold predicate" (masked > 0)

let test_validates _ =
  match IR.validate (program ()) with
  | Ok () -> ()
  | Error ds -> assert_failure ("auction should validate: " ^ diag_text ds)

let suite =
  "karda_cu005"
  >::: [
        "validates" >:: test_validates;
        "fusion-shape" >:: test_fusion_shape;
        "battery-o3" >:: test_battery_o3;
        "battery-o1" >:: test_battery_o1;
        "battery-labels-o1" >:: test_battery_labels_o1;
        "fam2-lengths" >:: test_fam2_lengths;
        "sizes" >:: record_sizes;
        "sourcemap-o3" >:: test_sourcemap O.O3;
        "sourcemap-o1" >:: test_sourcemap O.O1;
      ]

let () = run_test_tt_main suite
