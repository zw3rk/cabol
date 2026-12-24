(** Wave 3f Stage A — bounded ranges, positional reads, value queries.

    Every cell compiles a PasCard program at -O3 and (labelled) -O1 and
    runs value-level accepts/rejects under pinned pluc. Covers the new
    Wirthian surface wired for the Stage A corpus sweep:

    - [for i := lo to hi do body]: bounded INCLUSIVE index loops
      (Wirthian Pascal [lo .. hi]) over [EForRange]
      (triangular sums, byte walks, multi-accumulator joins, empty
      ranges, read-only index, integer-bound checks);
    - [ListAt(coll, i)]: positional reads over ledger collections and
      user lists through [EFindUnique] (fail closed when out of range);
    - [ValueQtyOf]/[ValueLovelaceOf]: quantities in arbitrary [Value]
      maps through [EValueQty]/[EValueLovelace] (conservation and
      diff checks, missing entry = 0). *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

let spend_prelude = "var\n  Spend : TSpendingScript;\n"

let spend_program ?(types = "") ?(vars = "") name body =
  header name ^ types ^ spend_prelude ^ vars
  ^ "begin\n  Spend := Ctx.ScriptInfo as TSpendingScript;\n" ^ body
  ^ "\n  accept\nend.\n"

let ctx ?(inputs = [ spent_input ]) ?(outputs = []) ?(mint = U.Map [])
    ~redeemer () =
  ctx_of ~inputs ~outputs ~mint ~range:anywhen ~sigs:[] ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()

let cell label src ~accepts ~rejects =
  let p = progs ~filename:(label ^ ".pascard") src in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "%s accept#%d" label i) p c)
    accepts;
  List.iteri
    (fun i c ->
      check_reject ~label:(Printf.sprintf "%s reject#%d" label i) p c)
    rejects

let assert_refused ~label src ~sub =
  let text = compile_error ~filename:(label ^ ".pascard") src in
  assert_bool
    (label ^ ": expected " ^ sub ^ " in: " ^ text)
    (includes text sub)

let key28 c = Bytes.make 28 c

(* ------------------------------------------------------------------ *)
(* Bounded index loops.                                                *)
(* ------------------------------------------------------------------ *)

let range_sum_src =
  spend_program "RangeSum" ~vars:"  I, Total : Integer;\n"
    {|  Total := 0;
  for I := 0 to 4 do
    Total := Total + I;
  require(Total = 10);|}

let test_range_sum _ =
  cell "rangesum" range_sum_src ~accepts:[ ctx ~redeemer:(uI 0) () ] ~rejects:[]

let range_empty_src =
  spend_program "RangeEmpty" ~vars:"  I, Total : Integer;\n"
    {|  Total := 0;
  for I := 5 to 4 do
    Total := Total + 1;
  require(Total = 0);|}

let test_range_empty _ =
  cell "rangeempty" range_empty_src ~accepts:[ ctx ~redeemer:(uI 0) () ]
    ~rejects:[]

let range_multi_src =
  spend_program "RangeMulti" ~vars:"  I, A, B : Integer;\n"
    {|  A := 0;
  B := 0;
  for I := 0 to 2 do
  begin
    A := A + I;
    B := B + 1
  end;
  require(A = 3);
  require(B = 3);|}

let test_range_multi _ =
  cell "rangemulti" range_multi_src ~accepts:[ ctx ~redeemer:(uI 0) () ]
    ~rejects:[]

let range_bytes_src =
  spend_program "RangeBytes" ~vars:"  I, Total : Integer;\n  H : Bytes;\n"
    {|  H := Ctx.Redeemer as Bytes;
  Total := 0;
  for I := 0 to Length(H) - 1 do
    Total := Total + ByteAt(H, I);
  require(Total = 294);|}

let test_range_bytes _ =
  cell "rangebytes" range_bytes_src
    ~accepts:[ ctx ~redeemer:(uB (Bytes.of_string "abc")) () ]
    ~rejects:[ ctx ~redeemer:(uB (Bytes.of_string "abd")) () ]

let test_range_negative _ =
  assert_refused ~label:"rangeassign"
    (spend_program "RangeAssign" ~vars:"  I : Integer;\n"
       {|  for I := 0 to 2 do
    I := I + 1;|})
    ~sub:"cannot be assigned inside the loop";
  assert_refused ~label:"rangebound"
    (spend_program "RangeBound" ~vars:"  I : Integer;\n  H : Bytes;\n"
       {|  H := Ctx.Redeemer as Bytes;
  for I := 0 to H do
    require(true);|})
    ~sub:"must be Integer";
  assert_refused ~label:"rangevar"
    (spend_program "RangeVar" {|
  for Q := 0 to 2 do
    require(true);|})
    ~sub:"unknown variable"

