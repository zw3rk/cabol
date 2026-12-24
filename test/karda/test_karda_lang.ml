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
    (src "% 5");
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

(** Wave 3e: bytewise order comparisons and the adjacent-pair scan. *)
let bytes_prelude =
  "imports:`PlutusV3;\n\
   P: PlutusV3.constr[0; `a`b ! (`bytes;`bytes)];\n\
   L: PlutusV3.constr[0; `xs ! (PlutusV3.list[`bytes])];\n"

let bytes_src body =
  bytes_prelude ^ "p: {[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[P; `data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let list_src body =
  bytes_prelude ^ "p: {[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[L; `data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let ab a b = uC 0 [ uB a; uB b ]
let lxs xs = uC 0 [ uL (List.map uB xs) ]

let test_bytes_order _ =
  (* Strict and non-strict accept the ordered pair, refuse the flip. *)
  let p = progs (bytes_src "(d.a < d.b) & (d.a <= d.b)") in
  check_accept ~label:"bytes order accept" p
    (ctx ~datum:(ab (Bytes.of_string "a") (Bytes.of_string "b")) ());
  check_reject ~label:"bytes order flip" p
    (ctx ~datum:(ab (Bytes.of_string "b") (Bytes.of_string "a")) ());
  (* Equal strings: <= holds, < refuses. *)
  let q = progs (bytes_src "d.a <= d.b") in
  check_accept ~label:"bytes order equal-le" q
    (ctx ~datum:(ab (Bytes.of_string "ab") (Bytes.of_string "ab")) ());
  let r = progs (bytes_src "d.a < d.b") in
  check_reject ~label:"bytes order equal-lt" r
    (ctx ~datum:(ab (Bytes.of_string "ab") (Bytes.of_string "ab")) ());
  (* Shorter-is-prefix sorts first, whatever the integer reading says. *)
  let s = progs (bytes_src "d.a < d.b") in
  check_accept ~label:"bytes order prefix" s
    (ctx ~datum:(ab (Bytes.of_string "a") (Bytes.of_string "ab")) ());
  (* Lexicographic, not integer: "b" (0x62) > "aa" (0x6161). *)
  check_reject ~label:"bytes order not-integer" s
    (ctx ~datum:(ab (Bytes.of_string "b") (Bytes.of_string "aa")) ())

let test_bytes_order_vector _ =
  (* Elementwise >= over the signatory vector feeds the positional
     first-match: the head of the (>= s) suffix must be s itself. *)
  let p = progs (bytes_src "((tx.sigs @ (*& (tx.sigs >= d.a))) = d.a)") in
  let k1 = Bytes.of_string "K1" and k2 = Bytes.of_string "K2" in
  check_accept ~label:"bytes vector positional" p
    (ctx ~datum:(ab k1 k1) ~sigs:[ k1; k2 ] ());
  check_reject ~label:"bytes vector displaced" p
    (ctx ~datum:(ab k1 k1) ~sigs:[ k2; k1 ] ())

let test_pair_scan _ =
  let p = progs (list_src "&/ {[a;b] a <= b}' d.xs") in
  let sorted = List.map Bytes.of_string [ "K1"; "K2"; "K3" ]
  and dup = List.map Bytes.of_string [ "K1"; "K1"; "K2" ]
  and single = [ Bytes.of_string "K9" ]
  and flipped = List.map Bytes.of_string [ "K1"; "K3"; "K2" ] in
  check_accept ~label:"pair scan sorted" p (ctx ~datum:(lxs sorted) ());
  check_accept ~label:"pair scan duplicates" p (ctx ~datum:(lxs dup) ());
  check_accept ~label:"pair scan empty" p (ctx ~datum:(lxs []) ());
  check_accept ~label:"pair scan single" p (ctx ~datum:(lxs single) ());
  check_reject ~label:"pair scan flipped" p (ctx ~datum:(lxs flipped) ());
  (* The existential pair scan stays out of the subset. *)
  let d = compile_error (list_src "|/ {[a;b] a <= b}' d.xs") in
  assert_equal ~msg:"existential pair scan code" ~printer:Fun.id "KARD-E1010"
    d.D.code;
  (* A bare two-parameter each (outside &/) explains itself. *)
  let d2 = compile_error (list_src "{[a;b] a <= b}' d.xs") in
  assert_equal ~msg:"bare pair each code" ~printer:Fun.id "KARD-E1010"
    d2.D.code

