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
  - Shape CU-032 (lane 94 r12 N-L): the CU-032 corpus multisig validator
     shape (signature_threshold(2) over three wallet_owner facts with the
     owner_signed/2 join): main accepts the spend with zero owner
     signers, HEAD accepts exactly >= 2 distinct owner signers.
   - Shape S: sum over a bound join key (the shared fold fix; sum keeps
     its value dedup, including miss-chaining to a later clause).
   - Shape r4: F6 (a test after a single-clause helper skips the row)
     and F5 (clause-locals shared across body goals) regression cells.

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
   owner(pkh('" ^ f1 ^ "')).\n\
   owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')).\n\
   owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    count(owner(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb')), N),\n\
  \    N >= "
  ^ string_of_int threshold ^ ".\n"

let shape_f = shape_a

(* Lane 94 r12 N-L: the CU-032 corpus multisig shape. The corpus unit
   (examples/corpus-idiomatic/.../CU-032-.../CU-032-....clog) renders the
   MultiSigWallet spending policy as signature_threshold(2) over three
   wallet_owner/1 placeholder facts joined against the imported
   tx_signer/2 membership relation (CLG-06) through owner_signed/2, with
   the count form against the threshold (FC03 count idiom, CLG-11).
   Review r11 measured a verdict flip in HEAD's favour: main (and BASE)
   accept the spend with zero owner signers (an unauthorized spend),
   while HEAD counts distinct owner signers and accepts exactly the
   contexts with >= 2 distinct owner signers (a duplicated signature of
   one owner does not count twice). These cells pin that flip. *)
let cu032_o1 =
  "00000000000000000000000000000000000000000000000000000001"

let cu032_o2 =
  "00000000000000000000000000000000000000000000000000000002"

let cu032_o3 =
  "00000000000000000000000000000000000000000000000000000003"

let shape_cu032 =
  ":- module(l94_shape_cu032, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- traversal_bound(tx_signer/2, signatories_of(1)).\n\
   :- predicate(signature_threshold/1).\n\
   :- argument(signature_threshold/1, 1, integer, out).\n\
   :- determinism(signature_threshold/1, semidet).\n\
   :- predicate(wallet_owner/1).\n\
   :- argument(wallet_owner/1, 1, payment_key_hash, out).\n\
   :- determinism(wallet_owner/1, nondet).\n\
   :- predicate(owner_signed/2).\n\
   :- argument(owner_signed/2, 1, tx_info, in).\n\
   :- argument(owner_signed/2, 2, payment_key_hash, out).\n\
   :- determinism(owner_signed/2, nondet).\n\
   signature_threshold(2).\n\
   wallet_owner(pkh('" ^ cu032_o1 ^ "')).\n\
   wallet_owner(pkh('" ^ cu032_o2 ^ "')).\n\
   wallet_owner(pkh('" ^ cu032_o3 ^ "')).\n\
   owner_signed(TxInfo, Owner) :- wallet_owner(Owner), tx_signer(TxInfo, Owner).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
  \    signature_threshold(Required),\n\
  \    count(owner_signed(TxInfo, _), SignedCount),\n\
  \    SignedCount >= Required.\n"

(* The CU-032 verdict matrix lives next to threshold_matrix below (it
   needs the Accept/Reject verdict constructors). *)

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

(* Lane 94 r12 N-L: CU-032 multisig verdict-flip matrix. 0/1/2/3 owner
   signers plus the duplicate-signer rows: main accepts the first two
   rows (defect: the multisig spend authorizes with zero owner
   signatures), HEAD rejects them and accepts exactly >= 2 distinct
   owner signers (a duplicated signature of one owner does not count
   twice). Runs at default and -O1 with the pinned pluc via
   run_cell_raw-style check_matrix. *)
let cu032_matrix =
  [ ("empty", [], Reject);
    ("one", [ cu032_o1 ], Reject);
    ("two", [ cu032_o1; cu032_o2 ], Accept);
    ("three", [ cu032_o1; cu032_o2; cu032_o3 ], Accept);
    ("duplicate-one", [ cu032_o1; cu032_o1 ], Reject);
    ("duplicate-plus-two", [ cu032_o1; cu032_o1; cu032_o2 ], Accept) ]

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

(* {2 Lane 94 r2 blocker cells} *)

(* Ledger contexts with outputs and inputs (B2/B3). *)
let ctx_one_output =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

(* Lane 94 r15: a single 1-lovelace output (same shape as ctx_one_output
   with the amount lowered): the F15 forward/literal chains force the
   value to 5, so this context rejects by contradiction. *)
let ctx_one_lovelace =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_two_payees =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_duplicate =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_one_input =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_two_distinct_equal_outputs =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 2 [I 1], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_bad_after =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], I 0], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_two_5_6 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 6)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_two_inputs =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 1], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_bad_input =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

(* Raw-context runners: compile at both levels, evaluate on the given
   ledger context string. *)
let run_cell_raw label source ctx expected =
  List.iter
    (fun (level, opt) ->
      let uplc = compile ?opt ~label:(label ^ "-" ^ level) source in
      let actual = classify (label ^ "/" ^ level) (eval_arg uplc ctx) in
      assert_equal ~msg:(label ^ "/" ^ level) expected actual)
    levels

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

(* ADDENDUM 6(6): exact E3103 refusal pins. The checker refuses before
   lowering, so both levels refuse identically with the suggestion. *)
let run_e3103_refusal_raw label source ~var ~clause ~suggest =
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
            (label ^ "/" ^ level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(label ^ "/" ^ level ^ " code") "CLOG-E3103"
            error.Cabol_cardalog.Locked_lower.code;
          let message = error.Cabol_cardalog.Locked_lower.message in
          assert_bool
            (label ^ "/" ^ level ^ " names variable " ^ var ^ ": " ^ message)
            (contains ("`" ^ var ^ "`") message);
          assert_bool
            (label ^ "/" ^ level ^ " names clause " ^ clause ^ ": " ^ message)
            (contains clause message);
          assert_bool
            (label ^ "/" ^ level ^ " suggests fix: " ^ message)
            (contains suggest message);
          let start =
            error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax
              .start_pos
          in
          assert_bool
            (label ^ "/" ^ level ^ " located")
            (start.Cabol_cardalog.Syntax.line > 0
            && start.Cabol_cardalog.Syntax.column >= 0))
    levels

(* F16 (lane 94 r16): exact located-refusal pins for compile-route
   refusals that name no stable variable (the lowering `CLOG-E3103`
   names a freshened binder) or no clause: assert the code, an optional
   backticked variable, a stable message fragment, and a located span,
   at default and -O1. *)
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
                (label ^ "/" ^ level ^ " names variable " ^ var ^ ": " ^ message)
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

(* F17 (lane 94 r17, review r16): exact-span pin for the converted
   forward-alias refusals: `CLOG-E3103` at the `=` goal's span, as main
   reports it, at default and -O1. *)
