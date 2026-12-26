(** Karda paradigm-guardrail regression tests (OPEN-WORLD-GOLDEN-SPEC.md §3).

    Pins the Karda column of the guardrail matrix on the real route
    ([Karda.compile_source] and the [karda check] CLI):

    - the SQL / q English words [select from where by group order join
      table row schema in] are hard-refused with a located [KARD-E1008] in
      EVERY spelling (lower, UPPER, Mixed). [where] carries the migration
      hint to [xs @ & mask] / [+/ xs * mask]; [in] the hint to [?] against
      [#]. The q verbs [first] / [count] are not defined (unbound, with the
      hint to [*] / [#]);
    - the sanctioned K spellings of the same ideas compile: masked sums
      [+/ v * m], filtered vectors [xs @ & mask], membership
      [(xs ? y) < #xs], and the field names [tx.in.*] / [tx.out.*] (an
      attached path segment is a field, not a bare word);
    - cross-paradigm drift tokens ([==], [&&], [||], [!=], [:=], [{ }] C
      blocks, [IF ... THEN]) do not parse as Karda. *)

open OUnit2
open Karda_test_support

let wrap_expr expr =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[tx;d;r;own]";
      "  " ^ expr ^ " };";
      "validator: PlutusV3.spending[`data; `data; p];";
      "PlutusV3.export[`validator; validator];" ]

let words =
  [ "select"; "from"; "where"; "by"; "group"; "order"; "join"; "table"; "row";
    "schema"; "in" ]

let spellings w =
  [ w; String.uppercase_ascii w; String.capitalize_ascii w;
    String.mapi (fun i c -> if i mod 2 = 0 then Char.uppercase_ascii c else c) w ]

let assert_refused ~label ?hint src =
  let d = compile_error ~path:(label ^ ".karda") src in
  assert_equal ~msg:(label ^ ": code") ~printer:Fun.id "KARD-E1008" d.D.code;
  (match d.D.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int 3 loc.D.line_start
  | None -> assert_failure (label ^ ": not located"));
  match hint with
  | None -> ()
  | Some h ->
      let all = d.D.message ^ " " ^ Option.value ~default:"" d.D.help in
      assert_bool (label ^ ": hint " ^ h ^ " in: " ^ all) (includes all h)

let test_sql_words _ =
  List.iter
    (fun w ->
      List.iter
        (fun sp ->
          let hint =
            match w with
            | "where" -> Some "xs @ & mask"
            | "in" -> Some "(xs ? x) < #xs"
            | _ -> None
          in
          assert_refused ~label:("word-" ^ sp) ?hint
            (wrap_expr (sp ^ " tx.sigs")))
        (spellings w))
    words

let test_where_hint_sum _ =
  assert_refused ~label:"where-sum" ~hint:"+/ xs * mask"
    (wrap_expr "tx.out.lovelace where tx.out.pkh = own")

let test_infix_in _ =
  assert_refused ~label:"infix-in" ~hint:"?"
    (wrap_expr "0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3 in tx.sigs")

let test_q_verbs_are_unbound _ =
  List.iter
    (fun w ->
      let d = compile_error (wrap_expr (w ^ " tx.sigs")) in
      assert_equal ~msg:(w ^ ": unbound") ~printer:Fun.id "KARD-E1011" d.D.code;
      assert_bool (w ^ ": names the K verb")
        (includes (Option.value ~default:"" d.D.help) "pure K"))
    [ "first"; "count" ]

let compiles ~label src =
  match Cabol_karda.Karda.compile_source ~path:(label ^ ".karda") src with
  | Error ds -> assert_failure (label ^ ": " ^ diag_text ds)
  | Ok out ->
      assert_bool (label ^ ": artifacts") (out.Cabol_backend.Compile.artifacts <> None)

let test_k_spellings_compile _ =
  List.iter
    (fun (label, expr) -> compiles ~label (wrap_expr expr))
    [ ("masked-sum", "(+/ tx.out.lovelace * tx.out.pkh = own) >= 1");
      ("filtered-vector", "(+/ tx.out.lovelace @ & tx.out.pkh = own) >= 1");
      ("membership", "(tx.sigs ? own) < #tx.sigs");
      ("input-columns", "(+/ tx.in.lovelace * tx.in.pkh = own) >= 0");
      ("count-of-ones", "1 = (#& tx.out.pkh = own)");
      ("all-any", "(&/ tx.out.lovelace > 0) | |/ tx.out.lovelace = 0") ]

let test_path_segments_are_fields _ =
  (* `tx.in` / `tx.out` / `tx.ref` carry bare-word spellings only as
     attached field segments; the guard is on bare words. *)
  compiles ~label:"tx-in-field" (wrap_expr "(+/ tx.in.lovelace) >= 0");
  (* A dictionary key symbol is data, not a query word. *)
  compiles ~label:"symbol-key"
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "Rec: PlutusV3.constr[0; `from`to ! (`int;`int)];";
         "p:{[tx;d;r;own] d.from < d.to};";
         "validator: PlutusV3.spending[Rec; `data; p];";
         "PlutusV3.export[`validator; validator];" ])

let test_drift_tokens_do_not_parse _ =
  List.iter
    (fun (label, expr) ->
      let d = compile_error ~path:(label ^ ".karda") (wrap_expr expr) in
      assert_bool
        (label ^ ": refused, got " ^ d.D.code)
        (List.mem d.D.code
           [ "KARD-E1001"; "KARD-E1002"; "KARD-E1009"; "KARD-E1010"; "KARD-E1011" ]))
    [ ("double-eq", "1 == 1"); ("c-and", "1b && 1b"); ("c-or", "1b || 0b");
      ("c-neq", "1 != 2"); ("pascal-assign", "x := 1");
      ("basic-if", "IF 1b THEN 1b") ]

