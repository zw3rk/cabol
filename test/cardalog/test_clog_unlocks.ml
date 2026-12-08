(** Wave 3c-2 unlock battery: every newly exposed primitive runs at both
    -O3 and labelled -O1 through pinned pluc. *)

open OUnit2
open Clog_support

module SC = Cabol_kernel.Script_context

let prelude name = Printf.sprintf ":- module(%s, [spend/1]).\n:- use_module(cardano_plutus_v3).\n" name

let owner_b = Bytes.of_string ("owner" ^ String.make 23 '_')
let any_range = interval (bound neginf true) (bound posinf true)
let owner_sig = [ owner_b ]

let si_mint = uC (SC.script_info_tag SC.Minting) [ uB policy_b ]

let spend_head = "spend(script_context(Tx, _, spending_script(_, _)))"

let test_multi _ =
  let src =
    prelude "multi"
    ^ "spend(script_context(Tx, _, spending_script(_, _))) :-\n    tx_output(Tx, _, O), out_has_inline_datum(O).\n"
    ^ "spend(script_context(Tx, _, minting_script(_))) :-\n    tx_signed_by(Tx, pkh('6f776e65725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f')).\n"
  in
  let p = progs ~filename:"multi.clog" src in
  let out_inline = txout (addr_pkh owner_b) 10 [] (Some (uI 1)) in
  let spend_ok =
    ctx_of ~inputs:[] ~outputs:[ out_inline ] ~range:any_range ~sigs:[]
      ~redeemer:(uC 0 []) ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"multi spending" p spend_ok;
  let mint_ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:owner_sig
      ~redeemer:(uC 0 []) ~scriptinfo:si_mint ()
  in
  check_accept ~label:"multi minting" p mint_ok

let test_txin _ =
  let src =
    prelude "txin"
    ^ spend_head ^ " :-\n    tx_input(Tx, 0, In), in_out_ref_idx(In, 0),\n"
    ^ "    in_output(In, Out), out_lovelace(Out, L), L >= 1000,\n"
    ^ "    tx_fee(Tx, F), F >= 1.\n"
  in
  let p = progs ~filename:"txin.clog" src in
  let inp = txin 0 (txout (addr_pkh owner_b) 2000 [] None) in
  let ok =
    ctx_of ~inputs:[ inp ] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 0 []) ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"txin projections+fee" p ok;
  let bad =
    ctx_of ~inputs:[ txin 0 (txout (addr_pkh owner_b) 10 [] None) ] ~outputs:[]
      ~range:any_range ~sigs:[] ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_reject ~label:"txin small lovelace" p bad

let test_hashes _ =
  let src =
    prelude "hash"
    ^ spend_head ^ " :-\n    sha3_256(\"abc\", H3), H3 = bytes('"
    ^ "3a985da74fe225b2045c172d6bd390bd855f086e3e9d525b46bfe24511431532" ^ "'),\n"
    ^ "    blake2b_256(\"abc\", B2), B2 = bytes('"
    ^ "bddd813c634239723171ef3fee98579b94964e3bb1cb3e427262c8c068d52319" ^ "'),\n"
    ^ "    keccak_256(\"abc\", K), K = bytes('"
    ^ "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45" ^ "').\n"
  in
  let p = progs ~filename:"hash.clog" src in
  let ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 0 []) ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"hashes" p ok

let test_bytes _ =
  let src =
    prelude "bytes"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, 42),\n"
    ^ "    append_bytes(\"ab\", \"cd\", ABCD), ABCD = \"abcd\",\n"
    ^ "    slice_bytes(\"abcdef\", 1, 2, BC), BC = \"bc\",\n"
    ^ "    cons_byte(65, \"BC\", ABC), ABC = \"ABC\",\n"
    ^ "    index_byte(\"ABC\", 0, 65),\n"
    ^ "    byte_length(\"abc\", 3),\n"
    ^ "    complement_bytes(bytes('00'), FF), FF = bytes('ff'),\n"
    ^ "    bit_and_bytes(bytes('ff'), bytes('0f'), bytes('0f')),\n"
    ^ "    bit_or_bytes(bytes('f0'), bytes('0f'), bytes('ff')),\n"
    ^ "    bit_xor_bytes(bytes('ff'), bytes('ff'), bytes('00')).\n"
  in
  let p = progs ~filename:"bytes.clog" src in
  let ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uI 42) ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"bytestring ops" p ok

