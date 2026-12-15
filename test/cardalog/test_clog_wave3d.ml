(** Wave 3d-3 unlock battery: every Phase 3d-1 surface primitive runs at
    both -O3 and labelled -O1 through pinned pluc.

    Coverage: TxInfo datum/redeemer lookups, datum-hash and raw-Value
    views, cert/vote/proposal projections, governance ScriptInfo payloads,
    map keys/entries, Int<->Bytes and bitwise builtins, Ripemd_160,
    ExpModInteger, generic BuiltinData constructors/destructors with
    bounded structural folds, and the full BLS12-381 suite. *)

open OUnit2
open Clog_support

let hex_of_bytes b =
  let n = Bytes.length b in
  let buf = Buffer.create (2 * n) in
  for i = 0 to n - 1 do
    Buffer.add_string buf (Printf.sprintf "%02x" (Char.code (Bytes.get b i)))
  done;
  Buffer.contents buf

let prelude name = Printf.sprintf ":- module(%s, [spend/1]).\n:- use_module(cardano_plutus_v3).\n" name

let gov_prelude name =
  Printf.sprintf ":- module(%s, [gov/1]).\n:- use_module(cardano_plutus_v3).\n" name

let owner_b = Bytes.of_string ("owner" ^ String.make 23 '_')
let any_range = interval (bound neginf true) (bound posinf true)

let spend_head = "spend(script_context(Tx, _, spending_script(_, _)))"

let lock_data_decl = ":- data lock/1 = [lock(integer) -> constr(0)].\n"

let spend_ok ?(redeemer = uC 0 []) ?(datums = []) ?(redeemers = []) ?(mint = [])
    ~scriptinfo ~inputs ~outputs () =
  ctx_of ~inputs ~outputs ~range:any_range ~sigs:[] ~redeemer ~scriptinfo ~datums
    ~redeemers ~mint ()

(* ------------------------------------------------------------------ *)
(* TxInfo datum lookup + datum-hash view + datum-unread spending.       *)
(* ------------------------------------------------------------------ *)

let datum_hash_b = Bytes.make 32 'D'

let test_datum_lookup _ =
  let src =
    prelude "dlook"
    ^ lock_data_decl
    ^ spend_head ^ " :-\n    tx_output(Tx, _, O),\n    out_datum_hash(O, H),\n"
    ^ "    tx_datum_by_hash(Tx, H, just(D)),\n    decode_data(D, lock(N)),\n    N = 7.\n"
  in
  let p = progs ~filename:"dlook.clog" src in
  let datum = uC 0 [ uI 7 ] in
  let out = txout_hash (addr_pkh owner_b) 100 [] datum_hash_b in
  let ok =
    spend_ok ~datums:[ (uB datum_hash_b, datum) ] ~scriptinfo:(scriptinfo_spending spent_ref datum)
      ~inputs:[] ~outputs:[ out ] ()
  in
  check_accept ~label:"datum lookup hit" p ok;
  (* Miss: the hash is absent from the TxInfo datums map. *)
  let miss =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref datum) ~inputs:[]
      ~outputs:[ out ] ()
  in
  check_reject ~label:"datum lookup miss" p miss;
  (* An inline datum is not an OutputDatumHash: the projection fails closed. *)
  let inline = txout (addr_pkh owner_b) 100 [] (Some datum) in
  let inl =
    spend_ok ~datums:[ (uB datum_hash_b, datum) ]
      ~scriptinfo:(scriptinfo_spending spent_ref datum)
      ~inputs:[] ~outputs:[ inline ] ()
  in
  check_reject ~label:"inline datum has no datum hash" p inl;
  (* The None shape: the same hash with an empty datums map accepts. *)
  let src_none =
    prelude "dnone"
    ^ spend_head ^ " :-\n    tx_output(Tx, _, O),\n    out_datum_hash(O, H),\n"
    ^ "    tx_datum_by_hash(Tx, H, nothing).\n"
  in
  let pn = progs ~filename:"dnone.clog" src_none in
  check_accept ~label:"datum lookup none" pn miss;
  check_reject ~label:"datum lookup none on hit" pn ok

