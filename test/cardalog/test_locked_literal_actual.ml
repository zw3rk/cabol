(* Lane 94 r21 (review r16 N4): a compiler crash is never acceptable.

   A `pkh('…')` literal actual reaching an `=` in the callee crashed the
   locked lowering (`Assertion failed` in `lower_equal`'s `ground`,
   `locked_lower_common.ml`): the ground-literal arm asserted on `A_pkh`.
   The program must either compile with the source-semantics value (a
   literal actual is a bound value, so `K = <key>` binds `K` to that key)
   or refuse with a located error if the shape is genuinely unsupported.
   The fix lowers the `A_pkh` side through `term_of_literal` (the value);
   these cells pin the value at default and -O1 with the pinned pluc.

   Value cells (the four N4 reproducers): a per-key count/sum over `q`
   aliased to the called key, called with the `aa…` key literal. The
   oracle is the program text: accept exactly when key `aa…` holds enough
   distinct amounts (count >= 2; sum >= 11 over the amount set).

   Refusal cells: every other literal shape at a callee position keeps a
   located diagnostic (atom/tuple/int-at-key/bad-hex actuals, atom in `=`,
   key literal in a comparison) — no crash, exact code plus a stable
   message fragment, at default and -O1. *)

open OUnit2

let aa = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

(* {1 Contexts: pubkey outputs} *)

let ctx_empty =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_a5 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_a1a5 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 6)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_a5a6 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 6)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_a5b6 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 6)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_a5b5 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

(* {1 Sources} *)

let head =
  ":- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(q/2).\n\
   :- argument(q/2, 1, payment_key_hash, out).\n\
   :- argument(q/2, 2, integer, out).\n\
   :- determinism(q/2, nondet).\n\
   q(P, A) :- tx_output(P, A).\n"

let pdecl_out =
  ":- predicate(p/2).\n\
   :- argument(p/2, 1, payment_key_hash, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let pdecl_in =
  ":- predicate(p/2).\n\
   :- argument(p/2, 1, payment_key_hash, in).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let go_lit_count =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
  \    p(pkh('" ^ aa ^ "'), N),\n\
  \    N >= 2.\n"

let go_lit_sum =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
  \    p(pkh('" ^ aa ^ "'), N),\n\
  \    N >= 11.\n"

let go_bound =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
  \    tx_output(W, _), p(W, N), N >= 2.\n"

let src_count_fwd =
  ":- module(l94_lit_count_fwd, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n" ^ go_lit_count

let src_sum_fwd =
  ":- module(l94_lit_sum_fwd, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, sum(q(K, A), A, N), tx_output(K, _).\n" ^ go_lit_sum

let src_count_rev =
  ":- module(l94_lit_count_rev, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- tx_output(K, _), M = K, count(q(K, _), N).\n" ^ go_lit_count

let src_in_alias =
  ":- module(l94_lit_in_alias, [go/1]).\n" ^ head ^ pdecl_in
  ^ "p(W, N) :- K = W, count(q(K, _), N).\n" ^ go_lit_count

(* Refusal shapes: the go clause varies per shape. *)
let src_atom_eq =
  ":- module(l94_lit_atom_eq, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, K = someatom, count(q(K, _), N), tx_output(K, _).\n"
  ^ go_bound

let src_tuple_actual =
  ":- module(l94_lit_tuple_actual, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n"
  ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    p(foo(1), N), N >= 2.\n"

let src_atom_actual =
  ":- module(l94_lit_atom_actual, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n"
  ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    p(someatom, N), N >= 2.\n"

let src_badhex_actual =
  ":- module(l94_lit_badhex_actual, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n"
  ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    p(pkh('zz'), N), N >= 2.\n"

let src_int_at_key =
  ":- module(l94_lit_int_at_key, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n"
  ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    p(5, N), N >= 2.\n"

let src_cmp_pkh =
  ":- module(l94_lit_cmp_pkh, [go/1]).\n" ^ head ^ pdecl_out
  ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n"
  ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    p(W, N), N >= pkh('" ^ aa ^ "').\n"
(* {1 Compile and evaluate} *)

let pluc =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let () =
  assert_bool "pinned pluc is executable"
    (try Unix.access pluc [ Unix.X_OK ]; true with Unix.Unix_error _ -> false)

let levels = [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

let compile ?opt ~label source =
  let out =
    match opt with
    | None -> Cabol_cardalog.Locked_lower.compile ~filename:(label ^ ".clog") source
    | Some requested_optimization ->
        Cabol_cardalog.Locked_lower.compile_with ~requested_optimization
          ~filename:(label ^ ".clog") source
  in
  match out with
  | Ok compiled -> (
      match
        compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts
      with
      | Some arts
        when not
               (Cabol_backend.Diagnostic.has_error
                  compiled.Cabol_cardalog.Locked_lower.outcome
                    .Cabol_backend.Compile.diagnostics) ->
          arts.Cabol_backend.Backend_artifacts.uplc_text
      | _ -> assert_failure (label ^ ": compile failed"))
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: %s: %s" label error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message)

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let eval_arg uplc arg =
  let uplc_path = Filename.temp_file "l94-lit-uplc" ".uplc" in
  let write_file path text =
    let channel = open_out_bin path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr channel)
      (fun () -> output_string channel text)
  in
  write_file uplc_path uplc;
  let out_path = Filename.temp_file "l94-lit-pluc" ".stdout" in
  let err_path = Filename.temp_file "l94-lit-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let read_file path =
    let channel = open_in_bin path in
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () ->
        let size = in_channel_length channel in
        let text = Bytes.create size in
        really_input channel text 0 size;
        Bytes.to_string text)
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| pluc; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process pluc argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let contains needle haystack =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 && contains "(con unit ())" stdout then Accept
  else if
    contains "Encountered error term" blob
    || contains "Type mismatch:" blob
    || contains "Evaluation error:" blob
  then Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let run_matrix_raw label source matrix =
  List.iter
    (fun (level, opt) ->
      let uplc = compile ?opt ~label:(label ^ "-" ^ level) source in
      List.iter
        (fun (name, ctx, expected) ->
          let actual =
            classify (label ^ "/" ^ level ^ "/" ^ name) (eval_arg uplc ctx)
          in
          assert_equal ~msg:(label ^ "/" ^ level ^ "/" ^ name) expected actual)
        matrix)
    levels

