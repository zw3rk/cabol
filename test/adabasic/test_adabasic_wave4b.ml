(** Wave 4b-2b AdaBasic surfaces: [Validity.Start]/[Validity.End] fences
    (ABAS-E2401..E2403), lexicographic byte comparisons (IR-1), ledger
    collections and pure list operations (IR-2), [FOLD SELECT]
    catamorphisms (IR-0/[EFoldTree]) and static [CALLBACK] specialisation.
    Every verdict is pinned [pluc] at [-O3] and labelled [-O1]. *)

open OUnit2
open Ab_support

module D = Cabol_backend.Diagnostic

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let ctx ?(outputs = []) ?(sigs = []) ?(redeemers = []) ?(datums = [])
    ?(wdrl = []) ?(range = interval (bound neginf true) (bound posinf true))
    ?(redeemer = uI 0) ?(datum = uI 0) () =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range ~sigs ~redeemers ~datums
    ~wdrl ~redeemer ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let battery name source accepts rejects =
  let p = progs ~filename:(name ^ ".abas") source in
  List.iter (fun (l, c) -> check_accept ~label:(name ^ ":" ^ l) p c) accepts;
  List.iter (fun (l, c) -> check_reject ~label:(name ^ ":" ^ l) p c) rejects

let finite_range lo hi = interval (bound (finite lo) true) (bound (finite hi) true)

(* ---- Validity.Start / Validity.End ------------------------------- *)

let validity_prog expr =
  wrap
    ("VALIDATOR Main SPENDING CONTEXT Ctx\n  DIM Deadline AS Integer = \
      Ctx.Redeemer\n  REQUIRE " ^ expr ^ "\n  ACCEPT\nEND VALIDATOR")

let test_validity_fences _ =
  battery "validity-start-ge"
    (validity_prog "Ctx.Validity.Start >= Deadline")
    [ ("lo-eq", ctx ~range:(finite_range 50 100000) ~redeemer:(uI 50) ());
      ("lo-gt", ctx ~range:(finite_range 60 100000) ~redeemer:(uI 50) ()) ]
    [ ("lo-lt", ctx ~range:(finite_range 49 100000) ~redeemer:(uI 50) ());
      ("lo-inf",
       ctx ~range:(interval (bound neginf true) (bound posinf true))
         ~redeemer:(uI 50) ()) ];
  battery "validity-start-sym-case-insensitive"
    (validity_prog "Deadline <= ctx.validity.START")
    [ ("lo-eq", ctx ~range:(finite_range 50 100000) ~redeemer:(uI 50) ()) ]
    [ ("lo-lt", ctx ~range:(finite_range 40 100000) ~redeemer:(uI 50) ()) ];
  battery "validity-end-lt"
    (validity_prog "Ctx.Validity.End < Deadline")
    [ ("hi-lt", ctx ~range:(finite_range 0 99) ~redeemer:(uI 100) ()) ]
    [ ("hi-eq", ctx ~range:(finite_range 0 100) ~redeemer:(uI 100) ());
      ("hi-inf",
       ctx ~range:(interval (bound neginf true) (bound posinf true))
         ~redeemer:(uI 100) ()) ];
  battery "validity-end-sym"
    (validity_prog "Deadline >= Ctx.Validity.End")
    [ ("hi-eq", ctx ~range:(finite_range 0 100) ~redeemer:(uI 100) ()) ]
    [ ("hi-gt", ctx ~range:(finite_range 0 101) ~redeemer:(uI 100) ()) ]

let validity_src expr =
  validity_prog expr

let expect_validity_error code expr =
  let d =
    expect_error ~code ~filename:"v.abas" (validity_src expr)
  in
  assert_bool (code ^ " is located on the REQUIRE line")
    (match d.D.primary with
     | Some l -> l.D.line_start = 5
     | None -> false)

