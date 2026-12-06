(** Wave 1 Phase 1A — CU-005 English Auction end-to-end battery.

    Constructs the complete [CU-005 English Auction]
    ([OPEN-WORLD-GOLDEN-SPEC.md] §1) directly as a [Cardano_ir.program],
    compiles it via [Cardano_ir_lower.compile] (the single lowering path
    [Cardano_ir] → [Cps_ast] → [Compile.compile_from_cps] under
    [Backend_input.No_fields]) at both [-O3] and [-O1], and executes the
    resulting validators through pinned [pluc] on all 4 accept cases and
    all 9 reject cases ([wave-1-cardano-ir.md] §2).

    Also records [-O3]/[-O1] Flat-encoded script sizes, pretty UPLC
    sizes, Source Map v3 validity, decode-once preamble evidence, and
    unit tests for [validate] (helper-cycle rejection, purpose legality,
    time-fence closure/infinities, [Exact_arity] vs [Open_arity]). *)

open OUnit2

module IR = Cabol_backend.Cardano_ir
module Lower = Cabol_backend.Cardano_ir_lower
module D = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module Flat = Cabol_uplc.Flat_encode
module SMR = Cabol_backend.Source_map_v3_reader
module Pluc = Cabol_backend.Pluc_process
module BC = Cabol_backend.Backend_config
module CC = Cabol_backend.Compile
module O = Cabol_common.Optimization_level
module SC = Cabol_kernel.Script_context

(* ------------------------------------------------------------------ *)
(* Source spans (distinct lines feed Source Map v3).                   *)
(* ------------------------------------------------------------------ *)

let ln = ref 0

let fresh_sp () =
  incr ln;
  {
    D.filename = "cu005.cabol";
    line_start = !ln;
    line_end = !ln;
    col_start = 0;
    col_end = 10;
  }

(* ------------------------------------------------------------------ *)
(* IR expression builders.                                             *)
(* ------------------------------------------------------------------ *)

let eint n = IR.EInt (Z.of_int n, fresh_sp ())
let ebool b = IR.EBool (b, fresh_sp ())
let ebytes s = IR.EBytes (s, fresh_sp ())
let evar x = IR.EVar (x, fresh_sp ())
let eunit = IR.EUnit (fresh_sp ())
let elet x ty b body = IR.ELet (x, ty, b, body, fresh_sp ())
let ecall f args = IR.ECall (f, args, fresh_sp ())
let ebinop op a b = IR.EBinop (op, a, b, fresh_sp ())
let eunop op a = IR.EUnop (op, a, fresh_sp ())
let eif c t f = IR.EIf (c, t, f, fresh_sp ())
let emake_record ty fs = IR.EMakeRecord (ty, fs, fresh_sp ())
let eproject e i = IR.EProject (e, i, fresh_sp ())
let emake_variant ty tag fs = IR.EMakeVariant (ty, tag, fs, fresh_sp ())
let ematch s arms = IR.EMatchVariant (s, arms, fresh_sp ())
let efence fence d = IR.EFence (fence, d, fresh_sp ())
let etxout p e = IR.ETxOutProj (p, e, fresh_sp ())
let erequire c = IR.ERequire (c, fresh_sp ())
let ereject ty msg = IR.EReject (ty, msg, fresh_sp ())

