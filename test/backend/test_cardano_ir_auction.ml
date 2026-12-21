(** Wave 1 Phase 1B — CU-005 English Auction end-to-end battery.

    Constructs the complete [CU-005 English Auction]
    ([OPEN-WORLD-GOLDEN-SPEC.md] §1) directly as a [Cardano_ir.program],
    compiles it via [Cardano_ir_lower.compile] (the single lowering path
    [Cardano_ir] → [Cps_ast] → [Compile.compile_from_cps] under
    [Backend_input.No_fields]) at both [-O3] and [-O1], and executes the
    resulting validators through pinned [pluc].

    Every reject is discriminating: the program is also compiled with
    [~debug_labels:true] (each error term first traces
    ["<check> @<file>:<line>"]) and each reject asserts the label of the
    check that must fire, so a reject that passes for the wrong reason
    fails. The battery covers the senior-review §4 edge cases: open/finite
    fences, refund and continuing-output mutations, tampered datums,
    FAM-2 27/29/33-byte lengths under [Strict_lengths] vs [Lenient_lengths],
    shape errors, and the A4 negatives.

    Also records [-O3]/[-O1] Flat sizes (gate: below the 16,384 B
    [maxTxSize]), codegen node counts ([-O0] term nodes: the copy blow-up
    cannot return unnoticed), that [-O1] never climbs the depth rescue
    ladder, pretty UPLC sizes, Source Map v3 validity and the decode-once
    preamble. *)

open OUnit2
open Cir_test_support

module Flat = Cabol_uplc.Flat_encode
module SMR = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_uplc.Optimize

(* ------------------------------------------------------------------ *)
(* Auction schema, helpers and validator body.                         *)
(* ------------------------------------------------------------------ *)

(* ------------------------------------------------------------------ *)
(* Auction schema types.                                               *)
(* ------------------------------------------------------------------ *)

let t_pkh = IR.THash28
let t_pol = IR.THash28
let t_tok = IR.TAssetName

let t_bid =
  IR.TRecord
    {
      name = "Bid";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields = [ ("bidder", t_pkh); ("amount", IR.TInt) ];
    }

let t_optbid =
  IR.TVariant
    {
      name = "OptBid";
      arms =
        [
          {
            arm_tag = 0;
            arm_name = "SomeBid";
            arm_fields = [ ("bid", t_bid) ];
          };
          { arm_tag = 1; arm_name = "NoBid"; arm_fields = [] };
        ];
    }

let t_datum =
  IR.TRecord
    {
      name = "AuctionDatum";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [
          ("seller", t_pkh);
          ("policy", t_pol);
          ("token", t_tok);
          ("minBid", IR.TInt);
          ("deadline", IR.TPosixTime);
          ("topBid", t_optbid);
        ];
    }

let t_action =
  IR.TVariant
    {
      name = "AuctionAction";
      arms =
        [
          {
            arm_tag = 0;
            arm_name = "PlaceBid";
            arm_fields = [ ("bidder", t_pkh); ("amount", IR.TInt) ];
          };
          { arm_tag = 1; arm_name = "CloseAuction"; arm_fields = [] };
        ];
    }

(* ------------------------------------------------------------------ *)
(* Helpers (exercise [ECall] inlining; must stay acyclic).             *)
(* ------------------------------------------------------------------ *)

let h_signed_by =
  {
    IR.fn_name = "signedBy";
    fn_params = [ ("who", t_pkh) ];
    fn_return = IR.TBool;
    fn_body =
      IR.EFold
        ( {
            fold_coll = IR.TxSignatories;
            fold_acc_ty = IR.TBool;
            fold_acc_init = ebool false;
            fold_acc = "f";
            fold_elem = "sg";
            fold_index = "j";
            fold_pred = None;
            fold_body =
              ebinop IR.Or (evar "f")
                (ebinop IR.Eq (evar "sg") (evar "who"));
          },
          fresh_sp () );
    fn_span = fresh_sp ();
  }