let test_validity_rejections _ =
  expect_validity_error "ABAS-E2401" "Ctx.Validity.Start < Deadline";
  expect_validity_error "ABAS-E2401" "Ctx.Validity.Start <= Deadline";
  expect_validity_error "ABAS-E2401" "Deadline > Ctx.Validity.Start";
  expect_validity_error "ABAS-E2401" "Deadline >= Ctx.Validity.Start";
  expect_validity_error "ABAS-E2402" "Ctx.Validity.End > Deadline";
  expect_validity_error "ABAS-E2402" "Ctx.Validity.End >= Deadline";
  expect_validity_error "ABAS-E2402" "Deadline < Ctx.Validity.End";
  expect_validity_error "ABAS-E2402" "Deadline <= Ctx.Validity.End";
  expect_validity_error "ABAS-E2403" "Ctx.Validity.Start = Deadline";
  expect_validity_error "ABAS-E2403" "Ctx.Validity.End <> Deadline";
  expect_validity_error "ABAS-E2403" "Ctx.Validity.Start + 1 >= Deadline";
  expect_validity_error "ABAS-E2403"
    "Ctx.Validity.Start <= Ctx.Validity.End";
  ignore
    (expect_error ~code:"ABAS-E2403" ~filename:"v.abas"
       (wrap
          {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM X AS Integer = Ctx.Validity.Start
  ACCEPT
END VALIDATOR|}));
  ignore
    (expect_error ~code:"ABAS-E2403" ~filename:"v.abas"
       (wrap
          {|
FUNCTION Id(X AS Integer) AS Integer
  RETURN X
END FUNCTION
VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE Id(Ctx.Validity.End) > 0
  ACCEPT
END VALIDATOR|}))

(* ---- IR-1: byte comparisons --------------------------------------- *)

let hexrep byte n = String.concat "" (List.init n (fun _ -> byte))

let byte_cmp =
  wrap
    ("VALIDATOR Main SPENDING CONTEXT Ctx\n"
     ^ "  DIM A AS PaymentKeyHash = PaymentKeyHash(\""
     ^ hexrep "aa" 28
     ^ "\")\n"
     ^ "  DIM B AS PaymentKeyHash = PaymentKeyHash(\""
     ^ hexrep "bb" 28
     ^ "\")\n"
     ^ "  REQUIRE A < B AND B > A AND A <= A AND B >= B AND NOT (A >= B)\n"
     ^ "  ACCEPT\nEND VALIDATOR")

let test_byte_comparisons _ =
  battery "byte-cmp" byte_cmp [ ("ok", ctx ()) ] [];
  let flipped =
    wrap
      ("VALIDATOR Main SPENDING CONTEXT Ctx\n"
       ^ "  DIM A AS TxId = Ctx.TxId\n"
       ^ "  REQUIRE A > A\n  ACCEPT\nEND VALIDATOR")
  in
  battery "byte-cmp-reject" flipped [] [ ("self-gt", ctx ()) ]

(* ---- IR-2: ledger collections + pure list ops ---------------------- *)

let ledger_counts =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Nr AS Integer = 0
  DIM Nd AS Integer = 0
  DIM Total AS Integer = 0
  FOR EACH R IN TxRedeemers
    Nr = Nr + 1
  NEXT
  FOR EACH Dm IN Ctx.Datums
    Nd = Nd + 1
  NEXT
  FOR EACH O IN TxOutputs
    Total = Total + O.Lovelace
  NEXT
  REQUIRE Nr = 2 AND Nd = 1 AND Total = 30
  ACCEPT
END VALIDATOR|}

let test_ledger_collections _ =
  let outs =
    [ txout (addr_pkh (Bytes.make 28 'B')) 10 [] None;
      txout (addr_pkh (Bytes.make 28 'B')) 20 [] None ]
  in
  battery "ledger-counts" ledger_counts
    [ ( "ok",
        ctx ~outputs:outs
          ~redeemers:[ (uI 0, uI 1); (uI 1, uI 2) ]
          ~datums:[ (uB txid_b, uI 7) ] () ) ]
    [ ( "short-redeemers",
        ctx ~outputs:outs ~redeemers:[ (uI 0, uI 1) ]
          ~datums:[ (uB txid_b, uI 7) ] () );
      ("short-outputs",
       ctx ~outputs:[ List.hd outs ]
         ~redeemers:[ (uI 0, uI 1); (uI 1, uI 2) ]
         ~datums:[ (uB txid_b, uI 7) ] ()) ]

let list_ops =
  wrap
    {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Xs AS LIST OF Integer = LIST_REV(LIST_CONS(3, LIST_CONS(2, LIST_CONS(1, LIST_NIL(Integer)))))
  DIM First AS Integer = 0
  SELECT LIST Xs
    CASE EMPTY
      First = 0
    CASE CONS Hd, Tl
      First = Hd
  END SELECT
  DIM Picked AS OPTION OF Integer = LIST_AT(Xs, 2)
  DIM Sum AS Integer = 0
  MATCH LIST Xs
    CASE EMPTY
      Sum = 0
    CASE CONS Hd, Tl
      Sum = Hd + LIST_LEN(Tl)
  END MATCH
  REQUIRE First = 1 AND Sum = 3 AND LIST_LEN(Xs) = 3
  SELECT CASE Picked
    CASE Some(V)
      REQUIRE V = 3
    CASE None
      REQUIRE FALSE
  END SELECT
  ACCEPT
END VALIDATOR|}

