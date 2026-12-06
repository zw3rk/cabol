(** Wave 2a — compositional Pascal: every construct lowers generally.

    Each cell compiles a PasCard program at -O3 and (labelled) -O1 and runs
    value-level accepts/rejects under pluc, so the claims are about what the
    UPLC does, not about source text. Covers user records/variants/enums,
    [option]/[list]/[map] fields, [as T] decoding, record copy/update,
    structural [=]/[<>], SSA joins across [if]/[case], [for] folds with
    several accumulators (fused and unfused guards), early [accept], pure
    routines, and located refusals. *)

open OUnit2
open Pas_test_support

let anywhen = interval (bound neginf true) (bound posinf true)

let ctx ?(sigs = []) ?(outputs = []) ?(inputs = [ spent_input ]) redeemer =
  ctx_of ~inputs ~outputs ~range:anywhen ~sigs ~redeemer
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 0)) ()

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

let cell label src ~accepts ~rejects =
  let p = progs ~filename:(label ^ ".pascard") src in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "%s accept#%d" label i) p c)
    accepts;
  List.iteri
    (fun i c -> check_reject ~label:(Printf.sprintf "%s reject#%d" label i) p c)
    rejects

let out_ada n = txout (addr_pkh seller_b) n [] None

(* ------------------------------------------------------------------ *)

let test_if_else_join _ =
  cell "if_else_join"
    (header "IfElse"
    ^ {|var
  Spend: TSpendingScript;
  R, Lo, Hi: Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  R := Ctx.Redeemer as Integer;
  if R > 10 then
  begin
    Lo := 10;
    Hi := R
  end
  else
  begin
    Lo := R;
    Hi := 10
  end;
  require(Hi - Lo = 5);
  accept
end.
|})
    ~accepts:[ ctx (uI 15); ctx (uI 5) ]
    ~rejects:[ ctx (uI 7); ctx (uI 20); ctx (uB (Bytes.of_string "x")) ]

let test_case_join_record_update _ =
  cell "case_join"
    (header "CaseJoin"
    ^ {|type
  TShape = (
    Circle [constr 0] (R : Integer),
    Rect   [constr 1] (W : Integer; H : Integer),
    Empty  [constr 2]
  );
  TBox = record [constr 0]
    Area : Integer;
    Tag  : Integer;
  end;
var
  Spend : TSpendingScript;
  S     : TShape;
  B     : TBox;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  S := Ctx.Redeemer as TShape;
  B := TBox(0, 0);
  case S of
    Circle(R):
      begin
        B.Area := 3 * R * R;
        B.Tag := 1
      end;
    Rect(W, H):
      begin
        B.Area := W * H;
        B.Tag := 2
      end;
    Empty:
      B.Tag := 3
  end;
  require((B.Area > 0) or (B.Tag = 3));
  require(B.Tag <= 3);
  accept
end.
|})
    ~accepts:[ ctx (uC 0 [ uI 2 ]); ctx (uC 1 [ uI 3; uI 4 ]); ctx (uC 2 []) ]
    ~rejects:
      [
        ctx (uC 0 [ uI 0 ]);
        ctx (uC 1 [ uI 0; uI 4 ]);
        ctx (uC 3 []);
        ctx (uC 0 [ uI 1; uI 2 ]);
      ]

let test_enum_and_nested_update _ =
  cell "enum_nested"
    (header "Enum"
    ^ {|type
  TColor = (Red, Green, Blue [constr 7]);
  TInner = record [constr 0]
    A : Integer;
    B : Integer;
  end;
  TOuter = record [constr 0]
    Inner : TInner;
    Color : TColor;
  end;
var
  Spend : TSpendingScript;
  O, P  : TOuter;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  O := Ctx.Redeemer as TOuter;
  P := O;
  P.Inner.B := P.Inner.A + 1;
  P.Color := Blue;
  require(P.Inner.B = 6);
  require(P.Color = Blue);
  require(O.Color <> Blue);
  accept
end.
|})
    ~accepts:[ ctx (uC 0 [ uC 0 [ uI 5; uI 0 ]; uC 0 [] ]) ]
    ~rejects:
      [
        ctx (uC 0 [ uC 0 [ uI 4; uI 0 ]; uC 0 [] ]);
        (* already Blue (tag 7) *)
        ctx (uC 0 [ uC 0 [ uI 5; uI 0 ]; uC 7 [] ]);
        ctx (uC 0 [ uC 0 [ uI 5; uI 0 ]; uC 3 [] ]);
      ]

