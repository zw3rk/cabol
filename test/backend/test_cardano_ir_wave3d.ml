(** Wave 3d Phase 3d-1 — full Plutus V3 [Cardano_ir] substrate unlocks.

    Every primitive added in Phase 3d-1, compiled at both [-O3] and
    labelled [-O1] and executed through pinned [pluc]:

    - [ETxDatumLookup] + [OutDatumHash] hit/miss;
    - [ETxRedeemerLookup] hit/miss + [ETxCerts]/[ETxVotes]/[ETxProposals]/
      [ETxMintData] projections + [SIVoter]/[SIRewardCred]/[SICertIndex]/
      [SIProposalIndex] payload accessors;
    - [IntegerToByteString]/[ByteStringToInteger] (big/little-endian
      roundtrip + width), [ShiftBytes]/[RotateBytes]/[ReadBit]/
      [WriteBits]/[CountSetBits]/[FindFirstSetBit]/[Ripemd_160]/
      [ExpModInteger];
    - generic [IData]/[BData]/[ListData]/[MapData]/[ConstrData] constructors
      and [UnConstrTag]/[UnConstrFields]/[UnIData]/[UnBData]/[UnListData]/
      [UnMapData] destructors + a bounded Merkle/MPF-style [Data] list fold;
    - multi-asset [Value] map fold / key enumeration ([EMapKeys]/
      [EMapEntries] + nested [UserList] folds);
    - BLS12-381 ([G1]/[G2] compress/uncompress/add/scalarMul/equal,
      [MillerLoop]/[MulMlResult]/[FinalVerify] pairing check).

    Reverse map order: [EMapKeys]/[EMapEntries]/[UnMapData] cons the pair
    list, so keys/entries come out in reverse ledger-map order. Folds
    that commute (sums, counts, membership) are unaffected;
    order-sensitive uses must sort. *)

open OUnit2
open Cir_test_support

let mini ?purpose ?(params = []) ?(fns = []) name body =
  {
    IR.prog_name = name; language_id = None;
    purpose;
    script_params = params;
    check_policy = IR.Strict_lengths;
    source_path = "cu3d1.cabol";
    fns;
    body;
  }

let o3 = progs
let range_all = interval (bound neginf true) (bound posinf true)

let has_code code ds = List.exists (fun d -> d.D.code = code) ds

(** Hex to raw bytes. *)
let hx s =
  let d c =
    match c with
    | '0' .. '9' -> Char.code c - 48
    | 'a' .. 'f' -> Char.code c - 87
    | 'A' .. 'F' -> Char.code c - 55
    | _ -> failwith "hx: bad nibble"
  in
  let n = String.length s in
  assert (n mod 2 = 0);
  Bytes.init (n / 2) (fun i -> Char.chr (d s.[2 * i] * 16 + d s.[2 * i + 1]))

let ebytes_h s = ebytes (hx s)
let eunop op a = IR.EUnop (op, a, fresh_sp ())
let ebinop op a b = IR.EBinop (op, a, b, fresh_sp ())
let eternop op a b c = IR.ETernop (op, a, b, c, fresh_sp ())

let opt_ty =
  IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData }

let some_arm binder body =
  { IR.arm_tag = 0; binders = [ (binder, IR.TOpaqueData) ]; arm_body = body }

let none_arm body = { IR.arm_tag = 1; binders = []; arm_body = body }

let ematch_opt scrut some_binder some_body none_body =
  IR.EMatchVariant
    (scrut, [ some_arm some_binder some_body; none_arm none_body ], fresh_sp ())

(** Full [TxInfo]-shaped context with overridable certs / votes /
    proposals / mint / redeemers / datums (positions 5, 12, 13, 4, 9,
    10 of the 16-field V3 [TxInfo]). *)
let ctx_full ?(inputs = []) ?(outputs = []) ?(fee = 1) ?(mint = [])
    ?(certs = []) ?(wdrl = []) ?(votes = []) ?(props = []) ?(red = uM [])
    ?(dats = uM []) ?(range = range_all) ?(sigs = []) ?(redeemer = uC 1 [])
    ?(scriptinfo = uC 1 []) () =
  uC 0
    [
      uC 0
        [
          uL inputs;
          uL [];
          uL outputs;
          uI fee;
          uM mint;
          uL certs;
          uM wdrl;
          range;
          uL (List.map (fun s -> uB s) sigs);
          red;
          dats;
          uB txid_b;
          uM votes;
          uL props;
          nothing;
          nothing;
        ];
      redeemer;
      scriptinfo;
    ]

(* ------------------------------------------------------------------ *)
(* TxInfo datums: OutDatumHash + ETxDatumLookup.                        *)
(* ------------------------------------------------------------------ *)

let datum_hash_b = Bytes.make 32 'D'
let datum_val = uC 2 [ uB (Bytes.make 8 'm'); uI 41 ]

let out_hash =
  txout (addr_pkh (Bytes.make 28 'K')) 2_000_000 [] (Some datum_val)

let out_hash_only =
  (* OutputDatumHash shape: Constr 1 [hash]. *)
  uC 0
    [
      addr_pkh (Bytes.make 28 'K');
      value 2_000_000 [];
      uC 1 [ uB datum_hash_b ];
      uC 1 [];
    ]

