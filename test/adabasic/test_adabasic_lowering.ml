(** Body lowering at value level: SSA assignment across IF/ELSEIF/ELSE and
    SELECT CASE (integers, ENUM, CHOICE), unrolled FOR with STEP, FOR EACH
    lowered into EFold accumulators (single variable, tuple accumulator for
    several), early ACCEPT/REJECT exits, helpers (FUNCTION/SUB) with view
    parameters, LIST membership/iteration, and case-insensitive keywords.
    Every program is compiled at -O3 and at -O1 with labels and run under
    pluc. *)

open OUnit2
open Ab_support

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let range_any = interval (bound neginf true) (bound posinf true)
let ben = Bytes.make 28 'B'
let other = Bytes.make 28 'X'

let ctx ?(outputs = []) ?(sigs = []) ?(redeemer = uI 0) ?(datum = uI 0) () =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range:range_any ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let pays lovelace = txout (addr_pkh ben) lovelace [] None

let battery name source accepts rejects =
  let p = progs ~filename:(name ^ ".abas") source in
  List.iter (fun (l, c) -> check_accept ~label:(name ^ ":" ^ l) p c) accepts;
  List.iter (fun (l, c) -> check_reject ~label:(name ^ ":" ^ l) p c) rejects

let int_ctx n = ctx ~redeemer:(uI n) ()

let ladder =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Redeemer
  DIM Score AS Integer = 0
  IF N < 0 THEN
    REJECT "negative"
  ELSEIF N < 10 THEN
    Score = 1
  ELSEIF N < 100 THEN
    Score = 2
  ELSE
    Score = 3
  END IF
  LET Score = Score * 10
  REQUIRE Score >= 20
  ACCEPT
END VALIDATOR|}

let test_if_chain _ =
  battery "ladder" ladder
    [ ("50", int_ctx 50); ("10", int_ctx 10); ("500", int_ctx 500) ]
    [ ("5", int_ctx 5); ("0", int_ctx 0); ("-1", int_ctx (-1)) ]

let select_int =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Redeemer
  DIM Bonus AS Integer = 0
  SELECT CASE N
    CASE 1, 2
      Bonus = 10
    CASE 3
      Bonus = 20
    CASE ELSE
      Bonus = 0
  END SELECT
  REQUIRE Bonus > 0
  ACCEPT
END VALIDATOR|}

let test_select_int _ =
  battery "select_int" select_int
    [ ("1", int_ctx 1); ("2", int_ctx 2); ("3", int_ctx 3) ]
    [ ("4", int_ctx 4); ("0", int_ctx 0) ]

let enum_choice =
  wrap
    {|
ENUM Color
  Red
  Green = 5
  Blue
END ENUM

CHOICE Shape
  CASE Dot                          CONSTR 0
  CASE Line(Len AS Integer)         CONSTR 1
  CASE Box(W AS Integer, H AS Integer) CONSTR 2
END CHOICE

TYPE Req CONSTR 0
  Tint  AS Color
  Outline AS Shape
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Req = Ctx.Redeemer
  DIM Area AS Integer = 0
  SELECT CASE R.Outline
    CASE Dot
      Area = 0
    CASE Line(L)
      Area = L
    CASE Box(W, H)
      Area = W * H
  END SELECT
  SELECT CASE R.Tint
    CASE Red
      ACCEPT
    CASE Green
      REQUIRE Area >= 6
      ACCEPT
    CASE ELSE
      REJECT "blue is not allowed"
  END SELECT
END VALIDATOR|}

let test_enum_choice _ =
  let req tint shape = ctx ~redeemer:(uC 0 [ uC tint []; shape ]) () in
  let dot = uC 0 [] and line n = uC 1 [ uI n ] and box w h = uC 2 [ uI w; uI h ] in
  battery "enum_choice" enum_choice
    [ ("red-dot", req 0 dot); ("green-box", req 5 (box 2 3));
      ("green-line", req 5 (line 6)); ("red-box", req 0 (box 1 1)) ]
    [ ("green-small", req 5 (box 1 1)); ("green-dot", req 5 dot);
      ("blue", req 6 dot); ("unknown-color", req 7 dot);
      ("unknown-shape", req 0 (uC 3 [])); ("box-wrong-arity", req 0 (uC 2 [ uI 1 ])) ]