let test_list_ops _ =
  battery "list-ops" list_ops [ ("ok", ctx ()) ] []

let test_map_at _ =
  let src =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Picked AS OPTION OF ByteString = LIST_AT(TxSignatories, 1)
  SELECT CASE Picked
    CASE Some(H)
      REQUIRE H = ByteString("HexB")
    CASE None
      REQUIRE FALSE
  END SELECT
  ACCEPT
END VALIDATOR|}
  in
  let src =
    let sig_hex = hexrep "58" 28 in
    (* substitute the literal placeholder *)
    let needle = "HexB" in
    let subst s =
      let n = String.length s and m = String.length needle in
      let rec find i =
        if i + m > n then s
        else if String.sub s i m = needle then
          String.sub s 0 i ^ sig_hex ^ String.sub s (i + m) (n - i - m)
        else find (i + 1)
      in
      find 0
    in
    subst src
  in
  battery "map-at-signers" src
    [ ("ok", ctx ~sigs:[ Bytes.make 28 'B'; Bytes.make 28 'X' ] ()) ]
    [ ("short", ctx ~sigs:[ Bytes.make 28 'B' ] ()) ]

let test_map_at_withdrawals _ =
  (* MAP_AT over the withdrawals map: entry 0 in ledger order carries the
     lovelace amount 42 in its .Value. The OPTION element is a pair, so
     the result is bound through SELECT CASE Some(E) and read via .Value. *)
  let prog =
    wrap
      {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM M AS MAP OF Data TO Integer = TxWithdrawals
  DIM Amt AS Integer = 0
  SELECT CASE MAP_AT(M, 0)
    CASE Some(E)
      Amt = E.Value
    CASE None
      Amt = 0
  END SELECT
  REQUIRE Amt = 42
  ACCEPT
END VALIDATOR|}
  in
  battery "map-at-withdrawals" prog
    [ ("ok", ctx ~wdrl:[ (uI 9, uI 42) ] ()) ]
    [ ("none", ctx ()) ]

(* ---- IR-0: EFoldTree ------------------------------------------------ *)

let fold_tree =
  wrap
    {|
CHOICE T
  CASE Leaf(V AS Integer)  CONSTR 0
  CASE Wrap(Inner AS Integer) CONSTR 1
  CASE Many(Kids AS Integer) CONSTR 2
END CHOICE

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Tree AS Data = Ctx.Datum
  DIM S AS Integer = FOLD SELECT Tree AS Integer
    CASE Leaf(V AS Integer)
      RETURN V
    CASE Wrap(Inner)
      RETURN Inner + 1
    CASE Many(CHILDREN Subs)
      DIM Tot AS Integer = 0
      FOR EACH X IN Subs
        Tot = Tot + X
      NEXT
      RETURN Tot
  END FOLD
  DIM Expected AS Integer = Ctx.Redeemer
  REQUIRE S = Expected
  ACCEPT
END VALIDATOR|}

let leaf n = uC 0 [ uI n ]
let wrapd d = uC 1 [ d ]
let many ds = uC 2 [ uL ds ]

let test_fold_tree _ =
  battery "fold-tree" fold_tree
    [ ("leaf", ctx ~datum:(leaf 5) ~redeemer:(uI 5) ());
      ("wrap-leaf", ctx ~datum:(wrapd (leaf 5)) ~redeemer:(uI 6) ());
      ("many", ctx ~datum:(many [ leaf 5; leaf 7 ]) ~redeemer:(uI 12) ());
      ("nested-many",
       ctx ~datum:(many [ wrapd (leaf 5); many [ leaf 1; leaf 2 ] ])
         ~redeemer:(uI 9) ()) ]
    [ ("leaf-ne", ctx ~datum:(leaf 5) ~redeemer:(uI 6) ());
      ("many-ne",
       ctx ~datum:(many [ leaf 5; leaf 7 ]) ~redeemer:(uI 11) ()) ]

(* ---- CALLBACK specialisation ---------------------------------------- *)

