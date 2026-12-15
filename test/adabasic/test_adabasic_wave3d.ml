(** Wave 3d-3 unlocks through the [adabasic] frontend: the Phase 3d-1
    [Cardano_ir] surface (datum/redeemer maps, datum hashes, raw [Value],
    governance accessors, Int<->Bytes and bitwise builtins, [RIPEMD_160],
    [EXP_MOD_INTEGER], generic [BuiltinData], BLS12-381). Every program
    compiles at [-O3] and at [-O1] with labels and runs under the pinned
    [pluc]: accepts on both, rejects name the firing check at [-O1]. *)

open OUnit2
open Ab_support

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let range_any = interval (bound neginf true) (bound posinf true)

let spend ?(inputs = [ spent_input ]) ?(outputs = []) ?(datum = uI 0)
    ?(redeemer = uI 0) ?votes ?mint ?redeemers ?datums ?certs ?props () =
  ctx_of ~inputs ~outputs ~range:range_any ~sigs:[] ~redeemer ?votes ?mint
    ?redeemers ?datums ?certs ?props
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let b s = Bytes.of_string s

(* ------------------------------------------------------------------ *)
(* Int <-> bytes, bitwise, RIPEMD-160, ExpModInteger.                   *)
(* ------------------------------------------------------------------ *)

let bits_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Idx AS LIST OF Integer = Ctx.Redeemer
  REQUIRE BYTES_TO_INT(TRUE, ByteString("0102")) = 258
  REQUIRE BYTES_TO_INT(FALSE, ByteString("0102")) = 513
  REQUIRE INT_TO_BYTES(TRUE, 2, 258) = ByteString("0102")
  REQUIRE INT_TO_BYTES(FALSE, 2, 258) = ByteString("0201")
  REQUIRE SHIFT_BYTES(ByteString("0f0f"), 4) = ByteString("f0f0")
  REQUIRE SHIFT_BYTES(ByteString("0f0f"), -4) = ByteString("00f0")
  REQUIRE ROTATE_BYTES(ByteString("8001"), 1) = ByteString("0003")
  REQUIRE READ_BIT(ByteString("0102"), 1)
  REQUIRE NOT (READ_BIT(ByteString("0102"), 0))
  REQUIRE WRITE_BITS(ByteString("00"), Idx, TRUE) = ByteString("09")
  REQUIRE WRITE_BITS(ByteString("ff"), Idx, FALSE) = ByteString("f6")
  REQUIRE REPLICATE_BYTE(28, 0) = ByteString("00000000000000000000000000000000000000000000000000000000")
  REQUIRE REPLICATE_BYTE(4, 255) = ByteString("ffffffff")
  REQUIRE REPLICATE_BYTE(3, 171) = ByteString("ababab")
  REQUIRE REPLICATE_BYTE(0, 7) = ByteString("")
  REQUIRE COUNT_SET_BITS(ByteString("0f0f")) = 8
  REQUIRE FIND_FIRST_SET_BIT(ByteString("0100")) = 8
  REQUIRE FIND_FIRST_SET_BIT(ByteString("0000")) = -1
  ACCEPT
END VALIDATOR|}

let test_bits _ =
  let p = progs ~filename:"bits.abas" bits_src in
  check_accept ~label:"bits all ops" p (spend ~redeemer:(uL [ uI 0; uI 3 ]) ());
  check_reject ~label:"bits wrong write indices" p
    (spend ~redeemer:(uL [ uI 0; uI 2 ]) ())

let test_bits_overflow _ =
  let src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Redeemer
  REQUIRE BYTE_LEN(INT_TO_BYTES(TRUE, 1, N)) = 1
  ACCEPT
END VALIDATOR|}
  in
  let p = progs ~filename:"i2bs.abas" src in
  check_accept ~label:"i2bs fits" p (spend ~redeemer:(uI 255) ());
  check_builtin_fail ~needle:"Integer too large" ~label:"i2bs overflow fails closed" p
    (spend ~redeemer:(uI 256) ())

