(** Wave 4b-2a — PasCard front-end surfaces for the Wave 4b IR.

    Covers, end-to-end at -O3 and labelled -O1 under pinned pluc:

    - [fold case ... : R of ... end] -> [IR.EFoldTree] (leaf, child and
      children binders; named constructors with bare binders; negative
      recursion-binding / duplicate-tag / binder tests);
    - byte-like ordering comparisons ([<]/[<=]/[>]/[>=] on [Bytes],
      [PaymentKeyHash], [TxId]);
    - ledger collections [Tx.Redeemers]/[Tx.Datums] and typed list ops
      ([Nil], [Cons], [ListRev], option-returning [ListAt]/[MapAt] in
      ledger order, list [case] -> [IR.EMatchList]);
    - static higher-order callback specialisation: callback parameters
      clone helpers as fresh first-order [<H>__spec_<n>] IR routines
      (named callbacks, passthrough, anonymous [function] lambdas);
    - [Validity.Start]/[Validity.End] fence sugar with the mandatory
      [PASC-E2401..E2403] located rejections. *)

open OUnit2
open Pas_test_support

module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

let anywhen = interval (bound neginf true) (bound posinf true)

let header name =
  Printf.sprintf
    "program %s;\nuses PlutusV3;\nplutus v3;\nparams Ctx: TScriptContext;\n" name

let spend_prelude = "var\n  Spend : TSpendingScript;\n"

let spend_program ?(types = "") ?(prelude = "") ?(vars = "") name body =
  header name ^ types ^ prelude ^ spend_prelude ^ vars
  ^ "begin\n  Spend := Ctx.ScriptInfo as TSpendingScript;\n" ^ body
  ^ "\n  accept\nend.\n"

let ctx ?(inputs = [ spent_input ]) ?(outputs = []) ?(mint = U.Map [])
    ?(wdrl = []) ?(redeemers = []) ?(datums = []) ?(range = anywhen)
    ~datum ~redeemer () =
  let txinfo =
    uC 0
      [
        uL inputs;
        uL [];
        uL outputs;
        uI 1;
        mint;
        uL [];
        uM wdrl;
        range;
        uL [];
        uM redeemers;
        uM datums;
        uB txid_b;
        uM [];
        uL [];
        nothing;
        nothing;
      ]
  in
  uC 0 [ txinfo; redeemer; scriptinfo_spending spent_ref datum ]

let cell label src ~accepts ~rejects =
  let p = progs ~filename:(label ^ ".pascard") src in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "%s accept#%d" label i) p c)
    accepts;
  List.iteri
    (fun i c -> check_reject ~label:(Printf.sprintf "%s reject#%d" label i) p c)
    rejects

let refused ?diag ~label src ~code ~needle =
  let text = compile_error ~filename:(label ^ ".pascard") src in
  assert_bool
    (Printf.sprintf "%s: expected code %s in: %s" label code text)
    (includes text code);
  let diag = Option.value diag ~default:needle in
  assert_bool
    (Printf.sprintf "%s: expected %S in: %s" label diag text)
    (includes text diag);
  let line = line_of src needle in
  assert_bool
    (Printf.sprintf "%s: expected location line %d in: %s" label line text)
    (includes text (Printf.sprintf "%s:%d:" (label ^ ".pascard") line))

(* ------------------------------------------------------------------ *)
(* Validity.Start / Validity.End fence sugar                         *)
(* ------------------------------------------------------------------ *)

let closed_interval lo hi =
  interval (bound (finite lo) true) (bound (finite hi) true)

let validity_start_src =
  spend_program "ValidityStart"
    {|  require(Validity.Start >= 1000);
  require(Validity.Start > 999);
  require(1000 <= Validity.Start);
  require(999 < Validity.Start);
  require(Ctx.TxInfo.Validity.Start >= 1000);|}

let validity_end_src =
  spend_program "ValidityEnd"
    {|  require(Validity.End <= 2000);
  require(Validity.End < 2001);
  require(2000 >= Validity.End);
  require(2001 > Validity.End);
  require(Ctx.TxInfo.Validity.End <= 2000);|}