let h_paid_ada =
  {
    IR.fn_name = "paidAda";
    fn_params = [ ("who", t_pkh) ];
    fn_return = IR.TInt;
    fn_body =
      IR.EFold
        ( {
            fold_coll = IR.TxOutputs;
            fold_acc_ty = IR.TInt;
            fold_acc_init = eint 0;
            fold_acc = "t";
            fold_elem = "o";
            fold_index = "i";
            fold_pred =
              Some
                (etxout (IR.OutPaysPkh (evar "who")) (evar "o"));
            fold_body =
              ebinop IR.Add (evar "t")
                (etxout IR.OutLovelace (evar "o"));
          },
          fresh_sp () );
    fn_span = fresh_sp ();
  }

let h_paid_tok =
  {
    IR.fn_name = "paidTok";
    fn_params = [ ("who", t_pkh); ("pol", t_pol); ("tok", t_tok) ];
    fn_return = IR.TInt;
    fn_body =
      IR.EFold
        ( {
            fold_coll = IR.TxOutputs;
            fold_acc_ty = IR.TInt;
            fold_acc_init = eint 0;
            fold_acc = "t";
            fold_elem = "o";
            fold_index = "i";
            fold_pred =
              Some
                (etxout (IR.OutPaysPkh (evar "who")) (evar "o"));
            fold_body =
              ebinop IR.Add (evar "t")
                (etxout
                   (IR.OutAsset
                      { policy = evar "pol"; token = evar "tok" })
                   (evar "o"));
          },
          fresh_sp () );
    fn_span = fresh_sp ();
  }

(* ------------------------------------------------------------------ *)
(* Validator body.                                                     *)
(* ------------------------------------------------------------------ *)

(** Expected continuing datum after a bid. *)
let expected_datum top =
  emake_record t_datum
    [
      evar "seller";
      evar "pol";
      evar "tok";
      evar "minBid";
      evar "deadline";
      top;
    ]

let expected_some =
  expected_datum
    (emake_variant t_optbid 0
       [ emake_record t_bid [ evar "nb"; evar "na" ] ])

(** The single continuing output: script-locked, funded, datum-preserved. *)
let check_cont arm expected =
  IR.EFindUnique
    ( {
        find_coll = IR.TxOutputs;
        find_elem = "co";
        find_index = "ci";
        find_pred =
          etxout (IR.OutPaysScript (evar "ownHash")) (evar "co");
        find_ty = IR.TUnit;
        find_body =
          reqn ("cont-lovelace@" ^ arm)
            (ebinop IR.Gte
               (etxout IR.OutLovelace (evar "co"))
               (evar "na"))
            (reqn ("cont-nft@" ^ arm)
               (ebinop IR.Gte
                  (etxout
                     (IR.OutAsset
                        {
                          policy = evar "pol";
                          token = evar "tok";
                        })
                     (evar "co"))
                  (eint 1))
               (named_require ("cont-datum@" ^ arm)
                  (ebinop IR.Eq
                     (etxout IR.OutInlineDatum (evar "co"))
                     expected)));
      },
      fresh_sp () )

let refund_to who =
  IR.EFold
    ( {
        fold_coll = IR.TxOutputs;
        fold_acc_ty = IR.TInt;
        fold_acc_init = eint 0;
        fold_acc = "rt";
        fold_elem = "ro";
        fold_index = "ri";
        fold_pred =
          Some
            (etxout (IR.OutPaysPkh who) (evar "ro"));
        fold_body =
          ebinop IR.Add (evar "rt")
            (etxout IR.OutLovelace (evar "ro"));
      },
      fresh_sp () )

let place_bid =
  reqn "bidder-signed"
    (ecall "signedBy" [ evar "nb" ])
    (reqn "before-deadline"
       (efence IR.EndsBefore (evar "deadline"))
       (ematch (evar "top")
          [
            {
              arm_tag = 1;
              binders = [];
              arm_body =
                reqn "min-bid"
                  (ebinop IR.Gte (evar "na") (evar "minBid"))
                  (check_cont "first" expected_some);
            };
            {
              arm_tag = 0;
              binders = [ ("prev", t_bid) ];
              arm_body =
                elet "pb" t_pkh (eproject (evar "prev") 0)
                  (elet "pa" IR.TInt (eproject (evar "prev") 1)
                     (reqn "outbid"
                        (ebinop IR.Gt (evar "na") (evar "pa"))
                        (reqn "refund"
                           (ebinop IR.Gte
                              (refund_to (evar "pb"))
                              (evar "pa"))
                           (check_cont "outbid" expected_some))));
            };
          ]))