let test_fold_two_accumulators _ =
  let src =
    header "Fold2"
    ^ {|var
  Spend : TSpendingScript;
  Out   : TTxOut;
  N, Total : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  N := 0;
  Total := 0;
  for Out in Ctx.TxInfo.Outputs do
    if Out.Lovelace >= 10 then
    begin
      N := N + 1;
      Total := Total + Out.Lovelace
    end;
  require(N = 2);
  require(Total = 35);
  accept
end.
|}
  in
  cell "fold2" src
    ~accepts:
      [
        ctx ~outputs:[ out_ada 20; out_ada 15; out_ada 5 ] (uI 0);
        (* identical UTXOs are distinct elements: multiplicity preserved *)
        ctx ~outputs:[ out_ada 20; out_ada 15; out_ada 5; out_ada 5 ] (uI 0);
        ctx ~outputs:[ out_ada 5; out_ada 15; out_ada 20 ] (uI 0);
      ]
    ~rejects:
      [
        ctx ~outputs:[ out_ada 10; out_ada 10 ] (uI 0);
        ctx ~outputs:[ out_ada 20; out_ada 15; out_ada 15 ] (uI 0);
        ctx ~outputs:[] (uI 0);
      ]

let test_fold_unfused_guard _ =
  (* The guard reads the accumulator, so it cannot be a fold filter. *)
  cell "fold_unfused"
    (header "Fold1"
    ^ {|var
  Spend : TSpendingScript;
  Out   : TTxOut;
  N     : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  N := 0;
  for Out in Ctx.TxInfo.Outputs do
    if N < 2 then N := N + 1;
  require(N = 2);
  accept
end.
|})
    ~accepts:
      [
        ctx ~outputs:[ out_ada 1; out_ada 1 ] (uI 0);
        ctx ~outputs:[ out_ada 1; out_ada 1; out_ada 1; out_ada 1 ] (uI 0);
      ]
    ~rejects:[ ctx ~outputs:[ out_ada 1 ] (uI 0); ctx ~outputs:[] (uI 0) ]

let test_nested_for _ =
  cell "nested_for"
    (header "Nested"
    ^ {|var
  Spend : TSpendingScript;
  A, B  : TTxOut;
  Pairs : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  Pairs := 0;
  for A in Ctx.TxInfo.Outputs do
    for B in Ctx.TxInfo.Outputs do
      if A.Lovelace < B.Lovelace then Pairs := Pairs + 1;
  require(Pairs = 3);
  accept
end.
|})
    ~accepts:[ ctx ~outputs:[ out_ada 1; out_ada 2; out_ada 3 ] (uI 0) ]
    ~rejects:
      [
        ctx ~outputs:[ out_ada 1; out_ada 1; out_ada 1 ] (uI 0);
        ctx ~outputs:[ out_ada 1; out_ada 2 ] (uI 0);
      ]

let test_early_accept_and_reject _ =
  cell "early_accept"
    (header "Early"
    ^ {|var
  Spend : TSpendingScript;
  R     : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  R := Ctx.Redeemer as Integer;
  if R = 0 then accept;
  if R = 1 then reject;
  require(R > 100);
  accept
end.
|})
    ~accepts:[ ctx (uI 0); ctx (uI 101) ]
    ~rejects:[ ctx (uI 1); ctx (uI 5); ctx (uI 100) ]