let test_hash_modexp _ =
  let src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE RIPEMD_160(ByteString("")) = ByteString("9c1185a5c5e9fc54612808977ee8f548b2258d31")
  REQUIRE RIPEMD_160(TextBytes("abc")) = ByteString("8eb208f7e05d987a9b044a8e98c6b087f15a0bfc")
  REQUIRE EXP_MOD_INTEGER(2, 10, 1000) = 24
  REQUIRE EXP_MOD_INTEGER(3, -1, 7) = 5
  DIM M AS Integer = Ctx.Redeemer
  REQUIRE EXP_MOD_INTEGER(2, 3, M) = 1
  ACCEPT
END VALIDATOR|}
  in
  let p = progs ~filename:"hashmod.abas" src in
  check_accept ~label:"ripemd and expmod" p (spend ~redeemer:(uI 7) ());
  check_reject ~label:"expmod wrong modulus" p (spend ~redeemer:(uI 5) ());
  check_builtin_fail ~needle:"invalid modulus"
    ~label:"expmod zero modulus fails closed" p (spend ~redeemer:(uI 0) ())

(* ------------------------------------------------------------------ *)
(* Generic BuiltinData.                                                  *)
(* ------------------------------------------------------------------ *)

let data_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Data = Ctx.Redeemer
  REQUIRE UN_CONSTR_TAG(R) = 5
  DIM Fs AS LIST OF Data = UN_CONSTR_FIELDS(R)
  REQUIRE LIST_LEN(Fs) = 3
  REQUIRE CONSTR_DATA(UN_CONSTR_TAG(R), Fs) = R
  REQUIRE NOT (CONSTR_DATA(6, Fs) = R)
  REQUIRE UN_I_DATA(I_DATA(7)) = 7
  REQUIRE UN_B_DATA(B_DATA(ByteString("abcd"))) = ByteString("abcd")
  DIM Sum AS Integer = 0
  FOR EACH X IN Fs
    SELECT CASE UN_CONSTR_TAG(X)
      CASE 0
        Sum = Sum + 1
      CASE ELSE
        Sum = Sum + 100
    END SELECT
  NEXT X
  REQUIRE Sum = 3
  ACCEPT
END VALIDATOR|}

let test_data _ =
  let p = progs ~filename:"data.abas" data_src in
  let r = uC 5 [ uC 0 []; uC 0 [ uI 1 ]; uC 0 [ uI 2; uI 3 ] ] in
  check_accept ~label:"data constr roundtrip" p (spend ~redeemer:r ());
  check_reject ~label:"data wrong tag" p
    (spend ~redeemer:(uC 4 [ uC 0 []; uC 0 []; uC 0 [] ]) ());
  check_reject ~label:"data wrong arity" p
    (spend ~redeemer:(uC 5 [ uC 0 [] ]) ());
  check_reject ~label:"data field with other constr" p
    (spend ~redeemer:(uC 5 [ uC 0 []; uC 1 []; uC 0 [] ]) ());
  let bad = spend ~redeemer:(uI 5) () in
  assert_pluc_builtin_fail_args ~needle:"unConstrData"
    ~label:"data redeemer not a constr [O3]" p.plain [bad];
  assert_pluc_reject_args ~expect:"cir: expected constructor Data"
    ~label:"data redeemer not a constr [O1,labels]" p.dbg [bad]

let list_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Data = Ctx.Redeemer
  DIM L AS LIST OF Data = UN_LIST_DATA(R)
  REQUIRE LIST_DATA(L) = R
  DIM Total AS Integer = 0
  FOR EACH X IN L
    Total = Total + UN_I_DATA(X)
  NEXT X
  REQUIRE Total = 6
  ACCEPT
END VALIDATOR|}

let test_list_fold _ =
  let p = progs ~filename:"listfold.abas" list_src in
  check_accept ~label:"data list fold" p
    (spend ~redeemer:(uL [ uI 1; uI 2; uI 3 ]) ());
  check_reject ~label:"data list wrong sum" p
    (spend ~redeemer:(uL [ uI 1; uI 2; uI 4 ]) ());
  check_builtin_fail ~needle:"unIData" ~label:"data list not an int" p
    (spend ~redeemer:(uL [ uI 1; uI 2; uB (b "x") ]) ());
  check_reject ~label:"data list not a list" p
    (spend ~redeemer:(uI 6) ())