let req c rest = elet "_c" IR.TUnit (erequire c) rest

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
let check_cont expected =
  IR.EFindUnique
    ( {
        find_coll = IR.TxOutputs;
        find_elem = "co";
        find_index = "ci";
        find_pred =
          etxout (IR.OutPaysScript (evar "ownHash")) (evar "co");
        find_ty = IR.TUnit;
        find_body =
          req
            (ebinop IR.Gte
               (etxout IR.OutLovelace (evar "co"))
               (evar "na"))
            (req
               (ebinop IR.Gte
                  (etxout
                     (IR.OutAsset
                        {
                          policy = evar "pol";
                          token = evar "tok";
                        })
                     (evar "co"))
                  (eint 1))
               (erequire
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
  req
    (ecall "signedBy" [ evar "nb" ])
    (req
       (efence IR.EndsBefore (evar "deadline"))
       (ematch (evar "top")
          [
            {
              arm_tag = 1;
              binders = [];
              arm_body =
                req
                  (ebinop IR.Gte (evar "na") (evar "minBid"))
                  (check_cont expected_some);
            };
            {
              arm_tag = 0;
              binders = [ ("prev", t_bid) ];
              arm_body =
                elet "pb" t_pkh (eproject (evar "prev") 0)
                  (elet "pa" IR.TInt (eproject (evar "prev") 1)
                     (req
                        (ebinop IR.Gt (evar "na") (evar "pa"))
                        (req
                           (ebinop IR.Gte
                              (refund_to (evar "pb"))
                              (evar "pa"))
                           (check_cont expected_some))));
            };
          ]))

let close_auction =
  req
    (efence IR.StartsAtOrAfter (evar "deadline"))
    (ematch (evar "top")
       [
         {
           arm_tag = 1;
           binders = [];
           arm_body =
             req
               (ecall "signedBy" [ evar "seller" ])
               (req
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
                  (req
                     (ebinop IR.Or
                        (ecall "signedBy" [ evar "seller" ])
                        (ecall "signedBy" [ evar "wb" ]))
                     (req
                        (ebinop IR.Gte
                           (ecall "paidAda" [ evar "seller" ])
                           (evar "wa"))
                        (req
                           (ebinop IR.Gte
                              (ecall "paidTok"
                                 [ evar "wb"; evar "pol"; evar "tok" ])
                              (eint 1))
                           eunit))));
         };
       ])

let auction_program =
  {
    IR.prog_name = "cu005-auction";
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
(* Plutus Data fixtures (open-world schemas, golden-spec shapes).      *)
(* ------------------------------------------------------------------ *)

let uB s = U.B s
let uI n = U.I (Z.of_int n)
let uC tag fs = U.Constr (Z.of_int tag, fs)
let uL xs = U.DataList xs
let uM kvs = U.Map kvs
let just d = uC 0 [ d ]
let nothing = uC 1 []

let seller_b = Bytes.make 28 'S'
let policy_b = Bytes.make 28 'P'
let token_b = Bytes.of_string "TKN"
let bidder_a = Bytes.make 28 'A'
let bidder_b = Bytes.make 28 'B'
let script_h = Bytes.make 28 'H'
let random_b = Bytes.make 28 'R'
let txid_b = Bytes.make 32 'T'
let deadline = 1000
let min_bid = 100

let bid_d who amt = uC 0 [ uB who; uI amt ]
let top_none = uC 1 []
let top_some who amt = uC 0 [ bid_d who amt ]

let datum_d top =
  uC 0 [ uB seller_b; uB policy_b; uB token_b; uI min_bid; uI deadline; top ]

let redeemer_place who amt = uC 0 [ uB who; uI amt ]
let redeemer_close = uC 1 []

let addr_pkh pkh = uC 0 [ uC 0 [ uB pkh ]; uC 1 [] ]
let addr_script h = uC 0 [ uC 1 [ uB h ]; uC 1 [] ]

let value lovelace assets =
  let ada = (uB Bytes.empty, U.Map [ (uB Bytes.empty, uI lovelace) ]) in
  let assets_m =
    List.map
      (fun (pol, tok, q) -> (uB pol, U.Map [ (uB tok, uI q) ]))
      assets
  in
  U.Map (ada :: assets_m)

let txout addr lovelace assets datum =
  let datum_f =
    match datum with
    | None -> uC 0 []
    | Some d -> uC 2 [ d ]
  in
  uC 0 [ addr; value lovelace assets; datum_f; uC 1 [] ]

let txin ref_idx out = uC 0 [ uC 0 [ uB txid_b; uI ref_idx ]; out ]

let bound ext closed = uC 0 [ ext; uC (if closed then 1 else 0) [] ]
let neginf = uC 0 []
let posinf = uC 2 []
let finite t = uC 1 [ uI t ]
let interval lb ub = uC 0 [ lb; ub ]

let txinfo ~inputs ~outputs ~range ~sigs =
  uC 0
    [
      uL inputs;
      uL [];
      uL outputs;
      uI 1;
      uM [];
      uL [];
      uM [];
      range;
      uL (List.map (fun s -> uB s) sigs);
      uM [];
      uM [];
      uB txid_b;
      uM [];
      uL [];
      nothing;
      nothing;
    ]

let scriptinfo_spending spent_ref datum =
  uC 1 [ spent_ref; just datum ]

let ctx_of ~inputs ~outputs ~range ~sigs ~redeemer ~scriptinfo =
  uC 0 [ txinfo ~inputs ~outputs ~range ~sigs; redeemer; scriptinfo ]

let spent_ref = uC 0 [ uB txid_b; uI 0 ]

let spent_input =
  txin 0
    (txout (addr_script script_h) 0 [ (policy_b, token_b, 1) ] None)

let cont_out lovelace datum =
  txout (addr_script script_h) lovelace [ (policy_b, token_b, 1) ] (Some datum)

(* ------------------------------------------------------------------ *)
(* Compile + pluc execution.                                           *)
(* ------------------------------------------------------------------ *)

let compile_prog level =
  let cfg = BC.default () in
  match Lower.compile ~requested_optimization:level cfg auction_program with
  | Error ds ->
      assert_failure
        ("compile failed: "
        ^ String.concat "; " (List.map D.to_string ds))
  | Ok out -> (
      match out.CC.artifacts with
      | None -> assert_failure "compile produced no artifacts"
      | Some a -> (out, a))

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"cir_auction_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure ->
                Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let includes hay needle =
  let n = String.length needle in
  let h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && includes output "(con unit ())")

let assert_pluc_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && includes output "Encountered error term"
    && not (includes output "Type mismatch:"))

(* ------------------------------------------------------------------ *)
(* Battery contexts.                                                   *)
(* ------------------------------------------------------------------ *)

type case = {
  label : string;
  accept : bool;
  ctx : U.data;
}

let range_before = interval (bound neginf true) (bound (finite 999) true)
let range_after = interval (bound (finite 1000) true) (bound posinf true)
let range_at = interval (bound neginf true) (bound (finite 1000) true)
let range_early = interval (bound neginf true) (bound (finite 999) true)

(** A1: first bid, no previous top. *)
let case_a1 =
  let datum = datum_d top_none in
  {
    label = "A1-first-bid";
    accept = true;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:[ cont_out 150 (datum_d (top_some bidder_a 150)) ]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** A2: higher bid; refund split across two identical UTXOs (multiplicity:
    100 + 100 = 200 >= 150; a set-based sum would see only 100). *)
let case_a2 =
  let datum = datum_d (top_some bidder_a 150) in
  let refund1 = txout (addr_pkh bidder_a) 100 [] None in
  {
    label = "A2-higher-bid";
    accept = true;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            refund1;
            refund1;
            cont_out 200 (datum_d (top_some bidder_b 200));
          ]
        ~range:range_before ~sigs:[ bidder_b ]
        ~redeemer:(redeemer_place bidder_b 200)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** A3: close with a winner; seller paid, winner keeps the NFT. *)
let case_a3 =
  let datum = datum_d (top_some bidder_b 200) in
  {
    label = "A3-close-winner";
    accept = true;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_pkh seller_b) 200 [] None;
            txout (addr_pkh bidder_b) 0 [ (policy_b, token_b, 1) ] None;
          ]
        ~range:range_after ~sigs:[ seller_b ]
        ~redeemer:redeemer_close
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** A4: close with no bids; seller reclaims the NFT. *)
let case_a4 =
  let datum = datum_d top_none in
  {
    label = "A4-close-no-bids";
    accept = true;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [ txout (addr_pkh seller_b) 0 [ (policy_b, token_b, 1) ] None ]
        ~range:range_after ~sigs:[ seller_b ]
        ~redeemer:redeemer_close
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R1: wrong purpose (Minting instead of Spending) fails closed. *)
let case_r1 =
  {
    label = "R1-wrong-purpose";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:[ cont_out 150 (datum_d (top_some bidder_a 150)) ]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(uC 0 [ uB policy_b ]);
  }