let test_option_list_map _ =
  let src =
    header "Collections"
    ^ {|type
  TItems = record [constr 0]
    Items  : list of Integer;
    Prices : map of Integer to Integer;
    Best   : option of Integer;
  end;
var
  Spend : TSpendingScript;
  I     : TItems;
  X     : Integer;
  E     : Data;
  Sum, Cost : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  I := Ctx.Redeemer as TItems;
  Sum := 0;
  for X in I.Items do Sum := Sum + X;
  require(Sum = 6);
  Cost := 0;
  for E in I.Prices do Cost := Cost + 1;
  require(Cost = 2);
  case I.Best of
    Some(B): require(B > 0);
    None: reject
  end;
  case Lookup(I.Prices, 2) of
    Some(P): require(P = 20);
    None: reject
  end;
  case Lookup(I.Prices, 9) of
    Some(P): reject;
    None: Cost := 2
  end;
  accept
end.
|}
  in
  let items xs = uL (List.map uI xs) in
  let prices = uM [ (uI 1, uI 10); (uI 2, uI 20) ] in
  let best = function Some n -> uC 0 [ uI n ] | None -> uC 1 [] in
  cell "collections" src
    ~accepts:[ ctx (uC 0 [ items [ 1; 2; 3 ]; prices; best (Some 5) ]) ]
    ~rejects:
      [
        ctx (uC 0 [ items [ 1; 2; 4 ]; prices; best (Some 5) ]);
        ctx (uC 0 [ items [ 1; 2; 3 ]; uM [ (uI 1, uI 10) ]; best (Some 5) ]);
        ctx (uC 0 [ items [ 1; 2; 3 ]; prices; best None ]);
        ctx (uC 0 [ items [ 1; 2; 3 ]; prices; best (Some 0) ]);
      ]

let test_structural_equality _ =
  cell "struct_eq"
    (header "Eq"
    ^ {|type
  TPair = record [constr 0]
    L : Integer;
    R : Integer;
  end;
  TMaybe = (Nothing [constr 1], Just [constr 0] (V : TPair));
var
  Spend : TSpendingScript;
  A, B  : TPair;
  M     : TMaybe;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  A := Ctx.Redeemer as TPair;
  B := TPair(1, 2);
  require(A = B);
  require(not (A <> B));
  M := Just(A);
  require(M = Just(B));
  require(M <> Nothing);
  accept
end.
|})
    ~accepts:[ ctx (uC 0 [ uI 1; uI 2 ]) ]
    ~rejects:[ ctx (uC 0 [ uI 1; uI 3 ]); ctx (uC 0 [ uI 2; uI 2 ]) ]

let test_routines _ =
  cell "routines"
    (header "Routines"
    ^ {|const
  Limit = 100;
function Twice(const X : Integer) : Integer;
begin
  Twice := X + X
end;
function Pay(const Tx : TTxInfo; const Min : Integer) : Boolean;
var
  Out   : TTxOut;
  Total : Integer;
begin
  Total := 0;
  for Out in Tx.Outputs do Total := Total + Out.Lovelace;
  Pay := Total >= Min
end;
procedure CheckBudget(const Tx : TTxInfo; const N : Integer);
begin
  require(Pay(Tx, N));
  require(N < Limit)
end;
var
  Spend : TSpendingScript;
  N     : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  N := Twice(Ctx.Redeemer as Integer);
  CheckBudget(Ctx.TxInfo, N);
  accept
end.
|})
    ~accepts:
      [
        ctx ~outputs:[ out_ada 6; out_ada 4 ] (uI 5);
        ctx ~outputs:[ out_ada 10 ] (uI 5);
      ]
    ~rejects:
      [
        ctx ~outputs:[ out_ada 9 ] (uI 5);
        (* N = 100 is not below Limit *)
        ctx ~outputs:[ out_ada 1000 ] (uI 50);
      ]