(** [UN_MAP_DATA] yields (Key, Value) pairs; [MAP_DATA] re-wraps them. *)
let test_map_data _ =
  let src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Data = Ctx.Redeemer
  DIM Total AS Integer = 0
  DIM N AS Integer = 0
  FOR EACH P IN UN_MAP_DATA(R)
    Total = Total + UN_I_DATA(P.Value) + UN_I_DATA(P.Key)
    N = N + 1
  NEXT P
  REQUIRE N = 2 AND Total = 33
  ACCEPT
END VALIDATOR|}
  in
  let p = progs ~filename:"mapdata.abas" src in
  check_accept ~label:"mapdata fold" p
    (spend ~redeemer:(uM [ (uI 1, uI 10); (uI 2, uI 20) ]) ());
  check_reject ~label:"mapdata wrong sum" p
    (spend ~redeemer:(uM [ (uI 1, uI 10); (uI 2, uI 21) ]) ());
  check_reject ~label:"mapdata not a map" p
    (spend ~redeemer:(uL []) ());
  let single =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Data = Ctx.Redeemer
  REQUIRE MAP_DATA(UN_MAP_DATA(R)) = R
  ACCEPT
END VALIDATOR|}
  in
  let q = progs ~filename:"mapdata1.abas" single in
  check_accept ~label:"mapdata single roundtrip" q
    (spend ~redeemer:(uM [ (uI 1, uB (b "v")) ]) ());
  check_reject ~label:"mapdata single wrong" q
    (spend ~redeemer:(uI 1) ())

(* ------------------------------------------------------------------ *)
(* TxInfo datum / redeemer maps and datum-hash outputs.                  *)
(* ------------------------------------------------------------------ *)

let h32 = Bytes.make 32 '\x11'
let h32_hex = String.concat "" (List.init 32 (fun _ -> "11"))

let datum_src =
  wrap
    (Printf.sprintf
       {|
VALIDATOR Main SPENDING CONTEXT Ctx
  SELECT CASE TX_DATUM_BY_HASH(Ctx, ByteString("%s"))
    CASE Some(D)
      REQUIRE UN_I_DATA(D) = 42
    CASE None
      REJECT "datum missing"
  END SELECT
  ACCEPT
END VALIDATOR|}
       h32_hex)

let test_datum_by_hash _ =
  let p = progs ~filename:"datumhash.abas" datum_src in
  check_accept ~label:"datum by hash hit" p
    (spend ~datums:[ (uB h32, uI 42) ] ());
  check_reject ~label:"datum by hash wrong datum" p
    (spend ~datums:[ (uB h32, uI 41) ] ());
  check_reject ~label:"datum by hash miss" p
    (spend ~datums:[ (uB (Bytes.make 32 '\x22'), uI 42) ] ());
  check_reject ~label:"datum by hash empty map" p (spend ())

let redeemer_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Purpose AS Data = Ctx.Redeemer
  SELECT CASE TX_REDEEMER_OF(Ctx, Purpose)
    CASE Some(R)
      REQUIRE UN_I_DATA(R) = 99
    CASE None
      REJECT "no redeemer for purpose"
  END SELECT
  ACCEPT
END VALIDATOR|}

let test_redeemer_of _ =
  let p = progs ~filename:"redeemerof.abas" redeemer_src in
  let purpose = uC 2 [ uC 0 [ uB (Bytes.make 28 'B') ] ] in
  let other = uC 2 [ uC 0 [ uB (Bytes.make 28 'X') ] ] in
  check_accept ~label:"redeemer of hit" p
    (spend ~redeemer:purpose ~redeemers:[ (purpose, uI 99) ] ());
  check_reject ~label:"redeemer of wrong value" p
    (spend ~redeemer:purpose ~redeemers:[ (purpose, uI 98) ] ());
  check_reject ~label:"redeemer of other purpose" p
    (spend ~redeemer:purpose ~redeemers:[ (other, uI 99) ] ());
  check_reject ~label:"redeemer of empty" p (spend ~redeemer:purpose ())

let dh_src =
  wrap
    (Printf.sprintf
       {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = 0
  FOR EACH O IN Ctx.Outputs
    IF OUT_DATUM_HASH(O) = TxId("%s") THEN
      N = N + 1
    END IF
  NEXT O
  REQUIRE N = 1
  ACCEPT
END VALIDATOR|}
       h32_hex)