(* ------------------------------------------------------------------ *)
(* Positional reads.                                                   *)
(* ------------------------------------------------------------------ *)

let listat_src =
  spend_program "ListAtOut" ~vars:"  O : TTxOut;\n  K : Integer;\n"
    {|  K := Ctx.Redeemer as Integer;
  O := ListAt(Ctx.TxInfo.Outputs, K);
  require(O.Lovelace = 200);|}

let test_listat _ =
  let o v = txout (addr_pkh (key28 's')) v [] None in
  let c k = ctx ~outputs:[ o 100; o 200; o 300 ] ~redeemer:(uI k) () in
  cell "listat" listat_src ~accepts:[ c 1 ]
    ~rejects:[ c 0; c 2; c 5 ]

let listat_in_src =
  spend_program "ListAtIn" ~vars:"  N : Data;\n"
    {|  N := ListAt(Ctx.TxInfo.Inputs, 0);
  require(N.OutRefIdx = 3);|}

let test_listat_in _ =
  let inp i = txin i (txout (addr_pkh (key28 's')) 10 [] None) in
  cell "listatin" listat_in_src
    ~accepts:[ ctx ~inputs:[ inp 3 ] ~redeemer:(uI 0) () ]
    ~rejects:[ ctx ~inputs:[ inp 4 ] ~redeemer:(uI 0) () ]

let listat_sig_src =
  spend_program "ListAtSig" ~vars:"  S : Bytes;\n"
    {|  S := Ctx.Redeemer as Bytes;
  require(ListAt(Ctx.TxInfo.Signatories, 1) = S);|}

let test_listat_sig _ =
  let s0 = key28 'a' and s1 = key28 'b' in
  let c sigs s =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:anywhen ~sigs
      ~redeemer:(uB s)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  cell "listatsig" listat_sig_src
    ~accepts:[ c [ s0; s1 ] s1 ]
    ~rejects:[ c [ s0; s1 ] s0; c [ s0 ] s1 ]

let listat_data_src =
  spend_program "ListAtData" ~vars:"  D, X : Data;\n"
    {|  D := Ctx.Redeemer as Data;
  X := ListAt(UnConstrFields(D), 1);
  require(UnIData(X) = 7);|}

let test_listat_data _ =
  let c fs = ctx ~redeemer:(uC 5 fs) () in
  cell "listatdata" listat_data_src
    ~accepts:[ c [ uI 1; uI 7; uI 9 ] ]
    ~rejects:[ c [ uI 1; uI 8; uI 9 ]; c [ uI 1 ] ]

let mint_of entries =
  U.Map
    (List.map
       (fun (pol, toks) ->
         (uB pol, U.Map (List.map (fun (t, q) -> (uB t, uI q)) toks)))
       entries)

(* ------------------------------------------------------------------ *)
(* Value queries.                                                      *)
(* ------------------------------------------------------------------ *)

let hex_of b =
  String.concat "" (List.map (fun c -> Printf.sprintf "%02x" (Char.code c)) (List.of_seq (Bytes.to_seq b)))

let test_value_queries _ =
  let pol = Bytes.make 28 'P' in
  let tok = Bytes.make 28 'P' in
  let o =
    txout (addr_pkh (key28 's')) 150 [ (pol, tok, 2) ] None
  in
  let ok =
    spend_program "ValueQtyOk" ~vars:"  O : TTxOut;\n"
      (Printf.sprintf
         {|  O := ListAt(Ctx.TxInfo.Outputs, 0);
  require(ValueLovelaceOf(O.ValueData) = 150);
  require(ValueQtyOf(O.ValueData, Hex('%s'), Hex('%s')) = 2);
  require(ValueQtyOf(O.ValueData, Hex('%s'), Hex('%s')) = 0);|}
         (hex_of pol)
         (hex_of tok)
         (hex_of (key28 'z'))
         (hex_of tok))
  in
  let p = progs ~filename:"valueqty.pascard" ok in
  check_accept ~label:"valueqty accept" p
    (ctx ~outputs:[ o ] ~redeemer:(uI 0) ());
  check_reject ~label:"valueqty reject-lovelace" p
    (ctx
       ~outputs:[ txout (addr_pkh (key28 's')) 140 [ (pol, tok, 2) ] None ]
       ~redeemer:(uI 0) ());
  check_reject ~label:"valueqty reject-qty" p
    (ctx
       ~outputs:[ txout (addr_pkh (key28 's')) 150 [ (pol, tok, 3) ] None ]
       ~redeemer:(uI 0) ())