let run_located_refusal_raw label source ~code ~var ~fragment =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None ->
            Cabol_cardalog.Locked_lower.compile
              ~filename:(label ^ "-" ^ level ^ ".clog")
              source
        | Some requested_optimization ->
            Cabol_cardalog.Locked_lower.compile_with ~requested_optimization
              ~filename:(label ^ "-" ^ level ^ ".clog")
              source
      in
      match out with
      | Ok _ ->
          assert_failure
            (label ^ "/" ^ level ^ ": expected " ^ code ^ " refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(label ^ "/" ^ level ^ " code") code
            error.Cabol_cardalog.Locked_lower.code;
          let message = error.Cabol_cardalog.Locked_lower.message in
          (match var with
          | None -> ()
          | Some var ->
              assert_bool
                (label ^ "/" ^ level ^ " names " ^ var ^ ": " ^ message)
                (contains ("`" ^ var ^ "`") message));
          assert_bool
            (label ^ "/" ^ level ^ " message fragment: " ^ message)
            (contains fragment message);
          let start =
            error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax
              .start_pos
          in
          assert_bool
            (label ^ "/" ^ level ^ " located")
            (start.Cabol_cardalog.Syntax.line > 0
            && start.Cabol_cardalog.Syntax.column >= 0))
    levels

(* {1 Cells} *)

(* The oracle is the program text: key `aa…` needs >= 2 distinct amounts. *)
let count_matrix =
  [ ("empty", ctx_empty, Reject);
    ("a5", ctx_a5, Reject);
    ("a1a5", ctx_a1a5, Accept);
    ("a5a6", ctx_a5a6, Accept);
    ("a5b6", ctx_a5b6, Reject);
    ("a5b5", ctx_a5b5, Reject) ]

(* Amount-set sum over key `aa…` needs >= 11. *)
let sum_matrix =
  [ ("empty", ctx_empty, Reject);
    ("a5", ctx_a5, Reject);
    ("a1a5", ctx_a1a5, Reject);
    ("a5a6", ctx_a5a6, Accept);
    ("a5b6", ctx_a5b6, Reject);
    ("a5b5", ctx_a5b5, Reject) ]

let test_count_fwd _ = run_matrix_raw "lit-count-fwd" src_count_fwd count_matrix
let test_sum_fwd _ = run_matrix_raw "lit-sum-fwd" src_sum_fwd sum_matrix
let test_count_rev _ = run_matrix_raw "lit-count-rev" src_count_rev count_matrix
let test_in_alias _ = run_matrix_raw "lit-in-alias" src_in_alias count_matrix

let test_atom_eq_refused _ =
  run_located_refusal_raw "lit-atom-eq" src_atom_eq ~code:"CLOG-E3103"
    ~var:(Some "someatom") ~fragment:"has no on-chain meaning"

let test_tuple_actual_refused _ =
  run_located_refusal_raw "lit-tuple-actual" src_tuple_actual ~code:"CLOG-E3015"
    ~var:None ~fragment:"compound terms are not accepted as arguments"

let test_atom_actual_refused _ =
  run_located_refusal_raw "lit-atom-actual" src_atom_actual ~code:"CLOG-E3012"
    ~var:(Some "someatom") ~fragment:"takes only pkh"

let test_badhex_actual_refused _ =
  run_located_refusal_raw "lit-badhex-actual" src_badhex_actual
    ~code:"CLOG-E3011" ~var:None ~fragment:"exactly 56 hexadecimal"

let test_int_at_key_refused _ =
  run_located_refusal_raw "lit-int-at-key" src_int_at_key ~code:"CLOG-E3010"
    ~var:(Some "p") ~fragment:"expects payment_key_hash"

let test_cmp_pkh_refused _ =
  run_located_refusal_raw "lit-cmp-pkh" src_cmp_pkh ~code:"CLOG-LC2-E-PARSE"
    ~var:None ~fragment:"variable or integer operands"

let suite =
  "locked-literal-actual" >::: [
      "count fwd literal caller value" >:: test_count_fwd;
      "sum fwd literal caller value" >:: test_sum_fwd;
      "count rev literal caller value" >:: test_count_rev;
      "in alias literal caller value" >:: test_in_alias;
      "atom in = refused" >:: test_atom_eq_refused;
      "tuple actual refused" >:: test_tuple_actual_refused;
      "atom actual refused" >:: test_atom_actual_refused;
      "bad hex actual refused" >:: test_badhex_actual_refused;
      "int at key refused" >:: test_int_at_key_refused;
      "key in comparison refused" >:: test_cmp_pkh_refused;
    ]

let () = run_test_tt_main suite