let hashed_out ?(h = h32) () =
  uC 0 [ addr_pkh seller_b; value 5 []; uC 1 [ uB h ]; uC 1 [] ]

let test_out_datum_hash _ =
  let p = progs ~filename:"outdh.abas" dh_src in
  check_accept ~label:"out datum hash match" p
    (spend ~outputs:[ hashed_out () ] ());
  check_reject ~label:"out datum hash other hash" p
    (spend ~outputs:[ hashed_out ~h:(Bytes.make 32 '\x22') () ] ());
  check_reject ~label:"out datum hash datum-less fails closed" p
    (spend ~outputs:[ txout (addr_pkh seller_b) 5 [] None ] ());
  check_reject ~label:"out datum hash inline fails closed" p
    (spend ~outputs:[ txout (addr_pkh seller_b) 5 [] (Some (uI 1)) ] ())

let value_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Units AS Integer = 0
  DIM Policies AS Integer = 0
  FOR EACH O IN Ctx.Outputs
    FOR EACH E IN OUT_VALUE_DATA(O)
      Policies = Policies + 1
      FOR EACH T IN E.Value
        Units = Units + T.Value
      NEXT T
    NEXT E
  NEXT O
  REQUIRE Policies = 2 AND Units = 14
  ACCEPT
END VALIDATOR|}

let test_value_data _ =
  let p = progs ~filename:"valuedata.abas" value_src in
  let out = txout (addr_pkh seller_b) 10 [ (policy_b, token_b, 4) ] None in
  check_accept ~label:"value data nested fold" p (spend ~outputs:[ out ] ());
  let out2 = txout (addr_pkh seller_b) 10 [ (policy_b, token_b, 5) ] None in
  check_reject ~label:"value data wrong units" p (spend ~outputs:[ out2 ] ());
  check_reject ~label:"value data lovelace only" p
    (spend ~outputs:[ txout (addr_pkh seller_b) 14 [] None ] ())

let mintdata_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Units AS Integer = 0
  DIM Policies AS Integer = 0
  FOR EACH E IN Ctx.MintData
    Policies = Policies + 1
    FOR EACH T IN E.Value
      Units = Units + T.Value
    NEXT T
  NEXT E
  REQUIRE Policies = 1 AND Units = 3
  ACCEPT
END VALIDATOR|}

let test_mintdata _ =
  let p = progs ~filename:"mintdata.abas" mintdata_src in
  let mint q = uM [ (uB policy_b, uM [ (uB token_b, uI q) ]) ] in
  check_accept ~label:"mintdata fold" p (spend ~mint:(mint 3) ());
  check_reject ~label:"mintdata wrong qty" p (spend ~mint:(mint 4) ());
  check_reject ~label:"mintdata empty" p (spend ())

let in_src =
  wrap
    (Printf.sprintf
       {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = 0
  DIM Units AS Integer = 0
  FOR EACH I IN Ctx.Inputs
    REQUIRE IN_DATUM_HASH(I) = TxId("%s")
    FOR EACH E IN IN_VALUE_DATA(I)
      FOR EACH T IN E.Value
        Units = Units + T.Value
      NEXT T
    NEXT E
    N = N + 1
  NEXT I
  REQUIRE N = 1 AND Units = 5
  ACCEPT
END VALIDATOR|}
       h32_hex)

let test_in_projections _ =
  let p = progs ~filename:"inproj.abas" in_src in
  let inp = txin 0 (hashed_out ()) in
  check_accept ~label:"in datum hash and value" p
    (spend ~inputs:[ inp ] ());
  check_reject ~label:"in datum hash miss" p
    (spend ~inputs:[ txin 0 (hashed_out ~h:(Bytes.make 32 '\x22') ()) ] ());
  check_reject ~label:"in datum hash datum-less fails closed" p
    (spend ~inputs:[ spent_input ] ());
  check_reject ~label:"in value wrong units" p
    (spend
       ~inputs:
         [
           txin 0
             (uC 0
                [
                  addr_pkh seller_b; value 6 []; uC 1 [ uB h32 ]; uC 1 [];
                ]);
         ]
       ())

