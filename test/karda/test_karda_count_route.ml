(* Residual-closure R4CL — the karda list-LENGTH prefix (`count <list>`).

   The list-traversal class's missing karda form (WO-R4C-CL): the
   membership walk over a byte-list datum field and the +/-&/ reductions
   were already locked (KRD-08/KRD-10, the LInVec stack); what did not
   exist was the list LENGTH — `signers_nr >= threshold`, `length > 0`
   guards.  `count` closes exactly that: the length walk proper, elements
   never inspected (unlike +/ over an unknown-width list, which UnIData-
   sums each element), data-list operands only, everything else a
   located refusal.

   RE-BASE (2026-10-13, onto the explicit-purpose landing a0cb5da33):
   the landed ep-karda M1-M4 surface carries `count` as an EXPRESSION
   PRIM (Locked_prim's table — `count[...]` parses as an ECall with no
   keyword token, checks through Locked_check's check_prim_call into
   LCount, and lowers through Locked_emit's list_length fix walk — the
   same never-inspect-elements length law this lane authored).  The
   landed operand union is the lane's TBytesList/TUnknown PLUS
   TDataList (Constr fields); the non-list refusal is the landed
   call-misuse code KARD-E2905 at the call's span (the lane's original
   dedicated-parse refusal rode KARD-E2828 — retired for count by the
   prim path).  And the landed KRD-06 shadowing law binds: a program
   VALUE binding named `count` shadows the prim, so a `count[...]` call
   after that binding refuses located — the corpus's threshold idiom
   (`count:+/signed; enough:count>=...`) keeps working, and the
   operator composes with it when the call precedes the binding.

   Per COMMON-LAWS' value-level law, each kind:

   (a) check-positives — count over a datum's list-typed field
       (MultisigDatumV1.MultisigDatum.signers, T_list T_pub_key_hash)
       and over the tx`signatories view; a `count:` BINDING NAME still
       parses (FC03's canonical threshold idiom predates the prim);
   (b) located diagnostics — count of an integer datum field, of the
       PosixTime validity view, of a Boolean, of a membership vector:
       the KARD-E2905 refusal at the count call's span; and the
       shadowed prim: `count[...]` after a `count` value binding
       refuses under KRD-06;
   (c) value-level — compiled residuals evaluated (the BE-009 CEK) on
       concrete teaching ScriptContexts: the length law discriminated
       from the membership-sum law on the SAME context (signers
       [a; a; dud]: count = 3, +/ membership = 2 — neither formula can
       stand in for the other); the empty list counts 0 and rejects the
       >0 guard; the length threshold accepts/rejects on the DECLARED
       size, not the signed count; a list-typed field carrying a
       non-list value fails the CEK at the untag — fail-closed, never a
       zero count.

   V3 Data shapes mirror test_karda_locked_route.ml: ScriptContext =
   Constr 0 [TxInfo; Redeemer; ScriptInfo]; spending ScriptInfo = Constr
   1 [TxOutRef; Maybe Datum]; MultisigDatum = Constr 0 [signers: byte
   list; threshold; fund_policy_id; fund_asset_name; spending_limit]. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; closure_data closed ]

let interval_data ~(lower_closed : bool) (lower : extended)
    ~(upper_closed : bool) (upper : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:lower_closed lower;
      bound_data ~closed:upper_closed upper ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]
let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let txin address value =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

let txinfo ~(valid_range : U.data) ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin pkh_a (value_map 10) ];  (* 0 inputs *)
      empty_list;                           (* 1 ref inputs *)
      dlist [ txout pkh_b (value_map 5) ];  (* 2 outputs *)
      i 0;                                  (* 3 fee *)
      empty_map;                            (* 4 mint *)
      empty_list;                           (* 5 certs *)
      empty_map;                            (* 6 wdrl *)
      valid_range;                          (* 7 valid range *)
      dlist signatories;                    (* 8 signatories *)
      empty_map;                            (* 9 redeemers *)
      empty_map;                            (* 10 datums *)
      b "count-route-teaching-tx";          (* 11 tx id *)
      empty_map;                            (* 12 votes *)
      empty_list;                           (* 13 proposals *)
      nothing;                              (* 14 treasury *)
      nothing ]                             (* 15 donation *)

let spending_ctx ~(datum : U.data) ~(signatories : U.data list) () =
  let txinfo_data =
    txinfo
      ~valid_range:(interval_data ~lower_closed:true (Finite 2000)
                      ~upper_closed:true Pos_inf)
      ~signatories ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; just datum ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the locked-route exemplar)                  *)
(* ------------------------------------------------------------------ *)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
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

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let assert_refusal_at ~label ~code ~line src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)
(* ------------------------------------------------------------------ *)

let locked_source ?(comment = "/ R4CL count-route probe.")
    ?(imports = "imports:`PlutusV3`MultisigDatumV1;") ?(body = "  1b\n")
    ?(combinator =
       "compiledValidator:PlutusV3.spendingValidator[\n  MultisigDatumV1.MultisigDatum;\n  claimLogic\n ];")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    () =
  String.concat "\n"
    [ comment; imports; "claimLogic:{[tx;datum]"; body; " };"; "";
      "/ The combinator fixes purpose, raw ABI, datum presence, and datum type.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]

(* ------------------------------------------------------------------ *)
(* (a) check-positives                                                 *)
(* ------------------------------------------------------------------ *)

let test_check_count_datum_list_field _ =
  (* count over a datum's list-typed field checks clean; the threshold
     guard composes with >= like any integer *)
  assert_bool "count datum list field checks"
    (match
       compile_auto ~path:"count-datum-field.karda"
         (locked_source
            ~body:
              "  n:count[datum`signers];\n  require[\"no signers\";n>0];\n  require[\"quorum\";n>=datum`threshold];\n  1b\n"
            ())
     with
     | Ok outcome -> outcome.artifacts <> None
     | Error _ -> false)