let test_datum_unread _ =
  (* CU-021/CU-029 shape: the spending clause ignores the Option<Data>
     datum entirely, so no EDatum constrains the script. *)
  let src =
    prelude "unread"
    ^ spend_head ^ " :-\n    tx_output(Tx, _, O),\n    out_lovelace(O, L),\n    L >= 100.\n"
  in
  let p = progs ~filename:"unread.clog" src in
  let datum = uC 0 [ uI 42 ] in
  let out = txout (addr_pkh owner_b) 200 [] (Some datum) in
  let ok =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref datum) ~inputs:[]
      ~outputs:[ out ] ()
  in
  check_accept ~label:"datum-unread spending" p ok

(* ------------------------------------------------------------------ *)
(* Redeemer lookup (delegated redeemers, withdraw-zero).                *)
(* ------------------------------------------------------------------ *)

let test_redeemer_lookup _ =
  let src =
    prelude "rlook"
    ^ lock_data_decl
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, P),\n"
    ^ "    tx_redeemer_lookup(Tx, P, just(Red)),\n"
    ^ "    decode_data(Red, lock(N)),\n    N = 9.\n"
  in
  let p = progs ~filename:"rlook.clog" src in
  let purpose = uC 7 [ uI 1 ] in
  let red = uC 0 [ uI 9 ] in
  let ok =
    spend_ok ~redeemer:purpose ~redeemers:[ (purpose, red) ]
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"redeemer lookup hit" p ok;
  let miss =
    spend_ok ~redeemer:purpose
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_reject ~label:"redeemer lookup miss" p miss;
  (* Withdraw-zero shape: a rewarding clause that requires no redeemer. *)
  let src_zero =
    gov_prelude "rzero"
    ^ "gov(script_context(Tx, R, rewarding_script(_))) :-\n"
    ^ "    decode_data(R, P),\n"
    ^ "    tx_redeemer_lookup(Tx, P, nothing).\n"
  in
  let pz = progs ~filename:"rzero.clog" src_zero in
  let zero_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 9 []) ~scriptinfo:(scriptinfo_rewarding (uB owner_b)) ()
  in
  check_accept ~label:"withdraw-zero no redeemer" pz zero_ok;
  let zero_bad =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 9 [])
      ~redeemers:[ (uC 9 [], uC 0 [ uI 1 ]) ]
      ~scriptinfo:(scriptinfo_rewarding (uB owner_b)) ()
  in
  check_reject ~label:"withdraw-zero with redeemer" pz zero_bad