(** R2: bidder signature missing. *)
let case_r2 =
  let datum = datum_d top_none in
  {
    label = "R2-missing-sig";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:[ cont_out 150 (datum_d (top_some bidder_a 150)) ]
        ~range:range_before ~sigs:[]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R3: bid exactly at the deadline (closed bound) is late. *)
let case_r3 =
  let datum = datum_d top_none in
  {
    label = "R3-at-deadline";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:[ cont_out 150 (datum_d (top_some bidder_a 150)) ]
        ~range:range_at ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R4: bid equal to the previous amount is not strictly greater. *)
let case_r4 =
  let datum = datum_d (top_some bidder_a 150) in
  {
    label = "R4-not-greater";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_pkh bidder_a) 100 [] None;
            txout (addr_pkh bidder_a) 100 [] None;
            cont_out 150 (datum_d (top_some bidder_b 150));
          ]
        ~range:range_before ~sigs:[ bidder_b ]
        ~redeemer:(redeemer_place bidder_b 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R4b: bid below MinBid from NoBid (50 < 100). *)
let case_r4b =
  let datum = datum_d top_none in
  {
    label = "R4b-below-minbid";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:[ cont_out 50 (datum_d (top_some bidder_a 50)) ]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 50)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R5: short refund (100 < 150 owed). *)