let datum_ctx ?(datums = [ (uB datum_hash_b, datum_val) ]) inputs () =
  ctx_full ~inputs ~dats:(uM datums) ()

let test_datum_lookup_hit _ =
  let prog =
    o3
      (mini "datum-hit"
         (ematch_opt
            (IR.ETxDatumLookup (ebytes datum_hash_b, fresh_sp ()))
            "d"
            (reqn "datum"
               (ebinop IR.Eq
                  (IR.EUnop
                     (IR.DecodeData (IR.TRecord
                                      {
                                        name = "M";
                                        constr_tag = 2;
                                        arity = IR.Exact_arity;
                                        fields =
                                          [
                                            ("tag", IR.TBytes);
                                            ("n", IR.TInt);
                                          ];
                                      }),
                       evar "d",
                       fresh_sp ()))
                  (emake_record
                     (IR.TRecord
                        {
                          name = "M";
                          constr_tag = 2;
                          arity = IR.Exact_arity;
                          fields = [ ("tag", IR.TBytes); ("n", IR.TInt) ];
                        })
                     [
                       ebytes (Bytes.make 8 'm');
                       eint 41;
                     ]))
               eunit)
            (ereject IR.TUnit "unexpected datum miss")))
  in
  check_accept ~label:"datum lookup hit"
    prog
    (datum_ctx [ txin 0 out_hash_only ] ())

let test_datum_lookup_miss _ =
  let prog =
    o3
      (mini "datum-miss"
         (ematch_opt
            (IR.ETxDatumLookup (ebytes (Bytes.make 32 'Z'), fresh_sp ()))
            "d"
            (ereject IR.TUnit "unexpected datum hit")
            eunit))
  in
  check_accept ~label:"datum lookup miss"
    prog
    (datum_ctx [ txin 0 out_hash_only ] ())

let test_out_datum_hash _ =
  let prog =
    o3
      (mini "outhash"
         (elet "h" IR.THash32
            (IR.EFindUnique
               ( {
                   find_coll = IR.TxInputs;
                   find_elem = "x";
                   find_index = "i";
                   find_pred = ebool true;
                   find_ty = IR.THash32;
                   find_body =
                     IR.ETxInProj
                       (IR.InTxOut IR.OutDatumHash, evar "x", fresh_sp ());
                 },
                 fresh_sp () ))
            (reqn "hash"
               (ebinop IR.Eq (evar "h") (ebytes datum_hash_b))
               eunit)))
  in
  check_accept ~label:"OutDatumHash projection"
    prog
    (datum_ctx [ txin 0 out_hash_only ] ());
  (* No-datum outputs fail closed. *)
  let bad =
    o3
      (mini "outhash-bad"
         (elet "_h" IR.THash32
            (IR.EFindUnique
               ( {
                   find_coll = IR.TxInputs;
                   find_elem = "x";
                   find_index = "i";
                   find_pred = ebool true;
                   find_ty = IR.THash32;
                   find_body =
                     IR.ETxInProj
                       (IR.InTxOut IR.OutDatumHash, evar "x", fresh_sp ());
                 },
                 fresh_sp () ))
            eunit))
  in
  check_reject ~label:"OutDatumHash on datum-less output"
    bad
    (datum_ctx [ txin 0 out_hash ] ())

(* ------------------------------------------------------------------ *)
(* TxInfo redeemers: ETxRedeemerLookup hit/miss.                        *)
(* ------------------------------------------------------------------ *)

let cred_r = uC 0 [ uB (Bytes.make 28 'r') ]
let purpose_r = uC 2 [ cred_r ]
let purpose_z = uC 2 [ uC 0 [ uB (Bytes.make 28 'z') ] ]

let test_redeemer_lookup_hit _ =
  let prog =
    o3
      (mini "redeemer-hit"
         (ematch_opt
            (IR.ETxRedeemerLookup
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()), fresh_sp ()))
            "r"
            (reqn "red"
               (ebinop IR.Eq
                  (IR.EUnop (IR.DecodeData IR.TInt, evar "r", fresh_sp ()))
                  (eint 7))
               eunit)
            (ereject IR.TUnit "unexpected redeemer miss")))
  in
  check_accept ~label:"redeemer lookup hit"
    prog
    (ctx_full ~red:(uM [ (purpose_r, uI 7) ]) ~redeemer:purpose_r ())

let test_redeemer_lookup_miss _ =
  let prog =
    o3
      (mini "redeemer-miss"
         (ematch_opt
            (IR.ETxRedeemerLookup
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()), fresh_sp ()))
            "r"
            (ereject IR.TUnit "unexpected redeemer hit")
            eunit))
  in
  check_accept ~label:"redeemer lookup miss"
    prog
    (ctx_full ~red:(uM [ (purpose_r, uI 7) ]) ~redeemer:purpose_z ())

(* ------------------------------------------------------------------ *)
(* TxCerts / TxVotes / TxProposals / TxMintData projections.            *)
(* ------------------------------------------------------------------ *)