let certs_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM NC AS Integer = 0
  FOR EACH C IN Ctx.Certs
    NC = NC + 1
  NEXT C
  DIM NP AS Integer = 0
  FOR EACH P IN Ctx.Proposals
    NP = NP + 1
  NEXT P
  REQUIRE NC = 1 AND NP = 1
  ACCEPT
END VALIDATOR|}

let test_certs_proposals _ =
  let p = progs ~filename:"certsprops.abas" certs_src in
  check_accept ~label:"certs proposals fold" p
    (spend ~certs:[ uI 1 ] ~props:[ uI 2 ] ());
  check_reject ~label:"certs empty" p (spend ~props:[ uI 2 ] ());
  check_reject ~label:"proposals empty" p (spend ~certs:[ uI 1 ] ());
  check_reject ~label:"certs proposals both empty" p (spend ())

let votes_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Voter AS Data = Ctx.Redeemer
  REQUIRE LIST_LEN(MAP_KEYS(Ctx.Votes)) = 1
  SELECT CASE LOOKUP(Ctx.Votes, Voter)
    CASE Some(V)
      REQUIRE UN_CONSTR_TAG(V) = 0
    CASE None
      REJECT "no vote"
  END SELECT
  DIM N AS Integer = 0
  FOR EACH E IN MAP_ENTRIES(Ctx.Votes)
    N = N + 1
  NEXT E
  REQUIRE N = 1
  ACCEPT
END VALIDATOR|}

let test_votes _ =
  let p = progs ~filename:"votes.abas" votes_src in
  let voter = uC 0 [ uC 0 [ uB (Bytes.make 28 'V') ] ] in
  let other = uC 0 [ uC 0 [ uB (Bytes.make 28 'W') ] ] in
  check_accept ~label:"votes hit" p
    (spend ~redeemer:voter ~votes:[ (voter, uC 0 []) ] ());
  check_reject ~label:"votes miss" p
    (spend ~redeemer:other ~votes:[ (voter, uC 0 []) ] ());
  check_reject ~label:"votes empty" p (spend ~redeemer:voter ());
  check_reject ~label:"votes wrong shape" p
    (spend ~redeemer:voter ~votes:[ (voter, uC 1 []) ] ())

(* ------------------------------------------------------------------ *)
(* Governance ScriptInfo accessors.                                      *)
(* ------------------------------------------------------------------ *)

let gov_ctx ~redeemer ~scriptinfo =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_any ~sigs:[] ~redeemer ~scriptinfo ()

let test_governance_accessors _ =
  let cred = uC 0 [ uB (Bytes.make 28 'B') ] in
  let voter = uC 0 [ cred ] in
  let voting =
    progs ~filename:"voter.abas"
      (wrap
         {|
VALIDATOR Main VOTING CONTEXT Ctx
  DIM Want AS Data = Ctx.Redeemer
  DIM V AS Data = Ctx.Voter
  REQUIRE V = Want
  ACCEPT
END VALIDATOR|})
  in
  check_accept ~label:"voter match" voting
    (gov_ctx ~redeemer:voter ~scriptinfo:(uC 4 [ voter ]));
  check_reject ~label:"voter mismatch" voting
    (gov_ctx ~redeemer:cred ~scriptinfo:(uC 4 [ voter ]));
  let rewarding =
    progs ~filename:"rewardcred.abas"
      (wrap
         {|
VALIDATOR Main REWARDING CONTEXT Ctx
  DIM Want AS Data = Ctx.Redeemer
  DIM C AS Data = Ctx.RewardCred
  REQUIRE C = Want
  ACCEPT
END VALIDATOR|})
  in
  check_accept ~label:"rewardcred match" rewarding
    (gov_ctx ~redeemer:cred ~scriptinfo:(uC 2 [ cred ]));
  check_reject ~label:"rewardcred mismatch" rewarding
    (gov_ctx ~redeemer:voter ~scriptinfo:(uC 2 [ cred ]));
  let certifying =
    progs ~filename:"certindex.abas"
      (wrap
         {|
VALIDATOR Main CERTIFYING CONTEXT Ctx
  DIM Want AS Integer = Ctx.Redeemer
  REQUIRE Ctx.CertIndex = Want
  ACCEPT
END VALIDATOR|})
  in
  let cert = uC 0 [ cred; nothing ] in
  check_accept ~label:"certindex match" certifying
    (gov_ctx ~redeemer:(uI 3) ~scriptinfo:(uC 3 [ uI 3; cert ]));
  check_reject ~label:"certindex mismatch" certifying
    (gov_ctx ~redeemer:(uI 2) ~scriptinfo:(uC 3 [ uI 3; cert ]));
  let proposing =
    progs ~filename:"proposalindex.abas"
      (wrap
         {|
VALIDATOR Main PROPOSING CONTEXT Ctx
  DIM Want AS Integer = Ctx.Redeemer
  REQUIRE Ctx.ProposalIndex = Want
  ACCEPT
END VALIDATOR|})
  in
  let prop = uC 0 [ uI 7; cred; uC 6 [] ] in
  check_accept ~label:"proposalindex match" proposing
    (gov_ctx ~redeemer:(uI 5) ~scriptinfo:(uC 5 [ uI 5; prop ]));
  check_reject ~label:"proposalindex mismatch" proposing
    (gov_ctx ~redeemer:(uI 4) ~scriptinfo:(uC 5 [ uI 5; prop ]))