let test_validity_fences _ =
  cell "valstart" validity_start_src
    ~accepts:[ ctx ~datum:(uI 0) ~redeemer:(uI 0) ~range:(closed_interval 1000 2000) () ]
    ~rejects:[ ctx ~datum:(uI 0) ~redeemer:(uI 0) ~range:(closed_interval 999 2000) () ];
  cell "valend" validity_end_src
    ~accepts:[ ctx ~datum:(uI 0) ~redeemer:(uI 0) ~range:(closed_interval 1000 2000) () ]
    ~rejects:[ ctx ~datum:(uI 0) ~redeemer:(uI 0) ~range:(closed_interval 1000 2001) () ]

let validity_reject label expr =
  refused ~label
    (spend_program "ValidityBad"
       (Printf.sprintf "  require(%s);" expr))
    ~code:"PASC-E2403" ~diag:"are fence bounds, not plain integers" ~needle:expr

let test_validity_rejections _ =
  refused ~label:"valrevstart"
    (spend_program "V1" "  require(Validity.Start < 1000);")
    ~code:"PASC-E2401" ~diag:"reversed validity fence" ~needle:"Validity.Start < 1000";
  refused ~label:"valrevstartsym"
    (spend_program "V2" "  require(1000 > Validity.Start);")
    ~code:"PASC-E2401" ~diag:"reversed validity fence" ~needle:"1000 > Validity.Start";
  refused ~label:"valrevend"
    (spend_program "V3" "  require(Validity.End > 2000);")
    ~code:"PASC-E2402" ~diag:"reversed validity fence" ~needle:"Validity.End > 2000";
  refused ~label:"valrevendsym"
    (spend_program "V4" "  require(2000 < Validity.End);")
    ~code:"PASC-E2402" ~diag:"reversed validity fence" ~needle:"2000 < Validity.End";
  validity_reject "valeq" "Validity.Start = 1000";
  validity_reject "valne" "Validity.End <> 2000";
  validity_reject "valboth" "Validity.Start <= Validity.End";
  refused ~label:"valarith"
    (spend_program "V5" ~vars:"  X : Integer;\n"
       "  X := Validity.Start + 1;\n  require(X > 0);")
    ~code:"PASC-E2403" ~diag:"are fence bounds, not plain integers" ~needle:"Validity.Start + 1";
  refused ~label:"valassign"
    (spend_program "V6" ~vars:"  X : Integer;\n" "  X := Validity.Start;\n  require(X > 0);")
    ~code:"PASC-E2403" ~diag:"are fence bounds, not plain integers" ~needle:"Validity.Start";
  refused ~label:"valpass"
    (spend_program "V7"
       ~prelude:
         "function Inc(X: Integer): Integer;\nbegin\n  Inc := X + 1\nend;\n"
       "  require(Inc(Validity.End) > 0);")
    ~code:"PASC-E2403" ~diag:"are fence bounds, not plain integers" ~needle:"Validity.End"

(* ------------------------------------------------------------------ *)
(* Byte-like ordering comparisons (IR-1)                             *)
(* ------------------------------------------------------------------ *)

let bytes_cmp_src =
  spend_program "BytesCmp" ~vars:"  H : PaymentKeyHash;\n"
    (Printf.sprintf
       {|  H := Spend.Datum as PaymentKeyHash;
  require(H < 'b');
  require(H <= '%s');
  require(H > 'a');
  require(Ctx.TxInfo.TxId < 'U');
  require(Ctx.TxInfo.TxId >= '%s');|}
       (String.make 28 'a') (String.make 32 'T'))

let test_bytes_cmp _ =
  cell "bytescmp" bytes_cmp_src
    ~accepts:[ ctx ~datum:(uB (Bytes.make 28 'a')) ~redeemer:(uI 0) () ]
    ~rejects:[ ctx ~datum:(uB (Bytes.make 28 'c')) ~redeemer:(uI 0) () ];
  refused ~label:"bytescmpmix"
    (spend_program "BytesMix" ~vars:"  H : PaymentKeyHash;\n"
       "  H := Spend.Datum as PaymentKeyHash;\n  require(H < 1);")
    ~code:"PASC-EP-E010" ~diag:"expected Integer" ~needle:"H < 1"

(* ------------------------------------------------------------------ *)
(* IR-0: fold case (EFoldTree)                                       *)
(* ------------------------------------------------------------------ *)

let fold_src =
  spend_program "FoldTree"
    {|  require(fold case (Spend.Datum as Data) : Boolean of
    constr 0 (v: Integer): v >= 0;
    constr 1 (children subs): Length(subs) > 0;
    constr 2 (child c): c
  end);|}