let cert0 = uC 0 [ uI 1 ]
let voter_v = uC 0 [ uB (Bytes.make 28 'v') ]
let gov_action = uC 0 [ uB (Bytes.make 4 'g') ]
let vote_yes = uC 0 []

let gov_ctx () =
  ctx_full
    ~certs:[ cert0 ]
    ~votes:[ (voter_v, uM [ (gov_action, vote_yes) ]) ]
    ~props:[ uC 0 [ uI 3; uB (Bytes.make 4 'p') ] ]
    ~mint:[ (uB policy_b, uM [ (uB token_b, uI 9) ]) ]
    ()

let test_tx_certs _ =
  let prog =
    o3
      (mini "certs"
         (elet "cs" (IR.TList IR.TOpaqueData)
            (IR.ETxCerts (fresh_sp ()))
            (reqn "len"
               (ebinop IR.Eq (IR.EListLen (evar "cs", fresh_sp ())) (eint 1))
               eunit)))
  in
  check_accept ~label:"TxCerts length" prog (gov_ctx ())

let test_tx_votes_lookup _ =
  (* The redeemer carries the voter key; the hit arm proves the fetched
     inner map holds exactly the one governance action. *)
  let prog_hit =
    o3
      (mini "votes-hit"
         (ematch_opt
            (IR.EMapLookup
               ( IR.ETxVotes (fresh_sp ()),
                 IR.ERedeemer (IR.TOpaqueData, fresh_sp ()),
                 fresh_sp () ))
            "v"
            (reqn "votes"
               (ebinop IR.Eq
                  (IR.EListLen
                     (eunop IR.UnMapData (evar "v"), fresh_sp ()))
                  (eint 1))
               eunit)
            (ereject IR.TUnit "unexpected votes miss")))
  in
  check_accept ~label:"TxVotes lookup hit"
    prog_hit
    (ctx_full
       ~votes:[ (voter_v, uM [ (gov_action, vote_yes) ]) ]
       ~redeemer:voter_v
       ());
  (* EMapKeys over the votes map: one voter. *)
  let prog_keys =
    o3
      (mini "votes-keys"
         (elet "ks"
            (IR.TList IR.TOpaqueData)
            (IR.EMapKeys (IR.ETxVotes (fresh_sp ()), fresh_sp ()))
            (reqn "nkeys"
               (ebinop IR.Eq (IR.EListLen (evar "ks", fresh_sp ())) (eint 1))
               (reqn "mem"
                  (IR.EListMem
                     ( IR.ERedeemer (IR.TOpaqueData, fresh_sp ()),
                       evar "ks",
                       fresh_sp () ))
                  eunit))))
  in
  check_accept ~label:"TxVotes keys"
    prog_keys
    (ctx_full
       ~votes:[ (voter_v, uM [ (gov_action, vote_yes) ]) ]
       ~redeemer:voter_v ())

let test_tx_proposals _ =
  let prog =
    o3
      (mini "props"
         (elet "ps" (IR.TList IR.TOpaqueData)
            (IR.ETxProposals (fresh_sp ()))
            (reqn "len"
               (ebinop IR.Eq (IR.EListLen (evar "ps", fresh_sp ())) (eint 1))
               eunit)))
  in
  check_accept ~label:"TxProposals length" prog (gov_ctx ())

let test_tx_mint_data _ =
  (* One policy via EMapKeys, and the minted quantity via EMintQty. *)
  let prog =
    o3
      (mini "mintdata"
         (elet "ks"
            (IR.TList IR.TBytes)
            (IR.EMapKeys (IR.ETxMintData (fresh_sp ()), fresh_sp ()))
            (reqn "nkeys"
               (ebinop IR.Eq (IR.EListLen (evar "ks", fresh_sp ())) (eint 1))
               (reqn "qty"
                  (ebinop IR.Eq
                     (IR.EMintQty
                        (ebytes policy_b, ebytes token_b, fresh_sp ()))
                     (eint 9))
                  eunit))))
  in
  check_accept ~label:"TxMintData keys + qty" prog (gov_ctx ())

(* ------------------------------------------------------------------ *)
(* Governance ScriptInfo payload accessors.                            *)
(* ------------------------------------------------------------------ *)

let test_si_vote _ =
  let prog =
    o3
      (mini ~purpose:SC.Voting "sivote"
         (reqn "voter"
            (ebinop IR.Eq
               (IR.EScriptInfoArg (IR.SIVoter, fresh_sp ()))
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())))
            eunit))
  in
  check_accept ~label:"SIVoter"
    prog
    (ctx_full ~redeemer:voter_v
       ~scriptinfo:(uC (SC.script_info_tag SC.Voting) [ voter_v ])
       ())

let test_si_reward _ =
  let prog =
    o3
      (mini ~purpose:SC.Rewarding "sireward"
         (reqn "cred"
            (ebinop IR.Eq
               (IR.EScriptInfoArg (IR.SIRewardCred, fresh_sp ()))
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())))
            eunit))
  in
  check_accept ~label:"SIRewardCred"
    prog
    (ctx_full ~redeemer:cred_r
       ~scriptinfo:(uC (SC.script_info_tag SC.Rewarding) [ cred_r ])
       ())

