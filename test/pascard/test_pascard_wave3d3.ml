(** Wave 3d-3 — Phase 3d-1 [Cardano_ir] unlocks through authentic Wirthian
    Pascal.

    Every cell compiles a PasCard program at -O3 and (labelled) -O1 and runs
    value-level accepts/rejects under pinned pluc. Covers the new surface:

    - TxInfo maps: [Tx.DatumByHash] / [TxDatumByHash], [TxRedeemerOf],
      [Out.DatumHash] / [In.DatumHash], [Out.ValueData] / [In.ValueData],
      [Tx.Certs], [Tx.Proposals], [Tx.VoteMap], [Tx.MintData],
      [MapKeys] / [MapEntries] and [for] over them;
    - ScriptInfo accessors [Vote.Voter], [Rew.Credential], [Cert.Index],
      [Prop.Index];
    - Int<->Bytes, shifts/rotates, bit reads/writes, set-bit counts,
      [Ripemd160], [ExpModInteger];
    - generic [BuiltinData] constructors/destructors and bounded folds over
      Data lists and maps;
    - BLS12-381 G1/G2/pairing. *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

(** A builtin that fails closed ([integerToByteString] overflow, [expMod]
    without an inverse, [readBit] out of range ...) reports "Evaluation
    error" instead of the explicit error term; both are rejects, a type
    mismatch is never one. *)
let assert_builtin_reject ~label program data =
  let result = pluc_run_args ~label program [ data ] in
  let out = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected a fail-closed failure, output %s" label
       (String.escaped out))
    (result.Pluc.status <> Pluc.Exited 0
    && (includes out "Encountered error term"
       || includes out "Evaluation error"
       || includes out "Type mismatch: un")
    && (not (includes out "Type mismatch:")
       || includes out "Type mismatch: un"))

let cell_builtin_reject label src data =
  let p = progs ~filename:(label ^ ".pascard") src in
  assert_builtin_reject ~label:(label ^ " [O3]") p.plain data;
  assert_builtin_reject ~label:(label ^ " [O1]") p.dbg data

let cell label src ~accepts ~rejects =
  let p = progs ~filename:(label ^ ".pascard") src in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "%s accept#%d" label i) p c)
    accepts;
  List.iteri
    (fun i c ->
      check_reject ~label:(Printf.sprintf "%s reject#%d" label i) p c)
    rejects

let key28 c = Bytes.make 28 c

(** A full TxInfo with the datum (10) and redeemer (9) maps populated. *)
let txinfo3 ?(wdrl = []) ?(votes = []) ?(mint = U.Map []) ?(certs = [])
    ?(proposals = []) ?(datums = []) ?(redeemers = []) ~inputs ~outputs () =
  uC 0
    [
      uL inputs;
      uL [];
      uL outputs;
      uI 1;
      mint;
      uL certs;
      uM wdrl;
      anywhen;
      uL [];
      uM redeemers;
      uM datums;
      uB txid_b;
      uM votes;
      uL proposals;
      nothing;
      nothing;
    ]

let ctx3 ?wdrl ?votes ?mint ?certs ?proposals ?datums ?redeemers
    ?(inputs = [ spent_input ]) ?(outputs = []) ?(scriptinfo =
      scriptinfo_spending spent_ref (uI 0)) ~redeemer () =
  uC 0
    [
      txinfo3 ?wdrl ?votes ?mint ?certs ?proposals ?datums ?redeemers ~inputs
        ~outputs ();
      redeemer;
      scriptinfo;
    ]

let spend_prelude = "var\n  Spend : TSpendingScript;\n"

let mint_of entries =
  U.Map
    (List.map
       (fun (pol, toks) ->
         (uB pol, U.Map (List.map (fun (t, q) -> (uB t, uI q)) toks)))
       entries)

let assert_refused ~label src ~sub =
  let text = compile_error ~filename:(label ^ ".pascard") src in
  assert_bool
    (label ^ ": expected " ^ sub ^ " in: " ^ text)
    (includes text sub)

(** A spending program whose body is [body] (declarations in [vars]). *)
let spend_program ?(types = "") ?(vars = "") name body =
  header name ^ types ^ spend_prelude ^ vars
  ^ "begin\n  Spend := Ctx.ScriptInfo as TSpendingScript;\n" ^ body
  ^ "\n  accept\nend.\n"

let plain_ctx ?(redeemer = uI 0) () = ctx3 ~redeemer ()