let fold_named_src =
  spend_program "FoldNamed"
    ~types:
      "type\n  Script = (Leaf(v: Integer), Node(subs: list of Data));\n"
    {|  require(fold case (Spend.Datum as Data) : Boolean of
    Leaf(v): v >= 0;
    Node(subs): Length(subs) > 0
  end);|}

let good_tree = uC 1 [ uL [ uC 0 [ uI 3 ]; uC 2 [ uC 0 [ uI 4 ] ] ] ]

let test_fold_tree _ =
  cell "foldtree" fold_src
    ~accepts:[ ctx ~datum:good_tree ~redeemer:(uI 0) () ]
    ~rejects:[
      ctx ~datum:(uC 1 [ uL [] ]) ~redeemer:(uI 0) ();
      ctx ~datum:(uC 0 [ uI (-1) ]) ~redeemer:(uI 0) ();
    ];
  cell "foldnamed" fold_named_src
    ~accepts:[
      ctx ~datum:(uC 1 [ uL [ uC 0 [ uI 3 ]; uC 0 [ uI 4 ] ] ]) ~redeemer:(uI 0) ();
    ]
    ~rejects:[ ctx ~datum:(uC 0 [ uI (-1) ]) ~redeemer:(uI 0) () ]

let test_fold_rejections _ =
  refused ~label:"foldself"
    (spend_program "FoldSelf"
       {|  require(fold case (Spend.Datum as Data) : Boolean of
    constr 0 (v: Integer): self >= 0
  end);|})
    ~code:"PASC-EP-E011" ~diag:"unknown identifier 'self'" ~needle:"self";
  refused ~label:"foldduptag"
    (spend_program "FoldDup"
       {|  require(fold case (Spend.Datum as Data) : Boolean of
    constr 0 (v: Integer): true;
    constr 0 (v: Integer): false
  end);|})
    ~code:"PASC-EP-E010" ~diag:"two 'fold case' arms use tag 0" ~needle:"constr 0 (v: Integer): false";
  refused ~label:"folddupbinder"
    (spend_program "FoldDupV"
       {|  require(fold case (Spend.Datum as Data) : Boolean of
    constr 0 (v: Integer; v: Integer): true
  end);|})
    ~code:"PASC-EP-E011" ~diag:"is bound twice" ~needle:"v: Integer; v";
  refused ~label:"foldchildlist"
    (spend_program "FoldMisuse"
       {|  require(fold case (Spend.Datum as Data) : Boolean of
    constr 1 (children subs): subs + 1 > 0
  end);|})
    ~code:"PASC-EP-E010" ~diag:"expected Integer" ~needle:"subs + 1"

(* ------------------------------------------------------------------ *)
(* IR-2: ledger collections and typed list ops                       *)
(* ------------------------------------------------------------------ *)

let list_ops_src =
  spend_program "ListOps"
    ~vars:
      "  Xs, Ys, Tl : list of Integer;\n  V, Hd : Integer;\n"
    {|  Ys := Nil;
  require(Length(Ys) = 0);
  Xs := Spend.Datum as list of Integer;
  Ys := Cons(9, ListRev(Xs));
  require(Length(Ys) = 4);
  case ListAt(Ys, 1) of
    Some(V): require(V = 2);
    None: reject('ListAt missing')
  end;
  case ListAt(Ys, 9) of
    Some(V): require(false);
    None: require(true)
  end;
  case Ys of
    Nil: reject('unexpected empty list');
    Cons(Hd, Tl): require(Hd = 9); require(Length(Tl) = 3)
  end;|}

let test_list_ops _ =
  cell "listops" list_ops_src
    ~accepts:[ ctx ~datum:(uL [ uI 3; uI 1; uI 2 ]) ~redeemer:(uI 0) () ]
    ~rejects:[ ctx ~datum:(uL [ uI 3; uI 1; uI 9 ]) ~redeemer:(uI 0) () ]

let collections_src =
  spend_program "Collections" ~vars:"  N : Integer;\n  E : Entry;\n"
    {|  N := 0;
  for E in Ctx.TxInfo.Redeemers do
    N := N + 1;
  require(N = 2);
  for E in Ctx.TxInfo.Datums do
    N := N + 1;
  require(N = 4);
  case MapAt(Ctx.TxInfo.Withdrawals, 0) of
    Some(E): require(E.Value = 100);
    None: reject('no withdrawal')
  end;
  case MapAt(Ctx.TxInfo.Redeemers, 1) of
    Some(E): require(E.Value as Integer = 20);
    None: reject('no redeemer')
  end;
  case MapAt(Ctx.TxInfo.Datums, 0) of
    Some(E): require(E.Value as Integer = 7);
    None: reject('no datum')
  end;|}