(** Wave 3e: concatenation and order-restoring folds. *)
let b = Bytes.of_string

let blob_src body =
  bytes_prelude
  ^ "W: PlutusV3.constr[0; `xs`want ! (PlutusV3.list[`bytes];`bytes)];\n\
     p: {[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[W; `data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let pair_src body =
  bytes_prelude
  ^ "Q: PlutusV3.constr[0; `ps`want ! (PlutusV3.list[P];`bytes)];\n\
     p: {[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[Q; `data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let test_concat_fold _ =
  let q = progs (blob_src "(,/ d.xs) = d.want") in
  let cat xs =
    uC 0 [ uL (List.map (fun x -> uB (b x)) xs); uB (b (String.concat "" xs)) ]
  in
  check_accept ~label:"concat fold" q
    (ctx ~datum:(cat [ "K1"; "K2"; "K3" ]) ());
  check_accept ~label:"concat fold empty" q (ctx ~datum:(cat []) ());
  check_reject ~label:"concat fold mismatch" q
    (ctx ~datum:(uC 0 [ uL (List.map (fun x -> uB (b x)) [ "K1"; "K2"; "K3" ]); uB (b "K1K3") ]) ())

let test_take_concat _ =
  let r = progs (blob_src "(PlutusV3.takeConcat[2; {[x] x}; d.xs]) = d.want") in
  let cat2 xs =
    uC 0 [ uL (List.map (fun x -> uB (b x)) xs); uB (b (String.concat "" xs)) ]
  in
  check_accept ~label:"takeConcat first two" r
    (ctx
       ~datum:
         (uC 0
            [ uL (List.map (fun x -> uB (b x)) [ "K1"; "K2"; "K3" ]); uB (b "K1K2") ])
       ());
  check_accept ~label:"takeConcat over-take takes all" r
    (ctx ~datum:(cat2 [ "K1"; "K2" ]) ());
  check_reject ~label:"takeConcat drops the tail" r
    (ctx ~datum:(cat2 [ "K1"; "K2"; "K3" ]) ());
  let r0 = progs (blob_src "(PlutusV3.takeConcat[0; {[x] x}; d.xs]) = d.want") in
  check_accept ~label:"takeConcat zero" r0
    (ctx ~datum:(uC 0 [ uL (List.map (fun x -> uB (b x)) [ "K1"; "K2" ]); uB (b "") ]) ());
  let rn =
    progs (blob_src "(PlutusV3.takeConcat[(0 - 2); {[x] x}; d.xs]) = d.want")
  in
  check_accept ~label:"takeConcat negative takes nothing" rn
    (ctx ~datum:(uC 0 [ uL (List.map (fun x -> uB (b x)) [ "K1"; "K2" ]); uB (b "") ]) ())

let test_sorted_concat _ =
  let q =
    progs
      (pair_src
         "(PlutusV3.sortedConcat[{[x;y] x.a <= y.a}; {[e] e.a}; d.ps]) = d.want")
  in
  let pack ps want =
    uC 0 [ uL (List.map (fun (a, x) -> uC 0 [ uB a; uB x ]) ps); uB (b want) ]
  in
  check_accept ~label:"sortedConcat sorted" q
    (ctx ~datum:(pack [ (b "K1", b "x"); (b "K2", b "y") ] "K1K2") ());
  check_accept ~label:"sortedConcat descending" q
    (ctx ~datum:(pack [ (b "K2", b "y"); (b "K1", b "x") ] "K1K2") ());
  check_accept ~label:"sortedConcat duplicates later-first" q
    (ctx
       ~datum:
         (pack [ (b "K1", b "x"); (b "K1", b "y"); (b "K2", b "z") ] "K1K1K2")
       ());
  check_reject ~label:"sortedConcat wrong order" q
    (ctx ~datum:(pack [ (b "K2", b "y"); (b "K1", b "x") ] "K2K1") ())

let test_whole_outputs _ =
  (* Bare [tx.out] exposes each output as Data; serialising the first
     one round-trips a non-empty byte string. *)
  let p =
    progs
      (bytes_src
         "(#(PlutusV3.takeConcat[1; {[o] PlutusV3.serialise[o]}; tx.out])) > 0")
  in
  check_accept ~label:"whole outputs serialise" p
    (ctx ~datum:(uC 0 [ uB (b "a"); uB (b "b") ]) ~outputs:[ pay ben 3 ] ())

(** Wave 4A defect 6a: a bare Boolean statement is a guard and must
    be enforced; a bare non-Boolean statement is refused instead of
    being silently discarded. *)