let test_signatories_and_in _ =
  cell "signatories"
    (header "Sigs"
    ^ {|const
  Key = PaymentKeyHash('0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a0a');
var
  Spend : TSpendingScript;
  S     : TPubKeyHash;
  N     : Integer;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  require(Key in Ctx.TxInfo.Signatories);
  N := 0;
  for S in Ctx.TxInfo.Signatories do N := N + 1;
  require(N = 2);
  accept
end.
|})
    ~accepts:
      [ ctx ~sigs:[ Bytes.make 28 '\x0a'; Bytes.make 28 'b' ] (uI 0) ]
    ~rejects:
      [
        ctx ~sigs:[ Bytes.make 28 '\x0a' ] (uI 0);
        ctx ~sigs:[ Bytes.make 28 'a'; Bytes.make 28 'b' ] (uI 0);
      ]

let test_case_insensitive_and_comments _ =
  cell "case_insensitive"
    {|PROGRAM Loud; // line comment
Uses PlutusV3;
PLUTUS V3;
(* block comment *)
Params ctx: TScriptContext;
{ brace comment }
Var Spend: TSpendingScript; R: INTEGER;
BEGIN
  Spend := CTX.ScriptInfo AS TSpendingScript;
  R := ctx.REDEEMER as integer;
  IF R = 1 THEN ACCEPT ELSE REJECT
END.
|}
    ~accepts:[ ctx (uI 1) ]
    ~rejects:[ ctx (uI 2) ]

let test_case_dispatch_constr _ =
  (* Raw-Data dispatch: the arms declare the constructor shapes. *)
  cell "constr_dispatch"
    (header "Dispatch"
    ^ {|var
  Spend : TSpendingScript;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  case Ctx.Redeemer of
    constr 0 (A : Integer; B : Bytes):
      require(A > 1);
    constr 3:
      reject;
    constr 5 (C : Integer):
      require(C = 9)
  end;
  accept
end.
|})
    ~accepts:
      [ ctx (uC 0 [ uI 2; uB Bytes.empty ]); ctx (uC 5 [ uI 9 ]) ]
    ~rejects:
      [
        ctx (uC 0 [ uI 1; uB Bytes.empty ]);
        ctx (uC 3 []);
        ctx (uC 5 [ uI 8 ]);
        ctx (uC 4 []);
        ctx (uC 0 [ uI 2 ]);
      ]

(* ------------------------------------------------------------------ *)
(* Located refusals                                                    *)
(* ------------------------------------------------------------------ *)

let refuses label ~code ~at src =
  let text = compile_error ~filename:"t.pascard" src in
  assert_bool (label ^ ": code " ^ code ^ " in " ^ text) (includes text code);
  assert_bool (label ^ ": location " ^ at ^ " in " ^ text) (includes text at)

let body_with ?(decls = "") stmts =
  header "Err" ^ "var\n  Spend: TSpendingScript;\n  N: Integer;\n  F: Boolean;\n"
  ^ decls ^ "begin\n  Spend := Ctx.ScriptInfo as TSpendingScript;\n" ^ stmts
  ^ "\n  accept\nend.\n"

