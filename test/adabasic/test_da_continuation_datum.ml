(* Gap-closure 2026-10-03 lane D-A: output-datum / continuation reads
   (WO-D-A). Value-level tests through the real compiler — no structural
   smoke:

   - parse/check-positive: the canonical parse and check routes accept each
     continuation predicate and the canonical dispatch routes the body to
     the lane D-A residual (a real, non-empty UPLC artifact).
   - semantic (WO-D-A definition of done (a)): compile_source → reference
     CEK over concrete ScriptContext Data (chain-shaped TxOut with inline
     OutputDatum), accept and reject sides on concrete continuation cases —
     the escrow-ladder vesting pattern (next-state field vs policy bound,
     party-continuity field vs own-datum field).
   - fail-closed (WO-D-A definition of done (b)): missing inline datum
     (NoDatum and DatumHash), wrong declared tag, wrong declared arity,
     wrong field type, and the enrolled output-walk bound each reject.
   - located diagnostics (WO-D-A definition of done (c)): exact error code
     + parser position (1-based line/column, as the parser reports them)
     for wrong arity, wrong party type, bad tag/arity/field operands, a
     field index outside the declared arity, bad bound operands, and a
     string literal at the bytes-equal expected position.
   - mixing a lane-D-A leg with an older CONTEXT leg fails closed with the
     CONTEXT route's located diagnostic. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Parser = Cabol_adabasic.Syntax_parser
module Syntax = Cabol_adabasic.Syntax
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture

let beneficiary = String.make 28 'B'
let other_party = String.make 28 'O'

(* The 56-hex literal spelling of [beneficiary] (0x42 repeated). *)
let beneficiary_hex = String.concat "" (List.init 28 (fun _ -> "42"))

(* ------------------------------------------------------------------ *)
(* Sources                                                             *)

(* The own datum (DADatum) decodes once at the WITH DATUM narrow; the
   continuation predicates read the *transaction outputs'* datums. *)
let source_lines require_line =
  String.concat "\n"
    [ "CONTRACT DAPay";                     (*  1 *)
      "TARGET Cardano.PlutusV3";            (*  2 *)
      "TYPE DADatum AS RECORD";             (*  3 *)
      "  Beneficiary AS PaymentKeyHash";    (*  4 *)
      "  LockUntil AS PosixTime";           (*  5 *)
      "END TYPE";                           (*  6 *)
      "VALIDATOR Claim SPENDING";           (*  7 *)
      "CONTEXT Ctx AS SCRIPTCONTEXT";       (*  8 *)
      "WITH Ctx.SCRIPT AS SPENDING";        (*  9 *)
      "  WITH DATUM AS DADatum";            (* 10 *)
      require_line;                         (* 11 *)
      "    ACCEPT";                         (* 12 *)
      "  END WITH";                         (* 13 *)
      "END WITH";                           (* 14 *)
      "END VALIDATOR";                      (* 15 *)
      "END CONTRACT";                       (* 16 *)
      "" ]

let source require_line = source_lines require_line
let require_line predicate = "    REQUIRE " ^ predicate

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

(* 1-based column of an argument inside a REQUIRE line: the first
   non-space character at the argument's comma-separated offset. *)
let argument_column line index =
  let open_pos = String.index line '(' in
  let rec skip_spaces pos =
    if line.[pos] = ' ' then skip_spaces (pos + 1) else pos
  in
  let rec offsets pos seen =
    if seen = index then skip_spaces (pos + 1) + 1
    else
      match String.index_from_opt line (pos + 1) ',' with
      | Some comma -> offsets comma (seen + 1)
      | None -> failwith "argument_column: index past the last argument"
  in
  offsets open_pos 0

(* Whole-call diagnostics (e.g. arity) locate at the call expression's own
   span start: the callee's first character, column 13 for the 4-space
   "    REQUIRE " skeleton prefix (1-based parser columns). *)
let call_column = 13

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)
let d_nothing = d_constr P.Maybe.nothing_tag []

(* Chain-shaped Map Value (lovelace only; the lane D-A legs read datums). *)
let d_value ~lovelace = U.Map [ (d_b "", U.Map [ (d_b "", d_i lovelace) ]) ]

(* OutputDatum variants. *)
let d_no_output_datum = d_constr P.OutputDatum.no_datum_tag []
let d_datum_hash bytes = d_constr P.OutputDatum.datum_hash_tag [ d_b bytes ]
let d_inline_datum datum = d_constr P.OutputDatum.inline_datum_tag [ datum ]

(* TxOut = Constr 0 [Address, Value, OutputDatum, Maybe Script]. *)
let d_txout ~pkh ~lovelace ~output_datum =
  d_constr P.TxOut.constr_tag
    [ Sc.data_ledger_address ~pkh;
      d_value ~lovelace;
      output_datum;
      d_nothing ]

(* A script-credential output (cannot match a pubkey party). *)
let d_script_output ~lovelace ~output_datum =
  d_constr P.TxOut.constr_tag
    [ Sc.data_ledger_script_address ~script_hash:"dascript";
      d_value ~lovelace;
      output_datum;
      d_nothing ]

(* The own datum: DADatum = Constr 0 [Beneficiary, LockUntil]. *)
let own_datum ~ben ~lock_until = d_constr 0 [ d_b ben; d_i lock_until ]

(* A continuation datum of the declared shape (tag 0, arity 2):
   field 0 bytes, field 1 integer. *)
let continuation_datum ~f0 ~f1 = d_constr 0 [ d_b f0; d_i f1 ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = "da-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* Patch ScriptInfo's Just-datum. *)
let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* Patch one TxInfo field (Conway layout, 16 fields). *)
let with_txinfo_field index value ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when Z.equal t (Z.of_int P.TxInfo.constr_tag)
                                 && List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = index then value else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs ctx =
  with_txinfo_field P.TxInfo.outputs (U.DataList outputs) ctx

let compile_artifacts ~label source =
  let outcome = Canonical.compile_source ~filename:"da_datum.abas" source in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  assert_bool (label ^ ": expected accept")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_reject ~label arts ctx =
  assert_bool (label ^ ": expected reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx))

(* ------------------------------------------------------------------ *)
(* Parse/check-positive (definition of done (a), route)                *)

let int_line =
  require_line
    "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, LockUntil)"

let bytes_line =
  require_line
    "CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, Beneficiary)"

let test_parse_positive _ =
  List.iter
    (fun line ->
      let src = source line in
      match Parser.parse ~filename:"da_datum.abas" src with
      | Error error ->
          assert_failure
            (Printf.sprintf "parse rejected %s: %s" line
               (Syntax.error_to_string error))
      | Ok program ->
          assert_equal ~printer:string_of_int 1
            (List.length program.validators))
    [ int_line; bytes_line ]

let test_check_positive_and_route _ =
  List.iter
    (fun line ->
      let arts = compile_artifacts ~label:line (source line) in
      assert_bool (line ^ ": expected a non-empty UPLC artifact")
        (String.length arts.Arts.uplc_text > 0);
      assert_bool (line ^ ": expected a residual artifact")
        (arts.Arts.residual_mode = Some Arts.Residual))
    [ int_line; bytes_line ]

(* ------------------------------------------------------------------ *)
(* Semantics: CONTINUATION_DATUM_INT_AT_LEAST (vesting-ladder bound)   *)

let int_arts = lazy (compile_artifacts ~label:"int" (source int_line))

let int_context ~lock_until ~outputs =
  base_context ~signatories:[ beneficiary ]
  |> with_datum (own_datum ~ben:beneficiary ~lock_until)
  |> with_outputs outputs

let test_int_semantics _ =
  let arts = Lazy.force int_arts in
  (* The ladder leg: the continuation output to the beneficiary carries an
     inline datum whose field 1 is at least the current LockUntil. *)
  let continuation ~f1 =
    d_txout ~pkh:beneficiary ~lovelace:2_000_000
      ~output_datum:
        (d_inline_datum (continuation_datum ~f0:beneficiary ~f1))
  in
  (* Equal bound satisfies (>= is inclusive). *)
  assert_accept ~label:"int equal bound" arts
    (int_context ~lock_until:1_000 ~outputs:[ continuation ~f1:1_000 ]);
  (* Larger field satisfies; smaller rejects. *)
  assert_accept ~label:"int field above bound" arts
    (int_context ~lock_until:1_000 ~outputs:[ continuation ~f1:2_000 ]);
  assert_reject ~label:"int field below bound" arts
    (int_context ~lock_until:1_000 ~outputs:[ continuation ~f1:999 ]);
  (* A matching output with an unsatisfied field continues the scan; a later
     satisfying output accepts (any-output existential). *)
  assert_accept ~label:"int scan continues to a satisfying output" arts
    (int_context ~lock_until:1_000
       ~outputs:[ continuation ~f1:0; continuation ~f1:1_000 ]);
  (* An output to another party with a huge field does not count. *)
  assert_reject ~label:"int other-party output does not count" arts
    (int_context ~lock_until:1_000
       ~outputs:
         [ d_txout ~pkh:other_party ~lovelace:1_000_000
             ~output_datum:
               (d_inline_datum (continuation_datum ~f0:other_party ~f1:9_999)) ]);
  (* No output to the party at all: the leg fails. *)
  assert_reject ~label:"int no continuation output" arts
    (int_context ~lock_until:1_000 ~outputs:[])

let test_int_literal_party_and_bound _ =
  (* A 56-hex keyhash literal at the party position (SIGNER_PRESENT
     precedent) and an integer literal bound. *)
  let arts =
    compile_artifacts ~label:"int literal operands"
      (source
         (require_line
            (Printf.sprintf
               "CONTINUATION_DATUM_INT_AT_LEAST(\"%s\", 0, 2, 1, 500)"
               beneficiary_hex)))
  in
  let ctx =
    base_context ~signatories:[ beneficiary ]
    |> with_datum (own_datum ~ben:other_party ~lock_until:0)
    |> with_outputs
         [ d_txout ~pkh:beneficiary ~lovelace:1_000_000
             ~output_datum:
               (d_inline_datum (continuation_datum ~f0:beneficiary ~f1:500)) ]
  in
  assert_accept ~label:"int literal party + literal bound" arts ctx

(* ------------------------------------------------------------------ *)
(* Fail-closed: CONTINUATION_DATUM_INT_AT_LEAST (definition of done (b)) *)

let test_int_fail_closed _ =
  let arts = Lazy.force int_arts in
  let matching ~output_datum =
    d_txout ~pkh:beneficiary ~lovelace:1_000_000 ~output_datum
  in
  (* A Nothing datum on the read is a policy failure, never a silent
     default (WO-D-A constraint 3). *)
  assert_reject ~label:"int NoDatum fails closed" arts
    (int_context ~lock_until:0
       ~outputs:[ matching ~output_datum:d_no_output_datum ]);
  (* A hash-only datum is not resolvable on-chain: same failure. *)
  assert_reject ~label:"int DatumHash fails closed" arts
    (int_context ~lock_until:0
       ~outputs:[ matching ~output_datum:(d_datum_hash "deadbeef") ]);
  (* Wrong declared tag: the datum is Constr 1, declared tag 0. *)
  assert_reject ~label:"int wrong datum tag fails closed" arts
    (int_context ~lock_until:0
       ~outputs:
         [ matching
             ~output_datum:
               (d_inline_datum
                  (d_constr 1 [ d_b beneficiary; d_i 5; d_i 5 ])) ]);
  (* Wrong declared arity: one field, declared 2. *)
  assert_reject ~label:"int wrong datum arity fails closed" arts
    (int_context ~lock_until:0
       ~outputs:
         [ matching ~output_datum:(d_inline_datum (d_constr 0 [ d_i 5 ])) ]);
  (* Wrong field type: bytes where the declared-int field read expects an
     integer fails the UnIData decode. *)
  assert_reject ~label:"int wrong field type fails closed" arts
    (int_context ~lock_until:0
       ~outputs:
         [ matching
             ~output_datum:
               (d_inline_datum (d_constr 0 [ d_b beneficiary; d_b "not-int" ])) ]);
  (* A script-credential output is skipped (never read), so a malformed
     datum there does not fail the leg; the missing continuation output
     does. *)
  assert_reject ~label:"int script output skipped, leg still fails" arts
    (int_context ~lock_until:0
       ~outputs:
         [ d_script_output ~lovelace:1_000_000 ~output_datum:d_no_output_datum ]);
  (* Exceeding the enrolled output-walk bound (8) errors rather than
     truncating: the satisfying 9th output must not be reachable. *)
  let saturating =
    List.init 8 (fun _ ->
        d_txout ~pkh:beneficiary ~lovelace:1
          ~output_datum:
            (d_inline_datum (continuation_datum ~f0:beneficiary ~f1:0)))
  in
  let ninth =
    d_txout ~pkh:beneficiary ~lovelace:1
      ~output_datum:
        (d_inline_datum (continuation_datum ~f0:beneficiary ~f1:9_999))
  in
  assert_reject ~label:"int output-walk overflow errors" arts
    (int_context ~lock_until:5_000 ~outputs:(saturating @ [ ninth ]))

(* ------------------------------------------------------------------ *)
(* Semantics: CONTINUATION_DATUM_BYTES_EQUAL (party continuity)        *)

let bytes_arts = lazy (compile_artifacts ~label:"bytes" (source bytes_line))

let bytes_context ~outputs =
  base_context ~signatories:[ beneficiary ]
  |> with_datum (own_datum ~ben:beneficiary ~lock_until:0)
  |> with_outputs outputs

let test_bytes_semantics _ =
  let arts = Lazy.force bytes_arts in
  (* The ladder keeps paying the same beneficiary: the continuation datum's
     field 0 equals the own datum's Beneficiary field. *)
  assert_accept ~label:"bytes same beneficiary" arts
    (bytes_context
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:2_000_000
             ~output_datum:
               (d_inline_datum
                  (continuation_datum ~f0:beneficiary ~f1:1_000)) ]);
  (* A continuation paying someone else rejects. *)
  assert_reject ~label:"bytes changed party" arts
    (bytes_context
       ~outputs:
         [ d_txout ~pkh:other_party ~lovelace:2_000_000
             ~output_datum:
               (d_inline_datum
                  (continuation_datum ~f0:other_party ~f1:1_000)) ]);
  (* An integer at the declared-bytes field position fails the UnBData
     decode (fail closed). *)
  assert_reject ~label:"bytes wrong field type fails closed" arts
    (bytes_context
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:2_000_000
             ~output_datum:
               (d_inline_datum (d_constr 0 [ d_i 7; d_i 1_000 ])) ]);
  (* Missing inline datum on the matching output fails closed. *)
  assert_reject ~label:"bytes missing datum fails closed" arts
    (bytes_context
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:2_000_000
             ~output_datum:d_no_output_datum ]);
  (* Prefix/suffix bytes are not equal. *)
  assert_reject ~label:"bytes partial match rejects" arts
    (bytes_context
       ~outputs:
         [ d_txout ~pkh:beneficiary ~lovelace:2_000_000
             ~output_datum:
               (d_inline_datum
                  (continuation_datum
                     ~f0:(String.make 27 'B')
                     ~f1:1_000)) ])

(* ------------------------------------------------------------------ *)
(* Mixed body fails closed (route ownership)                           *)

let test_mixed_body_fails_closed _ =
  let src =
    String.concat "\n"
      [ "CONTRACT DAPay";
        "TARGET Cardano.PlutusV3";
        "TYPE DADatum AS RECORD";
        "  Beneficiary AS PaymentKeyHash";
        "  LockUntil AS PosixTime";
        "END TYPE";
        "VALIDATOR Claim SPENDING";
        "CONTEXT Ctx AS SCRIPTCONTEXT";
        "WITH Ctx.SCRIPT AS SPENDING";
        "  WITH DATUM AS DADatum";
        "    REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)";
        "    REQUIRE CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, LockUntil)";
        "    ACCEPT";
        "  END WITH";
        "END WITH";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let outcome = Canonical.compile_source ~filename:"da_mixed.abas" src in
  let text =
    String.concat "; "
      (List.map Diagnostic.to_string outcome.Compile.diagnostics)
  in
  assert_bool ("mixed body must not compile: " ^ text)
    (outcome.Compile.artifacts = None
    || Diagnostic.has_error outcome.Compile.diagnostics);
  assert_bool
    (Printf.sprintf "mixed body must name the refused leg: %s" text)
    (contains ~needle:"unsupported REQUIRE in CONTEXT validator" text)

(* ------------------------------------------------------------------ *)
(* Located diagnostics (definition of done (c))                        *)

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let compile_error ~label src =
  let outcome = Canonical.compile_source ~filename:"da_datum.abas" src in
  if
    (match outcome.Compile.artifacts with
     | Some _ when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
         false
     | _ -> true)
  then
    match
      List.find_opt
        (fun (d : Diagnostic.t) -> Diagnostic.has_error [ d ])
        outcome.Compile.diagnostics
    with
    | Some d -> (d, diagnostic_text outcome)
    | None -> assert_failure (label ^ ": expected an Error diagnostic")
  else assert_failure (label ^ ": expected a compile error")

let assert_code_and_position ~label ~code ~line ~column (d, text) =
  assert_bool
    (Printf.sprintf "%s: expected code %s, got [%s]" label code text)
    (contains ~needle:code text);
  match d.Diagnostic.primary with
  | None -> assert_failure (label ^ ": expected a located diagnostic")
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
        loc.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
        loc.Diagnostic.col_start

let test_diagnostics _ =
  let require = 11 in
  (* Wrong arity rejects with the per-builtin arity code at the call. *)
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1)" in
  assert_code_and_position ~label:"int arity" ~code:"ABAS-E2262"
    ~line:require ~column:call_column
    (compile_error ~label:"int arity" (source line));
  let line = require_line "CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2)" in
  assert_code_and_position ~label:"bytes arity" ~code:"ABAS-E2270"
    ~line:require ~column:call_column
    (compile_error ~label:"bytes arity" (source line));
  (* Wrong party type (an Integer at the PaymentKeyHash position). *)
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(LockUntil, 0, 2, 1, LockUntil)" in
  assert_code_and_position ~label:"party type" ~code:"ABAS-E2263"
    ~line:require ~column:(argument_column line 0)
    (compile_error ~label:"party type" (source line));
  (* Shape operands must be non-negative integer literals. *)
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, LockUntil, 2, 1, LockUntil)" in
  assert_code_and_position ~label:"tag operand" ~code:"ABAS-E2264"
    ~line:require ~column:(argument_column line 1)
    (compile_error ~label:"tag operand" (source line));
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, Beneficiary, 1, LockUntil)" in
  assert_code_and_position ~label:"arity operand" ~code:"ABAS-E2265"
    ~line:require ~column:(argument_column line 2)
    (compile_error ~label:"arity operand" (source line));
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, LockUntil, LockUntil)" in
  assert_code_and_position ~label:"field operand" ~code:"ABAS-E2266"
    ~line:require ~column:(argument_column line 3)
    (compile_error ~label:"field operand" (source line));
  (* A field index outside the declared arity is a located compile error. *)
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 2, LockUntil)" in
  assert_code_and_position ~label:"field range" ~code:"ABAS-E2267"
    ~line:require ~column:(argument_column line 3)
    (compile_error ~label:"field range" (source line));
  (* Bound operands: wrong type, then a negative literal. *)
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, Beneficiary)" in
  assert_code_and_position ~label:"bound type" ~code:"ABAS-E2268"
    ~line:require ~column:(argument_column line 4)
    (compile_error ~label:"bound type" (source line));
  let line = require_line "CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, -1)" in
  assert_code_and_position ~label:"negative bound" ~code:"ABAS-E2269"
    ~line:require ~column:(argument_column line 4)
    (compile_error ~label:"negative bound" (source line));
  (* The bytes-equal expected operand carries no literal spelling
     (ABA-16/FAM-2) and must be byte-typed. *)
  let line = require_line "CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, \"4242\")" in
  assert_code_and_position ~label:"bytes literal expected" ~code:"ABAS-E2271"
    ~line:require ~column:(argument_column line 4)
    (compile_error ~label:"bytes literal expected" (source line));
  let line = require_line "CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, LockUntil)" in
  assert_code_and_position ~label:"bytes expected type" ~code:"ABAS-E2271"
    ~line:require ~column:(argument_column line 4)
    (compile_error ~label:"bytes expected type" (source line))

(* ------------------------------------------------------------------ *)

let suite =
  "da-continuation-datum"
  >::: [ "parse positive on the CONTRACT/TARGET/VALIDATOR skeleton"
         >:: test_parse_positive;
         "check positive + residual route per predicate"
         >:: test_check_positive_and_route;
         "CONTINUATION_DATUM_INT_AT_LEAST concrete continuation semantics"
         >:: test_int_semantics;
         "CONTINUATION_DATUM_INT_AT_LEAST literal party and bound"
         >:: test_int_literal_party_and_bound;
         "CONTINUATION_DATUM_INT_AT_LEAST fail-closed reads"
         >:: test_int_fail_closed;
         "CONTINUATION_DATUM_BYTES_EQUAL concrete continuity semantics"
         >:: test_bytes_semantics;
         "mixed body fails closed with a located diagnostic"
         >:: test_mixed_body_fails_closed;
         "located diagnostics (arity, types, shape operands, ranges, literals)"
         >:: test_diagnostics ]

let () = run_test_tt_main suite