(* ------------------------------------------------------------------ *)
(* Datum / redeemer lookup (TxInfo maps).                              *)
(* ------------------------------------------------------------------ *)

let datum_src =
  spend_program "DatumLookup" ~vars:"  H : Bytes;\n"
    {|  H := Ctx.Redeemer as Bytes;
  case Ctx.TxInfo.DatumByHash(H) of
    Some(D): require(UnIData(D) = 42);
    None: reject
  end;
  case TxDatumByHash(Ctx.TxInfo, H) of
    Some(D2): require(UnIData(D2) = 42);
    None: reject
  end;|}

let test_datum_lookup _ =
  let h = Bytes.make 32 'h' in
  let c ?(datum = uI 42) look =
    ctx3 ~datums:[ (uB h, datum) ] ~redeemer:(uB look) ()
  in
  cell "datumlookup" datum_src ~accepts:[ c h ]
    ~rejects:[ c (Bytes.make 32 'z'); c ~datum:(uI 7) h ]

let redeemer_src =
  header "RedeemerOf"
  ^ {|type
  TRewardPurpose = record [constr 2]
    Cred : Credential;
  end;
var
  Rew  : TRewardingScript;
  Cred : Credential;
  P    : TRewardPurpose;
begin
  Rew := Ctx.ScriptInfo as TRewardingScript;
  Cred := Rew.Credential as Credential;
  P := TRewardPurpose(Cred);
  case Ctx.TxInfo.RedeemerOf(P) of
    Some(R): require(UnIData(R) = 7);
    None: reject
  end;
  accept
end.
|}

let test_redeemer_of _ =
  let k = key28 'r' in
  let purpose c = uC 2 [ uC 0 [ uB c ] ] in
  let c ?(r = uI 7) ?(who = k) () =
    ctx3 ~redeemers:[ (purpose who, r) ] ~redeemer:(uI 0)
      ~scriptinfo:(uC 2 [ uC 0 [ uB k ] ]) ()
  in
  cell "redeemerof" redeemer_src ~accepts:[ c () ]
    ~rejects:
      [
        c ~who:(key28 'x') ();
        c ~r:(uI 8) ();
        ctx3 ~redeemer:(uI 0) ~scriptinfo:(uC 2 [ uC 0 [ uB k ] ]) ();
      ]

(* ------------------------------------------------------------------ *)
(* Out.DatumHash / In.DatumHash / ValueData.                           *)
(* ------------------------------------------------------------------ *)

let hash_out h lovelace assets =
  uC 0 [ addr_script script_h; value lovelace assets; uC 1 [ uB h ]; uC 1 [] ]

let datumhash_src =
  spend_program "DatumHash"
    ~vars:"  Out : TTxOut;\n  In : Data;\n  N : Integer;\n  Want : TxId;\n"
    {|  Want := Ctx.Redeemer as TxId;
  N := 0;
  for Out in Ctx.TxInfo.Outputs do
    if Out.DatumHash = Want then N := N + 1;
  require(N = 1);
  for In in Ctx.TxInfo.Inputs do
    begin
      require(In.DatumHash = Want);
      require(InDatumHash(In) = Want)
    end;|}

let test_datumhash _ =
  let h = Bytes.make 32 'd' in
  let h2 = Bytes.make 32 'e' in
  let c ?(inh = h) ?(outs = [ hash_out h 5 [] ]) () =
    ctx3 ~inputs:[ txin 0 (hash_out inh 5 []) ] ~outputs:outs
      ~redeemer:(uB h) ()
  in
  cell "datumhash" datumhash_src ~accepts:[ c () ]
    ~rejects:
      [
        c ~inh:h2 ();
        c ~outs:[ hash_out h2 5 [] ] ();
        (* an inline-datum or datum-less output has no hash: fails closed *)
        c ~outs:[ txout (addr_script script_h) 5 [] (Some (uI 1)) ] ();
        c ~outs:[ txout (addr_script script_h) 5 [] None ] ();
        c ~outs:[ hash_out h 5 []; hash_out h 6 [] ] ();
      ]

let valuedata_src =
  spend_program "ValueData"
    ~vars:"  Out : TTxOut;\n  Sum, Pols : Integer;\n  E, F : Entry;\n"
    {|  Sum := 0;
  Pols := 0;
  for Out in Ctx.TxInfo.Outputs do
    for E in MapEntries(Out.ValueData) do
      begin
        Pols := Pols + 1;
        for F in MapEntries(E.Value) do
          Sum := Sum + F.Value
      end;
  require(Pols = 4);
  require(Sum = 16);|}