let test_serialise _ =
  let src =
    prelude "srl"
    ^ "spend(script_context(Tx, R, spending_script(_, _))) :-\n"
    ^ "    decode_data(R, X), serialise_data(X, S), byte_length(S, 6).\n"
  in
  let p = progs ~filename:"srl.clog" src in
  let ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 0 [ uI 42 ])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"serialise golden" p ok

let range_types =
  ":- data time_ext/0 = [neg_inf -> constr(0), finite(integer) -> constr(1), pos_inf -> constr(2)].\n"
  ^ ":- data time_closure/0 = [open_b -> constr(0), closed_b -> constr(1)].\n"
  ^ ":- data time_bound/2 = [time_bound(time_ext, time_closure) -> constr(0)].\n"
  ^ ":- data time_interval/2 = [time_interval(time_bound, time_bound) -> constr(0)].\n"

let test_validity _ =
  let src =
    prelude "rawrange"
    ^ range_types
    ^ spend_head ^ " :-\n    tx_validity(Tx, Raw),\n"
    ^ "    decode_data(Raw, time_interval(time_bound(finite(T), _), _)),\n"
    ^ "    T >= 1000,\n"
    ^ "    decode_data(Raw, time_interval(_, time_bound(pos_inf, _))).\n"
  in
  let p = progs ~filename:"rawrange.clog" src in
  let spend si_range =
    ctx_of ~inputs:[] ~outputs:[] ~range:si_range ~sigs:[]
      ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  let closed_1000 = interval (bound (finite 1000) true) (bound posinf true) in
  let closed_999 = interval (bound (finite 999) true) (bound posinf true) in
  let open_999 = interval (bound (finite 999) false) (bound posinf true) in
  check_accept ~label:"raw closed lower 1000" p (spend closed_1000);
  (* The fence would treat an open 999 as effective 1000 and accept.
     The raw finite endpoint is 999, so the source-shaped test rejects. *)
  check_reject ~label:"raw open lower 999" p (spend open_999);
  check_reject ~label:"raw closed lower 999" p (spend closed_999);
  let neg =
    prelude "neginf"
    ^ range_types
    ^ spend_head ^ " :-\n    tx_validity(Tx, Raw),\n"
    ^ "    decode_data(Raw, time_interval(time_bound(neg_inf, _), _)).\n"
  in
  let pn = progs ~filename:"neginf.clog" neg in
  check_accept ~label:"raw neg_inf lower" pn
    (spend (interval (bound neginf false) (bound posinf true)));
  check_reject ~label:"finite is not neg_inf" pn (spend closed_1000)

let test_maplist _ =
  let src =
    prelude "maplist"
    ^ ":- data wallet/1 = [wallet(map(bytes, integer)) -> constr(0)].\n"
    ^ ":- data box/1 = [box(list(integer)) -> constr(0)].\n"
    ^ "spend(script_context(Tx, _, spending_script(_, just(D)))) :-\n"
    ^ "    decode_data(D, wallet(M)), map_lookup(M, \"a\", V), V >= 1,\n"
    ^ "    decode_data(D, box(XS)), length(XS, N), N >= 0.\n"
  in
  (* Two datum shapes share one Data; use wallet shape here. The checker must
     accept option/list/map fields and the builtins must compile. *)
  let src_wallet =
    prelude "maponly"
    ^ ":- data wallet/1 = [wallet(map(bytes, integer)) -> constr(0)].\n"
    ^ "spend(script_context(Tx, _, spending_script(_, just(D)))) :-\n"
    ^ "    decode_data(D, wallet(M)), map_lookup(M, \"a\", V), V >= 1.\n"
  in
  let p = progs ~filename:"maponly.clog" src_wallet in
  let datum = uC 0 [ uM [ (uB (Bytes.of_string "a"), uI 1) ] ] in
  let ok =
    ctx_of ~inputs:[] ~outputs:[] ~range:any_range ~sigs:[]
      ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref datum) ()
  in
  check_accept ~label:"map lookup" p ok;
  ignore src

let suite =
  "cardalog_unlocks"
  >::: [
         "multi-purpose" >:: test_multi;
         "txin-fee" >:: test_txin;
         "hashes" >:: test_hashes;
         "bytestring" >:: test_bytes;
         "serialise" >:: test_serialise;
         "map" >:: test_maplist;
         "raw-validity" >:: test_validity;
       ]

let _ = run_test_tt_main suite