let close_auction =
  reqn "after-deadline"
    (efence IR.StartsAtOrAfter (evar "deadline"))
    (ematch (evar "top")
       [
         {
           arm_tag = 1;
           binders = [];
           arm_body =
             reqn "seller-signed"
               (ecall "signedBy" [ evar "seller" ])
               (reqn "nft-returned"
                  (ebinop IR.Gte
                     (ecall "paidTok"
                        [ evar "seller"; evar "pol"; evar "tok" ])
                     (eint 1))
                  eunit);
         };
         {
           arm_tag = 0;
           binders = [ ("win", t_bid) ];
           arm_body =
             elet "wb" t_pkh (eproject (evar "win") 0)
               (elet "wa" IR.TInt (eproject (evar "win") 1)
                  (reqn "authorized"
                     (ebinop IR.Or
                        (ecall "signedBy" [ evar "seller" ])
                        (ecall "signedBy" [ evar "wb" ]))
                     (reqn "seller-paid"
                        (ebinop IR.Gte
                           (ecall "paidAda" [ evar "seller" ])
                           (evar "wa"))
                        (reqn "nft-to-winner"
                           (ebinop IR.Gte
                              (ecall "paidTok"
                                 [ evar "wb"; evar "pol"; evar "tok" ])
                              (eint 1))
                           eunit))));
         };
       ])

let auction_program =
  {
    IR.prog_name = "cu005-auction"; language_id = None;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "cu005.cabol";
    fns = [ h_signed_by; h_paid_ada; h_paid_tok ];
    body =
      elet "datum" t_datum
        (IR.EDatum (t_datum, fresh_sp ()))
        (elet "act" t_action
           (IR.ERedeemer (t_action, fresh_sp ()))
           (elet "ownHash" t_pkh
              (IR.EOwnScriptHash (fresh_sp ()))
              (elet "seller" t_pkh (eproject (evar "datum") 0)
                 (elet "pol" t_pol (eproject (evar "datum") 1)
                    (elet "tok" t_tok (eproject (evar "datum") 2)
                       (elet "minBid" IR.TInt (eproject (evar "datum") 3)
                          (elet "deadline" IR.TPosixTime
                             (eproject (evar "datum") 4)
                             (elet "top" t_optbid
                                (eproject (evar "datum") 5)
                                (ematch (evar "act")
                                   [
                                     {
                                       arm_tag = 0;
                                       binders =
                                         [
                                           ("nb", t_pkh);
                                           ("na", IR.TInt);
                                         ];
                                       arm_body = place_bid;
                                     };
                                     {
                                       arm_tag = 1;
                                       binders = [];
                                       arm_body = close_auction;
                                     };
                                   ])))))))));
  }
(* ------------------------------------------------------------------ *)
(* Auction Data fixtures.                                              *)
(* ------------------------------------------------------------------ *)

let seller_b = Bytes.make 28 'S'
let policy_b = Bytes.make 28 'P'
let token_b = Bytes.of_string "TKN"
let bidder_a = Bytes.make 28 'A'
let bidder_b = Bytes.make 28 'B'
let script_h = Bytes.make 28 'H'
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

let compile_prog level =
  let _, a = compile_outcome level auction_program in
  a

let test_validate_auction_ok _ =
  match IR.validate auction_program with
  | Ok () -> ()
  | Error ds -> assert_failure ("auction should validate: " ^ diag_text ds)

let needed_fields_test _ =
  assert_equal
    ~msg:"auction TxInfo fields"
    ~printer:(fun xs -> String.concat ";" (List.map string_of_int xs))
    [ 0; 2; 7; 8 ]
    (Lower.needed_txinfo_fields auction_program)