let test_governance_gates _ =
  let gate ~code body =
    ignore
      (expect_error ~code ~filename:"gate.abas"
         (wrap
            ("VALIDATOR M SPENDING CONTEXT Ctx\n" ^ body
           ^ "\n  ACCEPT\nEND VALIDATOR")))
  in
  gate ~code:"ABAS-E2313" "  DIM V AS Data = Ctx.Voter";
  gate ~code:"ABAS-E2313" "  DIM V AS Data = Ctx.RewardCred";
  gate ~code:"ABAS-E2313" "  REQUIRE Ctx.CertIndex = 0";
  gate ~code:"ABAS-E2313" "  REQUIRE Ctx.ProposalIndex = 0";
  gate ~code:"ABAS-E2308" "  REQUIRE COUNT_SET_BITS(1) = 0";
  gate ~code:"ABAS-E2308" "  REQUIRE BLS_G1_ADD(1, 2) = 0";
  gate ~code:"ABAS-E2316" "  REQUIRE EXP_MOD_INTEGER(1, 2) = 0";
  gate ~code:"ABAS-E2317" "  DIM D AS Data = Ctx.Redeemer\n  SELECT CASE TX_DATUM_BY_HASH(D, ByteString(\"00\"))\n    CASE Some(X)\n      REQUIRE TRUE\n    CASE None\n      REQUIRE TRUE\n  END SELECT"

(* ------------------------------------------------------------------ *)
(* BLS12-381.                                                            *)
(* ------------------------------------------------------------------ *)

let bls_src =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM P AS G1Element = BLS_G1_HASH_TO_GROUP(ByteString("aa"), ByteString("bb"))
  DIM Q AS G1Element = BLS_G1_HASH_TO_GROUP(ByteString("cc"), ByteString("bb"))
  DIM A AS G2Element = BLS_G2_HASH_TO_GROUP(ByteString("dd"), ByteString("ee"))
  DIM B AS G2Element = BLS_G2_HASH_TO_GROUP(ByteString("ff"), ByteString("ee"))
  REQUIRE P = P
  REQUIRE NOT (P = Q)
  REQUIRE BLS_G1_EQUAL(BLS_G1_ADD(P, Q), BLS_G1_ADD(Q, P))
  REQUIRE BLS_G1_EQUAL(BLS_G1_ADD(P, BLS_G1_NEG(P)), BLS_G1_SCALAR_MUL(0, P))
  REQUIRE BLS_G1_EQUAL(BLS_G1_UNCOMPRESS(BLS_G1_COMPRESS(P)), P)
  REQUIRE BYTE_LEN(BLS_G1_COMPRESS(P)) = 48
  REQUIRE BLS_G2_EQUAL(BLS_G2_ADD(A, B), BLS_G2_ADD(B, A))
  REQUIRE BLS_G2_EQUAL(BLS_G2_ADD(A, BLS_G2_NEG(A)), BLS_G2_SCALAR_MUL(0, A))
  REQUIRE BLS_G2_EQUAL(BLS_G2_UNCOMPRESS(BLS_G2_COMPRESS(A)), A)
  REQUIRE BYTE_LEN(BLS_G2_COMPRESS(A)) = 96
  REQUIRE BLS_FINAL_VERIFY(BLS_MILLER_LOOP(BLS_G1_ADD(P, Q), A), BLS_MUL_ML_RESULT(BLS_MILLER_LOOP(P, A), BLS_MILLER_LOOP(Q, A)))
  REQUIRE BLS_FINAL_VERIFY(BLS_MILLER_LOOP(BLS_G1_SCALAR_MUL(2, P), A), BLS_MILLER_LOOP(P, BLS_G2_SCALAR_MUL(2, A)))
  REQUIRE NOT (BLS_FINAL_VERIFY(BLS_MILLER_LOOP(P, A), BLS_MILLER_LOOP(Q, A)))
  ACCEPT
