(* Membership validates elements by the list's contract.

   Exactly 28 bytes applies to the signatories view and to a list
   declared PubKeyHash, including through a binding. A declared list
   Bytes, and a raw Data list, accept any byte width. A 27-byte or
   29-byte signatory is the script error, and so is a malformed element
   after a match. This evaluator is Eval_reference. These rows are bytes,
   so the pinned and fixed pluc agree. *)

open OUnit2
open Cabol_backend

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let bytes n c = String.make n c
let key28 = bytes 28 'b'
let one = "x"

let good_interval =
  let finite t = constr P.Interval.Extended.finite_tag [ i t ] in
  let closed = constr 1 [] in
  let bound t = constr P.Interval.Bound.constr_tag [ finite t; closed ] in
  constr P.Interval.constr_tag [ bound 0; bound 3000 ]

let tx_fields ~signatories =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  [ empty_list;
    empty_list;
    empty_list;
    i 0;
    empty_map;
    empty_list;
    empty_map;
    good_interval;
    dlist signatories;
    empty_map;
    empty_map;
    b "tx";
    empty_map;
    empty_list;
    nothing;
    nothing ]

let context ~datum ~signatories =
  let out_ref = constr 0 [ b "ref"; i 0 ] in
  let spending = constr P.ScriptInfo.spending_tag [ out_ref; just datum ] in
  constr P.ScriptContext.constr_tag
    [ constr P.TxInfo.constr_tag (tx_fields ~signatories); i 0; spending ]

let pool policies =
  constr 0 [ i 0; i 0; i 0; i 0; i 1; dlist policies; i 2 ]

let stake data = constr 0 [ i 0; data ]

let multisig signers =
  constr 0 [ dlist signers; i 1; b "policy"; b "asset"; i 0 ]

let vesting = constr 0 [ b key28; i 1000 ]

let export module_name type_name body =
  "imports:`PlutusV3`" ^ module_name ^ ";\n" ^ "logic:{[tx;datum]\n" ^ body
  ^ " };\n" ^ "c:PlutusV3.spendingValidator[" ^ module_name ^ "." ^ type_name
  ^ ";logic];\n" ^ "PlutusV3.exportValidator[`c;c];\n"