(** Count preamble binding sites for an exact variable name in CPS. *)
let count_bindings name prog =
  let open Cabol_cps.Cps_ast in
  let n = ref 0 in
  let rec go = function
    | TLocated (_, t) -> go t
    | TValue _ | TVar _ | TError _ -> ()
    | THalt t -> go t
    | TLet (x, e, body) ->
        if x = name then incr n;
        go e;
        go body
    | TLetCont (_, params, body, rest) ->
        (* Pillar 1C: TxInfo fields bind via [bind_prim] continuation
           parameters, which are binding sites just like [TLet]. *)
        if List.mem name params then incr n;
        go body;
        go rest
    | TApp (f, args) ->
        go f;
        List.iter go args
    | TContApp (_, args) -> List.iter go args
    | TPrimApp (_, args, _) -> List.iter go args
    | TIf (c, a, b) ->
        go c;
        go a;
        go b
    | TSelect (t, _) -> go t
    | TConstr (_, fields) -> List.iter go fields
    | TCase (s, branches) -> go s; List.iter branch branches
  and branch = function
    (* A list case binds its head and suffix as branch parameters.
       Helper functions also take globals by name, but passing an
       already decoded list into a helper does not decode it again. *)
    | TApp (TValue (VBuiltin "lambda"), [TVar x; body]) ->
        if x = name then incr n;
        branch body
    | body -> go body
  in
  go prog.Cabol_cps.Cps_ast.body;
  !n

let test_preamble_decode_once _ =
  let cps =
    match Lower.lower_program auction_program with
    | Error ds -> assert_failure ("lower failed: " ^ diag_text ds)
    | Ok cps -> cps
  in
  List.iter
    (fun name ->
      assert_equal ~msg:("preamble binds " ^ name ^ " once")
        ~printer:string_of_int 1 (count_bindings name cps))
    [
      "cir_txinfo_fields"; "cir_txinfo"; "cir_tx_0"; "cir_tx_2";
      "cir_tx_7"; "cir_tx_8"; "cir_inputs"; "cir_outputs";
      "cir_signatories"; "cir_redeemer_raw"; "cir_scriptinfo";
      "cir_si_fields"; "cir_ownref"; "cir_datum_raw"; "cir_subject";
      "cir_lo"; "cir_lo_fin"; "cir_hi"; "cir_hi_fin";
    ]

let run_battery ?(debug = false) ?(prog = auction_program) level =
  let _, artifacts =
    compile_outcome ~debug_labels:debug level prog
  in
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
    battery

let test_battery_o3 _ = run_battery O.O3
let test_battery_o1 _ = run_battery O.O1

(** Discriminating rejects: every reject fires at its expected check, and
    only there. Built at -O1: the -O3 optimizer hoists the total [trace]
    calls out of their branches, so only -O1 labels are exact. *)
let test_battery_labels_o1 _ = run_battery ~debug:true O.O1

let lenient_program =
  { auction_program with IR.prog_name = "cu005-lenient"; language_id = None; check_policy = IR.Lenient_lengths }

let test_fam2_lengths _ =
  let strict = progs auction_program in
  let lenient = progs lenient_program in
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
  (* Isolate the datum check from the ledger Value decoder. *)
  let reader =
    { lenient_program with fns = [];
      body = elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ()))
          (erequire (ebinop IR.Eq
            (eunop IR.ByteLength (eproject (evar "d") 2)) (eint 33))) }
  in
  check_accept ~label:"F3-datum33[lenient]" (progs reader)
    (a1_with ~datum:(datum_with ~token:token33 top_none) ());
  check_reject ~expect:"cir: asset name too long" ~label:"F3-datum33[strict]"
    (progs { reader with check_policy = IR.Strict_lengths })
    (a1_with ~datum:(datum_with ~token:token33 top_none) ());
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

let test_canonical_txout_values _ =
  let with_value v =
    let datum = datum_d (top_some bidder_a 150) in
    let out = uC 0 [addr_script script_h; v; uC 2 [datum]; uC 1 []] in
    a1_with ~outputs:[out] ()
  in
  let unrelated_zero = value 150 [nft; (Bytes.make 28 'Z', token_b, 0)] in
  List.iter (fun level ->
    let a = compile_prog level in
    let text = a.Cabol_backend.Backend_artifacts.uplc_text in
    assert_bool "canonical output emits both PV11 builtins"
      (includes text "lookupCoin" && includes text "unValueData");
    assert_bool "canonical auction retains its map"
      (Option.is_some a.Cabol_backend.Backend_artifacts.source_map_v3);
    assert_pluc_accept ~label:"canonical output" text (a1_with ());
    assert_pluc_reject ~label:"missing asset" text (with_value (value 150 []));
    let noncanonical reason v =
      let r = pluc_run_args ~label:reason text [with_value v] in
      assert_equal (Pluc.Exited 6) r.Pluc.status;
      assert_equal ~printer:Fun.id
        ("Evaluation error: unValueData: non-canonical (" ^ reason ^ ")")
        (String.trim (pluc_blob r))
    in
    noncanonical "zero quantity" unrelated_zero;
    noncanonical "currency keys not strictly ascending" (value 150 [nft; nft]);
    noncanonical "currency keys not strictly ascending"
      (value 150 [(Bytes.make 28 '\255', token_b, 1); nft]))
    [O.O1; O.O3]