(* A purpose key built from a user-declared Data constructor (a Spend
   purpose naming an input's out-ref) is encoded to Data before the lookup,
   so no list literal is needed to name a purpose. *)
let test_redeemer_lookup_built_key _ =
  let src =
    prelude "rkey"
    ^ ":- data spend_key/1 = [spend_key(data) -> constr(1)].\n"
    ^ lock_data_decl
    ^ spend_head ^ " :-\n    tx_input(Tx, _, In),\n    in_out_ref(In, Ref),\n"
    ^ "    tx_redeemer_lookup(Tx, spend_key(Ref), just(Red)),\n"
    ^ "    decode_data(Red, lock(N)),\n    N = 9.\n"
  in
  let p = progs ~filename:"rkey.clog" src in
  let input = txin 0 (txout (addr_pkh owner_b) 100 [] None) in
  let key = uC 1 [ spent_ref ] in
  let ok =
    spend_ok ~redeemers:[ (key, uC 0 [ uI 9 ]) ]
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[ input ] ~outputs:[] ()
  in
  check_accept ~label:"built spend key hit" p ok;
  let other =
    spend_ok ~redeemers:[ (uC 0 [ spent_ref ], uC 0 [ uI 9 ]) ]
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[ input ] ~outputs:[] ()
  in
  check_reject ~label:"built spend key under another purpose" p other

(* ------------------------------------------------------------------ *)
(* Certs, votes, proposals, mint data, governance payloads.            *)
(* ------------------------------------------------------------------ *)

let test_governance _ =
  let src =
    gov_prelude "gov"
    ^ "gov(script_context(Tx, _, voting_script(_))) :-\n"
    ^ "    voting_voter(Tx, W), b_data(\"aa\", Exp), W = Exp.\n"
    ^ "gov(script_context(Tx, _, certifying_script(I, _))) :-\n"
    ^ "    certifying_idx(Tx, J), J = I, J = 3,\n"
    ^ "    count_all(N, (tx_cert(Tx, N, _)), 2).\n"
    ^ "gov(script_context(Tx, _, proposing_script(I, _))) :-\n"
    ^ "    proposing_idx(Tx, J), J = I,\n"
    ^ "    count_all(N, (tx_proposal(Tx, N, _)), 1).\n"
    ^ "gov(script_context(Tx, _, rewarding_script(_))) :-\n"
    ^ "    rewarding_cred(Tx, Cred),\n"
    ^ "    count_all(N, (tx_vote(Tx, N, Vtr, Vs), b_data(\"aa\", Exp),\n"
    ^ "        Vtr = Exp, b_data(\"k\", K), map_lookup(Vs, K, Val),\n"
    ^ "        un_i_data(Val, 1)), 1).\n"
  in
  let p = progs ~filename:"gov.clog" src in
  let voter = uB (Bytes.of_string "aa") in
  let votes = [ (voter, uM [ (uB (Bytes.of_string "k"), uI 1) ]) ] in
  let certs = [ uC 0 []; uC 1 [ uI 1 ] ] in
  let props = [ uC 2 [ uI 5 ] ] in
  let voting_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~votes ~scriptinfo:(scriptinfo_voting voter) ()
  in
  check_accept ~label:"voting voter" p voting_ok;
  let voting_bad =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~votes ~scriptinfo:(scriptinfo_voting (uB (Bytes.of_string "bb"))) ()
  in
  check_reject ~label:"voting voter mismatch" p voting_bad;
  let cert_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~certs ~scriptinfo:(scriptinfo_certifying 3 (uC 0 [])) ()
  in
  check_accept ~label:"certifying idx + certs" p cert_ok;
  let cert_bad =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~certs:[ uC 0 [] ] ~scriptinfo:(scriptinfo_certifying 3 (uC 0 [])) ()
  in
  check_reject ~label:"certifying cert count" p cert_bad;
  let prop_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~proposals:props ~scriptinfo:(scriptinfo_proposing 0 (uC 2 [ uI 5 ])) ()
  in
  check_accept ~label:"proposing idx + proposals" p prop_ok;
  let reward_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~votes ~scriptinfo:(scriptinfo_rewarding (uB owner_b)) ()
  in
  check_accept ~label:"rewarding vote fold" p reward_ok;
  let reward_bad =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_rewarding (uB owner_b)) ()
  in
  check_reject ~label:"rewarding no votes" p reward_bad