END VALIDATOR|}

let test_bls _ =
  let p = progs ~filename:"bls.abas" bls_src in
  check_accept ~label:"bls g1 g2 pairing" p (spend ())

let test_bls_reject _ =
  let src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Raw AS ByteString = Ctx.Redeemer
  DIM P AS G1Element = BLS_G1_UNCOMPRESS(Raw)
  REQUIRE BLS_G1_EQUAL(P, P)
  ACCEPT
END VALIDATOR|}
  in
  let p = progs ~filename:"blsrej.abas" src in
  (* The compressed G1 generator. *)
  let gen =
    Bytes.of_string
      "\x97\xf1\xd3\xa7\x31\x97\xd7\x94\x26\x95\x63\x8c\x4f\xa9\xac\x0f\xc3\x68\x8c\x4f\x97\x74\xb9\x05\xa1\x4e\x3a\x3f\x17\x1b\xac\x58\x6c\x55\xe8\x3f\xf9\x7a\x1a\xef\xfb\x3a\xf0\x0a\xdb\x22\xc6\xbb"
  in
  check_accept ~label:"bls uncompress generator" p (spend ~redeemer:(uB gen) ());
  check_builtin_fail ~needle:"Invalid compressed G1"
    ~label:"bls uncompress garbage" p (spend ~redeemer:(uB (b "short")) ())

let test_replicate_byte_traps _ =
  let mk body =
    wrap (Printf.sprintf {|
VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE %s
  ACCEPT
END VALIDATOR|} body)
  in
  List.iter
    (fun (label, body, needle) ->
      let p = progs ~filename:(label ^ ".abas") (mk body) in
      check_builtin_fail ~needle ~label p (spend ~redeemer:(uI 0) ()))
    [
      ( "replicate-neg-count",
        "REPLICATE_BYTE(-1, 0) = ByteString(\"\")",
        "Count out of range" );
      ( "replicate-byte-big",
        "REPLICATE_BYTE(2, 256) = ByteString(\"0000\")",
        "Byte value must be 0-255" );
      ( "replicate-byte-neg",
        "REPLICATE_BYTE(2, -1) = ByteString(\"0000\")",
        "Byte value must be 0-255" );
    ]

let suite =
  "adabasic_wave3d"
  >::: [
        "bits" >:: test_bits;
        "replicate-byte-traps" >:: test_replicate_byte_traps;
        "bits-overflow" >:: test_bits_overflow;
        "hash-modexp" >:: test_hash_modexp;
        "data" >:: test_data;
        "list-fold" >:: test_list_fold;
        "map-data" >:: test_map_data;
        "datum-by-hash" >:: test_datum_by_hash;
        "redeemer-of" >:: test_redeemer_of;
        "out-datum-hash" >:: test_out_datum_hash;
        "value-data" >:: test_value_data;
        "mintdata" >:: test_mintdata;
        "in-projections" >:: test_in_projections;
        "certs-proposals" >:: test_certs_proposals;
        "votes" >:: test_votes;
        "governance-accessors" >:: test_governance_accessors;
        "governance-gates" >:: test_governance_gates;
        "bls" >:: test_bls;
        "bls-reject" >:: test_bls_reject;
      ]

let () = run_test_tt_main suite