let case_r5 =
  let datum = datum_d (top_some bidder_a 150) in
  {
    label = "R5-short-refund";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_pkh bidder_a) 100 [] None;
            cont_out 200 (datum_d (top_some bidder_b 200));
          ]
        ~range:range_before ~sigs:[ bidder_b ]
        ~redeemer:(redeemer_place bidder_b 200)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R6: two continuing outputs (not unique). *)
let case_r6 =
  let datum = datum_d top_none in
  {
    label = "R6-two-continuing";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            cont_out 150 (datum_d (top_some bidder_a 150));
            cont_out 150 (datum_d (top_some bidder_a 150));
          ]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R6b: zero continuing outputs on PlaceBid. *)
let case_r6b =
  let datum = datum_d top_none in
  {
    label = "R6b-no-continuing";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ] ~outputs:[]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R7: continuing output lost the NFT. *)
let case_r7 =
  let datum = datum_d top_none in
  {
    label = "R7-missing-nft";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_script script_h) 150 []
              (Some (datum_d (top_some bidder_a 150)));
          ]
        ~range:range_before ~sigs:[ bidder_a ]
        ~redeemer:(redeemer_place bidder_a 150)
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R8: close attempted before the deadline. *)
let case_r8 =
  let datum = datum_d (top_some bidder_b 200) in
  {
    label = "R8-close-early";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_pkh seller_b) 200 [] None;
            txout (addr_pkh bidder_b) 0 [ (policy_b, token_b, 1) ] None;
          ]
        ~range:range_early ~sigs:[ seller_b ]
        ~redeemer:redeemer_close
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

(** R9: closer is neither seller nor winner, payments short. *)
let case_r9 =
  let datum = datum_d (top_some bidder_b 200) in
  {
    label = "R9-unauthorized-close";
    accept = false;
    ctx =
      ctx_of ~inputs:[ spent_input ]
        ~outputs:
          [
            txout (addr_pkh seller_b) 200 [] None;
            txout (addr_pkh bidder_b) 0 [ (policy_b, token_b, 1) ] None;
          ]
        ~range:range_after ~sigs:[ random_b ]
        ~redeemer:redeemer_close
        ~scriptinfo:(scriptinfo_spending spent_ref datum);
  }

let battery =
  [
    case_a1;
    case_a2;
    case_a3;
    case_a4;
    case_r1;
    case_r2;
    case_r3;
    case_r4;
    case_r4b;
    case_r5;
    case_r6;
    case_r6b;
    case_r7;
    case_r8;
    case_r9;
  ]

(* ------------------------------------------------------------------ *)
(* Test cases.                                                         *)
(* ------------------------------------------------------------------ *)

let test_validate_auction_ok _ =
  match IR.validate auction_program with
  | Ok () -> ()
  | Error ds ->
      assert_failure
        ("auction should validate: "
        ^ String.concat "; " (List.map D.to_string ds))

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

let test_validate_shape_errors _ =
  let if_bad =
    eif (ebool true) (ebytes (Bytes.of_string "x")) (eint 1)
  in
  (match
     IR.typeof_expr auction_program [] if_bad
   with
  | Ok _ -> assert_failure "expected CIR-E-TYPE for if mismatch"
  | Error d ->
      assert_bool "expected CIR-E-TYPE" (d.D.code = "CIR-E-TYPE"));
  (match IR.typeof_expr auction_program [] (eunop IR.Neg (ebool true)) with
  | Ok _ -> assert_failure "expected CIR-E-TYPE for Neg Bool"
  | Error d ->
      assert_bool "expected CIR-E-TYPE" (d.D.code = "CIR-E-TYPE"));
  match
    IR.typeof_expr auction_program [] (ereject IR.TInt "nope")
  with
  | Ok t ->
      assert_bool "EReject carries its type" (t = IR.TInt)
  | Error d -> assert_failure ("EReject failed: " ^ D.to_string d)

let test_validate_cycles _ =
  let mk fn target =
    {
      IR.fn_name = fn;
      fn_params = [];
      fn_return = IR.TUnit;
      fn_body = ecall target [];
      fn_span = fresh_sp ();
    }
  in
  let prog =
    {
      auction_program with
      prog_name = "cyc";
      purpose = None;
      fns = [ mk "f" "g"; mk "g" "f" ];
      body = eunit;
    }
  in
  match IR.validate prog with
  | Ok () -> assert_failure "expected CIR-E-CYCLE"
  | Error ds ->
      assert_bool "expected CIR-E-CYCLE"
        (has_code "CIR-E-CYCLE" ds)