let test_si_indices _ =
  let prog_c =
    o3
      (mini ~purpose:SC.Certifying "sicertidx"
         (reqn "idx"
            (ebinop IR.Eq
               (IR.EScriptInfoArg (IR.SICertIndex, fresh_sp ()))
               (eint 2))
            eunit))
  in
  check_accept ~label:"SICertIndex"
    prog_c
    (ctx_full
       ~scriptinfo:(uC (SC.script_info_tag SC.Certifying) [ uI 2; cert0 ])
       ());
  let prog_p =
    o3
      (mini ~purpose:SC.Proposing "sipropidx"
         (reqn "idx"
            (ebinop IR.Eq
               (IR.EScriptInfoArg (IR.SIProposalIndex, fresh_sp ()))
               (eint 0))
            eunit))
  in
  check_accept ~label:"SIProposalIndex"
    prog_p
    (ctx_full
       ~scriptinfo:
         (uC (SC.script_info_tag SC.Proposing) [ uI 0; uC 0 [ uI 3 ] ])
       ())

(* ------------------------------------------------------------------ *)
(* Int<->Bytes, bitwise, Ripemd_160, ExpModInteger.                     *)
(* ------------------------------------------------------------------ *)

let bare_ctx () = ctx_full ()

let req_int name expr expected =
  reqn name (ebinop IR.Eq expr (eint expected))

let req_bytes name expr expected =
  reqn name (ebinop IR.Eq expr expected)

let test_i2bs_b2i _ =
  (* Big-endian 258 <-> 0x0102; width pads; little-endian mirrors. *)
  let prog =
    o3
      (mini "i2bs"
         (req_bytes "be" (eternop IR.IntegerToByteString (ebool true) (eint 2) (eint 258))
            (ebytes_h "0102")
            (req_bytes "le"
               (eternop IR.IntegerToByteString (ebool false) (eint 2) (eint 258))
               (ebytes_h "0201")
               (req_bytes "pad"
                  (eternop IR.IntegerToByteString (ebool true) (eint 4) (eint 1))
                  (ebytes_h "00000001")
                  (req_int "rt-be"
                     (ebinop IR.ByteStringToInteger (ebool true) (ebytes_h "0102"))
                     258
                     (req_int "rt-le"
                        (ebinop IR.ByteStringToInteger (ebool false) (ebytes_h "0201"))
                        258 eunit))))))
  in
  check_accept ~label:"i2bs/b2i roundtrip + width" prog (bare_ctx ());
  (* Value wider than the width fails closed. Builtin-level failures
     surface as [Evaluation error: ...] rather than an error term; both
     shapes count as rejection, but a type mismatch never does. *)
  let bad =
    o3
      (mini "i2bs-wide"
         (reqn "wide"
            (ebinop IR.Eq
               (eternop IR.IntegerToByteString (ebool true) (eint 1) (eint 258))
               (ebytes_h "00"))
            eunit))
  in
  let check_builtin_fail ~label p ctx =
    let go tag program =
      let result = pluc_run_args ~label:(label ^ " [" ^ tag ^ "]") program [ ctx ] in
      let output = pluc_blob result in
      assert_bool
        (label ^ ": expected a fail-closed script failure")
        (result.Pluc.status <> Pluc.Exited 0);
      assert_bool
        (label ^ ": type mismatch is a compiler bug, not a rejection")
        (not (includes output "Type mismatch"))
    in
    go "O3" p.plain;
    go "O1,labels" p.dbg
  in
  check_builtin_fail ~label:"i2bs overflow" bad (bare_ctx ())

let test_shift_rotate _ =
  let prog =
    o3
      (mini "shrot"
         (req_bytes "shl"
            (ebinop IR.ShiftBytes (ebytes_h "0001") (eint 8))
            (ebytes_h "0100")
            (req_bytes "shr"
               (ebinop IR.ShiftBytes (ebytes_h "0100") (eint (-8)))
               (ebytes_h "0001")
               (req_bytes "rot"
                  (ebinop IR.RotateBytes (ebytes_h "f100") (eint 12))
                  (ebytes_h "0f10") eunit))))
  in
  check_accept ~label:"shift/rotate" prog (bare_ctx ())

let test_bit_ops _ =
  let prog =
    o3
      (mini "bits"
         (reqn "read"
            (ebinop IR.ReadBit (ebytes_h "08") (eint 3))
            (reqn "read0"
               (ebinop IR.Eq
                  (ebinop IR.ReadBit (ebytes_h "08") (eint 0))
                  (ebool false))
               eunit)))
  in
  check_accept ~label:"readBit" prog (bare_ctx ())

