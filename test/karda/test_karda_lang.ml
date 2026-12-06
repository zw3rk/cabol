(** Wave 2d — the K3/K4 language itself.

    Behaviour (run under pluc at [-O3] and the labelled [-O1] build) of the
    vector / dictionary algebra: masked vectors [xs @ & mask], masked sums
    [+/ v * m], counts of ones [#& m], all / any [&/ |/], [each] lambdas,
    scans, dictionary update and deep match [~], multi-arm conditionals and
    tag refinement. Then the located refusals of the static checker
    (shapes, ranks, the fail-closed unique-find rule, drift). *)

open OUnit2
open Karda_test_support

let ben = Bytes.make 28 'b'
let other = Bytes.make 28 'o'

let prelude =
  "imports:`PlutusV3;\n\
   ben: 0x" ^ hex_of_bytes ben ^ ";\n\
   Rec: PlutusV3.constr[0; `a`b ! (`int;`int)];\n\
   Tri: PlutusV3.variant[`One`Two`Three ! (PlutusV3.constr[0; `x ! `int]; PlutusV3.constr[1; `y ! `int]; PlutusV3.constr[2; ()!()])];\n"

(** A spending validator whose logic is [body] over datum [dty] (default
    raw data), with one body line (line 6). *)
let src ?(dty = "`data") ?(rty = "`data") ?(params = "tx;d;r;own") body =
  prelude ^ "p: {[" ^ params ^ "]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[" ^ dty ^ "; " ^ rty ^ "; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let body_line = 6

let pay who n = txout (addr_pkh who) n [] None

let ctx ?(datum = uI 0) ?(redeemer = uI 0) ?(outputs = []) ?(inputs = [ spent_input ])
    ?(sigs = []) ?(range = range_all) () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(script_info ~datum SC.Spending 2) ()

let probe ?dty ?rty ?params body ~accept:oks ~reject:bad =
  let p = progs (src ?dty ?rty ?params body) in
  List.iteri (fun i c -> check_accept ~label:(Printf.sprintf "%s [accept %d]" body i) p c) oks;
  List.iteri
    (fun i c -> check_reject ~expect:[ req_fail ] ~label:(Printf.sprintf "%s [reject %d]" body i) p c)
    bad

let test_masked_vector _ =
  probe "(+/ tx.out.lovelace @ & tx.out.pkh = ben) = 7"
    ~accept:[ ctx ~outputs:[ pay ben 3; pay other 5; pay ben 4 ] () ]
    ~reject:[ ctx ~outputs:[ pay ben 3; pay ben 3 ] (); ctx ~outputs:[] () ]

let test_masked_sum _ =
  probe "(+/ tx.out.lovelace * tx.out.pkh = ben) >= 10"
    ~accept:[ ctx ~outputs:[ pay ben 6; pay ben 6 ] () ]
    ~reject:[ ctx ~outputs:[ pay ben 6; pay other 99 ] () ]

let test_count_of_ones _ =
  probe "2 = (#& tx.out.pkh = ben)"
    ~accept:[ ctx ~outputs:[ pay ben 1; pay other 1; pay ben 1 ] () ]
    ~reject:[ ctx ~outputs:[ pay ben 1 ] (); ctx ~outputs:[ pay ben 1; pay ben 1; pay ben 1 ] () ]

let test_all_any _ =
  probe "(&/ tx.out.lovelace > 0) & |/ tx.out.lovelace > 4"
    ~accept:[ ctx ~outputs:[ pay ben 1; pay other 5 ] () ]
    ~reject:[ ctx ~outputs:[ pay ben 1; pay other 2 ] (); ctx ~outputs:[ pay ben 0; pay other 9 ] () ]

let test_each _ =
  probe "(+/ {[x] x * 2}' tx.out.lovelace) = 14"
    ~accept:[ ctx ~outputs:[ pay ben 3; pay other 4 ] () ]
    ~reject:[ ctx ~outputs:[ pay ben 3 ] () ]

let test_scan _ =
  (* Prefix sum up to the unique output paid to ben. *)
  probe
    "cidx: & tx.out.pkh = ben; ok: $[1 = #cidx; [ci: *cidx; ((+\\ tx.out.lovelace) @ ci) = 12]; 0b]; ok"
    ~accept:[ ctx ~outputs:[ pay other 5; pay other 3; pay ben 4; pay other 100 ] () ]
    ~reject:[ ctx ~outputs:[ pay other 5; pay ben 4 ] () ]

let test_dict_update_and_match _ =
  (* d' = d , (`b ! 9) matched against the literal (`a`b ! (1;9)). *)
  probe ~dty:"Rec" "(d , (`b ! 9)) ~ (`a`b ! (1;9))"
    ~accept:[ ctx ~datum:(uC 0 [ uI 1; uI 5 ]) () ]
    ~reject:[ ctx ~datum:(uC 0 [ uI 2; uI 5 ]) () ];
  (* `=` is atomic; fields compare as atoms. *)
  probe ~dty:"Rec" "(d.a = 1) & d.b = 5"
    ~accept:[ ctx ~datum:(uC 0 [ uI 1; uI 5 ]) () ]
    ~reject:[ ctx ~datum:(uC 0 [ uI 1; uI 6 ]) () ]

let test_multiway_tag _ =
  probe ~dty:"Tri" "$[d.tag ~ `One; d.x > 0; d.tag ~ `Two; d.y = 7; 1b]"
    ~accept:
      [ ctx ~datum:(uC 0 [ uI 3 ]) (); ctx ~datum:(uC 1 [ uI 7 ]) ();
        ctx ~datum:(uC 2 []) () ]
    ~reject:[ ctx ~datum:(uC 0 [ uI 0 ]) (); ctx ~datum:(uC 1 [ uI 8 ]) () ]

let test_arith_and_cond _ =
  probe ~dty:"`int" ~rty:"`int" "$[r > 100; (d * 2) = r; (d - r) = 1]"
    ~accept:[ ctx ~datum:(uI 60) ~redeemer:(uI 120) (); ctx ~datum:(uI 5) ~redeemer:(uI 4) () ]
    ~reject:[ ctx ~datum:(uI 60) ~redeemer:(uI 121) (); ctx ~datum:(uI 5) ~redeemer:(uI 9) () ]

let test_fences _ =
  probe "(tx.valid.from >= 100) & tx.valid.before < 200"
    ~accept:[ ctx ~range:(interval (bound (finite 100) true) (bound (finite 199) true)) () ]
    ~reject:
      [ ctx ~range:(interval (bound (finite 100) true) (bound (finite 200) true)) ();
        ctx ~range:(interval (bound (finite 99) true) (bound (finite 150) true)) ();
        ctx ~range:range_all () ];
  (* Flipped operands read the same fence. *)
  probe "(100 <= tx.valid.from) & 200 > tx.valid.before"
    ~accept:[ ctx ~range:(interval (bound (finite 100) true) (bound (finite 199) true)) () ]
    ~reject:[ ctx ~range:range_all () ]

let test_input_columns _ =
  let inp lov who = txin 0 (txout (addr_pkh who) lov [] None) in
  probe "(+/ tx.in.lovelace * tx.in.pkh = ben) = 9"
    ~accept:[ ctx ~inputs:[ spent_input; inp 4 ben; inp 5 ben; inp 7 other ] () ]
    ~reject:[ ctx ~inputs:[ spent_input; inp 4 ben ] () ]

(* ---- located refusals ---------------------------------------------- *)

let refuses ?(line = body_line) ~code ?(contains = "") label source =
  let d = compile_error ~path:(label ^ ".karda") source in
  assert_equal ~msg:(label ^ ": code (" ^ d.D.message ^ ")") ~printer:Fun.id code d.D.code;
  (match d.D.primary with
  | Some loc -> assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line loc.D.line_start
  | None -> assert_failure (label ^ ": no location"));
  assert_bool (label ^ ": message mentions " ^ contains ^ ": " ^ d.D.message)
    (contains = "" || includes (d.D.message ^ Option.value ~default:"" d.D.help) contains)

let test_refusals _ =
  refuses ~code:"KARD-E1051" ~contains:"unique" "unguarded-first"
    (src "cidx: & tx.out.pkh = ben; ci: *cidx; 1b");
  refuses ~code:"KARD-E1050" "guard-not-must-true"
    (src "cidx: & tx.out.pkh = ben; ok: $[1 = #cidx; [ci: *cidx; 1b]; 0b]; ok | 0b");
  refuses ~code:"KARD-E1050" ~contains:"0b" "guard-else-not-false"
    (src "cidx: & tx.out.pkh = ben; ok: $[1 = #cidx; [ci: *cidx; 1b]; 1b]; ok");
  refuses ~code:"KARD-E1041" "variant-field-needs-tag"
    (src ~dty:"Tri" "d.x > 0");
  refuses ~code:"KARD-E1028" "equals-on-records"
    (src ~dty:"Rec" "d = d");
  refuses ~code:"KARD-E1029" "misaligned-vectors"
    (src "1 <= +/ (tx.out.lovelace * tx.sigs = ben)");
  refuses ~code:"KARD-E1034" ~line:5 ~contains:"unknown type" "bad-type-symbol"
    (prelude ^ "Bad: PlutusV3.constr[0; `a ! `float];\n");
  refuses ~code:"KARD-E1012" "unknown-column"
    (src "(+/ tx.out.fee) > 0");
  refuses ~code:"KARD-E1021" ~contains:"upper bound" "validity-direction"
    (src "tx.valid.before >= 5");
  refuses ~code:"KARD-E1010" "verb-outside-subset"
    (src "1 ^ 2");
  refuses ~code:"KARD-E1014" ~line:7 "lambda-arity"
    (prelude ^ "f: {[a;b] a > 0};\np: {[tx;d;r;own]\n  f[1] };\n"
     ^ "validator: PlutusV3.spending[`data; `data; p];\n"
     ^ "PlutusV3.export[`validator; validator];\n");
  refuses ~code:"KARD-E1011" "unbound" (src "nope > 1");
  refuses ~code:"KARD-E1031" "record-literal-missing-field"
    (src ~dty:"Rec" "d ~ (`a ! 1)");
  refuses ~code:"KARD-E1023" ~line:5 "logic-not-boolean" (src "1 + 2");
  refuses ~code:"KARD-E1060" ~line:2 "no-export"
    "imports:`PlutusV3;\nv: PlutusV3.spending[`data; `data; {[tx;d;r;own] 1b}];\n";
  refuses ~code:"KARD-E1002" "parse-error" (src "(1 + ");
  refuses ~code:"KARD-E1001" "lex-error" (src "1 @@ ~ ?? $$ \x01")

(** Parse-level structure: the documented evaluation order. *)
let test_precedence _ =
  let module A = Cabol_karda.Karda_ast in
  let parse s =
    match
      (Cabol_karda.Karda_parse.parse_module ~path:"t.karda" ("imports:`P;\n" ^ s ^ ";")).A.stmts
    with
    | [ e ] -> e
    | _ -> assert_failure "one statement expected"
  in
  (* Right to left: x * (y = z). *)
  (match parse "a: +/ x * y = z" with
  | A.Assign (_, A.Derived ("+", "/", A.Dyad ("*", _, A.Dyad ("=", _, _, _), _), _), _) -> ()
  | _ -> assert_failure "+/ x * y = z must read +/ (x * (y = z))");
  (* & and | between whole terms bind loosest and associate left. *)
  (match parse "a: x >= 1 & y >= 2 | z" with
  | A.Assign (_, A.Dyad ("|", A.Dyad ("&", A.Dyad (">=", _, _, _), A.Dyad (">=", _, _, _), _), _, _), _) -> ()
  | _ -> assert_failure "comparisons group under & and |");
  (* A leading & is the K monad. *)
  (match parse "a: & x = y" with
  | A.Assign (_, A.Monad ("&", A.Dyad ("=", _, _, _), _), _) -> ()
  | _ -> assert_failure "& x = y must read & (x = y)")

let suite =
  "karda_lang"
  >::: [ "masked-vector" >:: test_masked_vector; "masked-sum" >:: test_masked_sum;
         "count-of-ones" >:: test_count_of_ones; "all-any" >:: test_all_any;
         "each" >:: test_each; "scan" >:: test_scan;
         "dict-update-match" >:: test_dict_update_and_match;
         "multiway-tag" >:: test_multiway_tag; "arith-cond" >:: test_arith_and_cond;
         "fences" >:: test_fences; "input-columns" >:: test_input_columns;
         "refusals" >:: test_refusals; "precedence" >:: test_precedence ]

let () = run_test_tt_main suite
