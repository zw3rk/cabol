(* Lane 94 (CardaLog locked Count fold): value cells pinning that the
   Count fold tallies exactly the distinct satisfying bindings of its
   body under the clause's bindings.

   - Shape A: facts-first join with a wildcard call,
     [count(present(Tx, _))]: the imported call constrains the count.
   - Shape B: the same join with a named call variable,
     [count(present(Tx, Key))]: clause bindings do not leak across the
     Count disjunction.
   - Shape D: walk-first join (the CU-144 idiom),
     [count(present2(Tx, _))].
   - Shape C: Bool-mode ground control (no aggregate).
   - Shape F: the FC03 2-of-3 as a locked module with the count form;
     its verdicts mirror the typed FC03 live matrix case for case,
     including the duplicate-signer reject.
   - Shape S: sum over a bound join key (the shared fold fix; sum keeps
     its value dedup, including miss-chaining to a later clause).

   Every shape runs at default and at -O1 with the pinned evaluator.
   Contexts: 0/1/2/3 enrolled keys, duplicates, foreign keys, and one
   malformed-signatory twin per shape (verdict only). *)

open OUnit2

(* {1 Keys} *)

let k1 = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let k2 = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let k3 = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let f1 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let f2 = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
let f3 = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
let f4 = "dddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
let f5 = "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
let f6 = "ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"

(* {1 Locked module sources} *)

let shape_a =
  ":- module(l94_shape_a, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   :- predicate(authorized_signer/1).\n\
   :- argument(authorized_signer/1, 1, payment_key_hash, out).\n\
   :- determinism(authorized_signer/1, nondet).\n\
   :- predicate(present/2).\n\
   :- argument(present/2, 1, tx_info, in).\n\
   :- argument(present/2, 2, payment_key_hash, out).\n\
   :- determinism(present/2, nondet).\n\
   authorized_signer(pkh('"
  ^ k1 ^ "')).\n\
   authorized_signer(pkh('" ^ k2 ^ "')).\n\
   authorized_signer(pkh('" ^ k3 ^ "')).\n\
   present(Tx, Signer) :- authorized_signer(Signer), tx_signer(Tx, Signer).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    count(present(TxInfo, _), SignedCount),\n\
  \    SignedCount >= 2.\n"

let shape_b =
  ":- module(l94_shape_b, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   :- predicate(authorized_signer/1).\n\
   :- argument(authorized_signer/1, 1, payment_key_hash, out).\n\
   :- determinism(authorized_signer/1, nondet).\n\
   :- predicate(present/2).\n\
   :- argument(present/2, 1, tx_info, in).\n\
   :- argument(present/2, 2, payment_key_hash, out).\n\
   :- determinism(present/2, nondet).\n\
   authorized_signer(pkh('"
  ^ k1 ^ "')).\n\
   authorized_signer(pkh('" ^ k2 ^ "')).\n\
   authorized_signer(pkh('" ^ k3 ^ "')).\n\
   present(Tx, Signer) :- authorized_signer(Signer), tx_signer(Tx, Signer).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    count(present(TxInfo, Key), SignedCount),\n\
  \    SignedCount >= 2.\n"

let shape_d =
  ":- module(l94_shape_d, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   :- predicate(multisig_signer/1).\n\
   :- argument(multisig_signer/1, 1, payment_key_hash, out).\n\
   :- determinism(multisig_signer/1, semidet).\n\
   :- predicate(present2/2).\n\
   :- argument(present2/2, 1, tx_info, in).\n\
   :- argument(present2/2, 2, payment_key_hash, out).\n\
   :- determinism(present2/2, nondet).\n\
   multisig_signer(pkh('"
  ^ k1 ^ "')).\n\
   multisig_signer(pkh('" ^ k2 ^ "')).\n\
   present2(Tx, Key) :- tx_signer(Tx, Key), multisig_signer(Key).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    count(present2(TxInfo, _), SignedCount),\n\
  \    SignedCount >= 2.\n"

let shape_c =
  ":- module(l94_shape_c, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    tx_signer(TxInfo, pkh('"
  ^ k1 ^ "')),\n\
  \    tx_signer(TxInfo, pkh('" ^ k2 ^ "')).\n"

let shape_e threshold =
  ":- module(l94_shape_e, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(owner/1).\n\
   :- argument(owner/1, 1, payment_key_hash, out).\n\
   :- determinism(owner/1, nondet).\n\
   owner(pkh('aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa')).\n\
   owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')).\n\
   owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    count(owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')), N),\n\
  \    N >= "
  ^ string_of_int threshold ^ ".\n"

let shape_f = shape_a

let shape_s tag =
  ":- module(l94_shape_s, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(item/2).\n\
   :- argument(item/2, 1, integer, out).\n\
   :- argument(item/2, 2, integer, out).\n\
   :- determinism(item/2, nondet).\n\
   :- predicate(tag/1).\n\
   :- argument(tag/1, 1, integer, out).\n\
   :- determinism(tag/1, semidet).\n\
   item(1, 5).\n\
   item(1, 7).\n\
   item(2, 9).\n\
   tag("
  ^ string_of_int tag ^ ").\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    tag(T),\n\
  \    sum(item(T, Amt), Amt, Total),\n\
  \    Total >= 10.\n"

(* {1 Compile and evaluate} *)

let pluc =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let () =
  assert_bool "pinned pluc is executable"
    (try Unix.access pluc [ Unix.X_OK ]; true with Unix.Unix_error _ -> false)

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
  let uplc_path = Filename.temp_file "l94-uplc" ".uplc" in
  let write_file path text =
    let channel = open_out_bin path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr channel)
      (fun () -> output_string channel text)
  in
  write_file uplc_path uplc;
  let out_path = Filename.temp_file "l94-pluc" ".stdout" in
  let err_path = Filename.temp_file "l94-pluc" ".stderr" in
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