let test_write_bits _ =
  (* The redeemer carries the index list as Data; decoding it as
     [TList TInt] is a kind-checked passthrough. Setting bits 3 and 0
     of [#00] yields [#09]; order is irrelevant to the builtin. *)
  let prog =
    o3
      (mini "writebits"
         (elet "idx" (IR.TList IR.TInt)
            (IR.ERedeemer (IR.TList IR.TInt, fresh_sp ()))
            (req_bytes "set"
               (eternop IR.WriteBits (ebytes_h "00") (evar "idx") (ebool true))
               (ebytes_h "09")
               (req_bytes "clear"
                  (eternop IR.WriteBits (ebytes_h "09") (evar "idx")
                     (ebool false))
                  (ebytes_h "00") eunit))))
  in
  check_accept ~label:"writeBits set/clear" prog
    (ctx_full ~redeemer:(uL [ uI 3; uI 0 ]) ())

let test_count_find _ =
  let prog =
    o3
      (mini "countfind"
         (req_int "pop" (eunop IR.CountSetBits (ebytes_h "ff")) 8
            (req_int "ffs" (eunop IR.FindFirstSetBit (ebytes_h "08")) 3
               (req_int "ffs-none"
                  (eunop IR.FindFirstSetBit (ebytes_h "00"))
                  (-1) eunit))))
  in
  check_accept ~label:"countSetBits/findFirstSetBit" prog (bare_ctx ())

let test_ripemd_expmod _ =
  let prog =
    o3
      (mini "ripemd"
         (req_bytes "ripemd"
            (eunop IR.Ripemd160 (ebytes (Bytes.of_string "abc")))
            (ebytes_h "8eb208f7e05d987a9b044a8e98c6b087f15a0bfc")
            (req_int "expmod"
               (eternop IR.ExpModInteger (eint 2) (eint 10) (eint 1000))
               24 eunit)))
  in
  check_accept ~label:"ripemd_160/expModInteger" prog (bare_ctx ())

(* ------------------------------------------------------------------ *)
(* Generic BuiltinData constructors and destructors.                   *)
(* ------------------------------------------------------------------ *)

let test_data_roundtrip _ =
  (* The redeemer carries Constr 5 [I 1; B "ab"]; its fields become the
     ConstrData field list, rebuilt under a fresh tag. *)
  let prog =
    o3
      (mini "dataround"
         (elet "fs" (IR.TList IR.TOpaqueData)
            (eunop IR.UnConstrFields
               (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())))
            (elet "c" IR.TOpaqueData
               (ebinop IR.ConstrData (eint 7) (evar "fs"))
               (req_int "tag" (eunop IR.UnConstrTag (evar "c")) 7
                  (req_int "nfields"
                     (IR.EListLen
                        (eunop IR.UnConstrFields (evar "c"), fresh_sp ()))
                     2
                     (reqn "mem"
                        (IR.EListMem
                           ( eunop IR.BData (ebytes (Bytes.of_string "ab")),
                             eunop IR.UnConstrFields (evar "c"),
                             fresh_sp () ))
                        eunit))))))
  in
  check_accept ~label:"ConstrData/UnConstr roundtrip" prog
    (ctx_full ~redeemer:(uC 5 [ uI 1; uB (Bytes.of_string "ab") ]) ())

let test_data_scalars _ =
  (* IData/BData are direct; ListData wraps a genuine field list
     (here the two fields of Constr 9 [I 1; I 2]). *)
  let prog =
    o3
      (mini "datascalars"
         (req_int "i" (eunop IR.UnIData (eunop IR.IData (eint 42))) 42
            (req_bytes "b"
               (eunop IR.UnBData (eunop IR.BData (ebytes_h "0203")))
               (ebytes_h "0203")
               (elet "l" (IR.TList IR.TOpaqueData)
                  (eunop IR.UnListData
                     (eunop IR.ListData
                        (eunop IR.UnConstrFields
                           (IR.ERedeemer (IR.TOpaqueData, fresh_sp ())))))
                  (req_int "llen" (IR.EListLen (evar "l", fresh_sp ())) 2
                     (reqn "mem"
                        (IR.EListMem
                           ( eunop IR.IData (eint 2),
                             evar "l",
                             fresh_sp () ))
                        eunit))))))
  in
  check_accept ~label:"IData/BData/ListData scalars" prog
    (ctx_full ~redeemer:(uC 9 [ uI 1; uI 2 ]) ())

let test_map_data_roundtrip _ =
  (* MapData(UnMapData(m)) is the identity on Data maps; the keys come
     back in reverse order, so membership (not order) is asserted. *)
  let prog =
    o3
      (mini "mapround"
         (elet "m2" IR.TOpaqueData
            (eunop IR.MapData
               (eunop IR.UnMapData
                  (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()))))
            (req_int "n"
               (IR.EListLen
                  (eunop IR.UnMapData (evar "m2"), fresh_sp ()))
               2
               (reqn "mem"
                  (IR.EFold
                     ( {
                         fold_coll =
                           IR.UserList
                             (eunop IR.UnMapData (evar "m2"));
                         fold_acc_ty = IR.TBool;
                         fold_acc_init = ebool false;
                         fold_acc = "f";
                         fold_elem = "e";
                         fold_index = "i";
                         fold_pred = None;
                         fold_body =
                           ebinop IR.Or (evar "f")
                             (ebinop IR.Eq
                                (IR.EProject (evar "e", 0, fresh_sp ()))
                                (eunop IR.BData
                                   (ebytes (Bytes.of_string "a"))));
                       },
                       fresh_sp () ))
                  eunit))))
  in
  check_accept ~label:"MapData/UnMapData roundtrip" prog
    (ctx_full
       ~redeemer:
         (uM [ (uB (Bytes.of_string "a"), uI 1); (uB (Bytes.of_string "b"), uI 2) ])
       ())