let conserve_src =
  spend_program "Conserve" ~vars:"  O : TTxOut;\n"
    (Printf.sprintf
       {|  O := ListAt(Ctx.TxInfo.Outputs, 0);
  require(ValueQtyOf(Ctx.TxInfo.MintData, Hex('%s'), Hex('%s'))
    = ValueQtyOf(O.ValueData, Hex('%s'), Hex('%s')));|}
       (hex_of policy_b)
       (hex_of token_b)
       (hex_of policy_b)
       (hex_of token_b))

let test_conserve _ =
  let o q =
    txout (addr_pkh (key28 's')) 10 [ (policy_b, token_b, q) ] None
  in
  let m q = mint_of [ (policy_b, [ (token_b, q) ]) ] in
  cell "conserve" conserve_src
    ~accepts:[ ctx ~outputs:[ o 5 ] ~mint:(m 5) ~redeemer:(uI 0) () ]
    ~rejects:[ ctx ~outputs:[ o 4 ] ~mint:(m 5) ~redeemer:(uI 0) () ]

(* ------------------------------------------------------------------ *)

let range_inclusive_src =
  spend_program "RangeInclusive" ~vars:"  I, Total : Integer;\n"
    {|  Total := 0;
  for I := 1 to 3 do
    Total := Total + I;
  require(Total = 6);|}

let test_range_inclusive _ =
  (* Inclusive upper bound: 1 + 2 + 3 = 6 (half-open would give 3). *)
  cell "rangeinclusive" range_inclusive_src
    ~accepts:[ ctx ~redeemer:(uI 0) () ] ~rejects:[]

let range_halfopen_would_src =
  spend_program "RangeHalfOpenWould" ~vars:"  I, Total : Integer;\n"
    {|  Total := 0;
  for I := 1 to 3 do
    Total := Total + I;
  require(Total = 3);|}

let test_range_not_halfopen _ =
  (* The same loop must NOT stop before the upper bound. *)
  cell "rangenothalfopen" range_halfopen_would_src
    ~accepts:[] ~rejects:[ ctx ~redeemer:(uI 0) () ]

let range_single_src =
  spend_program "RangeSingle" ~vars:"  I, Total : Integer;\n"
    {|  Total := 0;
  for I := 5 to 5 do
    Total := Total + 1;
  require(Total = 1);|}

let test_range_single _ =
  (* [lo = hi] runs exactly once under inclusive semantics. *)
  cell "rangesingle" range_single_src
    ~accepts:[ ctx ~redeemer:(uI 0) () ] ~rejects:[]

let posixtime_case_src =
  spend_program "PosixCase" ~vars:"  T : PosixTime;\n  R : Integer;\n"
    {|  R := 0;
  T := Ctx.Redeemer as PosixTime;
  case T of
    100: R := 1;
    200: R := 2
  end;
  require(R = 1);|}

let test_posixtime_case _ =
  cell "posixtimecase" posixtime_case_src
    ~accepts:[ ctx ~redeemer:(uI 100) () ]
    ~rejects:[ ctx ~redeemer:(uI 200) (); ctx ~redeemer:(uI 300) () ]

let suite =
  "wave3f" >::: [
    "range-sum" >:: test_range_sum;
    "range-empty" >:: test_range_empty;
    "range-multi" >:: test_range_multi;
    "range-bytes" >:: test_range_bytes;
    "range-negative" >:: test_range_negative;
    "range-inclusive" >:: test_range_inclusive;
    "range-not-halfopen" >:: test_range_not_halfopen;
    "range-single" >:: test_range_single;
    "posixtime-case" >:: test_posixtime_case;
    "listat" >:: test_listat;
    "listat-inputs" >:: test_listat_in;
    "listat-signatories" >:: test_listat_sig;
    "listat-data" >:: test_listat_data;
    "value-queries" >:: test_value_queries;
    "conserve" >:: test_conserve;
  ]

let () = run_test_tt_main suite