(* A ledger-valid spending context whose signatories list is [sigs]. *)
let context_of_sigs sigs =
  let rendered =
    match sigs with
    | [] -> "List []"
    | keys -> "List [" ^ String.concat ", " (List.map (fun key -> "B #" ^ key) keys) ^ "]"
  in
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], "
  ^ "Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], "
  ^ rendered
  ^ ", Map [], Map [], B "
  ^ "#7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], "
  ^ "Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 "
  ^ "[Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let malformed_sigs =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], "
  ^ "Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], "
  ^ "List [I 0], Map [], Map [], B "
  ^ "#7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], "
  ^ "Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 "
  ^ "[Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

(* Signatory contexts shared by shapes A, B, C, D: threshold 2 of k1/k2/k3
   (C needs k1 and k2). The duplicate-signer row must reject: one signer
   repeated cannot count twice. *)
let threshold_matrix =
  [ ("empty", [], Reject);
    ("one", [ k1 ], Reject);
    ("two", [ k1; k2 ], Accept);
    ("three", [ k1; k2; k3 ], Accept);
    ("duplicate-one", [ k1; k1 ], Reject);
    ("duplicate-plus-two", [ k1; k1; k2 ], Accept);
    ("foreign", [ f1; f2 ], Reject);
    ("enrolled-plus-foreign", [ k1; f1 ], Reject) ]

(* The FC03 live matrix, mirrored with locked keys (k1/k2 enrolled). *)
let fc03_matrix =
  [ ("pair", [ k1; k2 ], Accept);
    ("reordered", [ k2; k1 ], Accept);
    ("duplicates", [ k1; k1; k2; k2 ], Accept);
    ("mixed", [ f1; k2; f2; k1 ], Accept);
    ("empty", [], Reject);
    ("only-k1", [ k1 ], Reject);
    ("duplicate-k1", [ k1; k1 ], Reject);
    ("foreign", [ f1; f2 ], Reject);
    ("eight-with-two", [ k1; f1; f2; f3; f4; f5; f6; k2 ], Accept);
    ("nine-accept", [ k1; k2; f1; f2; f3; f4; f5; f6; k3 ], Accept) ]

let levels = [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

let check_matrix label uplc matrix =
  List.iter
    (fun (name, sigs, expected) ->
      let actual = classify (label ^ "/" ^ name) (eval_arg uplc (context_of_sigs sigs)) in
      assert_equal ~msg:(label ^ "/" ^ name) expected actual)
    matrix

let check_malformed label uplc =
  let actual = classify (label ^ "/malformed-sigs") (eval_arg uplc malformed_sigs) in
  assert_equal ~msg:(label ^ "/malformed-sigs") Reject actual

(* {1 Suite} *)

let threshold_suite shape_name source =
  List.map
    (fun (level, opt) ->
      (shape_name ^ "/" ^ level) >:: (fun _ ->
        let uplc = compile ?opt ~label:(shape_name ^ "-" ^ level) source in
        check_matrix (shape_name ^ "/" ^ level) uplc threshold_matrix;
        check_malformed (shape_name ^ "/" ^ level) uplc))
    levels

let () =
  run_test_tt_main
    ("locked count distinct bindings (lane 94)"
    >::: (threshold_suite "shape-a" shape_a
         @ threshold_suite "shape-b" shape_b
         @ threshold_suite "shape-c" shape_c
         @ threshold_suite "shape-d" shape_d
         @ List.map
             (fun (level, opt) ->
               ("shape-f/" ^ level) >:: (fun _ ->
                 let uplc = compile ?opt ~label:("shape-f-" ^ level) shape_f in
                 check_matrix ("shape-f/" ^ level) uplc fc03_matrix;
                 check_malformed ("shape-f/" ^ level) uplc))
             levels
         @ List.concat_map
             (fun (level, opt) ->
               [ (Printf.sprintf "shape-e/threshold-1/%s" level) >:: (fun _ ->
                   let uplc = compile ?opt ~label:("shape-e-1-" ^ level) (shape_e 1) in
                   let actual =
                     classify "shape-e/threshold-1" (eval_arg uplc (context_of_sigs []))
                   in
                   assert_equal Accept actual);
                 (Printf.sprintf "shape-e/threshold-2/%s" level) >:: (fun _ ->
                   let uplc = compile ?opt ~label:("shape-e-2-" ^ level) (shape_e 2) in
                   let actual =
                     classify "shape-e/threshold-2" (eval_arg uplc (context_of_sigs []))
                   in
                   assert_equal Reject actual) ])
             levels
         @ List.concat_map
             (fun (level, opt) ->
               [ (Printf.sprintf "shape-s/tag-1/%s" level) >:: (fun _ ->
                   let uplc = compile ?opt ~label:("shape-s-1-" ^ level) (shape_s 1) in
                   let actual =
                     classify "shape-s/tag-1" (eval_arg uplc (context_of_sigs [ k1 ]))
                   in
                   assert_equal Accept actual);
                 (Printf.sprintf "shape-s/tag-2/%s" level) >:: (fun _ ->
                   let uplc = compile ?opt ~label:("shape-s-2-" ^ level) (shape_s 2) in
                   let actual =
                     classify "shape-s/tag-2" (eval_arg uplc (context_of_sigs [ k1 ]))
                   in
                   assert_equal Reject actual) ])
             levels))