let test_check_count_signatories_view _ =
  (* count over the tx`signatories view (an RList binding) checks clean *)
  assert_bool "count tx`signatories checks"
    (match
       compile_auto ~path:"count-signatories.karda"
         (locked_source
            ~body:
              "  ns:count[tx`signatories];\n  require[\"quorum met\";ns>=datum`threshold];\n  1b\n"
            ())
     with
     | Ok outcome -> outcome.artifacts <> None
     | Error _ -> false)

let test_check_count_still_a_legal_binding_name _ =
  (* FC03's canonical threshold idiom BINDS a name `count` — `count` is
     no keyword on the landed surface (the prim is an ECall), so the
     idiom binds, reads, and guards exactly as the corpus spells it. *)
  assert_bool "count: the corpus's threshold idiom keeps its binding"
    (match
       compile_auto ~path:"count-binding.karda"
         (locked_source
            ~body:
              "  signed:(datum`signers) in tx`signatories;\n  count:+/signed;\n  enough:count>=datum`threshold;\n  require[\"not enough signatures\";enough];\n  1b\n"
            ())
     with
     | Ok outcome -> outcome.artifacts <> None
     | Error _ -> false)

let test_check_count_operator_composes_with_the_binding _ =
  (* The operator and the `count` BINDING compose in one lambda body —
     under the landed KRD-06 shadowing law the prim call must PRECEDE
     the value binding that shadows it. *)
  assert_bool "count: the operator composes with the count binding"
    (match
       compile_auto ~path:"count-compose.karda"
         (locked_source
            ~body:
              "  signed:(datum`signers) in tx`signatories;\n  c2:count[datum`signers];\n  count:+/signed;\n  enough:count>=datum`threshold;\n  require[\"not enough signatures\";enough];\n  require[\"no signers declared\";c2>0];\n  1b\n"
            ())
     with
     | Ok outcome -> outcome.artifacts <> None
     | Error _ -> false)

let test_diag_count_shadowed_prim _ =
  (* The landed KRD-06 shadowing law, asserted: `count[...]` AFTER a
     `count` value binding refuses located — the binding shadows the
     prim ("bound to data, not a function"). *)
  assert_refusal_at ~label:"diag-count-shadowed" ~code:"KARD-E2905" ~line:6
    (locked_source
       ~body:
         "  signed:(datum`signers) in tx`signatories;\n  count:+/signed;\n  n:count[datum`signers];\n  require[\"x\";n>0];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (b) located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_count_of_integer_field _ =
  assert_refusal_at ~label:"diag-count-int" ~code:"KARD-E2905" ~line:4
    (locked_source
       ~body:
         "  n:count[datum`threshold];\n  require[\"x\";n>0];\n  1b\n"
       ())

let test_diag_count_of_validity_view _ =
  (* a KRD-41 view is a read, never a traversal: count of the PosixTime
     view refuses like any scalar *)
  assert_refusal_at ~label:"diag-count-view" ~code:"KARD-E2905" ~line:4
    (locked_source
       ~imports:"imports:`PlutusV3`VestingDatumV1;"
       ~combinator:
         "compiledValidator:PlutusV3.spendingValidator[\n  VestingDatumV1.VestingDatum;\n  claimLogic\n ];"
       ~body:
         "  n:count[tx[`validity;`from]];\n  require[\"x\";n>0];\n  1b\n"
       ())

let test_diag_count_of_boolean _ =
  assert_refusal_at ~label:"diag-count-bool" ~code:"KARD-E2905" ~line:4
    (locked_source
       ~body:"  n:count[1b];\n  require[\"x\";n>0];\n  1b\n" ())

let test_diag_count_of_vector _ =
  (* a membership VECTOR reduces (+/, &/) — it does not count (KRD-08) *)
  assert_refusal_at ~label:"diag-count-vec" ~code:"KARD-E2905" ~line:5
    (locked_source
       ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
       ~combinator:
         "compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
       ~body:
         "  signed:(datum`signatories) in tx`signatories;\n  n:count[signed];\n  require[\"x\";n>0];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (c) value-level semantics                                           *)
(* ------------------------------------------------------------------ *)

let ms1_datum ~signers ~threshold =
  constr 0
    [ dlist signers;
      i threshold;
      fb (String.concat "" (List.init 28 (fun _ -> "cc")));
      b "fund-asset";
      i 1000 ]

let count_threshold_source =
  (* the length law: quorum on the DECLARED size, an empty-list guard *)
  locked_source
    ~body:
      "  n:count[datum`signers];\n  require[\"no signers declared\";n>0];\n  require[\"quorum of declared signers\";n>=datum`threshold];\n  1b\n"
    ()

let test_eval_count_is_the_declared_length _ =
  let label = "eval-count-declared-length" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") count_threshold_source)
  in
  let ctx ~signers ~threshold =
    spending_ctx ~datum:(ms1_datum ~signers ~threshold) ~signatories:[]
      ()
  in
  (* 2 declared signers, threshold 2: the LENGTH satisfies the quorum —
     nobody needs to have signed (the length law, not a membership law) *)
  assert_accept ~label:(label ^ "-2-of-2") arts
    (ctx ~signers:[ fb pkh_a; fb pkh_b ] ~threshold:2);
  (* 1 declared signer, threshold 2: reject on the declared size *)
  assert_reject ~label:(label ^ "-1-of-2") arts
    (ctx ~signers:[ fb pkh_a ] ~threshold:2);
  (* the empty list counts 0: the >0 guard fires *)
  assert_reject ~label:(label ^ "-empty") arts
    (ctx ~signers:[] ~threshold:0)

let test_eval_count_is_not_the_membership_sum _ =
  (* THE discriminator: signers [a; a; dud] on a tx signed by [a].
     The membership sum +/((datum`signers) in tx`signatories) is 2 (a, a);
     the LENGTH is 3.  A policy requiring 3 <= count rejects while the
     same threshold over the membership sum accepts — on the SAME
     context.  Neither formula stands in for the other. *)
  let label = "eval-count-vs-membership" in
  let length_arts =
    artifacts_of ~label:(label ^ "-len")
      (compile_auto ~path:(label ^ "-len.karda")
         (locked_source
            ~body:
              "  n:count[datum`signers];\n  require[\"three declared\";n>=3];\n  1b\n"
            ()))
  in
  let membership_arts =
    artifacts_of ~label:(label ^ "-mem")
      (compile_auto ~path:(label ^ "-mem.karda")
         (locked_source
            ~body:
              "  signed:(datum`signers) in tx`signatories;\n  m:+/signed;\n  require[\"three matching\";m>=3];\n  1b\n"
            ()))
  in
  let signers = [ fb pkh_a; fb pkh_a; fb pkh_b ] in
  let signatories = [ fb pkh_a ] in
  let shared_datum = ms1_datum ~signers ~threshold:0 in
  (* count reads 3 (the length): the >=3 quorum holds *)
  assert_accept ~label:(label ^ "-len-3") length_arts
    (spending_ctx ~datum:shared_datum ~signatories ());
  (* the membership walk reads 2 (a and a match; dud does not): the same
     >=3 threshold fails *)
  assert_reject ~label:(label ^ "-mem-2") membership_arts
    (spending_ctx ~datum:shared_datum ~signatories ())

let test_eval_count_of_signatories_view _ =
  (* count over the RList tx`signatories view: 2 signatories on the
     teaching tx; the view needs no re-untag (the repr law) *)
  let label = "eval-count-signatories" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         (locked_source
            ~body:
              "  ns:count[tx`signatories];\n  require[\"exactly two signed\";ns=2];\n  1b\n"
            ()))
  in
  let ctx ~signatories =
    spending_ctx
      ~datum:(ms1_datum ~signers:[ fb pkh_a ] ~threshold:0)
      ~signatories ()
  in
  assert_accept ~label:(label ^ "-2") arts (ctx ~signatories:[ fb pkh_a; fb pkh_b ]);
  assert_reject ~label:(label ^ "-1") arts (ctx ~signatories:[ fb pkh_a ]);
  assert_reject ~label:(label ^ "-0") arts (ctx ~signatories:[])

let test_eval_count_non_list_field_fails_closed _ =
  (* a list-typed datum field carrying an INTEGER (not a list): the
     count faults the untag — fail-closed, never a zero count *)
  let label = "eval-count-non-list" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") count_threshold_source)
  in
  let bad_datum =
    constr 0
      [ i 7; (* signers slot — NOT a list *)
        i 0;
        fb (String.concat "" (List.init 28 (fun _ -> "cc")));
        b "fund-asset";
        i 1000 ]
  in
  assert_reject ~label arts
    (spending_ctx ~datum:bad_datum ~signatories:[] ())

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ "check-datum-list-field" >:: test_check_count_datum_list_field;
         "check-signatories-view" >:: test_check_count_signatories_view;
         "count-still-a-legal-binding-name" >::
         test_check_count_still_a_legal_binding_name;
         "count-operator-composes-with-the-binding" >::
         test_check_count_operator_composes_with_the_binding;
         "diag-count-integer-field" >:: test_diag_count_of_integer_field;
         "diag-count-validity-view" >:: test_diag_count_of_validity_view;
         "diag-count-boolean" >:: test_diag_count_of_boolean;
         "diag-count-vector" >:: test_diag_count_of_vector;
         "diag-count-shadowed-prim" >:: test_diag_count_shadowed_prim;
         "eval-count-is-the-declared-length" >::
         test_eval_count_is_the_declared_length;
         "eval-count-is-not-the-membership-sum" >::
         test_eval_count_is_not_the_membership_sum;
         "eval-count-of-signatories-view" >::
         test_eval_count_of_signatories_view;
         "eval-count-non-list-fails-closed" >::
         test_eval_count_non_list_field_fails_closed ])