(** Deployability + codegen-blow-up gate. The Flat gate is the 16,384 B
    mainnet [maxTxSize] (the review measured 37,693 B before the join
    fix). [-O0] performs no UPLC optimisation, so its term is the
    codegen output: its node count catches continuation copying that the
    O3 fixpoint would hide at 100x compile cost (4.3 M nodes before). *)
let record_sizes _ =
  let a0 = compile_prog O.O0 in
  let a3 = compile_prog O.O3 in
  let rescues_before = !Opt.depth_rescues in
  let a1 = compile_prog O.O1 in
  let rescued_o1 = !Opt.depth_rescues - rescues_before in
  let s3 = flat_size a3 in
  let s1 = flat_size a1 in
  let nodes a = U.node_count a.Cabol_backend.Backend_artifacts.uplc_program.U.term in
  let text a = String.length a.Cabol_backend.Backend_artifacts.uplc_text in
  Printf.printf
    "CU005 sizes: O3 flat=%d O1 flat=%d O0 nodes=%d O3 nodes=%d O1 nodes=%d \
     O3 uplc=%d O1 uplc=%d O1 depth=%d O1 rescues=%d\n%!"
    s3 s1 (nodes a0) (nodes a3) (nodes a1) (text a3) (text a1)
    (Opt.program_nesting_depth
       a1.Cabol_backend.Backend_artifacts.uplc_program.U.term)
    rescued_o1;
  let t3 = a3.Cabol_backend.Backend_artifacts.uplc_text in
  Printf.printf "CU005 O3 dropList=%b tailList=%b lengthOfByteString=%b\n%!"
    (includes t3 "dropList") (includes t3 "tailList")
    (includes t3 "lengthOfByteString");
  assert_bool "O3 tail chains fold into dropList (PV11)" (includes t3 "dropList");
  assert_bool (Printf.sprintf "O3 flat %d must fit maxTxSize 16384" s3)
    (s3 < 16384);
  assert_bool (Printf.sprintf "O1 flat %d must fit maxTxSize 16384" s1)
    (s1 < 16384);
  assert_equal ~msg:"O1 must not climb the depth rescue ladder (real O1)"
    ~printer:string_of_int 0 rescued_o1;
  assert_bool "O1 lowering is genuinely different from O3" (s1 <> s3);
  assert_bool
    (Printf.sprintf "O0 codegen nodes %d: continuation copy blow-up" (nodes a0))
    (nodes a0 < 40_000)

let test_sourcemap _ =
  let artifacts = compile_prog O.O3 in
  match artifacts.Cabol_backend.Backend_artifacts.source_map_v3 with
  | None -> assert_failure "expected Source Map v3"
  | Some json -> (
      match SMR.decode ~empty_policy:SMR.Require_nonempty json with
      | Error e ->
          assert_failure ("source map decode failed: " ^ e.SMR.message)
      | Ok dec ->
          assert_bool "expected mapped segments"
            (dec.SMR.stats.SMR.segment_count > 0);
          Printf.printf "CU005 sourcemap: segments=%d names=%d\n%!"
            dec.SMR.stats.SMR.segment_count dec.SMR.stats.SMR.name_count)

let suite =
  "cardano_ir_auction"
  >::: [
        "validate-auction-ok" >:: test_validate_auction_ok;
        "needed-fields" >:: needed_fields_test;
        "preamble-decode-once" >:: test_preamble_decode_once;
        "battery-o3" >:: test_battery_o3;
        "battery-o1" >:: test_battery_o1;
        "battery-labels-o1" >:: test_battery_labels_o1;
        "fam2-lengths" >:: test_fam2_lengths;
        "canonical-txout-values" >:: test_canonical_txout_values;
        "sizes" >:: record_sizes;
        "sourcemap" >:: test_sourcemap;
      ]

let () = run_test_tt_main suite