let callbacks =
  wrap
    {|
FUNCTION Double(X AS Integer) AS Integer
  RETURN X * 2
END FUNCTION

FUNCTION Triple(X AS Integer) AS Integer
  RETURN X * 3
END FUNCTION

FUNCTION ApplyAll(Xs AS LIST OF Integer, F AS CALLBACK(Integer) AS Integer) AS Integer
  DIM Tot AS Integer = 0
  FOR EACH X IN Xs
    Tot = Tot + F(X)
  NEXT
  RETURN Tot
END FUNCTION

FUNCTION Twice(X AS Integer, F AS CALLBACK(Integer) AS Integer) AS Integer
  RETURN F(F(X))
END FUNCTION

FUNCTION SumTwice(Xs AS LIST OF Integer, F AS CALLBACK(Integer) AS Integer) AS Integer
  DIM Tot AS Integer = 0
  FOR EACH X IN Xs
    Tot = Tot + Twice(X, F)
  NEXT
  RETURN Tot
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Xs AS LIST OF Integer = LIST_CONS(1, LIST_CONS(2, LIST_CONS(3, LIST_NIL(Integer))))
  REQUIRE ApplyAll(Xs, AddressOf Double) = 12
  REQUIRE ApplyAll(Xs, Triple) = 18
  REQUIRE SumTwice(Xs, AddressOf Double) = 24
  ACCEPT
END VALIDATOR|}

let test_callbacks _ =
  battery "callbacks" callbacks [ ("ok", ctx ()) ] []

(* Review #3: a user FUNCTION whose name matches a generated
   [<helper>__spec_<n>] (or [<helper>__<viewkind>]) name must not capture
   dispatch of that specialization, in either call order. The generated
   identity is keyed by (helper, bound views/callbacks), never by the
   emitted name alone; the emitted name is disambiguated only when it
   would alias a declared user name. *)
let callback_collision_src order =
  wrap
    (Printf.sprintf
       {|
FUNCTION Double(X AS Integer) AS Integer
  RETURN X * 2
END FUNCTION

FUNCTION Apply(X AS Integer, F AS CALLBACK(Integer) AS Integer) AS Integer
  RETURN F(X)
END FUNCTION

FUNCTION Apply__spec_0(X AS Integer) AS Integer
  RETURN X
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Datum
%s
  ACCEPT
END VALIDATOR|}
       order)

let test_callback_name_collision _ =
  (* User identity first, then the specialized call (the review probe):
     doubling 3 is 6, not 3. *)
  battery "callback-collision-user-first"
    (callback_collision_src
       "  REQUIRE Apply__spec_0(N) = 3\n  REQUIRE Apply(N, AddressOf Double) = 6")
    [ ("three", ctx ~datum:(uI 3) ()) ]
    [ ("four", ctx ~datum:(uI 4) ()) ];
  (* Verbatim review probe shape: both datums reject. *)
  battery "callback-collision-probe"
    (callback_collision_src
       "  REQUIRE Apply__spec_0(N) = 3\n  REQUIRE Apply(N, AddressOf Double) = 3")
    [] [ ("three", ctx ~datum:(uI 3) ()); ("four", ctx ~datum:(uI 4) ()) ];
  (* Specialized call first, then the user function: instantiating the
     specialization must not suppress the user function. *)
  battery "callback-collision-spec-first"
    (callback_collision_src
       "  REQUIRE Apply(N, AddressOf Double) = 6\n  REQUIRE Apply__spec_0(N) = 3")
    [ ("three", ctx ~datum:(uI 3) ()) ]
    [ ("four", ctx ~datum:(uI 4) ()) ];
  (* Renamed control: same program with an ordinary helper name. *)
  battery "callback-collision-renamed"
    (wrap {|
FUNCTION Double(X AS Integer) AS Integer
  RETURN X * 2
END FUNCTION

FUNCTION Apply(X AS Integer, F AS CALLBACK(Integer) AS Integer) AS Integer
  RETURN F(X)
END FUNCTION

FUNCTION Identity(X AS Integer) AS Integer
  RETURN X
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Datum
  REQUIRE Identity(N) = 3
  REQUIRE Apply(N, AddressOf Double) = 6
  ACCEPT
END VALIDATOR|})
    [ ("three", ctx ~datum:(uI 3) ()) ]
    [ ("four", ctx ~datum:(uI 4) ()) ]

(* The same capture through a view specialization suffix
   ([<helper>__txoutlist]). *)
let test_view_name_collision _ =
  let outs =
    [ txout (addr_pkh seller_b) 5 [] (Some (uI 0));
      txout (addr_pkh seller_b) 7 [] (Some (uI 0)) ]
  in
  battery "view-collision"
    (wrap {|
FUNCTION SumOuts(Outs AS TxOutList) AS Integer
  DIM Total AS Integer = 0
  FOR EACH Out IN Outs
    Total = Total + Out.Lovelace
  NEXT Out
  RETURN Total
END FUNCTION

FUNCTION SumOuts__txoutlist(X AS Integer) AS Integer
  RETURN X
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  DIM N AS Integer = Ctx.Datum
  REQUIRE SumOuts__txoutlist(N) = 3
  REQUIRE SumOuts(Ctx.Outputs) = 12
  ACCEPT
END VALIDATOR|})
    [ ("ok", ctx ~outputs:outs ~datum:(uI 3) ()) ]
    [ ("wrong-datum", ctx ~outputs:outs ~datum:(uI 4) ());
      ("wrong-sum", ctx ~outputs:[ txout (addr_pkh seller_b) 5 [] (Some (uI 0)) ]
                         ~datum:(uI 3) ()) ]