let test_validate_purpose _ =
  let own_none =
    {
      auction_program with
      prog_name = "own-none";
      purpose = None;
      fns = [];
      body = IR.EOwnTxOutRef (fresh_sp ());
    }
  in
  (match IR.validate own_none with
  | Ok () -> assert_failure "expected CIR-E-PURPOSE for EOwnTxOutRef"
  | Error ds ->
      assert_bool "expected CIR-E-PURPOSE"
        (has_code "CIR-E-PURPOSE" ds));
  let datum_minting =
    {
      auction_program with
      prog_name = "datum-minting";
      purpose = Some SC.Minting;
      fns = [];
      body = elet "d" t_datum (IR.EDatum (t_datum, fresh_sp ())) eunit;
    }
  in
  (match IR.validate datum_minting with
  | Ok () -> assert_failure "expected CIR-E-PURPOSE for EDatum/Minting"
  | Error ds ->
      assert_bool "expected CIR-E-PURPOSE"
        (has_code "CIR-E-PURPOSE" ds));
  let trivial =
    {
      auction_program with
      prog_name = "trivial";
      purpose = None;
      fns = [];
      body = ebool true;
    }
  in
  assert_bool "R1/R2 warning expected"
    (IR.unconditional_accept_warning trivial <> None)

let needed_fields_test _ =
  assert_equal
    ~msg:"auction TxInfo fields"
    ~printer:(fun xs -> String.concat ";" (List.map string_of_int xs))
    [ 0; 2; 7; 8 ]
    (Lower.needed_txinfo_fields auction_program)

(** Count [TLet] binders for an exact variable name in CPS. *)
let count_tlets name prog =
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
    | TLetCont (_, _, body, rest) ->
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
  in
  go prog.Cabol_cps.Cps_ast.body;
  !n

let test_preamble_decode_once _ =
  let cps =
    match Lower.lower_program auction_program with
    | Error ds ->
        assert_failure
          ("lower failed: " ^ String.concat "; "
             (List.map D.to_string ds))
    | Ok cps -> cps
  in
  List.iter
    (fun name ->
      assert_equal ~msg:("preamble binds " ^ name ^ " once")
        ~printer:string_of_int 1 (count_tlets name cps))
    [
      "cir_txinfo_fields";
      "cir_txinfo";
      "cir_tx_0";
      "cir_tx_2";
      "cir_tx_7";
      "cir_tx_8";
      "cir_inputs";
      "cir_outputs";
      "cir_signatories";
      "cir_redeemer_raw";
      "cir_scriptinfo";
      "cir_si_fields";
      "cir_ownref";
      "cir_datum_raw";
      "cir_subject";
    ]

let run_battery level =
  let _, artifacts = compile_prog level in
  let program = artifacts.Cabol_backend.Backend_artifacts.uplc_text in
  List.iter
    (fun case ->
      let label =
        Printf.sprintf "%s[%s]" case.label
          (O.to_string level)
      in
      if case.accept then assert_pluc_accept ~label program case.ctx
      else assert_pluc_reject ~label program case.ctx)
    battery

let test_battery_o3 _ = run_battery O.O3
let test_battery_o1 _ = run_battery O.O1

let sizes_ref = ref None

let record_sizes _ =
  let _, a3 = compile_prog O.O3 in
  let _, a1 = compile_prog O.O1 in
  let flat_size artifacts =
    let prog = artifacts.Cabol_backend.Backend_artifacts.uplc_program in
    let a, b, c = prog.U.version in
    match Flat.encode_program (a, b, c) prog.U.term with
    | None -> assert_failure "flat encoding failed"
    | Some bytes -> Bytes.length bytes
  in
  let s3 = flat_size a3 in
  let s1 = flat_size a1 in
  let u3 =
    String.length
      a3.Cabol_backend.Backend_artifacts.uplc_text
  in
  let u1 =
    String.length
      a1.Cabol_backend.Backend_artifacts.uplc_text
  in
  sizes_ref := Some (s3, s1, u3, u1);
  Printf.printf
    "CU005 sizes: O3 flat=%d O1 flat=%d O3 uplc=%d O1 uplc=%d\n%!" s3 s1
    u3 u1;
  assert_bool
    (Printf.sprintf "O3 flat %d should stay well under legacy bloat" s3)
    (s3 < 110592);
  assert_bool
    (Printf.sprintf "O1 flat %d should stay well under legacy bloat" s1)
    (s1 < 110592)

