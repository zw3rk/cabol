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

let binder_shadow =
  wrap
    {|CHOICE Shape
  CASE Dot                          CONSTR 0
  CASE Line(Len AS Integer)         CONSTR 1
  CASE Box(W AS Integer, H AS Integer) CONSTR 2
END CHOICE

TYPE Req CONSTR 0
  Outline AS Shape
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Req = Ctx.Redeemer
  DIM L AS Integer = 7
  DIM Area AS Integer = 0
  SELECT CASE R.Outline
    CASE Dot
      Area = 0
    CASE Line(L)
      Area = L
    CASE Box(W, H)
      Area = W * H
  END SELECT
  REQUIRE L = 7
  REQUIRE Area = 6
  ACCEPT
END VALIDATOR|}

let test_binder_shadow _ =
  (* Pattern binder [L] shadows the outer [L] inside its arm only:
     the arm reads the bound value (6), but the outer [L] keeps its
     pre-[SELECT] value (7) afterwards and in sibling arms. *)
  let req shape = ctx ~redeemer:(uC 0 [ shape ]) () in
  let dot = uC 0 [] and line n = uC 1 [ uI n ] and box w h = uC 2 [ uI w; uI h ] in
  battery "binder_shadow" binder_shadow
    [ ("line6", req (line 6)); ("box23", req (box 2 3)) ]
    [ ("line5", req (line 5)); ("dot", req dot) ]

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

let open_unit =
  wrap
    {|
TYPE Unit CONSTR 0 OPEN
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM D AS Unit = Ctx.Datum
  REQUIRE Ctx.Fee >= 0
  ACCEPT
END VALIDATOR|}

let test_open_constr_unit _ =
  let no_datum_ctx =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:range_any ~sigs:[]
      ~redeemer:(uI 0)
      ~scriptinfo:(uC 1 [ spent_ref; nothing ])
      ()
  in
  battery "open_unit" open_unit
    [ ("constr0-empty", ctx ~datum:(uC 0 []) ());
      ("constr0-extra-field", ctx ~datum:(uC 0 [ uB (Bytes.make 4 'x') ]) ()) ]
    [ ("constr1-empty", ctx ~datum:(uC 1 []) ());
      ("datum-less", no_datum_ctx) ]

let open_pair =
  wrap
    {|
TYPE Pair CONSTR 0 OPEN
  First AS Integer
  Second AS Integer
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM P AS Pair = Ctx.Datum
  REQUIRE P.First = 1
  REQUIRE P.Second = 2
  ACCEPT
END VALIDATOR|}

let test_open_constr_record _ =
  battery "open_record" open_pair
    [ ("exact", ctx ~datum:(uC 0 [ uI 1; uI 2 ]) ());
      ("extra-trailing", ctx ~datum:(uC 0 [ uI 1; uI 2; uI 99 ]) ()) ]
    [ ("missing-field", ctx ~datum:(uC 0 [ uI 1 ]) ());
      ("wrong-tag", ctx ~datum:(uC 1 [ uI 1; uI 2 ]) ()) ]

let exact_pair =
  wrap
    {|
TYPE ExactPair CONSTR 0
  First AS Integer
  Second AS Integer
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM P AS ExactPair = Ctx.Datum
  REQUIRE P.First = 1
  REQUIRE P.Second = 2
  ACCEPT
END VALIDATOR|}

let test_exact_constr_record _ =
  battery "exact_record" exact_pair
    [ ("exact", ctx ~datum:(uC 0 [ uI 1; uI 2 ]) ()) ]
    [ ("extra-trailing", ctx ~datum:(uC 0 [ uI 1; uI 2; uI 99 ]) ());
      ("missing-field", ctx ~datum:(uC 0 [ uI 1 ]) ());
      ("wrong-tag", ctx ~datum:(uC 1 [ uI 1; uI 2 ]) ()) ]