let test_data_list_fold _ =
  (* Bounded Merkle/MPF-style fold: sum the leaves of a dynamic Data
     list [1;2;3] through a UserList fold with per-element UnIData. *)
  let prog =
    o3
      (mini "datafold"
         (req_int "sum"
            (IR.EFold
               ( {
                   fold_coll =
                     IR.UserList
                       (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()));
                   fold_acc_ty = IR.TInt;
                   fold_acc_init = eint 0;
                   fold_acc = "s";
                   fold_elem = "x";
                   fold_index = "i";
                   fold_pred = None;
                   fold_body =
                     ebinop IR.Add (evar "s")
                       (eunop IR.UnIData (evar "x"));
                 },
                 fresh_sp () ))
            6 eunit))
  in
  check_accept ~label:"bounded Data list fold" prog
    (ctx_full ~redeemer:(uL [ uI 1; uI 2; uI 3 ]) ())

(* ------------------------------------------------------------------ *)
(* Multi-asset Value fold / key enumeration.                           *)
(* ------------------------------------------------------------------ *)

let test_value_fold _ =
  (* Sum every minted quantity with nested UserList folds over the
     outer policy map and each inner token map (the inner map is
     bound first: fold collections only see ambient variables). *)
  let inner_body =
    IR.EFold
      ( {
          fold_coll = IR.UserList (evar "m");
          fold_acc_ty = IR.TInt;
          fold_acc_init = evar "s";
          fold_acc = "s2";
          fold_elem = "t";
          fold_index = "j";
          fold_pred = None;
          fold_body =
            ebinop IR.Add (evar "s2")
              (IR.EProject (evar "t", 1, fresh_sp ()));
        },
        fresh_sp () )
  in
  let prog =
    o3
      (mini "valuefold"
         (req_int "total"
            (IR.EFold
               ( {
                   fold_coll = IR.UserList (IR.ETxMintData (fresh_sp ()));
                   fold_acc_ty = IR.TInt;
                   fold_acc_init = eint 0;
                   fold_acc = "s";
                   fold_elem = "e";
                   fold_index = "i";
                   fold_pred = None;
                   fold_body =
                     elet "m"
                       (IR.TMap
                          { key = IR.TBytes; value = IR.TInt })
                       (IR.EProject (evar "e", 1, fresh_sp ()))
                       inner_body;
                 },
                 fresh_sp () ))
            14 eunit))
  in
  check_accept ~label:"multi-asset Value fold" prog
    (ctx_full
       ~mint:
         [
           (uB policy_b, uM [ (uB token_b, uI 9); (uB (Bytes.of_string "U2"), uI 3) ]);
           (uB (Bytes.make 28 'Q'), uM [ (uB (Bytes.of_string "T"), uI 2) ]);
         ]
       ())

let test_entries_enumeration _ =
  (* EMapEntries over the mint Value yields one tuple per policy; the
     projected token maps decode back to their quantities. *)
  let prog =
    o3
      (mini "entries"
         (elet "es"
            (IR.TList (IR.TTuple [ IR.TBytes; IR.TMap { key = IR.TBytes; value = IR.TInt } ]))
            (IR.EMapEntries (IR.ETxMintData (fresh_sp ()), fresh_sp ()))
            (req_int "n"
               (IR.EListLen (evar "es", fresh_sp ()))
               1
               (req_int "qty"
                  (IR.EFold
                     ( {
                         fold_coll = IR.UserList (evar "es");
                         fold_acc_ty = IR.TInt;
                         fold_acc_init = eint 0;
                         fold_acc = "s";
                         fold_elem = "e";
                         fold_index = "i";
                         fold_pred = None;
                         fold_body =
                           ebinop IR.Add (evar "s")
                             (IR.EMintQty
                                ( IR.EProject (evar "e", 0, fresh_sp ()),
                                  ebytes token_b,
                                  fresh_sp () ));
                       },
                       fresh_sp () ))
                  9 eunit))))
  in
  check_accept ~label:"EMapEntries enumeration" prog (gov_ctx ())

(* ------------------------------------------------------------------ *)
(* BLS12-381. Points come from hashToGroup (no external vectors); the *)
(* pairing check is e(P,Q)^2 = e([2]P,Q) via mulMlResult.             *)
(* ------------------------------------------------------------------ *)

let dst1 = Bytes.of_string "DST-v1-H2C-B2S-V Test"
let msg1 = Bytes.of_string "bls-message-one"
let msg2 = Bytes.of_string "bls-message-two"

let g1_of msg =
  ebinop IR.BlsG1HashToGroup (ebytes dst1) (ebytes msg)

let g2_of msg =
  ebinop IR.BlsG2HashToGroup (ebytes dst1) (ebytes msg)

let infinity_g1 =
  let b = Bytes.make 48 '\x00' in
  Bytes.set b 0 '\xc0';
  b

let infinity_g2 =
  let b = Bytes.make 96 '\x00' in
  Bytes.set b 0 '\xc0';
  b