let test_refusals _ =
  refuses "unknown variable" ~code:"PASC-EP-E011" ~at:"t.pascard:11:3:"
    (body_with "  Missing := 1;");
  refuses "unknown function" ~code:"PASC-EP-E011" ~at:"t.pascard:11:8:"
    (body_with "  N := Nope(1);");
  refuses "type mismatch" ~code:"PASC-EP-E010" ~at:"t.pascard:11:"
    (body_with "  N := True;");
  refuses "read before assigned" ~code:"PASC-EP-E011" ~at:"t.pascard:11:"
    (body_with "  require(N > 0);");
  refuses "non-exhaustive case" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "NonEx"
    ^ {|type
  TAb = (Aa, Bb);
var
  Spend: TSpendingScript;
  X: TAb;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  X := Aa;
  case X of
    Aa: accept
  end
end.
|});
  refuses "duplicate type" ~code:"PASC-EP-E011" ~at:"t.pascard:"
    (header "Dup"
    ^ "type\n  TA = record X: Integer; end;\n  TA = record Y: Integer; end;\nbegin accept end.\n");
  refuses "array types" ~code:"PASC-EP-E002" ~at:"t.pascard:"
    (header "Arr"
    ^ "type\n  TA = array[0..3] of Integer;\nbegin accept end.\n");
  refuses "var parameters" ~code:"PASC-EP-E002" ~at:"t.pascard:"
    (header "VarP"
    ^ "procedure P(var X: Integer);\nbegin end;\nbegin accept end.\n");
  refuses "with statements" ~code:"PASC-EP-E002" ~at:"t.pascard:"
    (body_with "  with N do N := 1;");
  refuses "recursion" ~code:"PASC-E2401" ~at:"t.pascard:"
    (header "Rec"
    ^ "function F(const X: Integer): Integer;\nbegin\n  F := F(X)\nend;\nbegin accept end.\n");
  refuses "accept in a function" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "AccFn"
    ^ "function F(const X: Integer): Integer;\nbegin\n  accept;\n  F := X\nend;\nbegin accept end.\n");
  refuses "accept in a loop" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "AccLoop"
    ^ {|var
  Spend: TSpendingScript;
  Out: TTxOut;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  for Out in Ctx.TxInfo.Outputs do accept
end.
|});
  refuses "reserved compiler prefix" ~code:"PASC-E2402" ~at:"t.pascard:"
    (header "Res" ^ "var\n  cir_x: Integer;\nbegin accept end.\n");
  refuses "missing plutus v3" ~code:"PASC-EP-E010" ~at:"t.pascard:1:"
    "program NoPlutus;\nbegin accept end.\n";
  refuses "hyphenated directive" ~code:"PASC-EP-E002" ~at:"t.pascard:"
    (body_with "  require-tx-signed-by(Spend);");
  refuses "datum before the spending cast" ~code:"PASC-EP-E011" ~at:"t.pascard:"
    (header "NoCast"
    ^ "var\n  D: Integer;\nbegin\n  D := Spend.Datum as Integer;\n  accept\nend.\n");
  refuses "constant assignment" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "ConstAssign" ^ "const\n  K = 1;\nbegin\n  K := 2;\n  accept\nend.\n");
  refuses "unknown field" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "Fld"
    ^ {|type
  TA = record X: Integer; end;
var
  Spend: TSpendingScript;
  A: TA;
begin
  Spend := Ctx.ScriptInfo as TSpendingScript;
  A := Ctx.Redeemer as TA;
  require(A.Y = 1);
  accept
end.
|});
  refuses "two different purposes" ~code:"PASC-EP-E010" ~at:"t.pascard:"
    (header "Two"
    ^ {|var
  S: TSpendingScript;
  M: TMintingScript;
begin
  S := Ctx.ScriptInfo as TSpendingScript;
  M := Ctx.ScriptInfo as TMintingScript;
  accept
end.
|})

let test_unconditional_accept_warning _ =
  let ds =
    Pascard.check_source ~filename:"r1.pascard"
      "program R1;\nplutus v3;\nbegin accept end.\n"
  in
  assert_bool "R1 warning"
    (List.exists (fun d -> d.D.code = "CIR-W-R1R2") ds)

let suite =
  "pascard_language"
  >::: [
         "if-else-join" >:: test_if_else_join;
         "case-join-record-update" >:: test_case_join_record_update;
         "enum-nested-update" >:: test_enum_and_nested_update;
         "fold-two-accumulators" >:: test_fold_two_accumulators;
         "fold-unfused-guard" >:: test_fold_unfused_guard;
         "nested-for" >:: test_nested_for;
         "early-accept-reject" >:: test_early_accept_and_reject;
         "option-list-map" >:: test_option_list_map;
         "structural-equality" >:: test_structural_equality;
         "routines" >:: test_routines;
         "signatories-in" >:: test_signatories_and_in;
         "case-insensitive-comments" >:: test_case_insensitive_and_comments;
         "constr-dispatch" >:: test_case_dispatch_constr;
         "refusals" >:: test_refusals;
         "r1-warning" >:: test_unconditional_accept_warning;
       ]

let () = run_test_tt_main suite