let test_valuedata _ =
  let c outs = ctx3 ~outputs:outs ~redeemer:(uI 0) () in
  (* Exercise four actual entries and the same total of 16. *)
  let o1 = txout (addr_pkh seller_b) 9 [ (policy_b, token_b, 4) ] None in
  let o2 = txout (addr_pkh seller_b) 1 [ (policy_b, token_b, 2) ] None in
  cell "valuedata" valuedata_src
    ~accepts:[ c [ o1; o2 ] ]
    ~rejects:
      [
        c [ o1 ];
        c [ txout (addr_pkh seller_b) 10 [ (policy_b, token_b, 5) ] None; o2 ];
      ]

(* ------------------------------------------------------------------ *)
(* Governance views: Certs / Proposals / VoteMap / MintData.           *)
(* ------------------------------------------------------------------ *)

let gov_src =
  spend_program "GovViews"
    ~vars:"  C : Data;\n  N, Q : Integer;\n  E, F : Entry;\n"
    {|  require(Length(Ctx.TxInfo.Certs) = 2);
  require(Length(Ctx.TxInfo.Proposals) = 1);
  N := 0;
  for C in Ctx.TxInfo.Certs do N := N + 1;
  require(N = 2);
  require(Length(MapKeys(Ctx.TxInfo.VoteMap)) = 2);
  case Lookup(Ctx.TxInfo.VoteMap, Ctx.Redeemer as Data) of
    Some(V): require(UnIData(V) = 9);
    None: reject
  end;
  Q := 0;
  for E in MapEntries(Ctx.TxInfo.MintData) do
    for F in MapEntries(E.Value) do
      Q := Q + F.Value;
  require(Q = 5);|}

let test_gov _ =
  let voter = uC 1 [ uC 0 [ uB (key28 'v') ] ] in
  let other = uC 0 [ uC 0 [ uB (key28 'w') ] ] in
  let c ?(certs = [ uC 0 []; uC 1 [] ]) ?(proposals = [ uC 0 [] ])
      ?(votes = [ (voter, uI 9); (other, uI 0) ])
      ?(mint = mint_of [ (policy_b, [ (token_b, 5) ]) ]) () =
    ctx3 ~certs ~proposals ~votes ~mint ~redeemer:voter ()
  in
  cell "gov" gov_src ~accepts:[ c () ]
    ~rejects:
      [
        c ~certs:[ uC 0 [] ] ();
        c ~proposals:[] ();
        c ~votes:[ (voter, uI 9) ] ();
        c ~votes:[ (voter, uI 8); (other, uI 0) ] ();
        c ~votes:[ (other, uI 9); (uC 0 [ uC 0 [ uB (key28 'x') ] ], uI 0) ] ();
        c ~mint:(mint_of [ (policy_b, [ (token_b, 4) ]) ]) ();
      ]

(* ------------------------------------------------------------------ *)
(* ScriptInfo accessors per purpose.                                    *)
(* ------------------------------------------------------------------ *)

let purpose_src name vars cast body =
  header name ^ "var\n" ^ vars ^ "begin\n" ^ cast ^ body ^ "\n  accept\nend.\n"

let voter_src =
  purpose_src "VoterArg" "  V : TVotingScript;\n"
    "  V := Ctx.ScriptInfo as TVotingScript;\n"
    "  require(V.Voter = Ctx.Redeemer);"

let rewarding_src =
  purpose_src "RewCred" "  R : TRewardingScript;\n"
    "  R := Ctx.ScriptInfo as TRewardingScript;\n"
    "  require(R.Credential = Ctx.Redeemer);"

let cert_index_src =
  purpose_src "CertIdx" "  C : TCertifyingScript;\n"
    "  C := Ctx.ScriptInfo as TCertifyingScript;\n"
    "  require(C.Index = 3);"

let prop_index_src =
  purpose_src "PropIdx" "  P : TProposingScript;\n"
    "  P := Ctx.ScriptInfo as TProposingScript;\n"
    "  require(P.Index = 4);"