(* ---- the real CLI -------------------------------------------------- *)

let karda_exe =
  List.find_opt Sys.file_exists
    [ "../../src/karda/karda_main.exe";
      Filename.concat project_root "_build/default/src/karda/karda_main.exe" ]

let run_cli args src =
  match karda_exe with
  | None -> skip_if true "karda_main.exe not built"; (0, "", "")
  | Some exe ->
      let path = Filename.temp_file "w0_karda_" ".karda" in
      let oc = open_out_bin path in
      output_string oc src;
      close_out oc;
      let out_path = Filename.temp_file "w0_out_" ".txt" in
      let err_path = Filename.temp_file "w0_err_" ".txt" in
      let fd p = Unix.openfile p [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in
      let ofd = fd out_path and efd = fd err_path in
      let pid =
        Unix.create_process exe (Array.of_list ((exe :: args) @ [ path ])) Unix.stdin ofd efd
      in
      Unix.close ofd;
      Unix.close efd;
      let _, status = Unix.waitpid [] pid in
      let code = match status with Unix.WEXITED c -> c | _ -> 255 in
      let o = read_file out_path and e = read_file err_path in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ path; out_path; err_path ];
      (code, o, e)

let test_cli_refusals _ =
  List.iter
    (fun w ->
      let code, _, stderr = run_cli [ "check" ] (wrap_expr (w ^ " tx.sigs")) in
      assert_bool (w ^ ": nonzero exit") (code <> 0);
      assert_bool (w ^ ": KARD-E1008 on stderr: " ^ stderr) (includes stderr "KARD-E1008"))
    [ "SELECT"; "where"; "In" ];
  let code, _, stderr = run_cli [ "check" ] (wrap_expr "tx.out.lovelace where tx.sigs") in
  assert_bool "where: exit" (code <> 0);
  assert_bool "where: hint" (includes stderr "xs @ & mask")

let test_cli_positive _ =
  let code, _, stderr =
    run_cli [ "check" ] (wrap_expr "(tx.sigs ? own) < #tx.sigs")
  in
  assert_equal ~msg:("membership check: " ^ stderr) ~printer:string_of_int 0 code

(* 0.9.2 R2 membership-fusion identity: the find side over the input asset
   column and the count side over the output asset column both used to
   carry vkey "asset", so `(inputs ? y) < #outputs` fused into a cross-list
   membership (found-in-inputs compared against the output count). The
   fused identity is now collection-qualified and structural: the
   cross-list shape is refused with KARD-E1027, while the same-list asset
   membership still compiles. *)
let test_membership_fusion_cross_list _ =
  let d =
    compile_error
      ~path:"membership-cross-list-asset.karda"
      (wrap_expr "(((tx.in.asset . (own;own)) ? 1) < #(tx.out.asset . (own;own)))")
  in
  assert_equal ~msg:"cross-list asset membership: code" ~printer:Fun.id
    "KARD-E1027" d.D.code;
  compiles ~label:"membership-same-list-asset"
    (wrap_expr "(((tx.out.asset . (own;own)) ? 1) < #(tx.out.asset . (own;own)))");
  compiles ~label:"membership-same-list-input-asset"
    (wrap_expr "(((tx.in.asset . (own;own)) ? 1) < #(tx.in.asset . (own;own)))")

(* 0.9.3: two distinct UNNAMED computed lists (the same output asset
   column queried under different policies) must not fuse as
   membership sides. Both used to shape to the catch-all ["x"], so
   the cross-policy membership below compiled; with
   constructor-tagged shapes it is refused KARD-E1027, while the
   same-list form compiles. *)
let test_membership_fusion_distinct_unnamed _ =
  let pol = "0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3" in
  let d =
    compile_error
      ~path:"membership-distinct-unnamed.karda"
      (wrap_expr
         (Printf.sprintf
            "(((tx.out.asset . (%s;own)) ? 1) < #(tx.out.asset . (own;own)))"
            pol))
  in
  assert_equal ~msg:"distinct unnamed lists do not fuse: code"
    ~printer:Fun.id "KARD-E1027" d.D.code;
  compiles ~label:"membership-same-unnamed-list"
    (wrap_expr
       (Printf.sprintf
          "(((tx.out.asset . (%s;own)) ? 1) < #(tx.out.asset . (%s;own)))"
          pol pol))

let suite =
  "w0_karda_guardrails"
  >::: [ "sql-words-every-case" >:: test_sql_words;
         "where-hint-sum" >:: test_where_hint_sum;
         "infix-in" >:: test_infix_in;
         "q-verbs-unbound" >:: test_q_verbs_are_unbound;
         "k-spellings-compile" >:: test_k_spellings_compile;
         "path-segments-are-fields" >:: test_path_segments_are_fields;
         "drift-tokens" >:: test_drift_tokens_do_not_parse;
         "membership-fusion-cross-list" >:: test_membership_fusion_cross_list;
         "membership-distinct-unnamed-lists" >:: test_membership_fusion_distinct_unnamed;
         "cli-refusals" >:: test_cli_refusals;
         "cli-positive" >:: test_cli_positive ]

let () = run_test_tt_main suite