let for_unrolled =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Want AS Integer = Ctx.Redeemer
  DIM Up AS Integer = 0
  DIM Down AS Integer = 0
  FOR i = 1 TO 4
    Up = Up + i
  NEXT i
  FOR j = 10 TO 1 STEP -3
    Down = Down + j
  NEXT j
  FOR k = 5 TO 1
    Down = Down + 1000
  NEXT k
  REQUIRE Up = 10 AND Down = 22
  REQUIRE Up + Down = Want
  ACCEPT
END VALIDATOR|}

let test_for_unrolled _ =
  battery "for_unrolled" for_unrolled [ ("32", int_ctx 32) ]
    [ ("31", int_ctx 31) ]

let multi_acc =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Count AS Integer = 0
  DIM Total AS Integer = 0
  DIM AnyBig AS Boolean = FALSE
  FOR EACH O IN Ctx.Outputs
    IF O.Lovelace >= 100 THEN
      Count = Count + 1
      Total = Total + O.Lovelace
      AnyBig = TRUE
    ELSE
      Total = Total + 1
    END IF
  NEXT O
  REQUIRE Count = 2 AND Total = 301 AND AnyBig
  ACCEPT
END VALIDATOR|}

let test_multi_acc _ =
  let out l = ctx ~outputs:(List.map pays l) () in
  battery "multi_acc" multi_acc
    [ ("100,200,5", out [ 100; 200; 5 ]); ("5,200,100", out [ 5; 200; 100 ]) ]
    [ ("100,200", out [ 100; 200 ]); ("100,5", out [ 100; 5 ]);
      ("100,200,5,5", out [ 100; 200; 5; 5 ]); ("none", out []) ]

let loop_exits =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Sum AS Integer = 0
  FOR EACH O AT Pos IN Ctx.Outputs
    IF O.Lovelace = 7 THEN
      REJECT "seven is forbidden"
    END IF
    Sum = Sum + Pos * O.Lovelace
  NEXT O
  REQUIRE Sum >= 10
  ACCEPT
END VALIDATOR|}

let test_loop_exits _ =
  let out l = ctx ~outputs:(List.map pays l) () in
  battery "loop_exits" loop_exits
    [ ("0,10", out [ 0; 10 ]); ("1,2,4", out [ 1; 2; 4 ]) ]
    [ ("seven", out [ 0; 7; 100 ]); ("small", out [ 1; 2 ]); ("none", out []) ]

let early_exit =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Mode AS Integer = Ctx.Redeemer
  IF Mode = 0 THEN
    ACCEPT
  END IF
  REQUIRE PaymentKeyHash("42424242424242424242424242424242424242424242424242424242") IN Ctx.Signers
  ACCEPT
END VALIDATOR|}

let test_early_exit _ =
  battery "early_exit" early_exit
    [ ("mode0-unsigned", ctx ~redeemer:(uI 0) ());
      ("mode1-signed", ctx ~sigs:[ ben ] ~redeemer:(uI 1) ()) ]
    [ ("mode1-unsigned", ctx ~sigs:[ other ] ~redeemer:(uI 1) ()) ]

let helpers =
  wrap
    {|
CONST Fee AS Lovelace = 2

FUNCTION Gross(Net AS Integer) AS Integer
  RETURN Net + Fee
END FUNCTION

FUNCTION PaidTo(Outs AS TxOutList, Who AS PaymentKeyHash) AS Integer
  DIM T AS Integer = 0
  FOR EACH O IN Outs
    IF OUTPUT_PAYS_PKH(O, Who) THEN
      T = T + O.Lovelace
    END IF
  NEXT O
  RETURN T
END FUNCTION

SUB NeedSigner(Signers AS SignerList, Who AS PaymentKeyHash)
  REQUIRE Who IN Signers
END SUB

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Who AS PaymentKeyHash = PaymentKeyHash("42424242424242424242424242424242424242424242424242424242")
  CALL NeedSigner(Ctx.Signers, Who)
  REQUIRE PaidTo(Ctx.Outputs, Who) >= Gross(8)
  ACCEPT
END VALIDATOR|}