(* Whole-list views: tx_certs/2 and tx_proposals/2 bind the raw TxInfo lists. *)
let test_cert_proposal_lists _ =
  let src =
    gov_prelude "govl"
    ^ "gov(script_context(Tx, _, certifying_script(_, _))) :-\n"
    ^ "    tx_certs(Tx, Cs), length(Cs, 2),\n"
    ^ "    list_elem(Cs, 1, C1), un_constr_tag(C1, 1).\n"
    ^ "gov(script_context(Tx, _, proposing_script(_, _))) :-\n"
    ^ "    tx_proposals(Tx, Ps), length(Ps, 1),\n"
    ^ "    list_elem(Ps, 0, P0), un_constr_tag(P0, 2).\n"
  in
  let p = progs ~filename:"govl.clog" src in
  let mk ?certs ?proposals si =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ?certs ?proposals ~scriptinfo:si ()
  in
  let cert_si = scriptinfo_certifying 0 (uC 0 []) in
  check_accept ~label:"tx_certs two certs, second tag 1" p
    (mk ~certs:[ uC 0 []; uC 1 [ uI 1 ] ] cert_si);
  check_reject ~label:"tx_certs wrong length" p (mk ~certs:[ uC 1 [] ] cert_si);
  check_reject ~label:"tx_certs wrong second tag" p
    (mk ~certs:[ uC 0 []; uC 0 [] ] cert_si);
  let prop_si = scriptinfo_proposing 0 (uC 2 [ uI 5 ]) in
  check_accept ~label:"tx_proposals one proposal tag 2" p
    (mk ~proposals:[ uC 2 [ uI 5 ] ] prop_si);
  check_reject ~label:"tx_proposals wrong tag" p
    (mk ~proposals:[ uC 1 [ uI 5 ] ] prop_si);
  check_reject ~label:"tx_proposals empty" p (mk prop_si)

(* ------------------------------------------------------------------ *)
(* Raw-Value views, map keys/entries, nested multi-asset folds.        *)
(* ------------------------------------------------------------------ *)

let test_value_maps _ =
  let pol_p = Bytes.make 28 'P' in
  let pol_q = Bytes.make 28 'Q' in
  let src =
    prelude "val"
    ^ spend_head ^ " :-\n    tx_output(Tx, _, O),\n    out_value_data(O, V),\n"
    ^ "    map_lookup(V, bytes('"
    ^ hex_of_bytes pol_p
    ^ "'), Inner),\n"
    ^ "    map_lookup(Inner, bytes('544b4e'), Q), Q >= 5,\n"
    ^ "    map_keys(V, Ks), length(Ks, 3),\n"
    ^ "    sum_all(Sub, (map_entry(V, _, _, M),\n"
    ^ "        sum_all(Q2, (map_entry(M, _, _, Q2)), Sub)), Total),\n"
    ^ "    Total = 1012.\n"
  in
  let p = progs ~filename:"val.clog" src in
  let out =
    txout (addr_pkh owner_b) 1000
      [ (pol_p, Bytes.of_string "TKN", 5); (pol_q, Bytes.of_string "AAA", 7) ]
      None
  in
  let ok =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
      ~outputs:[ out ] ()
  in
  check_accept ~label:"nested value fold" p ok;
  let short =
    txout (addr_pkh owner_b) 1000 [ (pol_p, Bytes.of_string "TKN", 4) ] None
  in
  let bad =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
      ~outputs:[ short ] ()
  in
  check_reject ~label:"nested value shortfall" p bad;
  (* Mint data: the same nested map over TxInfo field 4. *)
  let src_mint =
    prelude "mintd"
    ^ spend_head ^ " :-\n    tx_mint_data(Tx, M),\n"
    ^ "    map_lookup(M, bytes('"
    ^ hex_of_bytes pol_p
    ^ "'), Inner),\n"
    ^ "    map_lookup(Inner, bytes('544b4e'), Q), Q = 5,\n"
    ^ "    map_keys(M, Ks), length(Ks, 1).\n"
  in
  let pm = progs ~filename:"mintd.clog" src_mint in
  let mok =
    spend_ok ~mint:[ (pol_p, Bytes.of_string "TKN", 5) ]
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"mint data lookup" pm mok;
  check_reject ~label:"mint data absent" pm
    (spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
       ~outputs:[] ())

(* ------------------------------------------------------------------ *)
(* Int<->Bytes, bitwise, Ripemd_160, ExpModInteger.                     *)
(* ------------------------------------------------------------------ *)