(* Bound-callback identity is unambiguous: swapping two callbacks, and
   callback-name pairs whose concatenation coincides ([AB,C] vs [A,BC]),
   dispatch to different specializations. *)
let test_callback_bound_key _ =
  battery "callback-bound-key"
    (wrap {|
FUNCTION A(X AS Integer) AS Integer
  RETURN X + 1
END FUNCTION

FUNCTION AB(X AS Integer) AS Integer
  RETURN X + 10
END FUNCTION

FUNCTION BC(X AS Integer) AS Integer
  RETURN X + 3
END FUNCTION

FUNCTION C(X AS Integer) AS Integer
  RETURN X + 4
END FUNCTION

FUNCTION Pair2(X AS Integer, F AS CALLBACK(Integer) AS Integer, G AS CALLBACK(Integer) AS Integer) AS Integer
  RETURN F(X) * 100 + G(X)
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE Pair2(0, AddressOf AB, AddressOf C) = 1004
  REQUIRE Pair2(0, A, BC) = 103
  REQUIRE Pair2(0, AddressOf C, AddressOf AB) = 410
  ACCEPT
END VALIDATOR|})
    [ ("ok", ctx ()) ]
    []

(* ---- Guardrails for the new surface ---------------------------------- *)

let test_wave4b_guardrails _ =
  ignore
    (expect_error ~code:"ABAS-E2301" ~filename:"g.abas"
       (wrap
          {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Xs AS LIST OF Integer = LIST_NIL(Integer)
  FOR EACH X IN Xs FROM Xs
    ACCEPT
  NEXT
END VALIDATOR|}));
  ignore
    (expect_error ~code:"ABAS-E2303" ~filename:"g.abas"
       (wrap
          {|
VALIDATOR Main SPENDING CONTEXT Ctx
  DIM Xs AS LIST OF Integer = SELECT Xs
  ACCEPT
END VALIDATOR|}))

(* ABAS-E2315: SELECT LIST over a MAP ledger view is a clean frontend
   refusal, not a backend CIR-E-TYPE leak. *)
let test_select_list_map_view _ =
  ignore
    (expect_error ~code:"ABAS-E2315" ~filename:"slm.abas"
       (wrap
          {|
VALIDATOR Main SPENDING CONTEXT Ctx
  SELECT LIST TxWithdrawals
    CASE EMPTY
      REQUIRE TRUE
    CASE CONS Hd, Tl
      REQUIRE TRUE
  END SELECT
  ACCEPT
END VALIDATOR|}));
  (* The [ViewV] form: a map view bound through a view-typed parameter
     reaches [lower_matchlist] as [IR.TMap] and must refuse in the
     frontend, not leak a backend [CIR-E-TYPE]. *)
  ignore
    (expect_error ~code:"ABAS-E2315" ~filename:"slm2.abas"
       (wrap
          {|
FUNCTION CountW(Ws AS RedeemerList) AS Integer
  DIM N AS Integer = 0
  SELECT LIST Ws
    CASE EMPTY
      N = 0
    CASE CONS Hd, Tl
      N = 1
  END SELECT
  RETURN N
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE CountW(Ctx.Redeemers) = 0
  ACCEPT
END VALIDATOR|}))

let suite =
  "adabasic_wave4b"
  >::: [
         "validity-fences" >:: test_validity_fences;
         "validity-rejections" >:: test_validity_rejections;
         "byte-comparisons" >:: test_byte_comparisons;
         "ledger-collections" >:: test_ledger_collections;
         "list-ops" >:: test_list_ops;
         "map-at" >:: test_map_at;
         "map-at-withdrawals" >:: test_map_at_withdrawals;
         "fold-tree" >:: test_fold_tree;
         "callbacks" >:: test_callbacks;
         "callback-name-collision" >:: test_callback_name_collision;
         "view-name-collision" >:: test_view_name_collision;
         "callback-bound-key" >:: test_callback_bound_key;
         "wave4b-guardrails" >:: test_wave4b_guardrails;
         "select-list-map-view" >:: test_select_list_map_view;
       ]

let () = run_test_tt_main suite