let test_collections _ =
  let wdrl = [ (uI 1, uI 100); (uI 2, uI 200) ] in
  let redeemers = [ (uI 1, uI 10); (uI 2, uI 20) ] in
  let datums =
    [ (uB (Bytes.make 32 'a'), uI 7); (uB (Bytes.make 32 'b'), uI 8) ]
  in
  cell "collections" collections_src
    ~accepts:[
      ctx ~datum:(uI 0) ~redeemer:(uI 0) ~wdrl ~redeemers ~datums ();
    ]
    ~rejects:[
      (* Ledger order matters: index 0 is the 200 withdrawal here. *)
      ctx ~datum:(uI 0) ~redeemer:(uI 0)
        ~wdrl:[ (uI 2, uI 200); (uI 1, uI 100) ] ~redeemers ~datums ();
    ]

(* ------------------------------------------------------------------ *)
(* Static higher-order callback specialisation                       *)
(* ------------------------------------------------------------------ *)

let ho_src =
  spend_program "HoSpec"
    ~prelude:
      {|function Inc(X: Integer): Integer;
begin
  Inc := X + 1
end;
function Double(X: Integer): Integer;
begin
  Double := X * 2
end;
function ApplyTwice(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin
  ApplyTwice := Cb(Cb(V))
end;
function TwiceVia(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin
  TwiceVia := ApplyTwice(Cb, V)
end;
|}
    ~vars:"  R : Integer;\n"
    {|  R := Ctx.Redeemer as Integer;
  require(ApplyTwice(Inc, R) = 12);
  require(ApplyTwice(Double, R) = 40);
  require(TwiceVia(Inc, R) = 12);
  require(ApplyTwice(function(x: Integer): Integer begin Result := x + 100 end, R) = 210);|}

let test_ho_spec _ =
  cell "hospec" ho_src
    ~accepts:[ ctx ~datum:(uI 0) ~redeemer:(uI 10) () ]
    ~rejects:[ ctx ~datum:(uI 0) ~redeemer:(uI 11) () ];
  (* The IR stays first-order: no [ApplyTwice] body, but distinct
     [<H>__spec_<n>] clones per concrete callback. *)
  match Pascard.lower_source ~filename:"hospec.pascard" ho_src with
  | Error d -> assert_failure ("lower failed: " ^ D.to_string d)
  | Ok prog ->
      let names = List.map (fun f -> f.IR.fn_name) prog.IR.fns in
      assert_bool "unspecialised helper must not be emitted"
        (not (List.mem "ApplyTwice" names));
      let specs =
        List.filter
          (fun n ->
            String.length n > 16 && String.sub n 0 16 = "ApplyTwice__spec")
          names
      in
      assert_bool
        (Printf.sprintf "expected >=2 ApplyTwice specs, got [%s]"
           (String.concat "; " names))
        (List.length specs >= 2);
      let distinct =
        List.fold_left
          (fun acc n -> if List.mem n acc then acc else acc @ [ n ])
          [] specs
      in
      assert_bool "distinct callbacks need distinct specs"
        (List.length distinct = List.length specs)

let test_ho_rejections _ =
  refused ~label:"hocbtype"
    (spend_program "HoBad"
       ~prelude:
         {|function Inc(X: Integer): Integer;
begin
  Inc := X + 1
end;
function ApplyTwice(Cb: fn(x: Integer): Integer; V: Integer): Integer;
begin
  ApplyTwice := Cb(Cb(V))
end;
|}
       "  require(ApplyTwice(Inc, 'nope') = 12);")
    ~code:"PASC-EP-E010" ~diag:"type mismatch" ~needle:"'nope'"

(* ------------------------------------------------------------------ *)

let suite =
  "wave4b2"
  >::: [
         "validity fences" >:: test_validity_fences;
         "validity rejections" >:: test_validity_rejections;
         "byte comparisons" >:: test_bytes_cmp;
         "fold tree" >:: test_fold_tree;
         "fold rejections" >:: test_fold_rejections;
         "list ops" >:: test_list_ops;
         "collections" >:: test_collections;
         "ho specialisation" >:: test_ho_spec;
         "ho rejections" >:: test_ho_rejections;
       ]

let () = run_test_tt_main suite