let compile ~label src =
  match
    (try Ok (Cabol_karda.Surface.compile_auto ~path:(label ^ ".karda") src) with
    | Invalid_argument message -> Error message)
  with
  | Error message -> assert_failure (label ^ ": compile refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

type kind = Accept | Explicit

let kind_of outcome =
  if Eval.is_unit_success outcome then Accept
  else if Eval.string_of_outcome outcome = "Failure(\"error term\")" then
    Explicit
  else failwith ("unexpected outcome: " ^ Eval.string_of_outcome outcome)

let show = function Accept -> "accept" | Explicit -> "explicit"

let assert_kind ~label arts ctx expected =
  let got = kind_of (Eval.evaluate_validator_with_data arts ctx) in
  assert_equal ~msg:label ~printer:show expected got

let pool_direct =
  lazy
    (compile ~label:"pool-direct"
       (export "PoolConfigV1" "PoolConfig"
          "  require[\"member\";\"x\" in datum`stakeAdminPolicy];\n  1b\n"))

let pool_alias =
  lazy
    (compile ~label:"pool-alias"
       (export "PoolConfigV1" "PoolConfig"
          "  policies:datum`stakeAdminPolicy;\n\
          \  require[\"member\";\"x\" in policies];\n\
          \  1b\n"))

let raw_direct =
  lazy
    (compile ~label:"raw-direct"
       (export "StakeDatumV1" "StakeDatum"
          "  require[\"member\";\"x\" in datum`data];\n  1b\n"))

let raw_alias =
  lazy
    (compile ~label:"raw-alias"
       (export "StakeDatumV1" "StakeDatum"
          "  raw:datum`data;\n  require[\"member\";\"x\" in raw];\n  1b\n"))

let pkh_needle = bytes 28 'a'

let pkh_list =
  lazy
    (compile ~label:"pkh-list"
       (export "MultisigDatumV1" "MultisigDatum"
          (Printf.sprintf
             "  require[\"member\";\"%s\" in datum`signers];\n  1b\n" pkh_needle)))

let pkh_alias =
  lazy
    (compile ~label:"pkh-alias"
       (export "MultisigDatumV1" "MultisigDatum"
          (Printf.sprintf
             "  keys:datum`signers;\n  require[\"member\";\"%s\" in keys];\n  1b\n"
             pkh_needle)))

let sig_needle = key28

let sig_direct =
  lazy
    (compile ~label:"sig-direct"
       (export "VestingDatumV1" "VestingDatum"
          (Printf.sprintf
             "  require[\"signed\";\"%s\" in tx`signatories];\n  1b\n" sig_needle)))

let sig_alias =
  lazy
    (compile ~label:"sig-alias"
       (export "VestingDatumV1" "VestingDatum"
          (Printf.sprintf
             "  sigs:tx`signatories;\n  require[\"signed\";\"%s\" in sigs];\n  1b\n"
             sig_needle)))

let ordinary_signatories = [ b key28 ]

let test_plain_one_byte _ =
  let ctx datum = context ~datum ~signatories:ordinary_signatories in
  let byte = b one in
  assert_kind ~label:"list-bytes-direct" (Lazy.force pool_direct)
    (ctx (pool [ byte ])) Accept;
  assert_kind ~label:"list-bytes-alias" (Lazy.force pool_alias)
    (ctx (pool [ byte ])) Accept;
  assert_kind ~label:"raw-data-direct" (Lazy.force raw_direct)
    (ctx (stake (dlist [ byte ]))) Accept;
  assert_kind ~label:"raw-data-alias" (Lazy.force raw_alias)
    (ctx (stake (dlist [ byte ]))) Accept

let test_pub_key_hash_list _ =
  let ctx signers =
    context ~datum:(multisig signers) ~signatories:ordinary_signatories
  in
  assert_kind ~label:"pkh-list-28" (Lazy.force pkh_list)
    (ctx [ b pkh_needle ]) Accept;
  assert_kind ~label:"pkh-alias-28" (Lazy.force pkh_alias)
    (ctx [ b pkh_needle ]) Accept;
  assert_kind ~label:"pkh-list-1" (Lazy.force pkh_list) (ctx [ b one ]) Explicit;
  assert_kind ~label:"pkh-list-27" (Lazy.force pkh_list)
    (ctx [ b (bytes 27 'a') ]) Explicit;
  assert_kind ~label:"pkh-list-29" (Lazy.force pkh_list)
    (ctx [ b (bytes 29 'a') ]) Explicit;
  assert_kind ~label:"pkh-list-later" (Lazy.force pkh_list)
    (ctx [ b pkh_needle; b (bytes 27 'c') ]) Explicit

let test_signatories _ =
  let ctx signatories = context ~datum:vesting ~signatories in
  let direct = Lazy.force sig_direct in
  let alias = Lazy.force sig_alias in
  assert_kind ~label:"signatories-28" direct (ctx [ b sig_needle ]) Accept;
  assert_kind ~label:"signatories-alias-28" alias (ctx [ b sig_needle ]) Accept;
  assert_kind ~label:"signatories-27" direct (ctx [ b (bytes 27 'b') ]) Explicit;
  assert_kind ~label:"signatories-29" direct (ctx [ b (bytes 29 'b') ]) Explicit;
  assert_kind ~label:"signatories-later" direct
    (ctx [ b sig_needle; b (bytes 27 'c') ]) Explicit;
  assert_kind ~label:"signatories-alias-later" alias
    (ctx [ b sig_needle; b (bytes 29 'c') ]) Explicit

let suite =
  "karda-membership-elem"
  >::: [ "plain-one-byte" >:: test_plain_one_byte;
         "pub-key-hash-list" >:: test_pub_key_hash_list;
         "signatories" >:: test_signatories ]

let () = run_test_tt_main suite