let test_int_bytes _ =
  let src =
    prelude "ibytes"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, 258),\n"
    ^ "    integer_to_bytestring(true, 2, 258, B), B = bytes('0102'),\n"
    ^ "    bytestring_to_integer(true, bytes('0102'), 258),\n"
    ^ "    integer_to_bytestring(false, 2, 258, BL), BL = bytes('0201'),\n"
    ^ "    bytestring_to_integer(false, bytes('0201'), 258).\n"
  in
  let p = progs ~filename:"ibytes.clog" src in
  let ok =
    spend_ok ~redeemer:(uI 258)
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"int-bytes roundtrip" p ok;
  (* Over-wide values fail closed (the result is named so the builtin runs). *)
  let src_over =
    prelude "iover"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, 258),\n"
    ^ "    integer_to_bytestring(true, 1, 258, B), B = bytes('0102').\n"
  in
  let po = progs ~filename:"iover.clog" src_over in
  check_reject ~label:"int-bytes width overflow" po ok

let test_bitwise _ =
  let src =
    prelude "bits"
    ^ ":- data idxs/1 = [idxs(list(integer)) -> constr(0)].\n"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, idxs(Is)),\n"
    ^ "    shift_bytes(bytes('01'), 1, SH), SH = bytes('02'),\n"
    ^ "    rotate_bytes(bytes('80'), 1, RO), RO = bytes('01'),\n"
    ^ "    read_bit(bytes('08'), 3, true),\n"
    ^ "    read_bit(bytes('08'), 0, false),\n"
    ^ "    write_bits(bytes('00'), Is, true, W), W = bytes('09'),\n"
    ^ "    write_bits(bytes('09'), Is, false, Z), Z = bytes('00'),\n"
    ^ "    replicate_byte(28, 0, Z28), Z28 = bytes('00000000000000000000000000000000000000000000000000000000'),\n"
    ^ "    replicate_byte(4, 255, R4), R4 = bytes('ffffffff'),\n"
    ^ "    replicate_byte(3, 171, R3), R3 = bytes('ababab'),\n"
    ^ "    replicate_byte(0, 7, R0), R0 = bytes(''),\n"
    ^ "    count_set_bits(bytes('ff'), 8),\n"
    ^ "    find_first_set_bit(bytes('08'), 3),\n"
    ^ "    Neg is 0 - 1,\n"
    ^ "    find_first_set_bit(bytes('00'), Neg).\n"
  in
  let p = progs ~filename:"bits.clog" src in
  let ok =
    spend_ok ~redeemer:(uC 0 [ uL [ uI 3; uI 0 ] ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"bitwise ops" p ok;
  let bad_idx =
    spend_ok ~redeemer:(uC 0 [ uL [ uI 1 ] ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_reject ~label:"write bits wrong index" p bad_idx

let test_replicate_byte_traps _ =
  let ok =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
      ~outputs:[] ()
  in
  List.iter
    (fun (label, modname, body) ->
      let src =
        prelude modname ^ spend_head ^ " :-\n" ^ "    " ^ body ^ ".\n"
      in
      let p = progs ~filename:(label ^ ".clog") src in
      check_reject ~label p ok)
    [
      ( "repl-neg-count",
        "replnegcount",
        "Neg is 0 - 1, replicate_byte(Neg, 0, Z), Z = bytes('')" );
      ( "repl-byte-big",
        "replbytebig",
        "replicate_byte(2, 256, Z), Z = bytes('0000')" );
      ( "repl-byte-neg",
        "replbyteneg",
        "Neg is 0 - 1, replicate_byte(2, Neg, Z), Z = bytes('0000')" );
    ]

let test_ripemd_expmod _ =
  let src =
    prelude "rexp"
    ^ spend_head ^ " :-\n"
    ^ "    ripemd_160(\"abc\", H),\n"
    ^ "    H = bytes('8eb208f7e05d987a9b044a8e98c6b087f15a0bfc'),\n"
    ^ "    exp_mod_integer(2, 10, 1000, 24).\n"
  in
  let p = progs ~filename:"rexp.clog" src in
  let ok =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
      ~outputs:[] ()
  in
  check_accept ~label:"ripemd/expmod" p ok

(* ------------------------------------------------------------------ *)
(* Generic BuiltinData roundtrips + structural folds.                   *)
(* ------------------------------------------------------------------ *)

let test_builtin_data _ =
  let src =
    prelude "bdata"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, Whole),\n"
    ^ "    un_constr_tag(Whole, 5),\n"
    ^ "    un_constr_fields(Whole, Fs),\n"
    ^ "    length(Fs, 2),\n"
    ^ "    list_elem(Fs, 0, E0), un_i_data(E0, 1),\n"
    ^ "    list_elem(Fs, 1, E1), un_b_data(E1, \"ab\"),\n"
    ^ "    constr_data(6, Fs, Rebuilt),\n"
    ^ "    un_constr_tag(Rebuilt, 6),\n"
    ^ "    i_data(42, D42), un_i_data(D42, 42),\n"
    ^ "    b_data(\"ab\", DAB), un_b_data(DAB, \"ab\").\n"
  in
  let p = progs ~filename:"bdata.clog" src in
  let ok =
    spend_ok ~redeemer:(uC 5 [ uI 1; uB (Bytes.of_string "ab") ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"constr fields fold" p ok;
  let bad =
    spend_ok ~redeemer:(uC 6 [ uI 1; uB (Bytes.of_string "ab") ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_reject ~label:"constr tag mismatch" p bad;
  (* Bare Data lists: un_list_data + structural fold + list_data roundtrip. *)
  let src_list =
    prelude "blist"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, Whole),\n"
    ^ "    un_list_data(Whole, Es),\n"
    ^ "    length(Es, 2),\n"
    ^ "    list_elem(Es, 1, E1), un_i_data(E1, 2),\n"
    ^ "    sum_all(N, (list_elem(Es, _, E), un_i_data(E, N)), Total),\n"
    ^ "    Total = 3,\n"
    ^ "    list_data(Es, Back),\n"
    ^ "    serialise_data(Back, S1), serialise_data(Whole, S2), S1 = S2.\n"
  in
  let pl = progs ~filename:"blist.clog" src_list in
  let lok =
    spend_ok ~redeemer:(uL [ uI 1; uI 2 ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 []))
      ~inputs:[] ~outputs:[] ()
  in
  check_accept ~label:"list data fold" pl lok

let test_map_data_roundtrip _ =
  (* MapData roundtrips over opaque-typed maps (the tx_votes shape). *)
  let src =
    gov_prelude "mdata"
    ^ "gov(script_context(Tx, _, voting_script(_))) :-\n"
    ^ "    tx_votes(Tx, V),\n"
    ^ "    map_entries(V, Es), length(Es, 1),\n"
    ^ "    map_data(Es, Back),\n"
    ^ "    un_map_data(Back, Es2), length(Es2, 1),\n"
    ^ "    map_keys(V, Ks), length(Ks, 1).\n"
  in
  let p = progs ~filename:"mdata.clog" src in
  let voter = uB (Bytes.of_string "aa") in
  let votes = [ (voter, uM [ (uB (Bytes.of_string "k"), uI 1) ]) ] in
  let ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~votes ~scriptinfo:(scriptinfo_voting voter) ()
  in
  check_accept ~label:"map data roundtrip" p ok;
  let bad =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_voting voter) ()
  in
  check_reject ~label:"map data empty votes" p bad

(* ------------------------------------------------------------------ *)
(* BLS12-381.                                                           *)
(* ------------------------------------------------------------------ *)

let test_bls _ =
  let src =
    prelude "bls"
    ^ spend_head ^ " :-\n"
    ^ "    bls_g1_hash_to_group(\"dst\", \"a\", P),\n"
    ^ "    bls_g1_hash_to_group(\"dst\", \"b\", Q),\n"
    ^ "    bls_g1_compress(P, C), bls_g1_uncompress(C, P2),\n"
    ^ "    bls_g1_equal(P, P2),\n"
    ^ "    bls_g1_scalar_mul(2, P, P2x),\n"
    ^ "    bls_g1_neg(P, PN), bls_g1_add(P, PN, Inf),\n"
    ^ "    bls_g1_equal(Inf, Inf),\n"
    ^ "    bls_g1_add(P, Q, R),\n"
    ^ "    bls_g2_hash_to_group(\"dst\", \"a\", G),\n"
    ^ "    bls_g2_hash_to_group(\"dst\", \"b\", H),\n"
    ^ "    bls_g2_compress(G, GC), bls_g2_uncompress(GC, G2),\n"
    ^ "    bls_g2_equal(G, G2),\n"
    ^ "    bls_g2_scalar_mul(2, G, G2x),\n"
    ^ "    bls_g2_neg(G, GN), bls_g2_add(G, GN, Inf2),\n"
    ^ "    bls_g2_equal(Inf2, Inf2),\n"
    ^ "    bls_g2_add(G, H, S),\n"
    ^ "    bls_miller_loop(R, S, MLS),\n"
    ^ "    bls_miller_loop(P, G, ML1), bls_miller_loop(Q, G, ML2),\n"
    ^ "    bls_miller_loop(P, H, ML3), bls_miller_loop(Q, H, ML4),\n"
    ^ "    bls_mul_ml_result(ML1, ML2, A1), bls_mul_ml_result(ML3, ML4, A2),\n"
    ^ "    bls_mul_ml_result(A1, A2, A12),\n"
    ^ "    bls_final_verify(MLS, A12),\n"
    ^ "    P2x = P2x, G2x = G2x.\n"
  in
  let p = progs ~filename:"bls.clog" src in
  let ok =
    spend_ok ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ~inputs:[]
      ~outputs:[] ()
  in
  check_accept ~label:"bls12-381 pairing" p ok;
  (* Distinct points are unequal; garbage never uncompresses. *)
  let src_neg =
    prelude "blsneg"
    ^ spend_head ^ " :-\n"
    ^ "    bls_g1_hash_to_group(\"dst\", \"a\", P),\n"
    ^ "    bls_g1_hash_to_group(\"dst\", \"b\", Q),\n"
    ^ "    bls_g1_equal(P, Q).\n"
  in
  let pn = progs ~filename:"blsneg.clog" src_neg in
  check_reject ~label:"bls distinct unequal" pn ok;
  (* A pairing check over mismatched Miller results is false. *)
  let src_pairneg =
    prelude "blspairneg"
    ^ spend_head ^ " :-\n"
    ^ "    bls_g1_hash_to_group(\"dst\", \"a\", P),\n"
    ^ "    bls_g2_hash_to_group(\"dst\", \"a\", G),\n"
    ^ "    bls_g2_hash_to_group(\"dst\", \"b\", H),\n"
    ^ "    bls_miller_loop(P, G, ML1),\n"
    ^ "    bls_miller_loop(P, H, ML2),\n"
    ^ "    bls_final_verify(ML1, ML2).\n"
  in
  let pp = progs ~filename:"blspairneg.clog" src_pairneg in
  check_reject ~label:"bls pairing mismatch" pp ok

let suite =
  "cardalog_wave3d"
  >::: [
         "datum-lookup" >:: test_datum_lookup;
         "datum-unread" >:: test_datum_unread;
         "redeemer-lookup" >:: test_redeemer_lookup;
         "redeemer-lookup-built-key" >:: test_redeemer_lookup_built_key;
         "governance" >:: test_governance;
         "cert-proposal-lists" >:: test_cert_proposal_lists;
         "value-maps" >:: test_value_maps;
         "int-bytes" >:: test_int_bytes;
         "bitwise" >:: test_bitwise;
         "replicate-byte-traps" >:: test_replicate_byte_traps;
         "ripemd-expmod" >:: test_ripemd_expmod;
         "builtin-data" >:: test_builtin_data;
         "map-data-roundtrip" >:: test_map_data_roundtrip;
         "bls" >:: test_bls;
       ]

let _ = run_test_tt_main suite