let raw_validity =
  wrap
    {|
CHOICE Edge
  CASE NegInf CONSTR 0
  CASE Finite(Time AS Integer) CONSTR 1
  CASE PosInf CONSTR 2
END CHOICE

TYPE Bound CONSTR 0
  Pos AS Edge
  Closed AS Boolean
END TYPE

TYPE Span CONSTR 0
  Lower AS Bound
  Upper AS Bound
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Iv AS Span = Ctx.RawValidity
  DIM Ok AS Boolean = FALSE
  SELECT CASE Iv.Upper.Pos
    CASE Finite(T)
      Ok = (T <= 100) AND Iv.Upper.Closed
    CASE NegInf
      Ok = FALSE
    CASE PosInf
      Ok = FALSE
  END SELECT
  REQUIRE Ok
  ACCEPT
END VALIDATOR|}

(* The raw endpoint and its closure flag are both readable: a closed
   upper bound of exactly 100 passes (no effective-bound normalisation),
   the same endpoint open, a larger endpoint and infinite endpoints fail. *)
let test_raw_validity _ =
  let with_range r =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:r ~sigs:[]
      ~redeemer:(uI 0)
      ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()
  in
  let lo = bound (finite 0) true in
  battery "raw_validity" raw_validity
    [ ("closed-100", with_range (interval lo (bound (finite 100) true)));
      ("closed-99", with_range (interval lo (bound (finite 99) true))) ]
    [ ("open-100", with_range (interval lo (bound (finite 100) false)));
      ("closed-101", with_range (interval lo (bound (finite 101) true)));
      ("posinf-upper", with_range (interval lo (bound posinf true)));
      ("neginf-upper", with_range (interval lo (bound neginf true))) ]

(* R1-6 (0.9.2): binder exclusion is per-arm — an outer variable
   assigned in an unshadowed sibling arm keeps its update. *)
let sibling_assign =
  wrap
    {|CHOICE Shape
  CASE Dot                          CONSTR 0
  CASE Line(Len AS Integer)         CONSTR 1
  CASE Box(W AS Integer, H AS Integer) CONSTR 2
END CHOICE

TYPE Req CONSTR 0
  Outline AS Shape
END TYPE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM R AS Req = Ctx.Redeemer
  DIM L AS Integer = 7
  DIM Area AS Integer = 0
  SELECT CASE R.Outline
    CASE Dot
      Area = 0
    CASE Line(L)
      Area = L
    CASE Box(W, H)
      L = W * H
  END SELECT
  REQUIRE L = 6
  REQUIRE Area = 0
  ACCEPT
END VALIDATOR|}

let test_sibling_arm_assign _ =
  let req shape = ctx ~redeemer:(uC 0 [ shape ]) () in
  battery "sibling_arm_assign" sibling_assign
    [ ("box23-l6", req (uC 2 [ uI 2; uI 3 ])) ]
    [ ("line6-l7", req (uC 1 [ uI 6 ])); ("dot-l7", req (uC 0 [])) ]

(* R1-6 FFI route: default BOOLEAN DIM + IF; named CONST FOR bound. *)
let ffi_value ~label source =
  let program = compile_text ~filename:(label ^ ".abas") O.O3 source in
  let result = pluc_run_args ~label program [] in
  (result, pluc_blob result)

let test_r16_ffi _ =
  let decl =
    {|OPTION TARGET UPLCRANE-V1
DECLARE FUNCTION F Lib "x" ALIAS "f" (ByVal N AS Long) AS Long|}
  in
  (* BOOLEAN default: IF on the defaulted flag must compile (Bool
     condition, not integer 0 into IfThenElse) and take ELSE. *)
  let (result, out) =
    ffi_value ~label:"ffi_boolean"
      (decl
       ^ {|
DIM B AS Boolean
DIM R AS Long = 9
IF B THEN
  R = 1
ELSE
  R = 0
END IF
R|})
  in
  assert_bool "FFI BOOLEAN IF compiles and evaluates"
    (result.Pluc.status = Pluc.Exited 0);
  assert_bool
    (Printf.sprintf "FFI BOOLEAN IF takes ELSE (got %s)" (String.escaped out))
    (includes out "(con integer 0)");
  (* Named CONST bound: FOR over CONST N must iterate (sum 1..3 = 6),
     not silently run zero iterations. *)
  let (result, out) =
    ffi_value ~label:"ffi_const_bound"
      (decl
       ^ {|
CONST N AS Long = 3
DIM S AS Long = 0
FOR i = 1 TO N
  S = S + i
NEXT i
S|})
  in
  assert_bool "FFI CONST-bound FOR compiles and evaluates"
    (result.Pluc.status = Pluc.Exited 0);
  assert_bool
    (Printf.sprintf "FFI CONST bound iterates (got %s)" (String.escaped out))
    (includes out "(con integer 6)")