let test_scriptinfo_args _ =
  let voter = uC 1 [ uC 0 [ uB (key28 'v') ] ] in
  let cred = uC 0 [ uB (key28 'c') ] in
  let ctx si r = ctx3 ~inputs:[] ~redeemer:r ~scriptinfo:si () in
  cell "voterarg" voter_src
    ~accepts:[ ctx (uC 4 [ voter ]) voter ]
    ~rejects:
      [
        ctx (uC 4 [ voter ]) (uC 1 [ uC 0 [ uB (key28 'q') ] ]);
        (* wrong purpose payload fails closed *)
        ctx (uC 2 [ cred ]) voter;
      ];
  cell "rewcred" rewarding_src
    ~accepts:[ ctx (uC 2 [ cred ]) cred ]
    ~rejects:
      [
        ctx (uC 2 [ cred ]) (uC 0 [ uB (key28 'd') ]);
        ctx (uC 4 [ voter ]) cred;
      ];
  cell "certidx" cert_index_src
    ~accepts:[ ctx (uC 3 [ uI 3; uC 0 [] ]) (uI 0) ]
    ~rejects:
      [
        ctx (uC 3 [ uI 2; uC 0 [] ]) (uI 0);
        ctx (uC 5 [ uI 3; uC 0 [] ]) (uI 0);
      ];
  cell "propidx" prop_index_src
    ~accepts:[ ctx (uC 5 [ uI 4; uC 0 [] ]) (uI 0) ]
    ~rejects:
      [
        ctx (uC 5 [ uI 5; uC 0 [] ]) (uI 0);
        ctx (uC 3 [ uI 4; uC 0 [] ]) (uI 0);
      ]

(* ------------------------------------------------------------------ *)
(* Int<->Bytes, bitwise, Ripemd_160, ExpModInteger.                     *)
(* ------------------------------------------------------------------ *)

let bits_src =
  spend_program "Bits"
    ~types:"type\n  TBits = record [constr 0]\n    Idx : list of Integer;\n  end;\n"
    ~vars:"  B : TBits;\n"
    {|  B := Ctx.Redeemer as TBits;
  require(IntegerToByteString(True, 2, 258) = Hex('0102'));
  require(IntegerToByteString(False, 2, 258) = Hex('0201'));
  require(ByteStringToInteger(True, Hex('0102')) = 258);
  require(ByteStringToInteger(False, Hex('0102')) = 513);
  require(ShiftBytes(Hex('01'), 3) = Hex('08'));
  require(ShiftBytes(Hex('80'), -3) = Hex('10'));
  require(RotateBytes(Hex('81'), 1) = Hex('03'));
  require(ReadBit(Hex('0102'), 1));
  require(ReadBit(Hex('0102'), 0) = false);
  require(WriteBits(Hex('00'), B.Idx, True) = Hex('05'));
  require(WriteBits(Hex('ff'), B.Idx, False) = Hex('fa'));
  require(ReplicateByte(28, 0) = Hex('00000000000000000000000000000000000000000000000000000000'));
  require(Length(ReplicateByte(28, 0)) = 28);
  require(ReplicateByte(4, 255) = Hex('ffffffff'));
  require(ReplicateByte(3, 171) = Hex('ababab'));
  require(Length(ReplicateByte(0, 7)) = 0);
  require(CountSetBits(Hex('ff01')) = 9);
  require(FindFirstSetBit(Hex('0100')) = 8);
  require(FindFirstSetBit(Hex('00')) = -1);
  require(Ripemd160('abc') = Hex('8eb208f7e05d987a9b044a8e98c6b087f15a0bfc'));
  require(Ripemd_160('') = Hex('9c1185a5c5e9fc54612808977ee8f548b2258d31'));
  require(ExpModInteger(3, 4, 5) = 1);
  require(ExpModInteger(3, -1, 7) = 5);
  require(ExpModInteger(2, 10, 1000) = 24);|}

let test_bits _ =
  let c idx = ctx3 ~redeemer:(uC 0 [ uL (List.map uI idx) ]) () in
  cell "bits" bits_src ~accepts:[ c [ 0; 2 ]; c [ 2; 0; 2 ] ]
    ~rejects:[ c [ 1; 2 ]; c [ 0 ] ]

let bits_fail name body =
  spend_program name body