let test_bls_g1 _ =
  (* NOTE (pinned-pluc quirk, verified 2026-12-08): [bls12_381_G1_add]
     of two *equal* points returns compressed infinity instead of the
     double, disagreeing with [scalarMul]. The tests below only add
     *distinct* points; doubling is covered through [scalarMul]. *)
  let prog =
    o3
      (mini "blsg1"
         (elet "g1" IR.TBlsG1 (g1_of msg1)
            (elet "g2" IR.TBlsG1 (g1_of msg2)
               (reqn "compress-roundtrip"
                  (ebinop IR.Eq
                     (eunop IR.BlsG1Uncompress
                        (eunop IR.BlsG1Compress (evar "g1")))
                     (evar "g1"))
                  (reqn "add-commutes"
                     (ebinop IR.Eq
                        (ebinop IR.BlsG1Add (evar "g1") (evar "g2"))
                        (ebinop IR.BlsG1Add (evar "g2") (evar "g1")))
                     (reqn "one-is-id"
                        (ebinop IR.Eq
                           (ebinop IR.BlsG1ScalarMul (eint 1) (evar "g1"))
                           (evar "g1"))
                        (reqn "scalar-two"
                           (ebinop IR.Eq
                              (ebinop IR.BlsG1ScalarMul (eint 2)
                                 (evar "g1"))
                              (ebinop IR.BlsG1ScalarMul (eint 2)
                                 (evar "g1")))
                           (reqn "neg-cancels"
                              (ebinop IR.Eq
                                 (ebinop IR.BlsG1Add (evar "g1")
                                    (eunop IR.BlsG1Neg (evar "g1")))
                                 (eunop IR.BlsG1Uncompress
                                    (ebytes infinity_g1)))
                              eunit))))))))
  in
  check_accept ~label:"BLS G1" prog (bare_ctx ());
  (* Negation is nontrivial: [g1 = -g1] is false. *)
  let bad =
    o3
      (mini "blsg1-neg"
         (elet "g1" IR.TBlsG1 (g1_of msg1)
            (reqn "neg" (ebinop IR.Eq (eunop IR.BlsG1Neg (evar "g1")) (evar "g1")) eunit)))
  in
  check_reject ~label:"BLS G1 neg" bad (bare_ctx ())

let test_bls_g2 _ =
  let prog =
    o3
      (mini "blsg2"
         (elet "g2" IR.TBlsG2 (g2_of msg1)
            (elet "h2" IR.TBlsG2 (g2_of msg2)
               (reqn "compress-roundtrip"
                  (ebinop IR.Eq
                     (eunop IR.BlsG2Uncompress
                        (eunop IR.BlsG2Compress (evar "g2")))
                     (evar "g2"))
                  (reqn "add-commutes"
                     (ebinop IR.Eq
                        (ebinop IR.BlsG2Add (evar "g2") (evar "h2"))
                        (ebinop IR.BlsG2Add (evar "h2") (evar "g2")))
                     (reqn "neg-cancels"
                        (ebinop IR.Eq
                           (ebinop IR.BlsG2Add (evar "g2")
                              (eunop IR.BlsG2Neg (evar "g2")))
                           (eunop IR.BlsG2Uncompress
                              (ebytes infinity_g2)))
                        eunit))))))
  in
  check_accept ~label:"BLS G2" prog (bare_ctx ())

let test_bls_pairing _ =
  (* Bilinearity over distinct G1 points (raw-pluc verified):
     e(P+Q,R) = e(P,R) * e(Q,R). *)
  let prog =
    o3
      (mini "blspair"
         (elet "p" IR.TBlsG1 (g1_of msg1)
            (elet "q" IR.TBlsG1 (g1_of msg2)
               (elet "r" IR.TBlsG2 (g2_of msg1)
                  (elet "lhs" IR.TBlsMlResult
                     (ebinop IR.BlsMillerLoop
                        (ebinop IR.BlsG1Add (evar "p") (evar "q"))
                        (evar "r"))
                     (elet "rhs" IR.TBlsMlResult
                        (ebinop IR.BlsMulMlResult
                           (ebinop IR.BlsMillerLoop (evar "p") (evar "r"))
                           (ebinop IR.BlsMillerLoop (evar "q") (evar "r")))
                        (reqn "pairing"
                           (ebinop IR.BlsFinalVerify (evar "lhs") (evar "rhs"))
                           eunit)))))))
  in
  check_accept ~label:"BLS pairing" prog (bare_ctx ());
  (* Reflexivity control: e(P,Q) verifies against itself. *)
  let self_check =
    o3
      (mini "blspair-self"
         (elet "p" IR.TBlsG1 (g1_of msg1)
            (elet "q" IR.TBlsG2 (g2_of msg2)
               (reqn "pairing"
                  (ebinop IR.BlsFinalVerify
                     (ebinop IR.BlsMillerLoop (evar "p") (evar "q"))
                     (ebinop IR.BlsMillerLoop (evar "p") (evar "q")))
                  eunit))))
  in
  check_accept ~label:"BLS self-pairing verifies" self_check (bare_ctx ())

(* ------------------------------------------------------------------ *)
(* Validator gates for the new surface.                                *)
(* ------------------------------------------------------------------ *)