(* R2 AdaBasic P1 refusals. *)
let test_r2_adabasic_refusals _ =
  (* Duplicate CASE ELSE. *)
  ignore
    (expect_error ~code:"ABAS-E2317" ~filename:"dupelse.abas"
       (wrap
          {|VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Redeemer
  DIM B AS Integer = 0
  SELECT CASE N
    CASE 1
      B = 1
    CASE ELSE
      B = 2
    CASE ELSE
      B = 3
  END SELECT
  ACCEPT
END VALIDATOR|}));
  (* CASE ELSE not in last position. *)
  ignore
    (expect_error ~code:"ABAS-E2317" ~filename:"elseplace.abas"
       (wrap
          {|VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Redeemer
  DIM B AS Integer = 0
  SELECT CASE N
    CASE ELSE
      B = 2
    CASE 1
      B = 1
  END SELECT
  ACCEPT
END VALIDATOR|}));
  (* CONST cycle fails with a diagnostic instead of hanging. *)
  ignore
    (expect_error ~code:"ABAS-E2202" ~filename:"constcycle.abas"
       (wrap
          {|CONST A AS Integer = B
CONST B AS Integer = A
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = A
  ACCEPT
END VALIDATOR|}));
  (* Duplicate validator name refused by claim. *)
  ignore
    (expect_error ~code:"ABAS-E2201" ~filename:"dupval.abas"
       (wrap
          {|VALIDATOR Main SPENDING CONTEXT Ctx
  ACCEPT
END VALIDATOR
VALIDATOR Main SPENDING CONTEXT Ctx
  ACCEPT
END VALIDATOR|}));
  (* FOR EACH x AT x collision. *)
  ignore
    (expect_error ~code:"ABAS-E2201" ~filename:"foreachcollide.abas"
       (wrap
          {|VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = 0
  FOR EACH X AT X IN Ctx.Outputs
    N = N + 1
  NEXT X
  ACCEPT
END VALIDATOR|}))

let suite =
  "adabasic_lowering"
  >::: [
        "if-elseif-else-ssa" >:: test_if_chain;
        "select-case-integer" >:: test_select_int;
        "select-case-enum-choice" >:: test_enum_choice;
        "select-case-binder-shadow" >:: test_binder_shadow;
        "for-unrolled-step" >:: test_for_unrolled;
        "for-each-tuple-accumulator" >:: test_multi_acc;
        "for-each-exits-and-index" >:: test_loop_exits;
        "early-accept-direct-mode" >:: test_early_exit;
        "function-sub-view-params" >:: test_helpers;
        "list-membership-iteration" >:: test_lists;
        "case-insensitive" >:: test_case_insensitive;
        "continuation-comments" >:: test_continuation_and_comments;
        "open-constr-unit" >:: test_open_constr_unit;
        "open-constr-record" >:: test_open_constr_record;
        "exact-constr-record" >:: test_exact_constr_record;
        "raw-validity" >:: test_raw_validity;
        "r16-sibling-arm-assign" >:: test_sibling_arm_assign;
        "r16-ffi-bool-const" >:: test_r16_ffi;
        "r2-adabasic-refusals" >:: test_r2_adabasic_refusals;
      ]

let () = run_test_tt_main suite