let run_equal_refusal_raw label source ~line ~col ~end_col =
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
            (label ^ "/" ^ level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(label ^ "/" ^ level ^ " code") "CLOG-E3103"
            error.Cabol_cardalog.Locked_lower.code;
          let message = error.Cabol_cardalog.Locked_lower.message in
          assert_bool
            (label ^ "/" ^ level ^ " message fragment: " ^ message)
            (contains "not bound before this goal" message);
          let span = error.Cabol_cardalog.Locked_lower.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(label ^ "/" ^ level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(label ^ "/" ^ level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(label ^ "/" ^ level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(label ^ "/" ^ level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    levels

let probe_module name body =
  ":- module(" ^ name ^ ", [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n" ^ body

let ints_qp =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(p/1).\n\
   :- argument(p/1, 1, integer, out).\n\
   :- determinism(p/1, nondet).\n"

let go_count_p_tail test =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(p(_), N), " ^ test ^ ".\n"

(* B1: count is the number of distinct head tuples over all clauses. *)
let r2_disj3_reject =
  probe_module "r2_disj3_reject"
    (ints_qp ^ "q(1).\nq(2).\np(X) :- q(X).\np(3).\n" ^ go_count_p_tail "N >= 4")

let r2_disj3_exact =
  probe_module "r2_disj3_exact"
    (ints_qp ^ "q(1).\nq(2).\np(X) :- q(X).\np(3).\n" ^ go_count_p_tail "N >= 3, N <= 3")

let r2_disj2 =
  probe_module "r2_disj2"
    (ints_qp ^ "q(1).\nq(2).\np(X) :- q(X).\np(3).\n" ^ go_count_p_tail "N >= 2, N <= 2")

let r2_proj1_reject =
  probe_module "r2_proj1_reject"
    (ints_qp ^ "q(1).\nq(2).\np(7) :- q(_).\n" ^ go_count_p_tail "N >= 2")

let r2_proj1_exact =
  probe_module "r2_proj1_exact"
    (ints_qp ^ "q(1).\nq(2).\np(7) :- q(_).\n" ^ go_count_p_tail "N >= 1, N <= 1")

(* B1 runtime-forced variants: int_add is outside the static fragment,
   so the runtime fold runs (same Set verdicts). *)
let r2_disj_rt test =
  probe_module "r2_disj_rt"
    (ints_qp ^ "q(1).\nq(2).\n\
     p(X) :- q(X), int_add(X, 0, Y), Y >= X, Y <= X.\n\
     p(3) :- int_add(3, 0, Z), Z >= 3, Z <= 3.\n"
    ^ go_count_p_tail test)

let r2_disj_rt_accept = r2_disj_rt "N >= 3, N <= 3"
let r2_disj_rt_reject = r2_disj_rt "N >= 4"

let r2_proj_rt =
  probe_module "r2_proj_rt"
    (ints_qp ^ "q(1).\nq(2).\np(7) :- q(_), int_add(7, 0, Y), Y >= 7, Y <= 7.\n"
    ^ go_count_p_tail "N >= 1, N <= 1")

(* B1: two signers plus one fact count 3; no signers count 1. *)
let r2_walk threshold =
  probe_module ("r2_walk" ^ string_of_int threshold)
    (":- traversal_bound(tx_signer/2, signatories_of(1)).\n\
      :- predicate(p/2).\n\
      :- argument(p/2, 1, tx_info, in).\n\
      :- argument(p/2, 2, payment_key_hash, out).\n\
      :- determinism(p/2, nondet).\n\
      p(T, K) :- tx_signer(T, K).\n\
      p(_, pkh('" ^ f3 ^ "')).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
      \    count(p(Tx, _), N), N >= "
    ^ string_of_int threshold ^ ", N <= " ^ string_of_int threshold ^ ".\n")

(* B2: ledger counts accept valid contexts at both levels. *)
let r2_output_count1 =
  probe_module "r2_output_count1"
    "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    count(tx_output(_, _), N), N >= 1.\n"

let r2_outputs_count =
  probe_module "r2_outputs_count"
    "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    count(tx_output(_, _), N), N >= 2.\n"

let r2_input_count1 =
  probe_module "r2_input_count1"
    "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    count(tx_input_value(_, _, _, _), N), N >= 1.\n"

(* B3: sums are over distinct bindings. *)
let r2_sum_items test =
  probe_module "r2_sum_items"
    (ints_qp ^ "item(1, 5).\nitem(2, 5).\n\
     go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    sum(item(_, A), A, N), " ^ test ^ ".\n")

let r2_sum_paid test =
  probe_module "r2_sum_paid"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
     \    sum(tx_output(pkh('" ^ f1 ^ "'), A), A, N), " ^ test ^ ".\n")

let r2_sum_outputs test =
  probe_module "r2_sum_outputs"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
     \    sum(tx_output(_, A), A, N), " ^ test ^ ".\n")

(* B5: negation is emptiness (marker fold, no identity); stress_d1 keeps BASE cost. *)
let r2_not_disjunction =
  probe_module "r2_not_disjunction"
    (":- predicate(q/1).\n\
      :- argument(q/1, 1, integer, out).\n\
      :- determinism(q/1, nondet).\n\
      :- predicate(p/1).\n\
      :- argument(p/1, 1, integer, in).\n\
      :- determinism(p/1, nondet).\n\
      q(1).\nq(2).\np(X) :- q(X).\np(3).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(p(4)).\n")

(* B4: stress shapes finish and accept (sizes are tabulated in the
   report; the 6-clause shape must build). *)
let choice12 =
  ":- predicate(choice/1).\n\
   :- argument(choice/1, 1, integer, out).\n\
   :- determinism(choice/1, nondet).\n\
   choice(1).\nchoice(2).\n"

let product_decl arity =
  ":- predicate(product/" ^ string_of_int arity ^ ").\n"
  ^ String.concat ""
      (List.init arity (fun i ->
           ":- argument(product/" ^ string_of_int arity ^ ", " ^ string_of_int (i + 1)
           ^ ", integer, out).\n"))
  ^ ":- determinism(product/" ^ string_of_int arity ^ ", nondet).\n"

let r2_stress_d1 =
  probe_module "r2_stress_d1"
    (choice12 ^ product_decl 1 ^ "product(X0) :- choice(X0).\n\
     go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
    \    count(product(_), N), N >= 2.\n")

let r2_stress_d7 =
  probe_module "r2_stress_d7"
    (choice12 ^ product_decl 7
    ^ "product(X0, X1, X2, X3, X4, X5, X6) :- choice(X0), choice(X1), choice(X2), \
       choice(X3), choice(X4), choice(X5), choice(X6).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
      \    count(product(_, _, _, _, _, _, _), N), N >= 128.\n")

let r2_stress_n6 =
  probe_module "r2_stress_n6"
    ("choice(1).\nchoice(2).\nchoice(3).\nchoice(4).\nchoice(5).\nchoice(6).\n"
    ^ product_decl 3 ^ "product(X, Y, Z) :- choice(X), choice(Y), choice(Z).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
      \    count(product(_, _, _), N), N >= 216.\n")

let r2_rstress_d7 =
  probe_module "r2_rstress_d7"
    (choice12 ^ product_decl 7
    ^ "product(X0, X1, X2, X3, X4, X5, X6) :- choice(X0), int_add(X0, 0, Y0), \
       Y0 >= X0, Y0 <= X0, choice(X1), choice(X2), choice(X3), choice(X4), \
       choice(X5), choice(X6).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n\
      \    count(product(_, _, _, _, _, _, _), N), N >= 128.\n")

(* Signer contexts mirroring review more.py (K=f1, K2=f2), with literal
   elements so malformed tails are expressible. *)
let sig_ctx elts =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], "
  ^ "Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], "
  ^ "List [" ^ String.concat ", " elts ^ "], Map [], Map [], B "
  ^ "#7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], "
  ^ "Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 "
  ^ "[Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let bh key = "B #" ^ key
let sig_empty = sig_ctx []
let sig_one = sig_ctx [ bh f1 ]
let sig_two = sig_ctx [ bh f1; bh f2 ]
let sig_dup = sig_ctx [ bh f1; bh f1 ]
let sig_bad = sig_ctx [ bh f1; "I 0" ]
let sig_bad_dup = sig_ctx [ bh f1; bh f1; "I 0" ]
let sig_two_dup = sig_ctx [ bh f1; bh f1; bh f2 ]
let sig_two_dup_bad = sig_ctx [ bh f1; bh f1; bh f2; "I 0" ]
let sig_two_bad_dup = sig_ctx [ bh f1; bh f2; "I 0"; bh f1 ]

(* Walk counts: empty->1, one->2, two->3, dup->2; malformed tails fail closed. *)
let walk_matrix threshold =
  let at count = if count = threshold then Accept else Reject in
  [ ("empty", sig_empty, at 1);
    ("one", sig_one, at 2);
    ("two", sig_two, at 3);
    ("dup", sig_dup, at 2);
    ("bad", sig_bad, Reject);
    ("bad-dup", sig_bad_dup, Reject) ]

let r2_walk1 = r2_walk 1
let r2_walk2 = r2_walk 2
let r2_walk3 = r2_walk 3
let r2_walk4 = r2_walk 4

let r2_outputs_count_matrix =
  (* Lane 94 r7 ("Every output counts"): two byte-identical outputs count 2. *)
  [ ("one", ctx_one_output, Reject);
    ("two", ctx_two_payees, Accept);
    ("duplicate", ctx_duplicate, Accept) ]

let r2_output_count1_matrix =
  [ ("empty", sig_empty, Reject);
    ("one", ctx_one_output, Accept);
    ("two", ctx_two_payees, Accept);
    ("samepay-different-datum", ctx_two_distinct_equal_outputs, Accept);
    ("bad-after", ctx_bad_after, Reject) ]

let r2_input_count1_matrix =
  [ ("empty", sig_empty, Reject);
    ("one", ctx_one_input, Accept);
    ("two", ctx_two_inputs, Accept);
    ("bad", ctx_bad_input, Reject) ]

let r2_sum_items10 = r2_sum_items "N >= 10"
let r2_sum_items11 = r2_sum_items "N >= 11"
let r2_sum_paid10 = r2_sum_paid "N >= 10"

(* Review locked_paid_sum matrix (K=f1): same payee 5+5=10 accepts,
   byte-identical outputs count twice (5+5=10) under "Every output counts",
   other-payee value ignored. *)
let r2_sum_paid10_matrix =
  [ ("empty", sig_empty, Reject);
    ("one", ctx_one_output, Reject);
    ("two-samepay", ctx_two_distinct_equal_outputs, Accept);
    ("two-identical", ctx_duplicate, Accept);
    ("two-diffpay", ctx_two_payees, Reject);
    ("two-5-6", ctx_two_5_6, Accept) ]

let r2_sum_outputs10 = r2_sum_outputs "N >= 10"
let r2_sum_outputs5 = r2_sum_outputs "N >= 5"

let r2_outputs_sum_matrix =
  [ ("one", ctx_one_output, Reject);
    ("two", ctx_two_payees, Accept);
    ("duplicate", ctx_duplicate, Accept) ]

(* Direct signer walk: duplicates collapse, malformed tails fail closed. *)
let r2_signer_validation =
  probe_module "r2_signer_validation"
    (":- traversal_bound(tx_signer/2, signatories_of(1)).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_signer(Tx, _), N), N >= 2.\n")

let r2_signer_validation_matrix =
  [ ("two", sig_two, Accept);
    ("two-dup", sig_two_dup, Accept);
    ("two-dup-bad", sig_two_dup_bad, Reject);
    ("two-bad-dup", sig_two_bad_dup, Reject) ]

(* {2 Lane 94 r3 blocker cells} *)

let ints_qsp =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(s/1).\n\
   :- argument(s/1, 1, integer, out).\n\
   :- determinism(s/1, nondet).\n\
   :- predicate(p/2).\n\
   :- argument(p/2, 1, integer, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let ints_qsamep =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(same/2).\n\
   :- argument(same/2, 1, integer, out).\n\
   :- argument(same/2, 2, integer, out).\n\
   :- determinism(same/2, nondet).\n\
   :- predicate(p/2).\n\
   :- argument(p/2, 1, integer, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let go_count_p2_tail test =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(p(_, _), N), " ^ test ^ ".\n"

(* F1: a helper called twice in one derivation with different bound
   values keeps every derivation: {(1,1),(1,2),(2,1),(2,2)}. The
   int_add twin forces the runtime fold: both paths agree. *)
let r3_collision test =
  probe_module "r3_collision"
    (ints_qsp ^ "q(1).\nq(2).\ns(Z) :- q(Z).\n\
     p(A, B) :- q(A), q(B), s(A), s(B).\n" ^ go_count_p2_tail test)

let r3_collision_rt test =
  probe_module "r3_collision_rt"
    (ints_qsp ^ "q(1).\nq(2).\ns(Z) :- q(Z).\n\
     p(A, B) :- q(A), q(B), s(A), s(B), int_add(A, 0, C), C >= A.\n"
    ^ go_count_p2_tail test)

(* F2 (ADDENDUM 6(6), strict): a bodyless repeated head formal refuses
   CLOG-E3103 (no body binds X): write `A = B` at the call site instead.
   The int_add twin is the same refusal: both levels pin the diagnostic. *)
let r3_repeat test =
  probe_module "r3_repeat"
    (ints_qsamep ^ "q(1).\nq(2).\nsame(X, X).\n\
     p(Y, W) :- q(Y), same(Y, W), q(W).\n" ^ go_count_p2_tail test)

let r3_repeat_rt test =
  probe_module "r3_repeat_rt"
    (ints_qsamep ^ "q(1).\nq(2).\nsame(X, X).\n\
     p(Y, W) :- q(Y), same(Y, W), q(W), int_add(Y, 0, C), C >= Y.\n"
    ^ go_count_p2_tail test)

(* F3: a derived relation keys by its head tuple alone. paid/paid2 over
   two same-payee outputs collapse to one row; flag(1) counts 1 however
   many outputs fund it. *)
let r3_derived_paid test =
  probe_module "r3_derived_paid"
    (":- predicate(paid/1).\n\
      :- argument(paid/1, 1, payment_key_hash, out).\n\
      :- determinism(paid/1, nondet).\n\
      paid(P) :- tx_output(P, _A).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(paid(_), N), "
    ^ test ^ ".\n")

let r3_derived_flag =
  probe_module "r3_derived_flag"
    (":- predicate(flag/1).\n\
      :- argument(flag/1, 1, integer, out).\n\
      :- determinism(flag/1, nondet).\n\
      flag(1) :- tx_output(_P, _A).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(flag(_), N), N >= 1, N <= 1.\n")

let r3_derived_sum test =
  probe_module "r3_derived_sum"
    (":- predicate(paid2/2).\n\
      :- argument(paid2/2, 1, payment_key_hash, out).\n\
      :- argument(paid2/2, 2, integer, out).\n\
      :- determinism(paid2/2, nondet).\n\
      paid2(P, A) :- tx_output(P, A).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(paid2(_, A), A, N), "
    ^ test ^ ".\n")

let r3_derived_paid_exact1_matrix =
  [ ("one", ctx_one_output, Accept);
    ("two-5-6", ctx_two_5_6, Accept);
    ("two-samepay-different-datum", ctx_two_distinct_equal_outputs, Accept);
    ("two-identical", ctx_duplicate, Accept);
    ("two-payees", ctx_two_payees, Reject) ]

let r3_derived_paid_ge2_matrix =
  [ ("one", ctx_one_output, Reject);
    ("two-5-6", ctx_two_5_6, Reject);
    ("two-samepay-different-datum", ctx_two_distinct_equal_outputs, Reject);
    ("two-identical", ctx_duplicate, Reject);
    ("two-payees", ctx_two_payees, Accept) ]

let r3_derived_flag_matrix =
  [ ("one", ctx_one_output, Accept);
    ("two", ctx_two_payees, Accept);
    ("two-identical", ctx_duplicate, Accept) ]

let r3_derived_sum10_matrix =
  [ ("two-samepay-different-datum", ctx_two_distinct_equal_outputs, Reject);
    ("two-identical", ctx_duplicate, Reject);
    ("two-5-6", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Accept) ]

let r3_derived_sum5_matrix =
  [ ("two-samepay-different-datum", ctx_two_distinct_equal_outputs, Accept);
    ("two-identical", ctx_duplicate, Accept) ]

(* N1: a never-bound head position across two clauses compiles with the
   Set value (3). The single-clause never-bound head still counts every
   path (2): recorded, not changed. *)
let ints_qp2 =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(p/2).\n\
   :- argument(p/2, 1, integer, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let r3_unbound_multi_body =
  ints_qp2 ^ "q(1).\nq(2).\np(_T, X) :- q(X).\np(_T, 3).\n"

let r3_unbound_multi test =
  probe_module "r3_unbound_multi" (r3_unbound_multi_body ^ go_count_p2_tail test)

let r3_unbound_single_body =
  ints_qp2 ^ "q(1).\nq(1).\np(_T, X) :- q(X).\n"

let r3_unbound_single test =
  probe_module "r3_unbound_single" (r3_unbound_single_body ^ go_count_p2_tail test)

(* Accepted-shape change (BASE refused CLOG-E3103): a compare-filtered
   helper counts at compile time (1). *)
let r3_compare_big =
  probe_module "r3_compare_big"
    (":- predicate(q/1).\n\
      :- argument(q/1, 1, integer, out).\n\
      :- determinism(q/1, nondet).\n\
      :- predicate(big/1).\n\
      :- argument(big/1, 1, integer, out).\n\
      :- determinism(big/1, nondet).\n\
      q(1).\nq(2).\nbig(X) :- q(X), X >= 2.\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(big(_), N), N >= 1, N <= 1.\n")

(* {2 Lane 94 r13 merge cells} *)

(* G6 (lane 91): `X = P` with P bound enumerates the same rows as the
   bare walk — count(h(_)) is 1 on one output, 2 on two payees. Runs at
   default and -O1 with the pinned pluc. *)
let r13_equal_binds test =
  probe_module "r13_equal_binds"
    (":- predicate(h/1).\n\
      :- argument(h/1, 1, payment_key_hash, out).\n\
      :- determinism(h/1, nondet).\n\
      h(X) :- tx_output(P, _), X = P.\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(h(_), N), "
    ^ test ^ ".\n")

let r13_equal_binds_exact1_matrix =
  [ ("one", ctx_one_output, Accept); ("two-payees", ctx_two_payees, Reject) ]

let r13_equal_binds_ge2_matrix =
  [ ("one", ctx_one_output, Reject); ("two-payees", ctx_two_payees, Accept) ]

(* `X = Y` with neither side produced: the checker pins Y's type from
   X's declaration, but no body literal produces a value, so the head
   variable still refuses CLOG-E3103 with the bind suggestion (both
   levels; the check runs before lowering). *)
let r13_equal_both_free =
  probe_module "r13_equal_both_free"
    (":- predicate(h/1).\n\
      :- argument(h/1, 1, payment_key_hash, out).\n\
      :- determinism(h/1, nondet).\n\
      h(X) :- tx_output(P, _), X = Y.\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(h(_), N), N >= 1.\n")

(* F12 (user decision 6(6)): the E3103 `=` suggestion evaluates as
   suggested — `Y = W` at the call site counts the two diagonal pairs
   exactly (the `r3_repeat` shape with the suggestion applied; the
   bodyless `same/2` itself still refuses, pinned above). *)
let r13_equal_callsite test =
  probe_module "r13_equal_callsite"
    (":- predicate(q/1).\n\
      :- argument(q/1, 1, integer, out).\n\
      :- determinism(q/1, nondet).\n\
      :- predicate(p/2).\n\
      :- argument(p/2, 1, integer, out).\n\
      :- argument(p/2, 2, integer, out).\n\
      :- determinism(p/2, nondet).\n\
      q(1).\nq(2).\np(Y, W) :- q(Y), Y = W, q(W).\n"
    ^ go_count_p2_tail test)

(* {2 Lane 94 r4 blocker cells} *)

(* F6: a failing test after a single-clause helper (every library
   relation, e.g. tx_output) must skip the current derivation, not
   erase every derivation counted so far. The cc:1 row fails the
   A >= 5 test last, in the middle, or first. *)
let kCC = "cccccccccccccccccccccccccccccccccccccccccccccccccccc"

let output_row key amt =
  "Constr 0 [Constr 0 [Constr 0 [B #" ^ key
  ^ "], Constr 1 []], Map [(B #, Map [(B #, I " ^ string_of_int amt
  ^ ")])], Constr 0 [], Constr 1 []]"

let ctx_outputs outs =
  "(con data (Constr 0 [Constr 0 [List [], List [], List ["
  ^ String.concat ", " outs
  ^ "], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_big_fail_last =
  ctx_outputs [ output_row f1 5; output_row f2 6; output_row kCC 1 ]

let ctx_big_fail_middle =
  ctx_outputs [ output_row f1 5; output_row kCC 1; output_row f2 6 ]

let ctx_big_fail_first =
  ctx_outputs [ output_row kCC 1; output_row f1 5; output_row f2 6 ]

let r4_big_prelude =
  ":- predicate(big/1).\n\
   :- argument(big/1, 1, payment_key_hash, out).\n\
   :- determinism(big/1, nondet).\n\
   big(P) :- tx_output(P, A), A >= 5.\n"

let r4_big test =
  probe_module "r4_big"
    (r4_big_prelude
    ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(big(_), N), "
    ^ test ^ ".\n")

let r4_big2_prelude =
  ":- predicate(big2/2).\n\
   :- argument(big2/2, 1, payment_key_hash, out).\n\
   :- argument(big2/2, 2, integer, out).\n\
   :- determinism(big2/2, nondet).\n\
   big2(P, A) :- tx_output(P, A), A >= 5.\n"

let r4_big2 test =
  probe_module "r4_big2"
    (r4_big2_prelude
    ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(big2(_, A), A, N), "
    ^ test ^ ".\n")

let r4_not_big =
  probe_module "r4_not_big"
    (r4_big_prelude
   ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(big(_)).\n")

(* The no-failing-row context pays two distinct payees, so big has two rows. *)
let r4_big_ge2_matrix =
  [ ("fail-last", ctx_big_fail_last, Accept);
    ("fail-middle", ctx_big_fail_middle, Accept);
    ("fail-first", ctx_big_fail_first, Accept);
    ("none-fail", ctx_two_payees, Accept) ]

let r4_big_le1_matrix =
  [ ("fail-last", ctx_big_fail_last, Reject);
    ("fail-middle", ctx_big_fail_middle, Reject);
    ("fail-first", ctx_big_fail_first, Reject);
    ("none-fail", ctx_two_payees, Reject) ]

(* {2 Lane 94 r14 F13 cells} *)

(* F13 (review r12): `=` grounds an Out head variable against an
   In-declared (caller-supplied) head variable. p09 shape and three
   variants (In on the left, In through a chain local, produced then
   tested): accept on one 5-lovelace output, reject on the `B >= 6`
   twin and on no outputs. Runs at default and -O1 with the pinned
   pluc. *)
let r14_in_head_alias clause test =
  probe_module "r14_in_head_alias"
    (":- predicate(alias/2).\n\
      :- argument(alias/2, 1, integer, in).\n\
      :- argument(alias/2, 2, integer, out).\n\
      :- determinism(alias/2, semidet).\n\
      " ^ clause ^ "\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(_, A), alias(A, B), "
    ^ test ^ ".\n")

let r14_in_head_alias_matrix =
  [ ("one-output", ctx_one_output, Accept); ("no-outputs", ctx_outputs [], Reject) ]

let r14_in_head_alias_reject6_matrix =
  [ ("one-output", ctx_one_output, Reject); ("no-outputs", ctx_outputs [], Reject) ]

(* {2 Lane 94 r15 F14/F15 cells} *)

(* F15 (review r13): the forward chain `M = N, N = 5` compiles exactly
   like the reverse order (main compiles both): Accept on a 5-lovelace
   output, Reject on a 1-lovelace output (the `N = 5` test fails) and on
   no outputs. Runs at default and -O1 with the pinned pluc. *)
let r15_alias_out clause test =
  probe_module "r15_alias_out"
    (":- predicate(alias/2).\n\
      :- argument(alias/2, 1, integer, out).\n\
      :- argument(alias/2, 2, integer, out).\n\
      :- determinism(alias/2, semidet).\n\
      " ^ clause ^ "\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(_, A), alias(A, B), "
    ^ test ^ ".\n")

let r15_forward_matrix =
  [ ("five-lovelace", ctx_one_output, Accept);
    ("one-lovelace", ctx_one_lovelace, Reject);
    ("no-outputs", ctx_outputs [], Reject) ]

(* F15: three-goal literal chains in every goal order share one matrix:
   the chain forces the value to 5 whatever the order. *)
let r15_chain_matrix =
  [ ("five-lovelace", ctx_one_output, Accept);
    ("one-lovelace", ctx_one_lovelace, Reject);
    ("no-outputs", ctx_outputs [], Reject) ]

(* F15: the aggregate result grounds the head variable. The count is
   the number of outputs, so exact-2 accepts only the two-payee
   context. *)
let r15_aggroot =
  probe_module "r15_aggroot"
    (":- predicate(h/1).\n\
      :- argument(h/1, 1, integer, out).\n\
      :- determinism(h/1, nondet).\n\
      h(X) :- count(tx_output(P, A), C), X = C.\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- h(N), N >= 2, N <= 2.\n")

let r15_aggroot_matrix =
  [ ("one-output", ctx_one_output, Reject);
    ("two-payees", ctx_two_payees, Accept);
    ("no-outputs", ctx_outputs [], Reject) ]

(* F15: an `=` goal before its producer (p08 shape; main REFUSES it at
   lowering with `CLOG-E3103`, review r15 N2). The checker admits it, so
   this cell pins the compile-time located refusal (r16 converts the
   r15 value matrix, which needed the removed alias arm). *)
let r15_p08 =
  probe_module "r15_p08"
    (":- predicate(h/1).\n\
      :- argument(h/1, 1, payment_key_hash, out).\n\
      :- determinism(h/1, nondet).\n\
      h(X) :- X = P, tx_output(P, _).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(h(_), N), N >= 1.\n")

(* F17 (lane 94 r17, review r16): the r16 positional `CLOG-E3009`
   refusal is deleted — it fired for bound callers too. Each forward
   alias-before-consumer order now refuses at lowering with located
   `CLOG-E3103` at the `=` span for a free caller, exactly like main
   (the comparison/In-call shapes already refused there); a bound caller
   into the same clause compiles with main's values (the `r17_*_bound`
   matrices below). Each reordered producer-first twin keeps its
   declarative values at default and -O1 with the pinned pluc. Expected
   twin verdicts come from the program text: the consumer sees the
   producer's value, so per-key counts/sums and per-key negation decide
   every row below. *)
let r16_q =
  ":- predicate(q/2).\n\
   :- argument(q/2, 1, payment_key_hash, out).\n\
   :- argument(q/2, 2, integer, out).\n\
   :- determinism(q/2, nondet).\n\
   q(P, A) :- tx_output(P, A).\n"

let r16_signer_fwd =
  probe_module "r16_signer_fwd"
    (r16_q
    ^ ":- predicate(p/3).\n\
       :- argument(p/3, 1, tx_info, in).\n\
       :- argument(p/3, 2, payment_key_hash, out).\n\
       :- argument(p/3, 3, integer, out).\n\
       :- determinism(p/3, nondet).\n\
       p(Tx, M, N) :- M = K, count(q(K, _), N), tx_signer(Tx, K).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(Tx, _, N), N >= 2.\n")

let r16_signer_rev =
  probe_module "r16_signer_rev"
    (r16_q
    ^ ":- predicate(p/3).\n\
       :- argument(p/3, 1, tx_info, in).\n\
       :- argument(p/3, 2, payment_key_hash, out).\n\
       :- argument(p/3, 3, integer, out).\n\
       :- determinism(p/3, nondet).\n\
       p(Tx, M, N) :- tx_signer(Tx, K), M = K, count(q(K, _), N).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(Tx, _, N), N >= 2.\n")

(* Ledger contexts with outputs AND signatories (the review's
   sa5b6/sb5a6 shapes): the signer holds exactly one output, two
   outputs to itself, or nothing. *)
let ctx_outputs_sigs outs sigs =
  let rendered =
    match sigs with
    | [] -> "List []"
    | keys -> "List [" ^ String.concat ", " (List.map (fun key -> "B #" ^ key) keys) ^ "]"
  in
  "(con data (Constr 0 [Constr 0 [List [], List [], List ["
  ^ String.concat ", " outs
  ^ "], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], "
  ^ rendered
  ^ ", Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let r16_signer_one = ctx_outputs_sigs [ output_row f1 5; output_row f2 6 ] [ f1 ]
let r16_signer_two = ctx_outputs_sigs [ output_row f1 5; output_row f1 6 ] [ f1 ]
let r16_signer_none = ctx_outputs_sigs [] [ f1 ]

(* The signer holds one amount, so the per-signer output count is 1 and
   the `N >= 2` gate rejects; with two outputs to itself it accepts. *)
let r16_signer_matrix =
  [ ("signer-one-output", r16_signer_one, Reject);
    ("signer-two-outputs", r16_signer_two, Accept);
    ("no-outputs", r16_signer_none, Reject) ]

let r16_count_p =
  ":- predicate(p/2).\n\
   :- argument(p/2, 1, payment_key_hash, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let r16_count_group_fwd =
  probe_module "r16_count_group_fwd"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_, N), N >= 2.\n")

let r16_count_group_named_fwd =
  probe_module "r16_count_group_named_fwd"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(W, N), N >= 2.\n")

let r16_count_group_rev =
  probe_module "r16_count_group_rev"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- tx_output(K, _), M = K, count(q(K, _), N).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_, N), N >= 2.\n")

(* The count is per key, so exact-2 accepts only the context where one
   key holds two amounts. *)
let r16_count_matrix =
  [ ("two-amounts-one-key", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Reject);
    ("one-output", ctx_one_output, Reject) ]

let r16_sum_group_fwd =
  probe_module "r16_sum_group_fwd"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, sum(q(K, A), A, N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_, N), N >= 11.\n")

let r16_sum_group_rev =
  probe_module "r16_sum_group_rev"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- tx_output(K, _), M = K, sum(q(K, A), A, N).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_, N), N >= 11.\n")

(* The sum is per key, so 5 + 6 accepts while a lone 5 rejects. *)
let r16_sum_matrix =
  [ ("two-amounts-one-key", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Reject);
    ("one-output", ctx_one_output, Reject) ]

let r16_bad_p =
  ":- predicate(bad/1).\n\
   :- argument(bad/1, 1, payment_key_hash, in).\n\
   :- determinism(bad/1, semidet).\n\
   bad(P) :- tx_output(P, 5).\n\
   :- predicate(p/1).\n\
   :- argument(p/1, 1, payment_key_hash, out).\n\
   :- determinism(p/1, nondet).\n"

let r16_neg_fwd =
  probe_module "r16_neg_fwd"
    (r16_bad_p
    ^ "p(M) :- M = K, not(bad(K)), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_).\n")

let r16_neg_rev =
  probe_module "r16_neg_rev"
    (r16_bad_p
    ^ "p(M) :- tx_output(K, _), M = K, not(bad(K)).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_).\n")

(* Some key avoids a 5-lovelace output only on the 1-lovelace context. *)
let r16_neg_matrix =
  [ ("one-lovelace", ctx_one_lovelace, Accept);
    ("one-output", ctx_one_output, Reject);
    ("two-payees", ctx_two_payees, Reject) ]

(* F17 (lane 94 r17, review r16): bound callers into the forward
   alias-before-consumer clauses compile with main's values — the r16
   positional `CLOG-E3009` refusal fired on these programs and is
   deleted. Each matrix pins the declarative verdicts from the program
   text at default and -O1: `tx_output(W, _)` binds the Out position to
   each output key in turn, `tx_signer(Tx, W)` to each signer. *)
let r17_count_outcaller_bound =
  probe_module "r17_count_outcaller_bound"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(W, _), p(W, N), N >= 2.\n")

let r17_sum_outcaller_bound =
  probe_module "r17_sum_outcaller_bound"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, sum(q(K, A), A, N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(W, _), p(W, N), N >= 11.\n")

let r17_neg_outcaller_bound =
  probe_module "r17_neg_outcaller_bound"
    (r16_bad_p
    ^ "p(M) :- M = K, not(bad(K)), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(W, _), p(W).\n")

let r17_count_signercaller_bound =
  probe_module "r17_count_signercaller_bound"
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_signer(Tx, W), p(W, N), N >= 2.\n")

(* N3 (lane 94 r19, review r16, ADDENDUM 13(2)): a `_` actual is a fresh
   anonymous variable inside the callee (Datalog/Prolog reading). Each
   wild/fresh twin pair below differs only in the callee call (`p(_)`
   vs `p(W)` with W fresh); both compile and run the same matrix at
   default and -O1 with the pinned pluc. `run_wild_fresh_twins`
   asserts the twin verdicts agree cell by cell on top of the expected
   verdicts from the program text. Before the fix the wild twin
   accepted wherever two keys split the joined amounts (aa:5 + bb:6
   accepted with no key holding both); the fresh twin always joined. *)
let r19_p1 =
  ":- predicate(p/1).\n\
   :- argument(p/1, 1, payment_key_hash, out).\n\
   :- determinism(p/1, nondet).\n"

let r19_caller_tag caller = if String.equal caller "_" then "wild" else "fresh"

let r19_make_join2 caller =
  probe_module ("r19_join2_" ^ r19_caller_tag caller)
    (r19_p1
    ^ "p(M) :- tx_output(M, 5), tx_output(M, 6).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller ^ ").\n")

let r19_join2_wild = r19_make_join2 "_"

let r19_join2_fresh = r19_make_join2 "W"

(* Split amounts across two keys reject; only one key holding both
   accepts. *)
let ctx_two_split = ctx_outputs [ output_row f1 5; output_row f2 6 ]

let ctx_three_567 =
  ctx_outputs [ output_row f1 5; output_row f1 6; output_row f1 7 ]

let r19_join2_matrix =
  [ ("one-output", ctx_one_output, Reject);
    ("two-amounts-one-key", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Reject);
    ("split-amounts", ctx_two_split, Reject) ]

let r19_make_join2d caller =
  probe_module ("r19_join2d_" ^ r19_caller_tag caller)
    (r16_q ^ r19_p1
    ^ "p(M) :- q(M, 5), q(M, 6).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller ^ ").\n")

let r19_join2d_wild = r19_make_join2d "_"

let r19_join2d_fresh = r19_make_join2d "W"

let r19_make_join3 caller =
  probe_module ("r19_join3_" ^ r19_caller_tag caller)
    (r19_p1
    ^ "p(M) :- tx_output(M, 5), tx_output(M, 6), tx_output(M, 7).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller ^ ").\n")

let r19_join3_wild = r19_make_join3 "_"

let r19_join3_fresh = r19_make_join3 "W"

let r19_join3_matrix =
  [ ("one-output", ctx_one_output, Reject);
    ("two-amounts-one-key", ctx_two_5_6, Reject);
    ("split-amounts", ctx_two_split, Reject);
    ("three-amounts-one-key", ctx_three_567, Accept) ]

let r19_make_neg caller =
  probe_module ("r19_neg_" ^ r19_caller_tag caller)
    (r16_bad_p
    ^ "p(M) :- tx_output(M, _), not(bad(M)).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller ^ ").\n")

let r19_neg_wild = r19_make_neg "_"

let r19_neg_fresh = r19_make_neg "W"

(* Some key avoids a 5-lovelace output on the 1-lovelace context and on
   the split context (bb holds only 6); the joined and payee contexts
   have a 5 on every key. *)
let r19_neg_matrix =
  [ ("one-lovelace", ctx_one_lovelace, Accept);
    ("one-output", ctx_one_output, Reject);
    ("two-payees", ctx_two_payees, Reject);
    ("split-amounts", ctx_two_split, Accept) ]

let r19_make_count caller =
  probe_module ("r19_count_" ^ r19_caller_tag caller)
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- tx_output(M, _), count(q(M, _), N).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller
    ^ ", N), N >= 2.\n")

let r19_count_wild = r19_make_count "_"

let r19_count_fresh = r19_make_count "W"

let r19_count_matrix =
  [ ("two-amounts-one-key", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Reject);
    ("one-output", ctx_one_output, Reject);
    ("three-amounts-one-key", ctx_three_567, Accept) ]

let r19_make_sum caller =
  probe_module ("r19_sum_" ^ r19_caller_tag caller)
    (r16_q ^ r16_count_p
    ^ "p(M, N) :- tx_output(M, _), sum(q(M, A), A, N).\n\
       go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(" ^ caller
    ^ ", N), N >= 11.\n")

let r19_sum_wild = r19_make_sum "_"

let r19_sum_fresh = r19_make_sum "W"

(* The per-key distinct-amount sum reaches 11 on 5+6 and on 5+6+7 only. *)
let r19_sum_matrix =
  [ ("two-amounts-one-key", ctx_two_5_6, Accept);
    ("two-payees", ctx_two_payees, Reject);
    ("one-output", ctx_one_output, Reject);
    ("three-amounts-one-key", ctx_three_567, Accept) ]

(* Compile both twins at both levels, assert each twin's expected
   verdicts and that the wild twin agrees with the fresh twin cell by
   cell. *)
let run_wild_fresh_twins label wild_source fresh_source matrix =
  List.iter
    (fun (level, opt) ->
      let wild_uplc = compile ?opt ~label:(label ^ "-wild-" ^ level) wild_source in
      let fresh_uplc = compile ?opt ~label:(label ^ "-fresh-" ^ level) fresh_source in
      List.iter
        (fun (name, ctx, expected) ->
          let wild_actual =
            classify
              (label ^ "-wild/" ^ level ^ "/" ^ name)
              (eval_arg wild_uplc ctx)
          in
          let fresh_actual =
            classify
              (label ^ "-fresh/" ^ level ^ "/" ^ name)
              (eval_arg fresh_uplc ctx)
          in
          assert_equal ~msg:(label ^ "-wild/" ^ level ^ "/" ^ name) expected wild_actual;
          assert_equal ~msg:(label ^ "-fresh/" ^ level ^ "/" ^ name) expected fresh_actual;
          assert_equal ~msg:(label ^ "-twin/" ^ level ^ "/" ^ name) fresh_actual wild_actual)
        matrix)
    levels

let r16_cmp_fwd =
  probe_module "r16_cmp_fwd"
    (":- predicate(p/1).\n\
      :- argument(p/1, 1, integer, out).\n\
      :- determinism(p/1, nondet).\n\
      p(M) :- M = K, K >= 5, tx_output(_, K).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_).\n")

let r16_incall_fwd =
  probe_module "r16_incall_fwd"
    (":- predicate(big/1).\n\
      :- argument(big/1, 1, integer, in).\n\
      :- determinism(big/1, semidet).\n\
      big(X) :- X >= 5.\n\
      :- predicate(p/1).\n\
      :- argument(p/1, 1, integer, out).\n\
      :- determinism(p/1, nondet).\n\
      p(M) :- M = K, big(K), tx_output(_, K).\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- p(_).\n")

(* F14 control: `_` nested in In compound patterns keeps compiling; the
   entry context's spending reference destructures with index 0, so the
   `O = 0` grounding accepts and the `O >= 1` twin rejects. *)
let r15_nested test =
  probe_module "r15_nested"
    (":- predicate(deep/2).\n\
      :- argument(deep/2, 1, script_context, in).\n\
      :- argument(deep/2, 2, integer, out).\n\
      :- determinism(deep/2, det).\n\
      deep(script_context(_, _, spending_script(_, _)), O) :- O = 0.\n\
      go(Ctx) :- deep(Ctx, O), "
    ^ test ^ ".\n")

(* F14 control: named compound input destructuring evaluates. The entry
   context's spending reference has index 0, so `I = 0` holds and the
   Out value is 0. *)
let r15_extract_named test =
  probe_module "r15_extract_named"
    (":- predicate(extract/2).\n\
      :- argument(extract/2, 1, tx_out_ref, in).\n\
      :- argument(extract/2, 2, integer, out).\n\
      :- determinism(extract/2, semidet).\n\
      extract(tx_out_ref(H, I), O) :- I = 0, O = I.\n\
      go(script_context(Tx, R, spending_script(Ref, Datum))) :- extract(Ref, O), "
    ^ test ^ ".\n")

(* F14 control: an In variable repeated in two head positions evaluates
   to the caller-supplied value. *)
let r15_dup test =
  probe_module "r15_dup"
    (":- predicate(dup/2).\n\
      :- argument(dup/2, 1, integer, in).\n\
      :- argument(dup/2, 2, integer, out).\n\
      :- determinism(dup/2, semidet).\n\
      dup(N, N) :- 1 = 1.\n\
      go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- tx_output(_, A), dup(A, B), "
    ^ test ^ ".\n")

let r15_dup_matrix =
  [ ("five-lovelace", ctx_one_output, Accept);
    ("one-lovelace", ctx_one_lovelace, Reject);
    ("no-outputs", ctx_outputs [], Reject) ]

(* F6 fact-only twin: t(W) and r(W, 1) are single-clause helpers; the
   int_add twin forces the runtime fold. With only r(3, 1) the failing
   rows come first, with only r(2, 1) a failing row comes after a
   passing one: both count 3. *)
let ints_qrtp =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(r/2).\n\
   :- argument(r/2, 1, integer, out).\n\
   :- argument(r/2, 2, integer, out).\n\
   :- determinism(r/2, nondet).\n\
   :- predicate(t/1).\n\
   :- argument(t/1, 1, integer, out).\n\
   :- determinism(t/1, nondet).\n\
   :- predicate(p/2).\n\
   :- argument(p/2, 1, integer, out).\n\
   :- argument(p/2, 2, integer, out).\n\
   :- determinism(p/2, nondet).\n"

let r4_fact name rfact test =
  probe_module name
    (ints_qrtp ^ "q(1).\nq(2).\nq(3).\n" ^ rfact ^ "\n\nt(Z) :- q(Z).\n\
     p(Y, W) :- t(W), r(W, 1), q(Y), int_add(Y, 0, C), C >= Y.\n"
    ^ go_count_p2_tail test)

let r4_fact_r21_exact = r4_fact "r4_fact_r21" "r(2, 1)." "N >= 3, N <= 3"
let r4_fact_r21_reject = r4_fact "r4_fact_r21" "r(2, 1)." "N >= 4"
let r4_fact_r31_exact = r4_fact "r4_fact_r31" "r(3, 1)." "N >= 3, N <= 3"
let r4_fact_r31_reject = r4_fact "r4_fact_r31" "r(3, 1)." "N >= 4"

(* F5: clause-locals shared across body goals stay shared in the static
   evaluator: r(W, Y), q(Y) constrains the second goal, so t is empty.
   The int_add twin forces the runtime fold: both paths agree. *)
let ints_qrt =
  ":- predicate(q/1).\n\
   :- argument(q/1, 1, integer, out).\n\
   :- determinism(q/1, nondet).\n\
   :- predicate(r/2).\n\
   :- argument(r/2, 1, integer, out).\n\
   :- argument(r/2, 2, integer, out).\n\
   :- determinism(r/2, nondet).\n\
   :- predicate(t/1).\n\
   :- argument(t/1, 1, integer, out).\n\
   :- determinism(t/1, nondet).\n"

let r4_local_facts = "q(3).\nq(1).\nr(1, 2).\n"

let go_count_t_tail test =
  "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(t(_), N), "
  ^ test ^ ".\n"

let r4_local_static test =
  probe_module "r4_local_static"
    (ints_qrt ^ r4_local_facts ^ "t(X) :- r(W, Y), q(Y), q(X).\n"
    ^ go_count_t_tail test)

let r4_local_rt test =
  probe_module "r4_local_rt"
    (ints_qrt ^ r4_local_facts
   ^ "t(X) :- r(W, Y), q(Y), q(X), int_add(X, 0, C), C >= X.\n"
    ^ go_count_t_tail test)

let r4_local_rep_body = "t(X) :- r(W, W), q(X).\n"

let r4_local_rep test =
  probe_module "r4_local_rep"
    (ints_qrt ^ r4_local_facts ^ r4_local_rep_body ^ go_count_t_tail test)

let r4_local_rep_rt test =
  probe_module "r4_local_rep_rt"
    (ints_qrt ^ r4_local_facts
   ^ "t(X) :- r(W, W), q(X), int_add(X, 0, C), C >= X.\n"
    ^ go_count_t_tail test)

let r4_local_not =
  probe_module "r4_local_not"
    (ints_qrt ^ r4_local_facts ^ "t(X) :- r(W, Y), q(Y), q(X).\n"
   ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(t(_)).\n")

let r4_local_sum =
  probe_module "r4_local_sum"
    (ints_qrt ^ r4_local_facts ^ "t(X) :- r(W, Y), q(Y), q(X).\n"
   ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(t(V), V, N), N >= 0, N <= 0.\n")

(* Lane 94 r5: uniform-walk-convention pins (F7 script-input walk, F8 nested-walk composition). *)
let r5_f7_count =
  probe_module "r5_f7_count"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_input_value(_, _, _, _), N), N >= 1, N <= 1.\n")
let r5_f7_not =
  probe_module "r5_f7_not"
    (":- predicate(paid_in/1).\n:- argument(paid_in/1, 1, payment_key_hash, out).\n:- determinism(paid_in/1, nondet).\npaid_in(P) :- tx_input_value(P, _Cs, _Tn, _Q).\ngo(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(paid_in(_)).\n")
let r5_f7_sum =
  probe_module "r5_f7_sum"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(tx_input_value(_, _, _, Q), Q, N), N >= 16, N <= 16.\n")
let r5_f8a_tok =
  probe_module "r5_f8a_tok"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_output_value(_, _, \"746f6b\", _), N), N >= 1.\n")
let r5_f8a_not =
  probe_module "r5_f8a_not"
    (":- predicate(has_tok/1).\n:- argument(has_tok/1, 1, payment_key_hash, out).\n:- determinism(has_tok/1, nondet).\nhas_tok(P) :- tx_output_value(P, _Cs, \"746f6b\", _Q).\ngo(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(has_tok(_)).\n")
let r5_f8b_in =
  probe_module "r5_f8b_in"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_input_value(_, _, _, _), N), N >= 3, N <= 3.\n")
let r5_f8b_sum =
  probe_module "r5_f8b_sum"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(tx_input_value(_, _, _, Q), Q, N), N >= 13, N <= 13.\n")
let r5_out_ma_count =
  probe_module "r5_out_ma_count"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_output_value(_, _, _, _), N), N >= 7, N <= 7.\n")
let r5_out_ma_sum =
  probe_module "r5_out_ma_sum"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum(tx_output_value(_, _, _, Q), Q, N), N >= 26, N <= 26.\n")
let r5_mint_tok =
  probe_module "r5_mint_tok"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(tx_mint(_, \"746f6b\", _), N), N >= 1.\n")
let r5_mint_not =
  probe_module "r5_mint_not"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(tx_mint(_, \"746f6b\", _)).\n")
let r5_soa =
  probe_module "r5_soa"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- sum_output_asset(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'), \"70707070707070707070707070707070707070707070707070707070\", \"746f6b\", T), T >= 100, T <= 100.\n")

(* Lane 94 r6 N1: a literal substituted for a det-aggregate result
   inside count/not (single-clause wrapper over sum_output_asset)
   lowers the literal as a test against a fresh result variable. *)
let r6_n1_prelude =
  ":- predicate(h/1).\n\
   :- argument(h/1, 1, integer, out).\n\
   :- determinism(h/1, nondet).\n\
   h(T) :- sum_output_asset(pkh('bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'), \"70707070707070707070707070707070707070707070707070707070\", \"746f6b\", T).\n"

let r6_n1_count =
  probe_module "r6_n1_count"
    (r6_n1_prelude
    ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- count(h(100), N), N >= 1.\n")

let r6_n1_not =
  probe_module "r6_n1_not"
    (r6_n1_prelude
    ^ "go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- not(h(100)).\n")

(* Lane 94 r6 F9 target pins: 16-output plain and multi-asset contexts.
   Contexts are generated (distinct payees, ada 5+i, multi adds one
   policy with three tokens 1/2/3): plain16 = 16 rows, multi16 = 64
   rows. Exact count/sum pins below; plain64 (64 rows, ~6G cpu, over
   the 25s pluc cap) stays an artifact pin in the growth table. *)
let r6_key i =
  let byte = Printf.sprintf "%02x" (0xa0 + i) in
  String.concat "" (List.init 28 (fun _ -> byte))

let r6_txid = String.concat "" (List.init 32 (fun _ -> "01"))

let r6_value_plain ada =
  "Map [(B #, Map [(B #, I " ^ string_of_int ada ^ ")])]"

let r6_value_multi ada =
  "Map [(B #, Map [(B #, I " ^ string_of_int ada ^ ")]), (B #"
  ^ String.concat "" (List.init 28 (fun _ -> "aa"))
  ^ ", Map [(B #"
  ^ String.concat "" (List.init 32 (fun _ -> "bb"))
  ^ ", I 1), (B #616161, I 2), (B #626262, I 3)])]"

let r6_output_cred cred value =
  "Constr 0 [Constr 0 [" ^ cred ^ ", Constr 1 []], " ^ value
  ^ ", Constr 0 [], Constr 1 []]"

let r6_output key ada multi =
  r6_output_cred ("Constr 0 [B #" ^ key ^ "]")
    (if multi then r6_value_multi ada else r6_value_plain ada)

let r6_input idx output =
  "Constr 0 [Constr 0 [B #" ^ r6_txid ^ ", I " ^ string_of_int idx ^ "], "
  ^ output ^ "]"

let r6_ctx_tail =
  "], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], \
   Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   B #7474747474747474747474747474747474747474747474747474747474747474, Map [], \
   List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], \
   Constr 1 []]]))"

let r6_ctx outputs =
  let inputs = List.mapi r6_input outputs in
  "(con data (Constr 0 [Constr 0 [List [" ^ String.concat ", " inputs
  ^ "], List [], List [" ^ String.concat ", " outputs ^ r6_ctx_tail

let r6_plain16 =
  List.init 16 (fun i -> r6_output (r6_key i) (5 + i) false)

let r6_multi16 =
  List.init 16 (fun i -> r6_output (r6_key i) (5 + i) true)

let ctx_r6_plain16 = r6_ctx r6_plain16

let ctx_r6_multi16 = r6_ctx r6_multi16

let r6_dup_output = r6_output (String.concat "" (List.init 28 (fun _ -> "aa"))) 5 false

let ctx_r6_dup2 = r6_ctx [ r6_dup_output; r6_dup_output ]

let ctx_r6_malcred =
  r6_ctx
    [ r6_output_cred "Constr 0 [I 5]" (r6_value_plain 5);
      r6_output (String.concat "" (List.init 28 (fun _ -> "bb"))) 7 false ]

let r6_f9_val_count16 =
  probe_module "r6_f9_val_count16"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output_value(_, _, _, _), N), N >= 16, N <= 16.\n")

let r6_f9_val_count16_multi =
  probe_module "r6_f9_val_count16_multi"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output_value(_, _, _, _), N), N >= 64, N <= 64.\n")

let r6_f9_out_count16 =
  probe_module "r6_f9_out_count16"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output(_, _), N), N >= 16, N <= 16.\n")

let r6_f9_out_count16_multi =
  probe_module "r6_f9_out_count16_multi"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output(_, _), N), N >= 16, N <= 16.\n")

let r6_f9_val_sum200 =
  probe_module "r6_f9_val_sum200"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      sum(tx_output_value(_, _, _, Q), Q, N), N >= 200, N <= 200.\n")

let r6_f9_val_sum296 =
  probe_module "r6_f9_val_sum296"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      sum(tx_output_value(_, _, _, Q), Q, N), N >= 296, N <= 296.\n")

(* Lane 94 r7 ("Every output counts", supersedes B3): two byte-identical
   outputs count 2, not 1. *)
let r6_dup_exact1 =
  probe_module "r6_dup_exact1"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output_value(_, _, _, _), N), N >= 1, N <= 1.\n")

let r6_dup_acc2 =
  probe_module "r6_dup_acc2"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output_value(_, _, _, _), N), N >= 2.\n")

(* Lane 94 r7 ("Every output counts", kept cells; also the lane-97
   lockedmod confirm: HEAD sums every output, identical or not — main's
   cons_value dedups sums by integer VALUE, so [5,5] totals 5 there).
   Exact bounds discriminate: old collapse gives count 1 / sum 5. *)
let r7_count_identical_exact2 =
  probe_module "r7_count_identical_exact2"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output(_, _), N), N >= 2, N <= 2.\n")

let r7_sum_identical_exact10 =
  probe_module "r7_sum_identical_exact10"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      sum(tx_output(_, A), A, N), N >= 10, N <= 10.\n")

(* N6: `Constr 0 [I 5]` as a pubkey credential faults on HEAD (fail-closed)
   where BASE skips the row. Ledger-unreachable shape; pinned as Reject. *)
let r6_malcred_count =
  probe_module "r6_malcred_count"
    ("go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- \
      count(tx_output_value(_, _, _, _), N), N >= 1.\n")

let ctx_r5_script_first =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 1 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 1], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 7)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_script_mid =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 7)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 1], Constr 0 [Constr 0 [Constr 1 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 2], Constr 0 [Constr 0 [Constr 0 [B #cccccccccccccccccccccccccccccccccccccccccccccccccccccccc], Constr 1 []], Map [(B #, Map [(B #, I 9)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_script_only =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 1 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ada_first =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 100)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_tok_first =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 100)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ada_only =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ma_in_first =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 1)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 1], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 7)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ma_in_last =
  "(con data (Constr 0 [Constr 0 [List [Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 0], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 7)])], Constr 0 [], Constr 1 []]], Constr 0 [Constr 0 [B #0101010101010101010101010101010101010101010101010101010101010101, I 1], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 1)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ma_out_first =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 1), (B #616161, I 2), (B #626262, I 3)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #cccccccccccccccccccccccccccccccccccccccccccccccccccccccc], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #dddddddddddddddddddddddddddddddddddddddddddddddddddddddd], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_ma_out_last =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #cccccccccccccccccccccccccccccccccccccccccccccccccccccccc], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #dddddddddddddddddddddddddddddddddddddddddddddddddddddddd], Constr 1 []], Map [(B #, Map [(B #, I 5)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #, Map [(B #, I 5)]), (B #70707070707070707070707070707070707070707070707070707070, Map [(B #746f6b, I 1), (B #616161, I 2), (B #626262, I 3)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_mint_other_tok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #616161, I 1)]), (B #71717171717171717171717171717171717171717171717171717171, Map [(B #746f6b, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let ctx_r5_mint_no_tok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #616161, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

let check_matrix label uplc matrix =
  List.iter
    (fun (name, sigs, expected) ->
      let actual = classify (label ^ "/" ^ name) (eval_arg uplc (context_of_sigs sigs)) in
      assert_equal ~msg:(label ^ "/" ^ name) expected actual)
    matrix

let check_malformed label uplc =
  let actual = classify (label ^ "/malformed-sigs") (eval_arg uplc malformed_sigs) in
  assert_equal ~msg:(label ^ "/malformed-sigs") Reject actual

(* {2 Lane 94 r10 N-I: sort-path deductible cells}

   Each cell runs at default and -O1 via run_cell_raw. S1 pins an
   all-equal helper (dedup to 1); S2 an empty direct walk (0); S3
   negative/zero integer heads through a mint helper, with a count twin
   and an exact-sum twin (0 + -5 + 7 = 2); S4 the ("3031","0")/("30","310")
   prefix-ambiguity pair (one naive string concatenation, two typed
   rows); S5
   the two-clause pm/1 union helper over the input walk. *)

let ni_s1_paid threshold =
  ":- module(l94_ni_s1, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(paid/1).\n\
   :- argument(paid/1, 1, payment_key_hash, out).\n\
   :- determinism(paid/1, nondet).\n\
   paid(P) :- tx_output(P, _).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
   \    count(paid(_), N), N >= "
  ^ string_of_int threshold ^ ".\n"

let ni_s2_empty threshold =
  ":- module(l94_ni_s2, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
   \    count(tx_output(_, _), N), N >= "
  ^ string_of_int threshold ^ ".\n"

let ni_s3_mm_count threshold =
  ":- module(l94_ni_s3, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(mm/3).\n\
   :- argument(mm/3, 1, currency_symbol, out).\n\
   :- argument(mm/3, 2, token_name, out).\n\
   :- argument(mm/3, 3, integer, out).\n\
   :- determinism(mm/3, nondet).\n\
   mm(C, T, Q) :- tx_mint(C, T, Q).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
   \    count(mm(_, _, _), N), N >= "
  ^ string_of_int threshold ^ ".\n"

let ni_s3_mm_sum threshold =
  ":- module(l94_ni_s3_sum, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(mm/3).\n\
   :- argument(mm/3, 1, currency_symbol, out).\n\
   :- argument(mm/3, 2, token_name, out).\n\
   :- argument(mm/3, 3, integer, out).\n\
   :- determinism(mm/3, nondet).\n\
   mm(C, T, Q) :- tx_mint(C, T, Q).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
   \    sum(mm(_, _, Q), Q, Total), Total >= "
  ^ string_of_int threshold ^ ".\n"

let ni_s4_ambig threshold =
  ":- module(l94_ni_s4, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(outval/4).\n\
   :- argument(outval/4, 1, payment_key_hash, out).\n\
   :- argument(outval/4, 2, currency_symbol, out).\n\
   :- argument(outval/4, 3, token_name, out).\n\
   :- argument(outval/4, 4, integer, out).\n\
   :- determinism(outval/4, nondet).\n\
   outval(P, C, T, Q) :- tx_output_value(P, C, T, Q).\n\
   go(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))) :-\n\
   \    count(outval(_, _, _, _), N), N >= "
  ^ string_of_int threshold ^ ".\n"

let ni_s5_pm threshold =
  ":- module(l94_ni_s5, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   :- predicate(pm/1).\n\
   :- argument(pm/1, 1, payment_key_hash, out).\n\
   :- determinism(pm/1, nondet).\n\
   pm(X) :- tx_output(X, _).\n\
   pm(X) :- tx_input_value(X, _, _, _).\n\
   go(script_context(TxInfo, R, spending_script(_Ref, _Datum))) :-\n\
   \    count(pm(_), N), N >= "
  ^ string_of_int threshold ^ ".\n"

(* Mint edge context: no outputs, one policy with quantities 0, -5, 7. *)
let ctx_ni_mint =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb, Map [(B #, I 0), (B #746f6b, I -5), (B #3031, I 7)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

(* Prefix-ambiguity context: same payee, (T="3031", Q=0) vs (T="30", Q=310):
   "3031"+"0" = "30"+"310" as strings, two typed rows. *)
let ctx_ni_ambig =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #cccccccccccccccccccccccccccccccccccccccccccccccccccccccc, Map [(B #3031, I 0)])], Constr 0 [], Constr 1 []], Constr 0 [Constr 0 [Constr 0 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa], Constr 1 []], Map [(B #cccccccccccccccccccccccccccccccccccccccccccccccccccccccc, Map [(B #30, I 310)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 []]]))"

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
         @ List.map
             (fun (level, opt) ->
               (Printf.sprintf "shape-cu032/%s" level) >:: (fun _ ->
                 let uplc = compile ?opt ~label:("shape-cu032-" ^ level) shape_cu032 in
                 check_matrix ("shape-cu032/" ^ level) uplc cu032_matrix;
                 check_malformed ("shape-cu032/" ^ level) uplc))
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
             levels
         @ [ ("r2/disjunction-three/reject-4") >:: (fun _ ->
               run_cell_raw "r2-disjunction-three-reject-4" r2_disj3_reject (context_of_sigs []) Reject);
             ("r2/disjunction-three/exact-3") >:: (fun _ ->
               run_cell_raw "r2-disjunction-three-exact-3" r2_disj3_exact (context_of_sigs []) Accept);
             ("r2/disjunction-two/reject-3") >:: (fun _ ->
               run_cell_raw "r2-disjunction-two-reject-3" r2_disj2 (context_of_sigs []) Reject);
             ("r2/disjunction-two-runtime/accept-3") >:: (fun _ ->
               run_cell_raw "r2-disjunction-two-runtime-accept-3" r2_disj_rt_accept (context_of_sigs []) Accept);
             ("r2/disjunction-two-runtime/reject-4") >:: (fun _ ->
               run_cell_raw "r2-disjunction-two-runtime-reject-4" r2_disj_rt_reject (context_of_sigs []) Reject);
             ("r2/projection/reject-2") >:: (fun _ ->
               run_cell_raw "r2-projection-reject-2" r2_proj1_reject (context_of_sigs []) Reject);
             ("r2/projection/exact-1") >:: (fun _ ->
               run_cell_raw "r2-projection-exact-1" r2_proj1_exact (context_of_sigs []) Accept);
             ("r2/projection-runtime/accept-1") >:: (fun _ ->
               run_cell_raw "r2-projection-runtime-accept-1" r2_proj_rt (context_of_sigs []) Accept);
             ("r2/walk-disjunction-1/matrix") >:: (fun _ ->
               run_matrix_raw "r2-walk-disjunction-1" r2_walk1 (walk_matrix 1));
             ("r2/walk-disjunction-2/matrix") >:: (fun _ ->
               run_matrix_raw "r2-walk-disjunction-2" r2_walk2 (walk_matrix 2));
             ("r2/walk-disjunction-3/matrix") >:: (fun _ ->
               run_matrix_raw "r2-walk-disjunction-3" r2_walk3 (walk_matrix 3));
             ("r2/walk-disjunction-4/matrix") >:: (fun _ ->
               run_matrix_raw "r2-walk-disjunction-4" r2_walk4 (walk_matrix 4));
             ("r2/signer-validation/matrix") >:: (fun _ ->
               run_matrix_raw "r2-signer-validation" r2_signer_validation r2_signer_validation_matrix);
             ("r2/output-count1/matrix") >:: (fun _ ->
               run_matrix_raw "r2-output-count1" r2_output_count1 r2_output_count1_matrix);
             ("r2/outputs-count/matrix") >:: (fun _ ->
               run_matrix_raw "r2-outputs-count" r2_outputs_count r2_outputs_count_matrix);
             ("r2/input-count1/matrix") >:: (fun _ ->
               run_matrix_raw "r2-input-count1" r2_input_count1 r2_input_count1_matrix);
             ("r2/sum-items/accept-10") >:: (fun _ ->
               run_cell_raw "r2-sum-items-accept-10" r2_sum_items10 (context_of_sigs []) Accept);
             ("r2/sum-items/reject-11") >:: (fun _ ->
               run_cell_raw "r2-sum-items-reject-11" r2_sum_items11 (context_of_sigs []) Reject);
             ("r2/sum-paid-10/matrix") >:: (fun _ ->
               run_matrix_raw "r2-sum-paid-10" r2_sum_paid10 r2_sum_paid10_matrix);
             ("r2/sum-outputs/matrix") >:: (fun _ ->
               run_matrix_raw "r2-sum-outputs" r2_sum_outputs10 r2_outputs_sum_matrix);
             ("r2/sum-identical/accept-10") >:: (fun _ ->
               run_cell_raw "r2-sum-identical-accept-10" r2_sum_outputs10 ctx_duplicate Accept);
             ("r2/sum-identical/accept-5") >:: (fun _ ->
               run_cell_raw "r2-sum-identical-accept-5" r2_sum_outputs5 ctx_duplicate Accept);
             ("r2/not-disjunction/accepts") >:: (fun _ ->
               run_cell_raw "r2-not-disjunction-accepts" r2_not_disjunction (context_of_sigs []) Accept);
             ("r2/stress-d1/accepts") >:: (fun _ ->
               run_cell_raw "r2-stress-d1-accepts" r2_stress_d1 (context_of_sigs []) Accept);
             ("r2/stress-d7/accepts") >:: (fun _ ->
               run_cell_raw "r2-stress-d7-accepts" r2_stress_d7 (context_of_sigs []) Accept);
             ("r2/stress-n6/accepts") >:: (fun _ ->
               run_cell_raw "r2-stress-n6-accepts" r2_stress_n6 (context_of_sigs []) Accept);
             ("r2/stress-rstress-d7/accepts") >:: (fun _ ->
               run_cell_raw "r2-stress-rstress-d7-accepts" r2_rstress_d7 (context_of_sigs []) Accept);
             ("r3/collision/exact-4") >:: (fun _ ->
               run_cell_raw "r3-collision-exact-4" (r3_collision "N >= 4, N <= 4") (context_of_sigs []) Accept);
             ("r3/collision/reject-5") >:: (fun _ ->
               run_cell_raw "r3-collision-reject-5" (r3_collision "N >= 5") (context_of_sigs []) Reject);
             ("r3/collision-runtime/exact-4") >:: (fun _ ->
               run_cell_raw "r3-collision-runtime-exact-4" (r3_collision_rt "N >= 4, N <= 4") (context_of_sigs []) Accept);
             ("r3/collision-runtime/reject-5") >:: (fun _ ->
               run_cell_raw "r3-collision-runtime-reject-5" (r3_collision_rt "N >= 5") (context_of_sigs []) Reject);
             ("r3/repeat/exact-2-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-repeat-exact-2-e3103"
                 (r3_repeat "N >= 2, N <= 2")
                 ~var:"X" ~clause:"same/2"
                 ~suggest:"write `A = B` where same(A, B) is called");
             ("r3/repeat/reject-3-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-repeat-reject-3-e3103" (r3_repeat "N >= 3")
                 ~var:"X" ~clause:"same/2"
                 ~suggest:"write `A = B` where same(A, B) is called");
             ("r3/repeat-runtime/exact-2-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-repeat-runtime-exact-2-e3103"
                 (r3_repeat_rt "N >= 2, N <= 2")
                 ~var:"X" ~clause:"same/2"
                 ~suggest:"write `A = B` where same(A, B) is called");
             ("r3/repeat-runtime/reject-3-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-repeat-runtime-reject-3-e3103"
                 (r3_repeat_rt "N >= 3") ~var:"X" ~clause:"same/2"
                 ~suggest:"write `A = B` where same(A, B) is called");
             ("r13/equal-binds/exact-1-matrix") >:: (fun _ ->
               run_matrix_raw "r13-equal-binds-exact-1" (r13_equal_binds "N >= 1, N <= 1") r13_equal_binds_exact1_matrix);
             ("r13/equal-binds/ge-2-matrix") >:: (fun _ ->
               run_matrix_raw "r13-equal-binds-ge-2" (r13_equal_binds "N >= 2") r13_equal_binds_ge2_matrix);
             ("r13/equal-both-free/e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r13-equal-both-free-e3103" r13_equal_both_free
                 ~var:"X" ~clause:"h/1"
                 ~suggest:"bind the variable with a positive body literal");
             ("r13/equal-callsite/exact-2") >:: (fun _ ->
               run_cell_raw "r13-equal-callsite-exact-2" (r13_equal_callsite "N >= 2, N <= 2") (context_of_sigs []) Accept);
             ("r13/equal-callsite/reject-3") >:: (fun _ ->
               run_cell_raw "r13-equal-callsite-reject-3" (r13_equal_callsite "N >= 3") (context_of_sigs []) Reject);
             ("r14/in-head-alias/matrix") >:: (fun _ ->
               run_matrix_raw "r14-in-head-alias" (r14_in_head_alias "alias(N, M) :- M = N." "B >= 1") r14_in_head_alias_matrix);
             ("r14/in-head-alias/reject-6-matrix") >:: (fun _ ->
               run_matrix_raw "r14-in-head-alias-reject-6" (r14_in_head_alias "alias(N, M) :- M = N." "B >= 6") r14_in_head_alias_reject6_matrix);
             ("r14/in-head-alias-left/matrix") >:: (fun _ ->
               run_matrix_raw "r14-in-head-alias-left" (r14_in_head_alias "alias(N, M) :- N = M." "B >= 1") r14_in_head_alias_matrix);
             ("r14/in-head-alias-chain/matrix") >:: (fun _ ->
               run_matrix_raw "r14-in-head-alias-chain" (r14_in_head_alias "alias(N, M) :- K = N, M = K." "B >= 1") r14_in_head_alias_matrix);
             (* N1 follow-up (review r13): the produced-then-tested
                `M = N, M >= 0` shape was checker-only in r14; it now
                also runs its value matrix (same oracles as p09). *)
             ("r14/in-head-alias-use/matrix") >:: (fun _ ->
               run_matrix_raw "r14-in-head-alias-use" (r14_in_head_alias "alias(N, M) :- M = N, M >= 0." "B >= 1") r14_in_head_alias_matrix);
             ("r15/forward/matrix") >:: (fun _ ->
               run_matrix_raw "r15-forward" (r15_alias_out "alias(N, M) :- M = N, N = 5." "B >= 1") r15_forward_matrix);
             ("r15/reverse/matrix") >:: (fun _ ->
               run_matrix_raw "r15-reverse" (r15_alias_out "alias(N, M) :- N = 5, M = N." "B >= 1") r15_forward_matrix);
             (* F16 (lane 94 r16): the both-free-first-goal chain orders
                refuse at lowering (`CLOG-E3103` at the `=` goal, exactly
                like main): the checker admits them through the F15
                fixpoint, but the lowerer runs left to right and the
                first `=` has no bound side. *)
             ("r15/chain3/order-0") >:: (fun _ ->
               run_located_refusal_raw "r15-chain3-0"
                 (r15_alias_out "alias(N, M) :- M = K, K = N, N = 5." "B >= 5")
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             ("r15/chain3/order-1") >:: (fun _ ->
               run_located_refusal_raw "r15-chain3-1"
                 (r15_alias_out "alias(N, M) :- M = K, N = 5, K = N." "B >= 5")
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             ("r15/chain3/order-2") >:: (fun _ ->
               run_matrix_raw "r15-chain3-2" (r15_alias_out "alias(N, M) :- K = N, M = K, N = 5." "B >= 5") r15_chain_matrix);
             ("r15/chain3/order-3") >:: (fun _ ->
               run_matrix_raw "r15-chain3-3" (r15_alias_out "alias(N, M) :- K = N, N = 5, M = K." "B >= 5") r15_chain_matrix);
             ("r15/chain3/order-4") >:: (fun _ ->
               run_located_refusal_raw "r15-chain3-4"
                 (r15_alias_out "alias(N, M) :- N = 5, M = K, K = N." "B >= 5")
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             ("r15/chain3/order-5") >:: (fun _ ->
               run_matrix_raw "r15-chain3-5" (r15_alias_out "alias(N, M) :- N = 5, K = N, M = K." "B >= 5") r15_chain_matrix);
             ("r15/aggroot/matrix") >:: (fun _ ->
               run_matrix_raw "r15-aggroot" r15_aggroot r15_aggroot_matrix);
             (* F16 (lane 94 r16): p08 refuses at lowering (`CLOG-E3103`
                at the `=` goal, exactly like main, review r15 N2): the
                checker admits the equality-first order, but the free
                caller leaves `X = P` with no bound side. *)
             ("r15/p08/refusal") >:: (fun _ ->
               run_located_refusal_raw "r15-p08" r15_p08
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             (* F17 (lane 94 r17, review r16): the F16 reproducer and its
                count/sum/negation variants refuse located `CLOG-E3103`
                at the `=` for a free caller; the reordered
                producer-first twins and the bound-caller forward twins
                keep their declarative values. *)
             ("r16/signer-fwd/refusal") >:: (fun _ ->
               run_equal_refusal_raw "r16-signer-fwd" r16_signer_fwd ~line:15
                 ~col:16 ~end_col:21);
             ("r16/signer-rev/matrix") >:: (fun _ ->
               run_matrix_raw "r16-signer-rev" r16_signer_rev r16_signer_matrix);
             ("r16/count-group-fwd/refusal") >:: (fun _ ->
               run_equal_refusal_raw "r16-count-group-fwd" r16_count_group_fwd
                 ~line:14 ~col:12 ~end_col:17);
             ("r16/count-group-named-fwd/refusal") >:: (fun _ ->
               run_equal_refusal_raw "r16-count-group-named-fwd"
                 r16_count_group_named_fwd ~line:14 ~col:12 ~end_col:17);
             ("r16/count-group-rev/matrix") >:: (fun _ ->
               run_matrix_raw "r16-count-group-rev" r16_count_group_rev r16_count_matrix);
             ("r16/sum-group-fwd/refusal") >:: (fun _ ->
               run_equal_refusal_raw "r16-sum-group-fwd" r16_sum_group_fwd
                 ~line:14 ~col:12 ~end_col:17);
             ("r16/sum-group-rev/matrix") >:: (fun _ ->
               run_matrix_raw "r16-sum-group-rev" r16_sum_group_rev r16_sum_matrix);
             ("r16/neg-fwd/refusal") >:: (fun _ ->
               run_equal_refusal_raw "r16-neg-fwd" r16_neg_fwd ~line:12 ~col:9
                 ~end_col:14);
             ("r16/neg-rev/matrix") >:: (fun _ ->
               run_matrix_raw "r16-neg-rev" r16_neg_rev r16_neg_matrix);
             (* F17 (lane 94 r17, review r16): the same forward clauses
                with bound callers compute main's values. *)
             ("r17/count-outcaller-bound/matrix") >:: (fun _ ->
               run_matrix_raw "r17-count-outcaller-bound"
                 r17_count_outcaller_bound r16_count_matrix);
             ("r17/sum-outcaller-bound/matrix") >:: (fun _ ->
               run_matrix_raw "r17-sum-outcaller-bound"
                 r17_sum_outcaller_bound r16_sum_matrix);
             ("r17/neg-outcaller-bound/matrix") >:: (fun _ ->
               run_matrix_raw "r17-neg-outcaller-bound"
                 r17_neg_outcaller_bound r16_neg_matrix);
             ("r17/count-signercaller-bound/matrix") >:: (fun _ ->
               run_matrix_raw "r17-count-signercaller-bound"
                 r17_count_signercaller_bound r16_signer_matrix);
             (* N3 (lane 94 r19, review r16, ADDENDUM 13(2)): the
                wild/fresh caller twins agree cell by cell. *)
             ("r19/join2-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-join2" r19_join2_wild r19_join2_fresh
                 r19_join2_matrix);
             ("r19/join2-derived-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-join2d" r19_join2d_wild
                 r19_join2d_fresh r19_join2_matrix);
             ("r19/join3-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-join3" r19_join3_wild r19_join3_fresh
                 r19_join3_matrix);
             ("r19/neg-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-neg" r19_neg_wild r19_neg_fresh
                 r19_neg_matrix);
             ("r19/count-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-count" r19_count_wild r19_count_fresh
                 r19_count_matrix);
             ("r19/sum-twins") >:: (fun _ ->
               run_wild_fresh_twins "r19-sum" r19_sum_wild r19_sum_fresh
                 r19_sum_matrix);
             ("r16/cmp-fwd/refusal") >:: (fun _ ->
               run_located_refusal_raw "r16-cmp-fwd" r16_cmp_fwd
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             ("r16/incall-fwd/refusal") >:: (fun _ ->
               run_located_refusal_raw "r16-incall-fwd" r16_incall_fwd
                 ~code:"CLOG-E3103" ~var:None ~fragment:"not bound before this goal");
             ("r15/nested/accept") >:: (fun _ ->
               run_cell_raw "r15-nested-accept" (r15_nested "O >= 0") ctx_one_output Accept);
             ("r15/nested/reject") >:: (fun _ ->
               run_cell_raw "r15-nested-reject" (r15_nested "O >= 1") ctx_one_output Reject);
             ("r15/extract-named/accept") >:: (fun _ ->
               run_cell_raw "r15-extract-named-accept" (r15_extract_named "O >= 0") ctx_one_output Accept);
             ("r15/extract-named/reject") >:: (fun _ ->
               run_cell_raw "r15-extract-named-reject" (r15_extract_named "O >= 1") ctx_one_output Reject);
             ("r15/dup/matrix") >:: (fun _ ->
               run_matrix_raw "r15-dup" (r15_dup "B >= 5") r15_dup_matrix);
             ("r3/derived-paid/exact-1-matrix") >:: (fun _ ->
               run_matrix_raw "r3-derived-paid-exact-1" (r3_derived_paid "N >= 1, N <= 1") r3_derived_paid_exact1_matrix);
             ("r3/derived-paid/ge-2-matrix") >:: (fun _ ->
               run_matrix_raw "r3-derived-paid-ge-2" (r3_derived_paid "N >= 2") r3_derived_paid_ge2_matrix);
             ("r3/derived-flag/exact-1-matrix") >:: (fun _ ->
               run_matrix_raw "r3-derived-flag-exact-1" r3_derived_flag r3_derived_flag_matrix);
             ("r3/derived-sum/sum-10-matrix") >:: (fun _ ->
               run_matrix_raw "r3-derived-sum-10" (r3_derived_sum "N >= 10") r3_derived_sum10_matrix);
             ("r3/derived-sum/sum-5-matrix") >:: (fun _ ->
               run_matrix_raw "r3-derived-sum-5" (r3_derived_sum "N >= 5, N <= 5") r3_derived_sum5_matrix);
             ("r3/unbound-multi/exact-3-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-unbound-multi-exact-3-e3103"
                 (r3_unbound_multi "N >= 3, N <= 3")
                 ~var:"_T" ~clause:"p/2"
                 ~suggest:"bind the variable with a positive body literal");
             ("r3/unbound-multi/reject-4-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-unbound-multi-reject-4-e3103"
                 (r3_unbound_multi "N >= 4")
                 ~var:"_T" ~clause:"p/2"
                 ~suggest:"bind the variable with a positive body literal");
             ("r3/unbound-single/counts-2-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-unbound-single-counts-2-e3103"
                 (r3_unbound_single "N >= 2")
                 ~var:"_T" ~clause:"p/2"
                 ~suggest:"bind the variable with a positive body literal");
             ("r3/unbound-single/reject-3-e3103") >:: (fun _ ->
               run_e3103_refusal_raw "r3-unbound-single-reject-3-e3103"
                 (r3_unbound_single "N >= 3")
                 ~var:"_T" ~clause:"p/2"
                 ~suggest:"bind the variable with a positive body literal");
             ("r3/compare-big/exact-1") >:: (fun _ ->
               run_cell_raw "r3-compare-big-exact-1" r3_compare_big (context_of_sigs []) Accept);
             ("r4/big/ge-2-matrix") >:: (fun _ ->
               run_matrix_raw "r4-big-ge-2" (r4_big "N >= 2") r4_big_ge2_matrix);
             ("r4/big/le-1-matrix") >:: (fun _ ->
               run_matrix_raw "r4-big-le-1" (r4_big "N <= 1") r4_big_le1_matrix);
             ("r4/big2/sum-11-matrix") >:: (fun _ ->
               run_matrix_raw "r4-big2-sum-11" (r4_big2 "N >= 11")
                 [ ("fail-last", ctx_big_fail_last, Accept);
                   ("fail-middle", ctx_big_fail_middle, Accept);
                   ("fail-first", ctx_big_fail_first, Accept);
                   ("none-fail", ctx_two_5_6, Accept) ]);
             ("r4/big2/sum-10-matrix") >:: (fun _ ->
               run_matrix_raw "r4-big2-sum-10" (r4_big2 "N <= 10")
                 [ ("fail-last", ctx_big_fail_last, Reject);
                   ("fail-middle", ctx_big_fail_middle, Reject);
                   ("fail-first", ctx_big_fail_first, Reject);
                   ("none-fail", ctx_two_5_6, Reject) ]);
             ("r4/not-big/matrix") >:: (fun _ ->
               run_matrix_raw "r4-not-big" r4_not_big
                 [ ("fail-last", ctx_big_fail_last, Reject);
                   ("fail-middle", ctx_big_fail_middle, Reject);
                   ("fail-first", ctx_big_fail_first, Reject);
                   ("none-fail", ctx_two_5_6, Reject) ]);
             ("r4/fact-r21/exact-3") >:: (fun _ ->
               run_cell_raw "r4-fact-r21-exact-3" r4_fact_r21_exact
                 (context_of_sigs []) Accept);
             ("r4/fact-r21/reject-4") >:: (fun _ ->
               run_cell_raw "r4-fact-r21-reject-4" r4_fact_r21_reject
                 (context_of_sigs []) Reject);
             ("r4/fact-r31/exact-3") >:: (fun _ ->
               run_cell_raw "r4-fact-r31-exact-3" r4_fact_r31_exact
                 (context_of_sigs []) Accept);
             ("r4/fact-r31/reject-4") >:: (fun _ ->
               run_cell_raw "r4-fact-r31-reject-4" r4_fact_r31_reject
                 (context_of_sigs []) Reject);
             ("r4/local-static/exact-0") >:: (fun _ ->
               run_cell_raw "r4-local-static-exact-0"
                 (r4_local_static "N >= 0, N <= 0") (context_of_sigs []) Accept);
             ("r4/local-static/reject-1") >:: (fun _ ->
               run_cell_raw "r4-local-static-reject-1" (r4_local_static "N >= 1")
                 (context_of_sigs []) Reject);
             ("r4/local-runtime/exact-0") >:: (fun _ ->
               run_cell_raw "r4-local-runtime-exact-0"
                 (r4_local_rt "N >= 0, N <= 0") (context_of_sigs []) Accept);
             ("r4/local-runtime/reject-1") >:: (fun _ ->
               run_cell_raw "r4-local-runtime-reject-1" (r4_local_rt "N >= 1")
                 (context_of_sigs []) Reject);
             ("r4/local-rep/exact-0") >:: (fun _ ->
               run_cell_raw "r4-local-rep-exact-0"
                 (r4_local_rep "N >= 0, N <= 0") (context_of_sigs []) Accept);
             ("r4/local-rep/reject-1") >:: (fun _ ->
               run_cell_raw "r4-local-rep-reject-1" (r4_local_rep "N >= 1")
                 (context_of_sigs []) Reject);
             ("r4/local-rep-runtime/exact-0") >:: (fun _ ->
               run_cell_raw "r4-local-rep-runtime-exact-0"
                 (r4_local_rep_rt "N >= 0, N <= 0") (context_of_sigs []) Accept);
             ("r4/local-rep-runtime/reject-1") >:: (fun _ ->
               run_cell_raw "r4-local-rep-runtime-reject-1" (r4_local_rep_rt "N >= 1")
                 (context_of_sigs []) Reject);
             ("r4/local-not/accepts") >:: (fun _ ->
               run_cell_raw "r4-local-not-accepts" r4_local_not (context_of_sigs [])
                 Accept);
             ("r4/local-sum/exact-0") >:: (fun _ ->
               run_cell_raw "r4-local-sum-exact-0" r4_local_sum (context_of_sigs [])
                 Accept);
             ("r5/f7_count/script_first") >:: (fun _ ->
               run_cell_raw "r5_f7_count-r5_script_first" r5_f7_count ctx_r5_script_first Accept);
             ("r5/f7_count/script_mid") >:: (fun _ ->
               run_cell_raw "r5_f7_count-r5_script_mid" r5_f7_count ctx_r5_script_mid Reject);
             ("r5/f7_not/script_first") >:: (fun _ ->
               run_cell_raw "r5_f7_not-r5_script_first" r5_f7_not ctx_r5_script_first Reject);
             ("r5/f7_not/script_only") >:: (fun _ ->
               run_cell_raw "r5_f7_not-r5_script_only" r5_f7_not ctx_r5_script_only Accept);
             ("r5/f7_sum/script_mid") >:: (fun _ ->
               run_cell_raw "r5_f7_sum-r5_script_mid" r5_f7_sum ctx_r5_script_mid Accept);
             ("r5/f8a_tok/ada_first") >:: (fun _ ->
               run_cell_raw "r5_f8a_tok-r5_ada_first" r5_f8a_tok ctx_r5_ada_first Accept);
             ("r5/f8a_tok/tok_first") >:: (fun _ ->
               run_cell_raw "r5_f8a_tok-r5_tok_first" r5_f8a_tok ctx_r5_tok_first Accept);
             ("r5/f8a_tok/ada_only") >:: (fun _ ->
               run_cell_raw "r5_f8a_tok-r5_ada_only" r5_f8a_tok ctx_r5_ada_only Reject);
             ("r5/f8a_not/ada_first") >:: (fun _ ->
               run_cell_raw "r5_f8a_not-r5_ada_first" r5_f8a_not ctx_r5_ada_first Reject);
             ("r5/f8a_not/ada_only") >:: (fun _ ->
               run_cell_raw "r5_f8a_not-r5_ada_only" r5_f8a_not ctx_r5_ada_only Accept);
             ("r5/f8b_in/ma_in_first") >:: (fun _ ->
               run_cell_raw "r5_f8b_in-r5_ma_in_first" r5_f8b_in ctx_r5_ma_in_first Accept);
             ("r5/f8b_in/ma_in_last") >:: (fun _ ->
               run_cell_raw "r5_f8b_in-r5_ma_in_last" r5_f8b_in ctx_r5_ma_in_last Accept);
             ("r5/f8b_sum/ma_in_first") >:: (fun _ ->
               run_cell_raw "r5_f8b_sum-r5_ma_in_first" r5_f8b_sum ctx_r5_ma_in_first Accept);
             ("r5/out_ma_count/ma_out_first") >:: (fun _ ->
               run_cell_raw "r5_out_ma_count-r5_ma_out_first" r5_out_ma_count ctx_r5_ma_out_first Accept);
             ("r5/out_ma_count/ma_out_last") >:: (fun _ ->
               run_cell_raw "r5_out_ma_count-r5_ma_out_last" r5_out_ma_count ctx_r5_ma_out_last Accept);
             ("r5/out_ma_sum/ma_out_first") >:: (fun _ ->
               run_cell_raw "r5_out_ma_sum-r5_ma_out_first" r5_out_ma_sum ctx_r5_ma_out_first Accept);
             ("r5/out_ma_sum/ma_out_last") >:: (fun _ ->
               run_cell_raw "r5_out_ma_sum-r5_ma_out_last" r5_out_ma_sum ctx_r5_ma_out_last Accept);
             ("r5/mint_tok/mint_other_tok") >:: (fun _ ->
               run_cell_raw "r5_mint_tok-r5_mint_other_tok" r5_mint_tok ctx_r5_mint_other_tok Accept);
             ("r5/mint_not/mint_other_tok") >:: (fun _ ->
               run_cell_raw "r5_mint_not-r5_mint_other_tok" r5_mint_not ctx_r5_mint_other_tok Reject);
             ("r5/mint_not/mint_no_tok") >:: (fun _ ->
               run_cell_raw "r5_mint_not-r5_mint_no_tok" r5_mint_not ctx_r5_mint_no_tok Accept);
             ("r5/soa/ada_first") >:: (fun _ ->
               run_cell_raw "r5_soa-r5_ada_first" r5_soa ctx_r5_ada_first Accept);
             ("r6/n1_count_lit/ada_first") >:: (fun _ ->
               run_cell_raw "r6_n1_count-r5_ada_first" r6_n1_count ctx_r5_ada_first Accept);
             ("r6/n1_count_lit/ada_only") >:: (fun _ ->
               run_cell_raw "r6_n1_count-r5_ada_only" r6_n1_count ctx_r5_ada_only Reject);
             ("r6/n1_not_lit/ada_first") >:: (fun _ ->
               run_cell_raw "r6_n1_not-r5_ada_first" r6_n1_not ctx_r5_ada_first Reject);
             ("r6/n1_not_lit/ada_only") >:: (fun _ ->
               run_cell_raw "r6_n1_not-r5_ada_only" r6_n1_not ctx_r5_ada_only Accept);
             ("r6/f9_val_count/plain16") >:: (fun _ ->
               run_cell_raw "r6_f9_val_count-plain16" r6_f9_val_count16 ctx_r6_plain16 Accept);
             ("r6/f9_val_count/multi16") >:: (fun _ ->
               run_cell_raw "r6_f9_val_count16_multi-multi16" r6_f9_val_count16_multi ctx_r6_multi16 Accept);
             ("r6/f9_out_count/plain16") >:: (fun _ ->
               run_cell_raw "r6_f9_out_count-plain16" r6_f9_out_count16 ctx_r6_plain16 Accept);
             ("r6/f9_out_count/multi16") >:: (fun _ ->
               run_cell_raw "r6_f9_out_count16_multi-multi16" r6_f9_out_count16_multi ctx_r6_multi16 Accept);
             ("r6/f9_val_sum/plain16") >:: (fun _ ->
               run_cell_raw "r6_f9_val_sum-plain16" r6_f9_val_sum200 ctx_r6_plain16 Accept);
             ("r6/f9_val_sum/multi16") >:: (fun _ ->
               run_cell_raw "r6_f9_val_sum-multi16" r6_f9_val_sum296 ctx_r6_multi16 Accept);
             ("r6/dup/exact1") >:: (fun _ ->
               run_cell_raw "r6_dup-exact1" r6_dup_exact1 ctx_r6_dup2 Reject);
             ("r6/dup/acc2") >:: (fun _ ->
               run_cell_raw "r6_dup-acc2" r6_dup_acc2 ctx_r6_dup2 Accept);
             ("r7/count-identical/exact2") >:: (fun _ ->
               run_cell_raw "r7_count-identical-exact2" r7_count_identical_exact2 ctx_duplicate Accept);
             ("r7/sum-identical/exact10") >:: (fun _ ->
               run_cell_raw "r7_sum-identical-exact10" r7_sum_identical_exact10 ctx_duplicate Accept);
             ("r6/malcred/count") >:: (fun _ ->
               run_cell_raw "r6_malcred-count" r6_malcred_count ctx_r6_malcred Reject);
             ("r10/ni_s1/all-equal-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s1-accept" (ni_s1_paid 1) ctx_duplicate Accept);
             ("r10/ni_s1/all-equal-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s1-reject" (ni_s1_paid 2) ctx_duplicate Reject);
             ("r10/ni_s2/empty-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s2-accept" (ni_s2_empty 0) (context_of_sigs []) Accept);
             ("r10/ni_s2/empty-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s2-reject" (ni_s2_empty 1) (context_of_sigs []) Reject);
             ("r10/ni_s3/count-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s3-count-accept" (ni_s3_mm_count 3) ctx_ni_mint Accept);
             ("r10/ni_s3/count-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s3-count-reject" (ni_s3_mm_count 4) ctx_ni_mint Reject);
             ("r10/ni_s3/sum-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s3-sum-accept" (ni_s3_mm_sum 2) ctx_ni_mint Accept);
             ("r10/ni_s3/sum-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s3-sum-reject" (ni_s3_mm_sum 3) ctx_ni_mint Reject);
             ("r10/ni_s4/ambig-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s4-accept" (ni_s4_ambig 2) ctx_ni_ambig Accept);
             ("r10/ni_s4/ambig-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s4-reject" (ni_s4_ambig 3) ctx_ni_ambig Reject);
             ("r10/ni_s5/pm-accept") >:: (fun _ ->
               run_cell_raw "r10_ni_s5-accept" (ni_s5_pm 2) ctx_two_inputs Accept);
             ("r10/ni_s5/pm-reject") >:: (fun _ ->
               run_cell_raw "r10_ni_s5-reject" (ni_s5_pm 3) ctx_two_inputs Reject); ]))