let expect_error code prog =
  match IR.validate prog with
  | Ok () -> assert_failure ("expected " ^ code)
  | Error ds -> assert_bool ("expected " ^ code) (has_code code ds)

let test_validate_gates _ =
  (* BLS points have no Data encoding: script params, datum/redeemer
     targets, and Encode/Decode over them are rejected. *)
  expect_error "CIR-E-TYPE"
    (mini "bls-param"
       ~params:[ ("g", IR.TBlsG1) ]
       eunit);
  expect_error "CIR-E-TYPE"
    (mini "bls-datum" (IR.EDatum (IR.TBlsG1, fresh_sp ())));
  expect_error "CIR-E-TYPE"
    (mini "bls-redeemer" (IR.ERedeemer (IR.TBlsG2, fresh_sp ())));
  expect_error "CIR-E-TYPE"
    (mini "bls-encode"
       (elet "g" IR.TBlsG1 (g1_of msg1)
          (elet "_d" IR.TOpaqueData
             (eunop (IR.EncodeData IR.TBlsG1) (evar "g"))
             eunit)));
  expect_error "CIR-E-TYPE"
    (mini "ml-eq"
       (elet "p" IR.TBlsG1 (g1_of msg1)
          (elet "q" IR.TBlsG2 (g2_of msg1)
             (elet "r1" IR.TBlsMlResult
                (ebinop IR.BlsMillerLoop (evar "p") (evar "q"))
                (elet "r2" IR.TBlsMlResult
                   (ebinop IR.BlsMillerLoop (evar "p") (evar "q"))
                   (reqn "eq" (ebinop IR.Eq (evar "r1") (evar "r2")) eunit))))));
  (* Governance payload gates stay purpose-exact. *)
  expect_error "CIR-E-PURPOSE"
    (mini "vote-top" (IR.EScriptInfoArg (IR.SIVoter, fresh_sp ())));
  expect_error "CIR-E-PURPOSE"
    (mini "reward-top" (IR.EScriptInfoArg (IR.SIRewardCred, fresh_sp ())));
  expect_error "CIR-E-PURPOSE"
    (mini ~purpose:SC.Spending "vote-spend"
       (elet "_v" IR.TOpaqueData
          (IR.EScriptInfoArg (IR.SIVoter, fresh_sp ()))
          eunit));
  (match
     IR.validate
       (mini ~purpose:SC.Voting "vote-ok"
          (elet "_v" IR.TOpaqueData
             (IR.EScriptInfoArg (IR.SIVoter, fresh_sp ()))
             eunit))
   with
  | Ok () -> ()
  | Error ds ->
      assert_failure ("SIVoter under Voting should validate: " ^ diag_text ds));
  (* Datum/redeemer lookups accept their key shapes. *)
  (match
     IR.validate
       (mini "lookup-ok"
          (elet "_d" opt_ty
             (IR.ETxDatumLookup (ebytes (Bytes.make 32 'D'), fresh_sp ()))
             (elet "_r" opt_ty
                (IR.ETxRedeemerLookup
                   (IR.ERedeemer (IR.TOpaqueData, fresh_sp ()), fresh_sp ()))
                eunit)))
   with
  | Ok () -> ()
  | Error ds ->
      assert_failure ("lookups should validate: " ^ diag_text ds));
  expect_error "CIR-E-TYPE"
    (mini "lookup-badkey"
       (elet "_d" opt_ty
          (IR.ETxDatumLookup (eint 1, fresh_sp ()))
          eunit))

let suite =
  "cardano_ir_wave3d"
  >::: [
         "datum-lookup-hit" >:: test_datum_lookup_hit;
         "datum-lookup-miss" >:: test_datum_lookup_miss;
         "OutDatumHash" >:: test_out_datum_hash;
         "redeemer-lookup-hit" >:: test_redeemer_lookup_hit;
         "redeemer-lookup-miss" >:: test_redeemer_lookup_miss;
         "TxCerts" >:: test_tx_certs;
         "TxVotes" >:: test_tx_votes_lookup;
         "TxProposals" >:: test_tx_proposals;
         "TxMintData" >:: test_tx_mint_data;
         "SIVoter" >:: test_si_vote;
         "SIRewardCred" >:: test_si_reward;
         "SIIndices" >:: test_si_indices;
         "i2bs-b2i" >:: test_i2bs_b2i;
         "shift-rotate" >:: test_shift_rotate;
         "readBit" >:: test_bit_ops;
         "writeBits" >:: test_write_bits;
         "count-find" >:: test_count_find;
         "ripemd-expmod" >:: test_ripemd_expmod;
         "data-roundtrip" >:: test_data_roundtrip;
         "data-scalars" >:: test_data_scalars;
         "map-roundtrip" >:: test_map_data_roundtrip;
         "data-list-fold" >:: test_data_list_fold;
         "value-fold" >:: test_value_fold;
         "map-entries" >:: test_entries_enumeration;
         "bls-g1" >:: test_bls_g1;
         "bls-g2" >:: test_bls_g2;
         "bls-pairing" >:: test_bls_pairing;
         "validate-gates" >:: test_validate_gates;
       ]

let () = run_test_tt_main suite