let test_bare_guard _ =
  let p = progs (bytes_src "(2 < #d.a); ((2 # d.a) = d.b)") in
  check_accept ~label:"bare guard holds" p
    (ctx ~datum:(ab (b "abcdef") (b "ab")) ());
  (* Guard false (length 1) but take/equality true: must reject. *)
  check_reject ~label:"bare guard enforced" p
    (ctx ~datum:(ab (b "a") (b "a")) ());
  let d = compile_error (blob_src "d.xs; TRUE") in
  assert_equal ~msg:"bare non-boolean code" ~printer:Fun.id "KARD-E1061" d.D.code

(** Wave 4A defect 6b (owner decision 5A): byte-string take/drop
    clamp to the length and accept negative counts (from the end).
    5B (authentic-K cyclic take) was prototyped and measured:
    +256% FLAT bytes / +169% CPU on the common dynamic-count case
    at -O3, which the optimizer cannot remove, so 5A ships. *)
let test_take_drop_bytes _ =
  let cell label body ~accepts ~rejects =
    let p = progs (bytes_src body) in
    List.iter
      (fun (a, bb) ->
        check_accept ~label:(label ^ " accept") p (ctx ~datum:(ab (b a) (b bb)) ()))
      accepts;
    List.iter
      (fun (a, bb) ->
        check_reject ~label:(label ^ " reject") p (ctx ~datum:(ab (b a) (b bb)) ()))
      rejects
  in
  cell "take-positive" "(2 # d.a) = d.b"
    ~accepts:[ ("abcdef", "ab") ] ~rejects:[ ("abcdef", "abc") ];
  cell "take-overtake-clamps" "(9 # d.a) = d.b"
    ~accepts:[ ("abcdef", "abcdef") ] ~rejects:[ ("abcdef", "abcd") ];
  cell "take-zero" "(0 # d.a) = d.b"
    ~accepts:[ ("abcdef", "") ] ~rejects:[ ("abcdef", "a") ];
  cell "take-negative" "((0 - 2) # d.a) = d.b"
    ~accepts:[ ("abcdef", "ef") ] ~rejects:[ ("abcdef", "ab") ];
  cell "take-negative-overtake" "((0 - 9) # d.a) = d.b"
    ~accepts:[ ("abcdef", "abcdef") ] ~rejects:[ ("abcdef", "bcdef") ];
  cell "drop-positive" "(2 _ d.a) = d.b"
    ~accepts:[ ("abcdef", "cdef") ] ~rejects:[ ("abcdef", "ab") ];
  cell "drop-overtake-clamps" "(9 _ d.a) = d.b"
    ~accepts:[ ("abcdef", "") ] ~rejects:[ ("abcdef", "f") ];
  cell "drop-zero" "(0 _ d.a) = d.b"
    ~accepts:[ ("abcdef", "abcdef") ] ~rejects:[ ("abcdef", "bcdef") ];
  cell "drop-negative" "((0 - 2) _ d.a) = d.b"
    ~accepts:[ ("abcdef", "abcd") ] ~rejects:[ ("abcdef", "cdef") ];
  cell "drop-negative-overtake" "((0 - 9) _ d.a) = d.b"
    ~accepts:[ ("abcdef", "") ] ~rejects:[ ("abcdef", "a") ]

let suite =
  "karda_lang"
  >::: [ "masked-vector" >:: test_masked_vector; "masked-sum" >:: test_masked_sum;
         "count-of-ones" >:: test_count_of_ones; "all-any" >:: test_all_any;
         "each" >:: test_each; "scan" >:: test_scan;
         "dict-update-match" >:: test_dict_update_and_match;
         "multiway-tag" >:: test_multiway_tag; "arith-cond" >:: test_arith_and_cond;
         "fences" >:: test_fences; "input-columns" >:: test_input_columns;
         "bytes-order" >:: test_bytes_order;
         "bytes-order-vector" >:: test_bytes_order_vector;
         "pair-scan" >:: test_pair_scan;
         "concat-fold" >:: test_concat_fold;
         "take-concat" >:: test_take_concat;
         "sorted-concat" >:: test_sorted_concat;
         "whole-outputs" >:: test_whole_outputs;
         "refusals" >:: test_refusals; "precedence" >:: test_precedence;
         "bare-guard" >:: test_bare_guard;
         "take-drop-bytes" >:: test_take_drop_bytes ]


let () = run_test_tt_main suite