let test_helpers _ =
  battery "helpers" helpers
    [ ("paid-10", ctx ~sigs:[ ben ] ~outputs:[ pays 10 ] ());
      ("paid-6+4", ctx ~sigs:[ ben ] ~outputs:[ pays 6; pays 4 ] ()) ]
    [ ("paid-9", ctx ~sigs:[ ben ] ~outputs:[ pays 9 ] ());
      ("unsigned", ctx ~sigs:[ other ] ~outputs:[ pays 10 ] ()) ]

let lists =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  PARAMETER Owner AS PaymentKeyHash
  DIM Keys AS LIST OF PaymentKeyHash = Ctx.Redeemer
  DIM N AS Integer = 0
  FOR EACH K IN Keys
    N = N + 1
  NEXT K
  REQUIRE Owner IN Keys AND N <= 3
  ACCEPT
END VALIDATOR|}

let test_lists _ =
  let p =
    progs ~params:[ ("owner", uB ben) ] ~filename:"lists.abas" lists
  in
  let keys ks = ctx ~redeemer:(uL (List.map uB ks)) () in
  check_accept ~label:"lists member" p (keys [ other; ben ]);
  check_reject ~label:"lists not member" p (keys [ other; other ]);
  check_reject ~label:"lists too many" p (keys [ ben; other; other; other ]);
  check_reject ~label:"lists empty" p (keys [])

let test_case_insensitive _ =
  let upper =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Total AS Integer = 0
  FOR EACH Out IN Ctx.Outputs
    IF Out.Lovelace > 5 THEN
      Total = Total + 1
    END IF
  NEXT Out
  REQUIRE Total >= 1
  ACCEPT
END VALIDATOR|}
  in
  let lower =
    wrap
      {|
validator Main spending context CTX
  dim TOTAL as integer = 0
  for each OUT in ctx.outputs
    if out.lovelace > 5 then
      let total = total + 1
    end if
  next out
  require TOTAL >= 1
  accept
end validator|}
  in
  assert_equal ~msg:"keywords and names are case-insensitive: identical UPLC"
    (compile_text ~filename:"c.abas" O.O3 upper)
    (compile_text ~filename:"c.abas" O.O3 lower)

let test_continuation_and_comments _ =
  let src =
    wrap
      {|
' a comment line
VALIDATOR Main SPENDING CONTEXT Ctx ' trailing comment
  DIM N AS Integer = Ctx.Redeemer
  REM another comment style
  REQUIRE (N >= 1) _
      AND (N <= 3) _
      AND NOT (N = 2)
  ACCEPT
END VALIDATOR|}
  in
  battery "continuation" src
    [ ("1", int_ctx 1); ("3", int_ctx 3) ]
    [ ("2", int_ctx 2); ("4", int_ctx 4); ("0", int_ctx 0) ]

let suite =
  "adabasic_lowering"
  >::: [
        "if-elseif-else-ssa" >:: test_if_chain;
        "select-case-integer" >:: test_select_int;
        "select-case-enum-choice" >:: test_enum_choice;
        "for-unrolled-step" >:: test_for_unrolled;
        "for-each-tuple-accumulator" >:: test_multi_acc;
        "for-each-exits-and-index" >:: test_loop_exits;
        "early-accept-direct-mode" >:: test_early_exit;
        "function-sub-view-params" >:: test_helpers;
        "list-membership-iteration" >:: test_lists;
        "case-insensitive" >:: test_case_insensitive;
        "continuation-comments" >:: test_continuation_and_comments;
      ]

let () = run_test_tt_main suite