let test_bits_fail_closed _ =
  List.iter
    (fun (label, body) ->
      cell_builtin_reject label (bits_fail label body) (plain_ctx ()))
    [
      ("i2bs_overflow", "  require(IntegerToByteString(True, 1, 300) = Hex('00'));");
      ("i2bs_negative", "  require(IntegerToByteString(True, 4, -1) = Hex('00'));");
      ("expmod_zero_modulus", "  require(ExpModInteger(2, 3, 0) = 0);");
      ("expmod_no_inverse", "  require(ExpModInteger(2, -1, 4) = 0);");
      ("readbit_range", "  require(ReadBit(Hex('01'), 8));");
      ("replicate_negative_count", "  require(Length(ReplicateByte(-1, 0)) = 0);");
      ("replicate_byte_too_big", "  require(ReplicateByte(2, 256) = Hex('0000'));");
      ("replicate_byte_negative", "  require(ReplicateByte(2, -1) = Hex('0000'));");
    ]

(* ------------------------------------------------------------------ *)
(* Generic BuiltinData and bounded folds over Data lists / maps.        *)
(* ------------------------------------------------------------------ *)

let data_src =
  spend_program "BuiltinData"
    ~types:
      "type\n  TArg = record [constr 0]\n    D : Data;\n    M : Data;\n  end;\n"
    ~vars:
      "  A : TArg;\n  Fs : list of Data;\n  X : Data;\n  P : Entry;\n  Sum, Cnt : Integer;\n"
    {|  A := Ctx.Redeemer as TArg;
  require(UnConstrTag(A.D) = 3);
  Fs := UnConstrFields(A.D);
  require(Length(Fs) = 3);
  Sum := 0;
  for X in Fs do Sum := Sum + UnIData(X);
  require(Sum = 6);
  require(ConstrData(3, Fs) = A.D);
  require(UnIData(IData(5)) = 5);
  require(UnBData(BData('ab')) = 'ab');
  require(Length(UnListData(ListData(Fs))) = 3);
  require(MapData(UnMapData(A.M)) = A.M);
  Cnt := 0;
  for P in UnMapData(A.M) do Cnt := Cnt + UnIData(P.Value);
  require(Cnt = 30);
  Sum := 0;
  for X in UnListData(ListData(Fs)) do Sum := Sum + 1;
  require(Sum = 3);|}