let test_sourcemap _ =
  let _, artifacts = compile_prog O.O3 in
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
            dec.SMR.stats.SMR.segment_count
            dec.SMR.stats.SMR.name_count)

(** Fence probes: infinities fail closed, bad closure errors. *)
let fence_prog fence_name fence deadline =
  {
    IR.prog_name = fence_name;
    purpose = None;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "cu005.cabol";
    fns = [];
    body = erequire (efence fence (eint deadline));
  }

let fence_ctx ~lower ~upper =
  let range = interval (bound lower true) (bound upper true) in
  ctx_of ~inputs:[] ~outputs:[] ~range ~sigs:[] ~redeemer:(uC 1 [])
    ~scriptinfo:(uC 1 [])

let compile_mini prog level =
  let cfg = BC.default () in
  match Lower.compile ~requested_optimization:level cfg prog with
  | Error ds ->
      assert_failure
        ("mini compile failed: "
        ^ String.concat "; " (List.map D.to_string ds))
  | Ok out -> (
      match out.CC.artifacts with
      | None -> assert_failure "mini compile produced no artifacts"
      | Some a -> a.Cabol_backend.Backend_artifacts.uplc_text)

let test_fence_probes _ =
  let accept_prog =
    compile_mini
      (fence_prog "fence-ok" IR.EndsBefore 100)
      O.O3
  in
  assert_pluc_accept ~label:"fence-finite-accept" accept_prog
    (fence_ctx ~lower:neginf ~upper:(finite 50));
  let inf_prog =
    compile_mini
      (fence_prog "fence-inf" IR.EndsBefore 100)
      O.O3
  in
  assert_pluc_reject ~label:"fence-posinf-reject" inf_prog
    (fence_ctx ~lower:neginf ~upper:posinf);
  let bad_prog =
    compile_mini
      (fence_prog "fence-badclosure" IR.EndsBefore 100)
      O.O3
  in
  let bad_range =
    interval
      (bound neginf true)
      (uC 0 [ finite 50; uC 2 [] ])
  in
  assert_pluc_reject ~label:"fence-badclosure-reject" bad_prog
    (ctx_of ~inputs:[] ~outputs:[] ~range:bad_range ~sigs:[]
       ~redeemer:(uC 1 []) ~scriptinfo:(uC 1 []))

(** Arity probes: Exact fails on extra fields, Open tolerates them. *)
let arity_prog name arity =
  let r =
    IR.TRecord
      {
        name = "R1";
        constr_tag = 0;
        arity;
        fields = [ ("a", IR.TInt) ];
      }
  in
  {
    IR.prog_name = name;
    purpose = Some SC.Spending;
    script_params = [];
    check_policy = IR.Strict_lengths;
    source_path = "cu005.cabol";
    fns = [];
    body = elet "d" r (IR.EDatum (r, fresh_sp ())) eunit;
  }

let arity_ctx datum =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uC 1 [])
    ~scriptinfo:(scriptinfo_spending spent_ref datum)

let test_arity_probes _ =
  let two = uC 0 [ uI 1; uI 2 ] in
  let exact_prog =
    compile_mini (arity_prog "arity-exact" IR.Exact_arity) O.O3
  in
  assert_pluc_reject ~label:"arity-exact-reject" exact_prog (arity_ctx two);
  let open_prog =
    compile_mini (arity_prog "arity-open" IR.Open_arity) O.O3
  in
  assert_pluc_accept ~label:"arity-open-accept" open_prog (arity_ctx two)

let suite =
  "cardano_ir_auction"
  >::: [
        "validate-auction-ok" >:: test_validate_auction_ok;
        "validate-shape-errors" >:: test_validate_shape_errors;
        "validate-cycles" >:: test_validate_cycles;
        "validate-purpose" >:: test_validate_purpose;
        "needed-fields" >:: needed_fields_test;
        "preamble-decode-once" >:: test_preamble_decode_once;
        "battery-o3" >:: test_battery_o3;
        "battery-o1" >:: test_battery_o1;
        "sizes" >:: record_sizes;
        "sourcemap" >:: test_sourcemap;
        "fence-probes" >:: test_fence_probes;
        "arity-probes" >:: test_arity_probes;
      ]

let () = run_test_tt_main suite