let test_data _ =
  let m = uM [ (uI 1, uI 10); (uB (Bytes.of_string "k"), uI 20) ] in
  let c ?(d = uC 3 [ uI 1; uI 2; uI 3 ]) ?(m = m) () =
    ctx3 ~redeemer:(uC 0 [ d; m ]) ()
  in
  cell "data" data_src ~accepts:[ c () ]
    ~rejects:
      [
        c ~d:(uC 4 [ uI 1; uI 2; uI 3 ]) ();
        c ~d:(uC 3 [ uI 1; uI 2; uI 4 ]) ();
        c ~d:(uC 3 [ uI 1; uI 2 ]) ();
        c ~m:(uM [ (uI 1, uI 10); (uI 2, uI 21) ]) ();
      ];
  (* Wrong-shaped Data fails the un*Data builtins closed (pluc reports the
     builtin's own type error, which is a data-dependent failure here). *)
  let p = progs ~filename:"data-shape.pascard" data_src in
  List.iteri
    (fun i x ->
      assert_builtin_reject ~label:(Printf.sprintf "data shape#%d [O3]" i)
        p.plain x;
      assert_builtin_reject ~label:(Printf.sprintf "data shape#%d [O1]" i)
        p.dbg x)
    [
      c ~d:(uC 3 [ uI 1; uI 2; uB (Bytes.of_string "x") ]) ();
      c ~m:(uI 0) ();
    ]

(* ------------------------------------------------------------------ *)
(* BLS12-381.                                                          *)
(* ------------------------------------------------------------------ *)

let bls_src =
  spend_program "Bls"
    ~vars:
      "  G, H, S : BlsG1;\n  Q, T : BlsG2;\n  L, R : BlsMlResult;\n"
    {|  G := BlsG1HashToGroup(Hex('01'), 'dst-one');
  H := BlsG1HashToGroup(Hex('02'), 'dst-one');
  Q := BlsG2HashToGroup(Hex('03'), 'dst-two');
  T := BlsG2HashToGroup(Hex('04'), 'dst-two');
  require(Length(BlsG1Compress(G)) = 48);
  require(Length(BlsG2Compress(Q)) = 96);
  require(BlsG1Equal(G, BlsG1Uncompress(BlsG1Compress(G))));
  require(BlsG2Equal(Q, BlsG2Uncompress(BlsG2Compress(Q))));
  require(BlsG1Equal(BlsG1Add(G, H), BlsG1Add(H, G)));
  require(BlsG2Equal(BlsG2Add(Q, T), BlsG2Add(T, Q)));
  require(BlsG1Equal(BlsG1ScalarMul(2, G), BlsG1ScalarMul(2, G)));
  require(not BlsG1Equal(G, H));
  S := BlsG1Add(G, BlsG1Neg(G));
  require(BlsG1Equal(S, BlsG1Uncompress(Append(Hex('c0'), Slice(0, 47, Hex('0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'))))));
  require(BlsG2Equal(BlsG2Add(Q, BlsG2Neg(Q)),
    BlsG2Uncompress(Append(Hex('c0'), Slice(0, 95, Hex('00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'))))));
  L := BlsMillerLoop(BlsG1ScalarMul(2, G), Q);
  R := BlsMillerLoop(G, BlsG2ScalarMul(2, Q));
  require(BlsFinalVerify(L, R));
  require(BlsFinalVerify(BlsMillerLoop(BlsG1Add(G, H), Q),
    BlsMulMlResult(BlsMillerLoop(G, Q), BlsMillerLoop(H, Q))));
  require(not BlsFinalVerify(BlsMillerLoop(G, Q), BlsMillerLoop(H, Q)));|}

let test_bls _ = cell "bls" bls_src ~accepts:[ plain_ctx () ] ~rejects:[]

let test_bls_fail_closed _ =
  List.iter
    (fun (label, body) ->
      cell_builtin_reject label
        (spend_program label ~vars:"  G : BlsG1;\n" body)
        (plain_ctx ()))
    [
      ( "bls_bad_uncompress",
        "  G := BlsG1Uncompress(Hex('00'));\n  require(BlsG1Equal(G, G));" );
      ( "bls_pairing_mismatch",
        "  G := BlsG1HashToGroup(Hex('01'), 'd');\n\
        \  require(BlsFinalVerify(BlsMillerLoop(G, BlsG2HashToGroup(Hex('01'), 'd')), \
         BlsMillerLoop(BlsG1ScalarMul(2, G), BlsG2HashToGroup(Hex('01'), 'd'))));" );
    ]

(* ------------------------------------------------------------------ *)
(* Located refusals.                                                    *)
(* ------------------------------------------------------------------ *)

let test_neg _ =
  assert_refused ~label:"neg-mapkeys"
    (spend_program "NegMapKeys" "  require(Length(MapKeys(Ctx.Redeemer as Data)) = 0);")
    ~sub:"MapKeys needs";
  assert_refused ~label:"neg-bls-serialise"
    (spend_program "NegBlsSer" ~vars:"  G : BlsG1;\n"
       "  G := BlsG1HashToGroup(Hex('01'), 'd');\n  require(Length(Serialise(G)) = 0);")
    ~sub:"Serialise needs";
  assert_refused ~label:"neg-bls-redeemer"
    (spend_program "NegBlsRed" ~vars:"  G : BlsG1;\n"
       "  G := Ctx.Redeemer as BlsG1;")
    ~sub:"BLS";
  assert_refused ~label:"neg-shift-type"
    (spend_program "NegShift" "  require(ShiftBytes(1, 2) = Hex('00'));")
    ~sub:"expected bytes";
  assert_refused ~label:"neg-unconstr-arity"
    (spend_program "NegUnconstr" "  require(UnConstrTag() = 0);")
    ~sub:"takes 1 argument";
  assert_refused ~label:"neg-method-arity"
    (spend_program "NegMethod" "  require(Ctx.TxInfo.DatumByHash() = 0);")
    ~sub:"takes 2 argument"

let suite =
  "pascard_wave3d3"
  >::: [
         "datum-lookup" >:: test_datum_lookup;
         "redeemer-of" >:: test_redeemer_of;
         "datumhash" >:: test_datumhash;
         "valuedata" >:: test_valuedata;
         "gov" >:: test_gov;
         "scriptinfo-args" >:: test_scriptinfo_args;
         "bits" >:: test_bits;
         "bits-fail-closed" >:: test_bits_fail_closed;
         "data" >:: test_data;
         "bls" >:: test_bls;
         "bls-fail-closed" >:: test_bls_fail_closed;
         "neg" >:: test_neg;
       ]

let () = run_test_tt_main suite
