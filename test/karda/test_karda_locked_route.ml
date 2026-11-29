(* Gap-closure QR — the karda locked-surface route (WO-QR-karda).

   The lane's definition of done, per test kind (mirrors the T-K
   test_karda_validity_upper.ml exemplar):

   (a) fixture pin — the READ-ONLY locked fixture
       test/family/locked_fc01/family_vesting_claim.karda checks exit-0
       through [Surface.compile_auto] (the route karda check drives) with
       artifacts, and its bytes still hash to the style-guide pin
       (sha256 ad279f33…, verified at this lane's base too);
   (b) check-positive — minimal module files of this lane's own writing
       exercising each locked form: slash comments, imports: resolution,
       the policy lambda, the two-argument require (membership idiom and
       validity fences, strict and non-strict), backtick symbol lookups,
       1b/0b atoms, integer addition (the CU-039 fence), the +/ count
       reduction over a list-left membership vector (the CU-144
       threshold idiom), the 0x PubKeyHash literal (FAM-2), and an
       uncalled helper-lambda record (CU-043's
       "contract records, not entries");
   (c) located diagnostics — the exact KARD-E28xx code AND source line for
       a malformed use of each form (percent "comments", unknown datum
       keys, unknown TxInfo views, unknown names, non-scalar require,
       non-Boolean policy results, cross-unit comparisons, unresolved
       imports, user-lambda calls, missing/mismatched registrations,
       FAM-2 string keys / short 0x literals / key-with-bytes equality /
       bare symbols);
   (d) value-level semantics — compiled residuals evaluated (BE-009 CEK)
	       on concrete teaching ScriptContexts carrying a REAL spending
	       ScriptInfo with a required-Just VestingDatum: the accept/reject
	       matrix (signer in/out, validity boundary ticks with closed and open
	       lower bounds, strict-vs-inclusive fence discrimination, datum
	       absent / wrong tag / wrong arity fail-closed, the Boolean-to-Unit
	       boundary, and the 2-of-3 threshold count);
   (f) round-2 revise — the review dossier's three fixes, each at the
       value level or with its located span: a bound integer-family datum
       field keeps its UnIData decode (accept AND reject on the compared
       VALUE, through alias chains too); Boolean × unchecked-field
       equality refuses located (KARD-E2823) instead of the internal
       emit_as_int crash; a doubly-aliased membership vector fuses
       transitively into the count walk and evaluates as the threshold;
   (e) pre-lock regression — every FC00–FC07 canonical karda example still
       compiles with artifacts through the same route (the ownership gate
       never reroutes them: none carries a locked spelling).
   (g) source-map validity — the locked fixture's v3 map at default and -O1
       names only positions that exist in the fixture source
       (DEBT-RC-SOURCE-MAPS-LOCKED).

   V3 Data shapes (src/common/plutus_v3.ml): ScriptContext = Constr 0
   [TxInfo; Redeemer; ScriptInfo]; spending ScriptInfo = Constr 1
   [TxOutRef; Maybe Datum] with Maybe Just = Constr 0 [d] / Nothing =
   Constr 1 []; the teaching VestingDatum = Constr 0 [B pkh; I deadline]
   (Family_datums' VestingDatumV1.VestingDatum record). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))
let pkh_c = String.concat "" (List.init 28 (fun _ -> "cc"))

(* ------------------------------------------------------------------ *)
(* Project root (test_karda.ml's walk up to dune-project)              *)
(* ------------------------------------------------------------------ *)

let karda_project_root =
  let rec search dir =
    let candidate = Filename.concat dir "dune-project" in
    if Sys.file_exists candidate then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "karda test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let locked_fixture_path =
  Filename.concat karda_project_root
    "test/family/locked_fc01/family_vesting_claim.karda"

let fixture_sha256 =
  (* the style-guide pin (sections/karda.md, verified 2026-09-22 and at
     this lane's base commit) *)
  "ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153"

let sha256_of_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let len = in_channel_length ic in
      let buf = really_input_string ic len in
      let digest = Cabol_common.Sha256.sha256_bytes (Bytes.of_string buf) in
      let hex = Buffer.create (Bytes.length digest * 2) in
      Bytes.iter
        (fun byte ->
          Buffer.add_string hex (Printf.sprintf "%02x" (Char.code byte)))
        digest;
      Buffer.contents hex)

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (test_karda_validity_upper.ml exemplar)    *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Neg_inf | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Neg_inf -> constr P.Interval.Extended.neg_inf_tag []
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

(** The 16-field teaching TxInfo with caller-built validity/signatories.
    [~outputs] overrides field 2 (default: one output paying pkh_b 5
    lovelace); pass two byte-identical outputs to prove every output
    counts (user decision 2026-11-14 "Every output counts"). *)
let txinfo ~(valid_range : U.data) ~(signatories : U.data list)
    ?(outputs : U.data list option = None) ?(mint : U.data option = None) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  let outs =
    match outputs with
    | None -> [ txout pkh_b (value_map 5) ]
    | Some os -> os
  in
  constr P.TxInfo.constr_tag
    [ dlist [ txin pkh_b (value_map 10) ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist outs;
      (* 2 outputs *)
      i 0; (* 3 fee *)
      (match mint with None -> empty_map | Some m -> m); (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      valid_range; (* 7 valid range — the locked fences walk it *)
      dlist signatories;
      (* 8 signatories — DECODED key bytes (the datum carries decoded
         bytes; an ASCII hex spelling never matches) *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "locked-route-teaching-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** A spending ScriptContext carrying a required-Just datum of the given
    shape (the combinator's datum decode reads ScriptInfo field 1). The
    redeemer defaults to [0]; dispatch tests override it with Constr
    variants (Extension C, lane 90 r2). *)
let spending_ctx ?(redeemer = i 0) ~(datum : U.data option)
    ~(tag_override : int option) ~(signatories : U.data list)
    ?(outputs : U.data list option = None) ?(mint : U.data option = None)
    ~(lower_closed : bool) (lower : extended)
    () =
  let txinfo_data =
    txinfo ~valid_range:(interval_data ~lower_closed lower ~upper_closed:true
                           Pos_inf)
      ~signatories ~outputs ~mint ()
  in
  let script_info =
    let maybe = match datum with Some d -> just d | None -> nothing in
    let spending_fields =
      [ constr 0 [ b "in_tx"; i 0 ]; maybe ]
    in
    let spending = constr P.ScriptInfo.spending_tag spending_fields in
    match tag_override with
    | None -> spending
    | Some wrong_tag -> constr wrong_tag spending_fields
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; redeemer; script_info ]

(** The teaching VestingDatum (Family_datums' VestingDatumV1.VestingDatum:
    Constr 0 [beneficiary: PubKeyHash; deadline: POSIXTime]). *)
let vesting_datum ~beneficiary ~deadline =
  constr 0 [ fb beneficiary; i deadline ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (T-K exemplar)                               *)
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

let assert_refusal ~label ~code ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok outcome when outcome.artifacts <> None ->
      assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Ok _ -> assert_failure (label ^ ": expected refusal, no refusal raised")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(** The located diagnostic carries line and column (the diagnostic spot
    checks assert positions, not just codes). *)
let assert_refusal_at ~label ~code ~line src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

(* ------------------------------------------------------------------ *)
(* Sources (this lane's own minimal programs)                          *)
(* ------------------------------------------------------------------ *)

(** The locked module form, parameterized so each test spells the fence it
    exercises. *)
let locked_source ?(comment = "/ provenance header, one slash per line.")
    ?(imports = "imports:`PlutusV3`VestingDatumV1;") ?(body = "  1b\n")
    ?(combinator = "compiledValidator:PlutusV3.spendingValidator[\n  VestingDatumV1.VestingDatum;\n  claimLogic\n ];")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(pre = "") () =
  String.concat "\n"
    [ comment; imports; "claimLogic:{[tx;datum]"; body; " };"; "";
      "/ The combinator fixes purpose, raw ABI, datum presence, and datum type.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]
  |> fun text -> if pre = "" then text else pre ^ "\n" ^ text

let membership_source = locked_source
    ~body:
      "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n  1b\n"
    ()

let inclusive_fence_source = locked_source
    ~body:"  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n  1b\n"
    ()

let strict_fence_source = locked_source
    ~body:"  require[\"too early\";tx[`validity;`from]>datum`deadline];\n  1b\n"
    ()

(* ------------------------------------------------------------------ *)
(* (a) The fixture pin                                                 *)
(* ------------------------------------------------------------------ *)

let test_fixture_pin_bytes _ =
  assert_equal ~msg:"locked fixture sha256 pin" fixture_sha256
    (sha256_of_file locked_fixture_path)

let test_fixture_checks _ =
  let channel = open_in_bin locked_fixture_path in
  let src =
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () -> really_input_string channel (in_channel_length channel))
  in
  let label = "locked-fixture" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:"test/family/locked_fc01/family_vesting_claim.karda"
         src)
  in
  (* The residual evaluates: a teaching accept context makes the whole
     combinator pipeline produce Unit. The extra signer is the 28-byte
     pkh_b. A short ASCII signer is not a declared key hash. *)
  assert_accept ~label:(label ^ "-eval-accept") arts
    (spending_ctx
       ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
       ~tag_override:None ~signatories:[ fb pkh_b; fb pkh_a ]
       ~lower_closed:true (Finite 2000) ())

(* ------------------------------------------------------------------ *)
(* (b) Per-form check-positives                                        *)
(* ------------------------------------------------------------------ *)

(* keep the helper name local to avoid clashing with the T-K exemplar *)
let assert_check_positive_aux label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_form_slash_comments _ =
  assert_check_positive_aux "form-slash-comments"
    (locked_source
       ~comment:
         "/ unit header\n/ corpus row\n/ slash starts a comment at line start\n"
       ())

let test_form_imports_resolution _ =
  assert_check_positive_aux "form-imports" membership_source

let test_form_membership_idiom _ =
  assert_check_positive_aux "form-membership" membership_source

(* Extension B (lane 90 r2): sha256[x] is the raw 32-byte Sha2_256 digest
   of a byte-domain operand, compared bytewise like any byte view result. *)
let sha256_source =
  locked_source
    ~body:
      "  h:sha256[\"abc\"];\n  require[\"h\";h=sha256[\"abc\"]];\n  1b\n"
    ()

let sha256_mismatch_source =
  locked_source
    ~body:"  require[\"h\";sha256[\"abc\"]=sha256[\"abd\"]];\n  1b\n" ()

let test_form_sha256_digest _ =
  assert_check_positive_aux "form-sha256" sha256_source

(* Lane 90 r37 (review r36 B4, CU-022): sha3_256[x] is the raw 32-byte
   SHA3-256 (FIPS-202) digest of a byte-domain operand — the same
   checker gate, folder, and lowering shape as sha256, with the
   FIPS-202 digest (digestif, KAT-pinned in the digest provider tests;
   the artifact's builtin is pluc's sha3_256). *)
let sha3_256_source =
  locked_source
    ~body:
      "  h:sha3_256[\"abc\"];\n  require[\"h\";h=sha3_256[\"abc\"]];\n  1b\n"
    ()

let sha3_256_mismatch_source =
  locked_source
    ~body:"  require[\"h\";sha3_256[\"abc\"]=sha3_256[\"abd\"]];\n  1b\n" ()

let test_form_sha3_256_digest _ =
  assert_check_positive_aux "form-sha3-256" sha3_256_source

(* Extension C (lane 90 r2): redeemer Constr dispatch. [Name: Constr TAG
   [...]] declares a redeemer variant; [on[SCRUT; Name: [...]; ...; other:
   reject "m"]] tests each declared tag with exact arity, binds the
   declared fields in its arm, and errors the reject message when no arm
   matches — the older constr-case verdicts on the locked route. *)
let dispatch_program ~decls ~arms =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      decls;
      "  on[ctx`redeemer;";
      arms;
      "     other: reject \"unknown action\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let dispatch_source =
  dispatch_program
    ~decls:"  Claim: Constr 0 [preimage: ByteString];\n  Cancel: Constr 1 [];"
    ~arms:
      "     Claim: \
       [require[\"Claim needs the preimage\";sha256[preimage]=sha256[\"secret\"]];];\n\
      \     Cancel: [require[\"cancel ok\";1b];];"

let test_form_dispatch_constr _ =
  assert_check_positive_aux "form-dispatch" dispatch_source

(* Extension D (lane 90 r2): byte-list literals + the int bridge. [0x…]
   elements read as keys (BEHash28), quoted strings as plain bytes
   (BEPlain); int[x] is the older int' step as a bracket call (membership
   vector in, fused count out). *)
let list_program ~list_body ~threshold ~message =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  authorized: " ^ list_body ^ ";";
      "  signed: authorized in ctx`tx`signatories;";
      "  flags: int[signed];";
      "  count: +/ flags;";
      "  enough: count >= " ^ threshold ^ ";";
      "  require[\"" ^ message ^ "\"; enough];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let list_source_2of3 =
  list_program
    ~list_body:(Printf.sprintf "[0x%s; 0x%s; 0x%s]" pkh_a pkh_b pkh_c)
    ~threshold:"2" ~message:"two of three"

let test_form_list_literal _ =
  assert_check_positive_aux "form-list" list_source_2of3

let test_form_pubkeyhash_literal _ =
  (* FAM-2: the 0x literal is the locked surface's key-hash literal:
     0x followed by 56 hex characters checks as a 28-byte PubKeyHash *)
  assert_check_positive_aux "form-pubkeyhash-literal"
    (locked_source
       ~body:
         (Printf.sprintf
            "  require[\"member\";0x%s in tx`signatories];\n  1b\n" pkh_a)
       ())

let test_form_validity_inclusive_fence _ =
  assert_check_positive_aux "form-validity-inclusive" inclusive_fence_source

let test_form_validity_strict_fence _ =
  assert_check_positive_aux "form-validity-strict" strict_fence_source

let test_form_boolean_atoms _ =
  (* the 0b fail-closed posture (CU-043's shape): a policy that always
     rejects still checks — its verdict is the residual's runtime *)
  assert_check_positive_aux "form-boolean-atoms"
    (locked_source ~body:"  0b\n" ())

let test_form_integer_addition_fence _ =
  (* CU-039:88: the window fence over two datum time fields *)
  assert_check_positive_aux "form-integer-addition"
    (locked_source
       ~body:
         "  require[\"window\";tx[`validity;`from]>=(datum`deadline)+1000];\n  1b\n"
       ())

(** B4 (lane 90 r4): integer multiplication, mirroring addition one
    precedence level up (`*` binds tighter than `+`). *)
let multiply_source ~body =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      body;
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_form_integer_multiplication _ =
  (* KRD-42: the fee-short product over literals; `*` binds tighter *)
  assert_check_positive_aux "form-integer-multiplication"
    (multiply_source
       ~body:
         "  s: Spending $ ctx`scriptInfo;\n  require[\"fee short\";2+3*4>=14];\n  1b\n")

let test_diag_multiplication_non_integer _ =
  assert_refusal_at ~label:"diag-multiplication-string" ~code:"KARD-E2823"
    ~line:4
    (multiply_source ~body:"  m: \"a\" * 2;\n  1b\n")

let test_diag_multiplication_posix _ =
  assert_refusal_at ~label:"diag-multiplication-posix" ~code:"KARD-E2823"
    ~line:4
    (multiply_source
       ~body:"  m: ctx[`tx;`validity;`from] * 2;\n  1b\n")

let test_form_threshold_count _ =
  (* CU-144's idiom: list-left membership vector reduced with +/, compared
     against a datum integer field *)
  assert_check_positive_aux "form-threshold-count"
    (locked_source
       ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
       ~combinator:"compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
       ~body:
         "  signed:(datum`signatories) in tx`signatories;\n  count:+/signed;\n  enough:count>=datum`minNumSignatures;\n  require[\"not enough signatures\";enough];\n  1b\n"
       ())

let multisig_v1_source =
  (* CU-061's spelling: the module set carries TWO case-colliding CamelCase
     siblings mined from different units — MultiSigDatumV1 (CU-144:
     signatories/minNumSignatures) and MultisigDatumV1 (CU-061: signers/
     threshold/fund_policy_id/fund_asset_name/spending_limit).  The exact
     canonical spelling resolves to ITS OWN schema (residual-closure K3):
     the either-spelling fallback previously returned the data-order first
     match (MultiSigDatumV1) and refused MultisigDatum (KARD-E2830). *)
  locked_source
    ~imports:"imports:`PlutusV3`MultisigDatumV1;"
    ~combinator:"compiledValidator:PlutusV3.spendingValidator[\n  MultisigDatumV1.MultisigDatum;\n  claimLogic\n ];"
    ~body:
      "  signed:(datum`signers) in tx`signatories;\n  count:+/signed;\n  enough:count>=datum`threshold;\n  require[\"not enough signatures\";enough];\n  1b\n"
    ()

let test_form_module_case_collision_resolves _ =
  (* the CU-061 shape checks through its own canonical spelling: the
     declared record fixes tag 0 / arity 5 and the guard reads its
     declared fields *)
  assert_check_positive_aux "form-module-case-collision" multisig_v1_source

let test_form_helper_record _ =
  (* CU-043's "contract records, not entries": an uncalled helper lambda
     checks as a record (closed names); the exported policy stays
     self-contained. *)
  assert_check_positive_aux "form-helper-record"
    (String.concat "\n"
       [ "/ helper record: the all-hold leaf (the corpus's allHold shape)";
         "allHold:{[subSatisfied]";
         "  hold:&/subSatisfied;";
         "  hold };";
         "" ]
     ^ locked_source ())

let test_form_backtick_symbols _ =
  (* symbol-key lookups on both parameters, single and depth-indexed *)
  assert_check_positive_aux "form-backtick-symbols"
    (locked_source
       ~body:
         "  signed:(datum`beneficiary) in tx`signatories;\n  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (c) Located diagnostic spot checks                                  *)
(* ------------------------------------------------------------------ *)

let test_diag_percent_comment _ =
  (* KRD-02: % is not a locked-surface comment *)
  assert_refusal_at ~label:"diag-percent" ~code:"KARD-E2800" ~line:1
    (locked_source ~comment:"% FC01 vesting claim" ())

let test_diag_unknown_datum_key _ =
  assert_refusal_at ~label:"diag-datum-key" ~code:"KARD-E2826" ~line:4
    (locked_source
       ~body:
         "  require[\"x\";(datum`nosuchfield) in tx`signatories];\n  1b\n"
       ())

let test_diag_unknown_tx_view _ =
  assert_refusal_at ~label:"diag-tx-view" ~code:"KARD-E2827" ~line:4
    (locked_source ~body:"  require[\"x\";tx`mint];\n  1b\n" ())

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-name" ~code:"KARD-E2821" ~line:4
    (locked_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_require_vector _ =
  (* an unreduced membership VECTOR is not a scalar Boolean (KRD-07/KRD-08) *)
  assert_refusal_at ~label:"diag-require-vector" ~code:"KARD-E2822" ~line:4
    (locked_source
       ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
       ~combinator:"compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
       ~body:
         "  require[\"x\";(datum`signatories) in tx`signatories];\n  1b\n"
       ())

let test_diag_require_non_boolean _ =
  assert_refusal_at ~label:"diag-require-nonbool" ~code:"KARD-E2822" ~line:4
    (locked_source ~body:"  require[\"x\";datum`deadline];\n  1b\n" ())

let test_diag_policy_non_boolean _ =
  assert_refusal_at ~label:"diag-policy-nonbool" ~code:"KARD-E2824" ~line:4
    (locked_source ~body:"  7\n" ())

let test_diag_prefix_bar_reverse_refused _ =
  (* LD-K1: a prefix `|` is q/K reverse, which the locked expression
     grammar does not support (`|` is infix or). The refusal names the
     operator instead of the generic "expected an expression". *)
  match
    compile_auto ~path:"diag-prefix-bar.karda"
      (locked_source ~body:"  require[\"x\";|datum`beneficiary];\n  1b\n" ())
  with
  | Ok _ ->
      assert_failure "diag-prefix-bar: expected refusal, compiled cleanly"
  | Error message ->
      assert_bool
        "diag-prefix-bar: expected KARD-E2801"
        (contains_sub ~sub:"KARD-E2801" message);
      assert_bool
        "diag-prefix-bar: expected located line 4"
        (contains_sub ~sub:"line 4," message);
      assert_bool
        "diag-prefix-bar: named reverse refusal"
        (contains_sub ~sub:"`|` (reverse) is not supported in Karda" message)

let test_diag_cross_unit_comparison _ =
  (* PosixTime never orders bytes (KRD-09); byte arrays have no locked
     ordering comparison *)
  assert_refusal_at ~label:"diag-cross-unit" ~code:"KARD-E2823" ~line:4
    (locked_source
       ~body:"  require[\"x\";datum`deadline>=datum`beneficiary];\n  1b\n"
       ())

let test_diag_string_key_needle _ =
  (* FAM-2: a quoted string is bytes, never a key — even a 56-hex string *)
  assert_refusal_at ~label:"diag-string-key" ~code:"KARD-E2825" ~line:4
    (locked_source
       ~body:
         "  require[\"unauthorized\";\"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\" in tx`signatories];\n  1b\n"
       ())

let test_diag_short_hash_literal _ =
  (* FAM-2: the 0x literal is validated to 28 bytes at the literal *)
  assert_refusal_at ~label:"diag-short-hash" ~code:"KARD-E2801" ~line:4
    (locked_source
       ~body:"  require[\"unauthorized\";0x070aab in tx`signatories];\n  1b\n"
       ())

let test_diag_key_eq_string _ =
  (* FAM-2: a declared PubKeyHash field never compares with plain bytes *)
  assert_refusal_at ~label:"diag-key-eq-string" ~code:"KARD-E2823" ~line:4
    (locked_source
       ~body:
         (Printf.sprintf
            "  require[\"owner?\";datum`beneficiary = \"%s\"];\n  1b\n"
            pkh_a)
       ())

let test_diag_bare_symbol_value _ =
  (* FAM-2: a backtick symbol is not a value — and never a key *)
  assert_refusal_at ~label:"diag-bare-symbol" ~code:"KARD-E2801" ~line:4
    (locked_source
       ~body:"  require[\"unauthorized\";`ben in tx`signatories];\n  1b\n"
       ())

let test_diag_bool_datum_field_equality _ =
  (* round-2 (review MINOR): equality between a Boolean and an unchecked
     datum field (T_bool/T_data/T_value — no pinned Boolean wire encoding)
     refuses LOCATED instead of the internal "emit_as_int on a non-integer
     operand" crash (KRD-09: the locked surface compares like units only) *)
  assert_refusal_at ~label:"diag-bool-field-eq" ~code:"KARD-E2823" ~line:4
    (locked_source
       ~imports:"imports:`PlutusV3`ReferenceNftDatumV1;"
       ~combinator:
         "compiledValidator:PlutusV3.spendingValidator[\n  ReferenceNftDatumV1.ReferenceNftDatum;\n  claimLogic\n ];"
       ~body:"  require[\"sealed\";datum`isSealed=1b];\n  1b\n" ())

let test_diag_unknown_module _ =
  assert_refusal_at ~label:"diag-module" ~code:"KARD-E2810" ~line:2
    (locked_source ~imports:"imports:`PlutusV3`NoSuchModuleV1;" ())

let test_diag_collision_sibling_type_refuses_located _ =
  (* the resolution fix does not smear the other way: under the canonical
     MultisigDatumV1 spelling the sibling's constructor MultiSigDatum is
     still undeclared — refused located at the combinator's type span
     (KARD-E2830), naming the module's own declared record *)
  match compile_auto ~path:"diag-collision-sibling.karda" (locked_source
          ~imports:"imports:`PlutusV3`MultisigDatumV1;"
          ~combinator:"compiledValidator:PlutusV3.spendingValidator[\n  MultisigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
          ()) with
  | Ok _ -> assert_failure "diag-collision-sibling: expected refusal"
  | Error message ->
      assert_bool
        ("diag-collision-sibling: expected KARD-E2830 in: " ^ message)
        (contains_sub ~sub:"KARD-E2830" message);
      assert_bool
        ("diag-collision-sibling: expected the sibling type named: " ^ message)
        (contains_sub ~sub:"type MultiSigDatum is not declared" message);
      assert_bool
        ("diag-collision-sibling: expected the canonical module named: "
       ^ message)
        (contains_sub
           ~sub:"the imported module MultisigDatumV1 (MultisigDatumV1)"
           message);
      assert_bool
        ("diag-collision-sibling: expected the declared record named: "
       ^ message)
        (contains_sub ~sub:"declare MultisigDatum" message);
      assert_bool
        ("diag-collision-sibling: expected located span at line 10, in: "
       ^ message)
        (contains_sub ~sub:"line 10," message)

(* M2 (EP-KARDA): user-lambda calls inline (KRD-22 retired); calling an
   undefined name is an unknown function. *)
let test_diag_unknown_function_call _ =
  assert_refusal_at ~label:"diag-call" ~code:"KARD-E2905" ~line:4
    (locked_source ~body:"  require[\"x\";helper[1]];\n  1b\n" ())

let test_diag_sha256_int_operand _ =
  (* Extension B: the operand is the byte domain, never an integer width. *)
  assert_refusal_at ~label:"diag-sha256-int" ~code:"KARD-E2905" ~line:4
    (locked_source ~body:"  require[\"h\";sha256[50]=sha256[50]];\n  1b\n" ())

let test_diag_dispatch_unknown_variant _ =
  (* Extension C: arms dispatch only declared variants (KRD-06). *)
  assert_refusal ~label:"diag-dispatch-unknown" ~code:"KARD-E2905"
    ~contains:"unknown Constr variant `Nope`"
    (dispatch_program
       ~decls:"  Claim: Constr 0 [];"
       ~arms:"     Nope: [require[\"x\";1b];];")

let test_diag_dispatch_duplicate_arm _ =
  (* Extension C: each variant owns exactly one arm. *)
  assert_refusal ~label:"diag-dispatch-duplicate" ~code:"KARD-E2905"
    ~contains:"dispatches each variant once"
    (dispatch_program
       ~decls:"  Claim: Constr 0 [];"
       ~arms:
         "     Claim: [require[\"x\";1b];];\n     Claim: [require[\"y\";1b];];")

let test_diag_list_empty _ =
  (* Extension D: the literal is never empty (older array route, same
     message). *)
  assert_refusal ~label:"diag-list-empty" ~code:"KARD-E2801"
    ~contains:"array literals must be nonempty"
    (list_program ~list_body:"[]" ~threshold:"1" ~message:"one")

let test_diag_list_mixed _ =
  (* Extension D: one list, one element contract (older homogeneity
     rule). *)
  assert_refusal ~label:"diag-list-mixed" ~code:"KARD-E2825"
    ~contains:"mixes a payment key hash"
    (list_program
       ~list_body:(Printf.sprintf "[0x%s; \"nope\"]" pkh_a)
       ~threshold:"1" ~message:"one")

let test_diag_int_nonvector _ =
  (* Extension D: int maps a membership vector (the older int' step), not
     a scalar. *)
  assert_refusal ~label:"diag-int-nonvector" ~code:"KARD-E2905"
    ~contains:"maps a membership vector"
    (String.concat "\n"
       [ "/ provenance header, one slash per line.";
         "imports:`PlutusV3;";
         "p:{[ctx]";
         "  x: int[5];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`VestingDatumV1;";
         "claimLogic:{[tx;datum]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.spendingValidator[";
         "  VestingDatumV1.VestingDatum;";
         "  claimLogic";
         " ];" ])

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-missing-combinator" ~code:"KARD-E2832"
    ~contains:"spendingValidator"
    (String.concat "\n"
       [ "/ no combinator, no export";
         "imports:`PlutusV3`VestingDatumV1;";
         "claimLogic:{[tx;datum]";
         "  1b";
         " };" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-wrong-export" ~code:"KARD-E2831"
    ~contains:"spendingValidator binding"
    (locked_source ~export:"PlutusV3.exportValidator[`compiledValidator;claimLogic];"
       ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-policy-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;datum]"
    (String.concat "\n"
       [ "/ wrong arity policy";
         "imports:`PlutusV3`VestingDatumV1;";
         "otherLogic:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.spendingValidator[";
         "  VestingDatumV1.VestingDatum;";
         "  otherLogic";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

(* ------------------------------------------------------------------ *)
(* (d) Value semantics — the accept/reject matrix                      *)
(* ------------------------------------------------------------------ *)

let fixture_arts label =
  artifacts_of ~label
    (compile_auto ~path:(label ^ ".karda")
       (locked_source
          ~body:
            (Printf.sprintf
               "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n  1b\n")
          ()))

let datum_at deadline = vesting_datum ~beneficiary:pkh_a ~deadline

let test_eval_isolation _ =
  (* isolation: does the Boolean-only policy evaluate at all? *)
  let label = "eval-iso" in
  let arts_1b =
    artifacts_of ~label:(label ^ "-1b")
      (compile_auto ~path:(label ^ "-1b.karda")
         (locked_source ~body:"  1b\n" ()))
  in
  assert_accept ~label:(label ^ "-1b") arts_1b
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  let arts_mem =
    artifacts_of ~label:(label ^ "-mem")
      (compile_auto ~path:(label ^ "-mem.karda")
         (locked_source
            ~body:
              "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n  1b\n"
            ()))
  in
  assert_accept ~label:(label ^ "-mem") arts_mem
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* 0x-literal needle isolates the walk from the datum-field read.
     FAM-2: a quoted string is bytes, never a key, so the literal spells
     0x followed by the 56 hex characters of the same 28 bytes. *)
  let needle = String.make 28 'a' in
  let needle_hex =
    let buf = Buffer.create 56 in
    String.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      needle;
    Buffer.contents buf
  in
  let arts_lit =
    artifacts_of ~label:(label ^ "-lit")
      (compile_auto ~path:(label ^ "-lit.karda")
         (locked_source
            ~body:
              (Printf.sprintf
                 "  require[\"unauthorized\";0x%s in tx`signatories];\n  1b\n"
                 needle_hex)
            ()))
  in
  assert_accept ~label:(label ^ "-lit") arts_lit
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ b needle ] ~lower_closed:true (Finite 2000) ())

let test_eval_signer_matrix _ =
  let label = "eval-signer" in
  let arts = fixture_arts label in
  (* the beneficiary signed: accept *)
  assert_accept ~label:(label ^ "-in") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a; fb pkh_b ]
       ~lower_closed:true (Finite 2000) ());
  (* the beneficiary did not sign: reject with the require's message *)
  assert_reject ~label:(label ^ "-out") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_b ]
       ~lower_closed:true (Finite 2000) ());
  (* an empty signatory list: reject *)
  assert_reject ~label:(label ^ "-empty") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None ~signatories:[]
       ~lower_closed:true (Finite 2000) ());
  (* no signatories at all (field 8 absent from the walk): reject *)
  assert_reject ~label:(label ^ "-none") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None ~signatories:[]
       ~lower_closed:true Neg_inf ())

let test_eval_validity_matrix _ =
  let label = "eval-validity" in
  let arts = fixture_arts label in
  (* deadline 2000, inclusive fence: closed lower bound 2000 → effective
     from = 2000 → accept *)
  assert_accept ~label:(label ^ "-closed-at") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* closed lower bound 1999 → from = 1999 < 2000 → reject *)
  assert_reject ~label:(label ^ "-closed-before") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 1999) ());
  (* open lower bound 1999 → effective from = 1999+1 = 2000 → accept *)
  assert_accept ~label:(label ^ "-open-1999") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:false (Finite 1999) ());
  (* open lower bound 1998 → from = 1999 < 2000 → reject *)
  assert_reject ~label:(label ^ "-open-1998") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:false (Finite 1998) ());
  (* an infinite lower bound rejects ON ACCESS (KRD-06) *)
  assert_reject ~label:(label ^ "-neginf") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true Neg_inf ())

let test_eval_strict_fence_discriminates _ =
  (* the vodka valid_after spelling (KRD-16): strict > rejects the tick
     the inclusive fence accepts *)
  let label = "eval-strict" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") strict_fence_source)
  in
  assert_reject ~label:(label ^ "-at-t") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  assert_accept ~label:(label ^ "-t+1") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2001) ())

let test_eval_datum_presence_failclosed _ =
  let label = "eval-datum" in
  let arts = fixture_arts label in
  (* Nothing: the required-Just datum is absent → reject *)
  assert_reject ~label:(label ^ "-absent") arts
    (spending_ctx ~datum:None ~tag_override:None ~signatories:[ fb pkh_a ]
       ~lower_closed:true (Finite 2000) ());
  (* wrong datum Constr tag: the combinator fixes datum type → reject *)
  assert_reject ~label:(label ^ "-wrong-tag") arts
    (spending_ctx
       ~datum:(Some (constr 1 [ fb pkh_a; i 2000 ]))
       ~tag_override:None ~signatories:[ fb pkh_a ]
       ~lower_closed:true (Finite 2000) ());
  (* wrong datum arity (one field short): reject *)
  assert_reject ~label:(label ^ "-wrong-arity") arts
    (spending_ctx ~datum:(Some (constr 0 [ fb pkh_a ])) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* a non-spending ScriptInfo shape: the combinator fixes the purpose *)
  assert_reject ~label:(label ^ "-wrong-scriptinfo") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:(Some 0)
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ())

let test_eval_boolean_boundary _ =
  (* the 0b policy rejects every spend (CU-043's fail-closed posture) *)
  let label = "eval-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (locked_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ())

let test_eval_sha256_digest _ =
  (* Extension B: the digest is deterministic (reflexive equality accepts)
     and preimage-sensitive (a one-byte change rejects fail-closed). *)
  let label = "eval-sha256" in
  let accept_ctx =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:[ fb pkh_a ] ~lower_closed:true
      (Finite 2000) ()
  in
  let accept_arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") sha256_source)
  in
  assert_accept ~label:(label ^ "-accepts") accept_arts accept_ctx;
  let reject_arts =
    artifacts_of ~label:(label ^ "-mismatch")
      (compile_auto ~path:(label ^ "-mismatch.karda") sha256_mismatch_source)
  in
  assert_reject ~label:(label ^ "-rejects") reject_arts accept_ctx

let test_eval_sha3_256_digest _ =
  (* Lane 90 r37: the FIPS-202 digest is deterministic (reflexive
     equality accepts) and preimage-sensitive (a one-byte change
     rejects fail-closed) — the same value-level shape as sha256. *)
  let label = "eval-sha3-256" in
  let accept_ctx =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:[ fb pkh_a ] ~lower_closed:true
      (Finite 2000) ()
  in
  let accept_arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") sha3_256_source)
  in
  assert_accept ~label:(label ^ "-accepts") accept_arts accept_ctx;
  let reject_arts =
    artifacts_of ~label:(label ^ "-mismatch")
      (compile_auto ~path:(label ^ "-mismatch.karda") sha3_256_mismatch_source)
  in
  assert_reject ~label:(label ^ "-rejects") reject_arts accept_ctx

let test_eval_dispatch_verdicts _ =
  (* Extension C: tag+arity dispatch over the redeemer. A matching arm
     binds its declared fields (the preimage gates Claim); a wrong tag, a
     wrong arity, or no arm at all rejects fail-closed. The frozen FC06
     reject cells (unknown-action, both redeemer-wrong-arity legs, empty-
     and wrong-preimage) reject on the same ScriptContexts the older route
     rejects; the claim-accept frozen cell carries the frozen hashlock, not
     this program's "secret" literal, so it stays probe-side (see the lane
     report for the frozen-input runs). *)
  let label = "eval-dispatch" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") dispatch_source)
  in
  let arts_o1 =
    artifacts_of ~label:(label ^ "-O1")
      (try
         Ok
           (Surface.compile_auto_with
              ~requested_optimization:Cabol_common.Optimization_level.O1
              ~path:(label ^ "-O1.karda") dispatch_source)
       with Invalid_argument message -> Error message)
  in
  let ctx redeemer =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:[ fb pkh_a ] ~lower_closed:true
      (Finite 2000) ~redeemer ()
  in
  assert_accept ~label:(label ^ "-claim") arts (ctx (constr 0 [ b "secret" ]));
  assert_accept ~label:(label ^ "-cancel") arts (ctx (constr 1 []));
  assert_accept ~label:(label ^ "-claim-O1") arts_o1
    (ctx (constr 0 [ b "secret" ]));
  assert_reject ~label:(label ^ "-wrong-preimage") arts
    (ctx (constr 0 [ b "wrong" ]));
  assert_reject ~label:(label ^ "-unknown-action") arts (ctx (constr 5 []));
  assert_reject ~label:(label ^ "-claim-wrong-arity") arts
    (ctx (constr 0 [ b "secret"; b "extra" ]))

let test_eval_list_threshold _ =
  (* Extension D: the authorized list gates the threshold. Two (or three)
     of the three keys signed accepts; one or none rejects. A quoted-label
     list never matches key hashes (FAM-2 bytewise walk, not a refusal).
     The frozen FC03 cells accept/reject on the same ScriptContexts the
     older route decides; see the lane report for the frozen-input runs. *)
  let label = "eval-list" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") list_source_2of3)
  in
  let arts_o1 =
    artifacts_of ~label:(label ^ "-O1")
      (try
         Ok
           (Surface.compile_auto_with
              ~requested_optimization:Cabol_common.Optimization_level.O1
              ~path:(label ^ "-O1.karda") list_source_2of3)
       with Invalid_argument message -> Error message)
  in
  let ctx signers =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:signers ~lower_closed:true
      (Finite 2000) ()
  in
  assert_accept ~label:(label ^ "-2-of-3") arts
    (ctx [ fb pkh_a; fb pkh_b ]);
  assert_accept ~label:(label ^ "-3-of-3") arts
    (ctx [ fb pkh_a; fb pkh_b; fb pkh_c ]);
  assert_accept ~label:(label ^ "-2-of-3-O1") arts_o1
    (ctx [ fb pkh_a; fb pkh_b ]);
  assert_reject ~label:(label ^ "-1-of-3") arts (ctx [ fb pkh_a ]);
  assert_reject ~label:(label ^ "-0-of-3") arts (ctx []);
  (* FC02 shape: a single-key list with a 1-of-1 threshold. *)
  let arts_1of1 =
    artifacts_of ~label:(label ^ "-1of1")
      (compile_auto ~path:(label ^ "-1of1.karda")
         (list_program
            ~list_body:(Printf.sprintf "[0x%s]" pkh_a)
            ~threshold:"1" ~message:"hello owner"))
  in
  assert_accept ~label:(label ^ "-1-of-1") arts_1of1 (ctx [ fb pkh_a ]);
  assert_reject ~label:(label ^ "-1-of-1-unsigned") arts_1of1
    (ctx [ fb pkh_b ]);
  (* Lane 90 r33 (review r30 B3, FAM-2): quoted labels in a key slot
     refuse at compile time (KARD-E2825) — the walk-rejects twin is
     retired; 2-of-3 over real keys above still covers runtime
     accept/reject. *)
  (match
     compile_auto ~path:(label ^ "-labels.karda")
       (list_program ~list_body:"[\"a1\"; \"a2\"; \"a3\"]" ~threshold:"1"
          ~message:"labels")
   with
   | Ok _ ->
       assert_failure (label ^ "-labels: expected refusal, compiled cleanly")
   | Error message ->
       assert_bool
         (label ^ "-labels: expected KARD-E2825 in: " ^ message)
         (contains_sub ~sub:"KARD-E2825" message))

let test_eval_threshold_count _ =
  (* the CU-144 multisig idiom: count of datum signatories that signed,
     enough:count>=datum`minNumSignatures *)
  let label = "eval-threshold" in
  let src =
    locked_source
      ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
      ~combinator:"compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
      ~body:
        "  signed:(datum`signatories) in tx`signatories;\n  count:+/signed;\n  enough:count>=datum`minNumSignatures;\n  require[\"not enough signatures\";enough];\n  1b\n"
      ()
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  (* datum names three signatories, two signed: MultiSigDatum carries
     signatories (byte list) + minNumSignatures (integer) — the mined
     schema's record *)
  let ms_datum ~min =
    constr 0
      [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]); i min ]
  in
  let ctx ~min ~(signers : U.data list) =
    spending_ctx ~datum:(Some (ms_datum ~min)) ~tag_override:None
      ~signatories:signers
      ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:(label ^ "-2-of-3") arts
    (ctx ~min:2 ~signers:[ fb pkh_a; fb pkh_b ]);
  assert_reject ~label:(label ^ "-1-of-3") arts (ctx ~min:2 ~signers:[ fb pkh_a ]);
  assert_accept ~label:(label ^ "-3-of-3") arts
    (ctx ~min:3 ~signers:[ fb pkh_a; fb pkh_b; fb pkh_c ]);
  assert_reject ~label:(label ^ "-0-of-3") arts (ctx ~min:1 ~signers:[])

let test_eval_module_case_collision_threshold _ =
  (* value level (residual-closure K3): the CU-061 MultisigDatumV1 record
     — Constr 0, arity 5: signers (byte list), threshold, fund_policy_id,
     fund_asset_name, spending_limit — is the shape the resolved schema
     fixes: the threshold idiom accepts/rejects on the SIGNED COUNT, and
     the decode fails closed on a wrong tag or a short field list.  The
     sibling direction keeps its own record (test_eval_threshold_count:
     MultiSigDatumV1's signatories/minNumSignatures, arity 2). *)
  let label = "eval-multisig-v1-threshold" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") multisig_v1_source) in
  let ms1_datum ~min =
    constr 0
      [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]);
        i min;
        fb (String.concat "" (List.init 28 (fun _ -> "cc")));
        b "fund-asset";
        i 1000 ]
  in
  let ctx ~(datum : U.data) ~(signers : U.data list) =
    spending_ctx ~datum:(Some datum) ~tag_override:None ~signatories:signers
      ~lower_closed:true (Finite 2000) ()
  in
  (* two of the datum's three signers signed, threshold 2: accept *)
  assert_accept ~label:(label ^ "-2-of-3") arts
    (ctx ~datum:(ms1_datum ~min:2) ~signers:[ fb pkh_a; fb pkh_b ]);
  (* one of three, threshold 2: the require fires on the VALUE *)
  assert_reject ~label:(label ^ "-1-of-3") arts
    (ctx ~datum:(ms1_datum ~min:2) ~signers:[ fb pkh_a ]);
  (* zero signed, threshold 1: reject *)
  assert_reject ~label:(label ^ "-0-of-3") arts
    (ctx ~datum:(ms1_datum ~min:1) ~signers:[]);
  (* wrong datum arity (field list short of the declared 5): reject at the
     combinator's tag+arity decode *)
  assert_reject ~label:(label ^ "-wrong-arity") arts
    (ctx
       ~datum:(constr 0 [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]); i 2 ])
       ~signers:[ fb pkh_a; fb pkh_b ]);
  (* wrong datum tag (the declared record is tag 0): reject at the decode *)
  assert_reject ~label:(label ^ "-wrong-tag") arts
    (ctx
       ~datum:
         (constr 1
            [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]);
              i 2;
              fb (String.concat "" (List.init 28 (fun _ -> "cc")));
              b "fund-asset";
              i 1000 ])
       ~signers:[ fb pkh_a; fb pkh_b ])

(* ------------------------------------------------------------------ *)
(* (f) Round-2 revise — the review dossier's fixes, value-level         *)
(* ------------------------------------------------------------------ *)

let test_eval_bound_datum_field_decodes _ =
  (* round-2 (review BLOCKING): an integer-family datum field bound to a
     name keeps its UnIData decode — the binding's repr is RData (the raw
     Data cell access_field_at materializes) and emit_as_int decodes RData
     names at the use.  Before the fix this residual fed raw Data into
     lessThanEqualsInteger and failed on EVERY context while check
     reported ok (grep unIData = 0 in the emitted UPLC). *)
  let label = "eval-bound-field" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         (locked_source
            ~body:
              "  d:datum`deadline;\n  require[\"too early\";d>=1000];\n  1b\n"
            ()))
  in
  (* deadline 2000 >= 1000, beneficiary signed: the decoded comparison
     actually runs (a raw-Data compare fails the CEK instead of accepting) *)
  assert_accept ~label:(label ^ "-accept") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* deadline 999 < 1000: the require fires on the VALUE (a shape-level
     failure would also reject this arm, so the accept arm above is the
     discriminating direction) *)
  assert_reject ~label:(label ^ "-reject") arts
    (spending_ctx ~datum:(Some (datum_at 999)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* the decode survives an alias chain: e:d re-derives RData *)
  let arts_alias =
    artifacts_of ~label:(label ^ "-alias")
      (compile_auto ~path:(label ^ "-alias.karda")
         (locked_source
            ~body:
              "  d:datum`deadline;\n  e:d;\n  require[\"too early\";e>=1000];\n  1b\n"
            ()))
  in
  assert_accept ~label:(label ^ "-alias-accept") arts_alias
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  assert_reject ~label:(label ^ "-alias-reject") arts_alias
    (spending_ctx ~datum:(Some (datum_at 999)) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ())

let test_eval_doubly_aliased_vector_fuses _ =
  (* round-2 (review MINOR): an alias chain to a membership vector fuses
     transitively into the reduction — `b:a; count:+/b` lowers as ONE count
     walk (every chain link materializes nothing, so an unfused link read a
     never-emitted name and crashed unlocated at emission).  The fused walk
     must evaluate as the threshold, not merely check. *)
  let label = "eval-alias-vector" in
  let src =
    locked_source
      ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
      ~combinator:
        "compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
      ~body:
        "  a:(datum`signatories) in tx`signatories;\n  b:a;\n  count:+/b;\n  require[\"not enough signatures\";count>=datum`minNumSignatures];\n  1b\n"
      ()
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  let ms_datum ~min =
    constr 0 [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]); i min ]
  in
  let ctx ~min ~(signers : U.data list) =
    spending_ctx ~datum:(Some (ms_datum ~min)) ~tag_override:None
      ~signatories:signers ~lower_closed:true (Finite 2000) ()
  in
  (* 2 of the datum's three signatories signed, minimum 2: accept *)
  assert_accept ~label:(label ^ "-2-of-3") arts
    (ctx ~min:2 ~signers:[ fb pkh_a; fb pkh_b ]);
  (* 1 of 3: reject *)
  assert_reject ~label:(label ^ "-1-of-3") arts (ctx ~min:2 ~signers:[ fb pkh_a ])

(* ------------------------------------------------------------------ *)
(* (g) NF1 fix round — the bound signatories view stops double-untagging *)
(* ------------------------------------------------------------------ *)

let test_eval_bound_signatories_view_member _ =
  (* round-2 NF1 (controller fix round): a name bound over the
     tx`signatories view carries repr RList — the view's variable already
     holds the UNTAGGED list (signatories_list decodes TxInfo field 8) —
     and emit_as_list's LName branch skips the UnListData for RList names
     (the same repr consult emit_as_int makes for RData, the F1
     precedent).  Before the fix the bound view double-untagged: check
     said ok: while the pretty UPLC carried TWO nested unListData and the
     residual CEK-failed every context. *)
  let label = "eval-bound-view-member" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         (locked_source
            ~body:
              "  s:tx`signatories;\n  require[\"unauthorized\";(datum`beneficiary) in s];\n  1b\n"
            ()))
  in
  (* the beneficiary is one of TWO signers: accept (pre-fix this arm
     CEK-failed on the double untag instead of accepting) *)
  assert_accept ~label:(label ^ "-in") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a; fb pkh_b ] ~lower_closed:true (Finite 2000) ());
  (* a wrong party signed (the beneficiary did not): the require fires on
     the VALUE, not on a shape error *)
  assert_reject ~label:(label ^ "-out") arts
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_b ] ~lower_closed:true (Finite 2000) ());
  (* the RList repr survives an alias chain: e:s re-derives RList through
     the binding's LName arm, so the membership in e still skips the
     second untag *)
  let arts_alias =
    artifacts_of ~label:(label ^ "-alias")
      (compile_auto ~path:(label ^ "-alias.karda")
         (locked_source
            ~body:
              "  s:tx`signatories;\n  e:s;\n  require[\"unauthorized\";(datum`beneficiary) in e];\n  1b\n"
            ()))
  in
  assert_accept ~label:(label ^ "-alias-in") arts_alias
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_a; fb pkh_b ] ~lower_closed:true (Finite 2000) ());
  assert_reject ~label:(label ^ "-alias-out") arts_alias
    (spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
       ~signatories:[ fb pkh_b ] ~lower_closed:true (Finite 2000) ())

let test_eval_bound_view_reduce_sum _ =
  (* the +/ share of NF1: a fused count whose membership's right side is
     the bound view walks the UNTAGGED list once (emit_reduce routes its
     LName operand through emit_as_list, so the same repr consult fixes
     it).  Before the fix the fused walk consumed the double-untagged
     view and CEK-failed every context.  A DIRECT +/ over the bound view
     stays refused located: its check type is a byte list (KARD-E2828). *)
  let label = "eval-bound-view-sum" in
  let src =
    locked_source
      ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
      ~combinator:
        "compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
      ~body:
        "  s:tx`signatories;\n  m:(datum`signatories) in s;\n  count:+/m;\n  require[\"not enough signatures\";count>=datum`minNumSignatures];\n  1b\n"
      ()
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  let ms_datum ~min =
    constr 0 [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]); i min ]
  in
  let ctx ~min ~(signers : U.data list) =
    spending_ctx ~datum:(Some (ms_datum ~min)) ~tag_override:None
      ~signatories:signers ~lower_closed:true (Finite 2000) ()
  in
  (* two of the datum's three signatories signed, minimum 2: accept *)
  assert_accept ~label:(label ^ "-2-of-3") arts
    (ctx ~min:2 ~signers:[ fb pkh_a; fb pkh_b ]);
  (* one of three: reject on the count VALUE *)
  assert_reject ~label:(label ^ "-1-of-3") arts (ctx ~min:2 ~signers:[ fb pkh_a ]);
  (* the direct +/ over the bound view is a check-level byte-list
     refusal, located (KARD-E2828) — it never reaches emission *)
  assert_refusal_at ~label:(label ^ "-direct") ~code:"KARD-E2828" ~line:5
    (locked_source
       ~imports:"imports:`PlutusV3`VestingDatumV1;"
       ~body:"  s:tx`signatories;\n  count:+/s;\n  1b\n"
       ())

let test_eval_bound_view_needle_sum _ =
  (* round-2 ITEM11 (controller ruling; the needle-site sibling of NF1):
     the fused count whose membership NEEDLE is the bound view —
     m:s in (datum`signatories) — walks the untagged list exactly once.
     The LInVec arm now normalizes the needle through emit_as_list (the
     same repr consult the list side already made, NF1's proven helper),
     and vector_membership_fold's unconditional needle UnListData is
     gone: before the fix the pretty UPLC carried THREE unListData (the
     third re-untagged s's variable, which signatories_list had already
     decoded) and the residual CEK-failed every context while check
     reported ok.  A DIRECT require of the vector shape stays refused
     located (KARD-E2822) — only the fused-reduction path reaches
     emission. *)
  let label = "eval-bound-view-needle-sum" in
  let src =
    locked_source
      ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
      ~combinator:
        "compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
      ~body:
        "  s:tx`signatories;\n  m:s in (datum`signatories);\n  count:+/m;\n  require[\"not enough signatures\";count>=datum`minNumSignatures];\n  1b\n"
      ()
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  let ms_datum ~min =
    constr 0 [ dlist (List.map fb [ pkh_a; pkh_b; pkh_c ]); i min ]
  in
  let ctx ~min ~(signers : U.data list) =
    spending_ctx ~datum:(Some (ms_datum ~min)) ~tag_override:None
      ~signatories:signers ~lower_closed:true (Finite 2000) ()
  in
  (* the needle is present — two of the datum's three signatories signed,
     minimum 2: accept (assert_accept demands Eval.is_unit_success, so a
     CEK shape error cannot masquerade as the accept arm) *)
  assert_accept ~label:(label ^ "-in") arts
    (ctx ~min:2 ~signers:[ fb pkh_a; fb pkh_b ]);
  (* the needle is absent — only one of the datum's three signatories
     signed: reject on the count VALUE (the require's error term), not on
     a shape error *)
  assert_reject ~label:(label ^ "-out") arts (ctx ~min:2 ~signers:[ fb pkh_a ]);
  (* the direct require of the list-left membership vector is a
     check-level scalar-Boolean refusal, located (KARD-E2822) — it never
     reaches emission; the fused-reduction path is the only affected one *)
  assert_refusal_at ~label:(label ^ "-direct") ~code:"KARD-E2822" ~line:5
    (locked_source
       ~imports:"imports:`PlutusV3`MultiSigDatumV1;"
       ~combinator:
         "compiledValidator:PlutusV3.spendingValidator[\n  MultiSigDatumV1.MultiSigDatum;\n  claimLogic\n ];"
       ~body:
         "  s:tx`signatories;\n  require[\"unauthorized\";s in (datum`signatories)];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (e) Pre-lock regression — FC00–FC07 canonical examples              *)
(* ------------------------------------------------------------------ *)

let fc_examples =
  [ "examples/family/contracts/FC00-always-accept/karda/port.karda";
    "examples/family/contracts/FC01-vesting/karda/claim.karda";
    "examples/family/contracts/FC01-vesting/karda/port.karda";
    "examples/family/contracts/FC01-vesting/karda/refund.karda";
    "examples/family/contracts/FC02-hello-owner/karda/port.karda";
    "examples/family/contracts/FC03-multisig-threshold/karda/port.karda";
    "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda";
    "examples/family/contracts/FC05-vault-claim-cancel/karda/cancel.karda";
    "examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda";
    "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda";
    "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda";
    "examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda";
    "examples/family/contracts/FC07-gift-simple/karda/port.karda" ]

(* ------------------------------------------------------------------ *)
(* (g) Source-map validity (DEBT-RC-SOURCE-MAPS-LOCKED)                  *)
(* ------------------------------------------------------------------ *)

(* Every mapped original position must exist in the compiled source. The
   locked route inlines library guards whose spans come from the library
   text; the emitter attributes those to the user's combinator span, so the
   map below must name only real fixture lines. The check runs the public
   route at default and -O1 and decodes the emitted v3 mappings itself
   (relative Base64-VLQ segments: generated-column, source, original line,
   original column, optional name). *)

let sourcemap_b64_value c =
  match c with
  | 'A' .. 'Z' -> Char.code c - Char.code 'A'
  | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
  | '0' .. '9' -> Char.code c - Char.code '0' + 52
  | '+' -> 62
  | '/' -> 63
  | _ -> failwith ("locked-sourcemap: bad base64 char " ^ Char.escaped c)

let sourcemap_decode_segment seg =
  let values = ref [] in
  let v = ref 0 in
  let shift = ref 0 in
  String.iter
    (fun c ->
      let d = sourcemap_b64_value c in
      let cont = d land 32 <> 0 in
      v := !v lor ((d land 31) lsl !shift);
      if cont then shift := !shift + 5
      else (
        let neg = !v land 1 = 1 in
        let x = !v lsr 1 in
        values := (if neg then -x else x) :: !values;
        v := 0;
        shift := 0))
    seg;
  List.rev !values

(* (source index, 0-based original line, 0-based original column) per
   segment that carries an original position. *)
let sourcemap_positions mappings =
  let src = ref 0 in
  let line = ref 0 in
  let col = ref 0 in
  let acc = ref [] in
  List.iter
    (fun group ->
      if not (String.equal group "") then
        List.iter
          (fun seg ->
            match sourcemap_decode_segment seg with
            | _gen :: s :: l :: c :: _ ->
                src := !src + s;
                line := !line + l;
                col := !col + c;
                acc := (!src, !line, !col) :: !acc
            | _ -> ())
          (String.split_on_char ',' group))
    (String.split_on_char ';' mappings);
  List.rev !acc

(* Minimal reader for the machine-written v3 map: the string value of a
   top-level "key", and the string list of a top-level ["key"]. *)
let sourcemap_skip_ws json i =
  let n = String.length json in
  let rec go i =
    if i < n then
      match json.[i] with
      | ' ' | '\t' | '\n' | '\r' -> go (i + 1)
      | _ -> i
    else i
  in
  go i

let sourcemap_read_string json i =
  let n = String.length json in
  let buf = Buffer.create 16 in
  let rec go i =
    if i >= n then failwith "locked-sourcemap: unterminated string";
    match json.[i] with
    | '"' -> (Buffer.contents buf, i + 1)
    | '\\' ->
        if i + 1 >= n then failwith "locked-sourcemap: bad escape";
        (match json.[i + 1] with
        | '"' -> Buffer.add_char buf '"'
        | '\\' -> Buffer.add_char buf '\\'
        | '/' -> Buffer.add_char buf '/'
        | 'n' -> Buffer.add_char buf '\n'
        | 'r' -> Buffer.add_char buf '\r'
        | 't' -> Buffer.add_char buf '\t'
        | 'u' ->
            failwith "locked-sourcemap: unicode escapes unsupported"
        | c -> failwith ("locked-sourcemap: bad escape \\" ^ Char.escaped c));
        go (i + 2)
    | c ->
        Buffer.add_char buf c;
        go (i + 1)
  in
  go i

let sourcemap_field json key =
  let needle = "\"" ^ key ^ "\"" in
  let n = String.length json in
  let m = String.length needle in
  let rec find i =
    if i + m > n then failwith ("locked-sourcemap: missing field " ^ key);
    if String.sub json i m = needle then
      let j = sourcemap_skip_ws json (i + m) in
      if j < n && json.[j] = ':' then sourcemap_skip_ws json (j + 1) else find (i + 1)
    else find (i + 1)
  in
  find 0

let sourcemap_string_field json key =
  let i = sourcemap_field json key in
  if i >= String.length json || json.[i] <> '"' then
    failwith ("locked-sourcemap: field " ^ key ^ " is not a string");
  fst (sourcemap_read_string json (i + 1))

let sourcemap_string_list_field json key =
  let i = sourcemap_field json key in
  let n = String.length json in
  if i >= n || json.[i] <> '[' then
    failwith ("locked-sourcemap: field " ^ key ^ " is not a list");
  let rec go i acc =
    let i = sourcemap_skip_ws json i in
    if i < n && json.[i] = ']' then (List.rev acc, i + 1)
    else if i < n && json.[i] = '"' then
      let (s, j) = sourcemap_read_string json (i + 1) in
      let j = sourcemap_skip_ws json j in
      let j =
        if j < n && json.[j] = ',' then sourcemap_skip_ws json (j + 1) else j
      in
      go j (s :: acc)
    else failwith ("locked-sourcemap: bad list in field " ^ key)
  in
  fst (go (i + 1) [])

let assert_sourcemap_positions_exist ~label ~rel ~src map_json =
  let sources = sourcemap_string_list_field map_json "sources" in
  assert_equal ~msg:(label ^ ": map sources")
    ~printer:(String.concat ";") [ rel ] sources;
  let positions =
    sourcemap_positions (sourcemap_string_field map_json "mappings")
  in
  assert_bool (label ^ ": source map carries no mappings") (positions <> []);
  let lines = Array.of_list (String.split_on_char '\n' src) in
  List.iter
    (fun (s, line, col) ->
      let where =
        Printf.sprintf "source %d line %d col %d" s (line + 1) (col + 1)
      in
      assert_bool (label ^ ": mapped to another source: " ^ where) (s = 0);
      assert_bool (label ^ ": mapped line outside the source: " ^ where)
        (line >= 0 && line < Array.length lines);
      let len = String.length lines.(line) in
      assert_bool
        (label ^ ": mapped column outside the source line: " ^ where)
        (col >= 0 && col <= len))
    positions

let test_locked_sourcemap_positions _ =
  let rel = "test/family/locked_fc01/family_vesting_claim.karda" in
  let channel = open_in_bin locked_fixture_path in
  let src =
    Fun.protect
      ~finally:(fun () -> close_in_noerr channel)
      (fun () -> really_input_string channel (in_channel_length channel))
  in
  let check ~label = function
    | Error message ->
        assert_failure (label ^ ": compile refused: " ^ message)
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.Compile.artifacts with
        | None ->
            assert_failure
              (label ^ ": no artifacts: "
              ^ String.concat "; "
                  (List.map Diagnostic.to_string outcome.diagnostics))
        | Some arts -> (
            match (arts : Backend_artifacts.t).source_map_v3 with
            | None -> assert_failure (label ^ ": no source map emitted")
            | Some map_json ->
                assert_sourcemap_positions_exist ~label ~rel ~src map_json))
  in
  check ~label:"sourcemap-default" (compile_auto ~path:rel src);
  check ~label:"sourcemap-O1"
    (try
       Ok
         (Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:rel src)
     with Invalid_argument message -> Error message)

let test_fc00_fc07_regression _ =
  List.iter
    (fun rel ->
      let path = Filename.concat karda_project_root rel in
      if Sys.file_exists path then begin
        let ic = open_in_bin path in
        let src =
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () -> really_input_string ic (in_channel_length ic))
        in
        match compile_auto ~path:rel src with
        | Error message ->
            assert_failure
              (Printf.sprintf "regression %s: refused: %s" rel message)
        | Ok outcome ->
            assert_bool
              (Printf.sprintf "regression %s: artifacts present" rel)
              (Option.is_some outcome.Compile.artifacts)
      end
      else
        assert_failure (Printf.sprintf "regression %s: file missing" rel))
    fc_examples

(* ------------------------------------------------------------------ *)

(* Extension E (lane 90 r2): purpose narrowing + datum casts. [Spending $
   CELL] keeps only the Spending purpose (its tag and txOutRef/datum
   shape); [M.T $ VIEW] runs the module's (tag, arity) schema as
   combinator decode steps over the view, so a wrong tag, a wrong arity,
   or a malformed shape rejects fail-closed — the older $ route's
   verdicts on the locked route. *)
let htlc_claim_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3`HashlockDatumV1;";
      "p:{[ctx]";
      "  Claim: Constr 0 [preimage: ByteString];";
      "  s: Spending $ ctx`scriptInfo;";
      "  d: HashlockDatumV1.HashlockDatum $ s`datum;";
      "  on[ctx`redeemer;";
      "     Claim: [digest_ok: sha256[preimage] = d`hashlock;";
      "             signed: d`buyer in ctx`tx`signatories;";
      "             ok: digest_ok & signed;";
      "             require[\"hashlock claim unauthorized\"; ok];];";
      "     other: reject \"unknown htlc action\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let vault_claim_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3`VaultDatumV1;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  d: VaultDatumV1.VaultDatum $ s`datum;";
      "  signed: d`beneficiary in ctx`tx`signatories;";
      "  unlocked: ctx`tx[`validity;`from] >= d`deadline;";
      "  paid: tx[`outputs;`paid_to(d`beneficiary)];";
      "  paid_ok: paid >= d`minimum;";
      "  ok: signed & unlocked & paid_ok;";
      "  require[\"vault claim unauthorized\"; ok];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_form_spending_narrow_cast _ =
  assert_check_positive_aux "form-narrow-cast" htlc_claim_source

let test_form_vault_cast _ =
  assert_check_positive_aux "form-vault-cast" vault_claim_source

let narrow_cast_diag_source ~cast =
  String.concat "\n"
    [ "imports:`PlutusV3`HashlockDatumV1;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  d: " ^ cast ^ " $ s`datum;";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_unknown_datum_module _ =
  assert_refusal_at ~label:"diag-unknown-datum-module" ~code:"KARD-E2810"
    ~line:4
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: Spending $ ctx`scriptInfo;";
         "  d: Nope.Nope $ s`datum;";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_unknown_datum_type _ =
  assert_refusal_at ~label:"diag-unknown-datum-type" ~code:"KARD-E2830"
    ~line:4
    (narrow_cast_diag_source ~cast:"HashlockDatumV1.Nope")

let test_diag_narrow_non_view _ =
  assert_refusal_at ~label:"diag-narrow-non-view" ~code:"KARD-E2903" ~line:3
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: Spending $ 1b;";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

(** The HashlockDatumV1 record (HashlockDatumV1.HashlockDatum: Constr 0
    [seller: PubKeyHash; buyer: PubKeyHash; hashlock: ByteString;
    deadline: POSIXTime]; lane 90 r5 B5: renamed from HtlcDatumV1 so
    HtlcDatumV1 stays the CU-021 Foundation layout). *)
let htlc_datum ~seller ~buyer ~hashlock ~deadline =
  constr 0 [ fb seller; fb buyer; U.B hashlock; i deadline ]

(** The VaultDatumV1 record (VaultDatumV1.VaultDatum: Constr 0
    [beneficiary: PubKeyHash; custodian: PubKeyHash; deadline: POSIXTime;
    minimum: Integer]). *)
let vault_datum ~beneficiary ~custodian ~deadline ~minimum =
  constr 0 [ fb beneficiary; fb custodian; i deadline; i minimum ]

let compile_o1 ~label src =
  artifacts_of ~label:(label ^ "-O1")
    (try
       Ok
         (Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:(label ^ "-O1.karda") src)
     with Invalid_argument message -> Error message)

let test_eval_htlc_claim_verdicts _ =
  (* Extension E: the full claim shape — Spending narrow, HtlcDatum cast,
     Claim dispatch — over real V3 contexts. Accept only when the buyer
     signed AND the preimage digests to the datum hashlock; every
     malformed shape (Minting purpose, wrong datum tag/arity, unknown
     action, wrong-arity redeemer, wrong buyer) rejects. The frozen FC06
     claim cells run probe-side under pluc (see the lane report); the
     "secret" literal here keeps the committed cells self-contained. *)
  let label = "eval-htlc-claim" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") htlc_claim_source)
  in
  let arts_o1 = compile_o1 ~label htlc_claim_source in
  let lock = Cabol_common.Sha256.sha256_bytes (Bytes.of_string "secret") in
  let good_datum =
    htlc_datum ~seller:pkh_c ~buyer:pkh_a ~hashlock:lock ~deadline:2000
  in
  let ctx ?(tag_override = None) ~datum ~redeemer ~signatories () =
    spending_ctx ~datum:(Some datum) ~tag_override ~signatories
      ~lower_closed:true (Finite 2000) ~redeemer ()
  in
  let claim = constr 0 [ b "secret" ] in
  assert_accept ~label:(label ^ "-accept") arts
    (ctx ~datum:good_datum ~redeemer:claim ~signatories:[ fb pkh_a ] ());
  assert_accept ~label:(label ^ "-accept-O1") arts_o1
    (ctx ~datum:good_datum ~redeemer:claim ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-wrong-preimage") arts
    (ctx ~datum:good_datum
       ~redeemer:(constr 0 [ b "wrong" ])
       ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-unknown-action") arts
    (ctx ~datum:good_datum ~redeemer:(constr 5 []) ~signatories:[ fb pkh_a ]
       ());
  assert_reject ~label:(label ^ "-claim-wrong-arity") arts
    (ctx ~datum:good_datum
       ~redeemer:(constr 0 [ b "secret"; b "extra" ])
       ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-wrong-buyer") arts
    (ctx
       ~datum:(htlc_datum ~seller:pkh_c ~buyer:pkh_b ~hashlock:lock ~deadline:2000)
       ~redeemer:claim ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-minting-purpose") arts
    (ctx ~datum:good_datum ~tag_override:(Some 0) ~redeemer:claim
       ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-datum-wrong-tag") arts
    (ctx
       ~datum:(constr 1 [ fb pkh_c; fb pkh_a; U.B lock; i 2000 ])
       ~redeemer:claim ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:(label ^ "-datum-wrong-arity") arts
    (ctx ~datum:(constr 0 [ fb pkh_a ]) ~redeemer:claim
       ~signatories:[ fb pkh_a ] ())

let test_eval_vault_claim_verdicts _ =
  (* Extension E: the FC05-claim shape — Spending narrow, VaultDatum cast,
     beneficiary/custodian/deadline/minimum gates — over real V3
     contexts. The teaching txinfo pays pkh_b 5 lovelace, so a minimum of
     5 accepts and 6 rejects. The frozen FC05 claim cells run probe-side
     under pluc (see the lane report). *)
  let label = "eval-vault-claim" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") vault_claim_source)
  in
  let arts_o1 = compile_o1 ~label vault_claim_source in
  let good_datum =
    vault_datum ~beneficiary:pkh_b ~custodian:pkh_c ~deadline:2000 ~minimum:5
  in
  let ctx ~datum ~signatories ~lower () =
    spending_ctx ~datum:(Some datum) ~tag_override:None ~signatories
      ~lower_closed:true lower ()
  in
  let ctx_outputs ~datum ~signatories ~lower ~outputs () =
    spending_ctx ~datum:(Some datum) ~tag_override:None ~signatories
      ~outputs:(Some outputs) ~lower_closed:true lower ()
  in
  (* Every output counts (user decision 2026-11-14): two byte-identical
     outputs paying pkh_b 5 each sum to 10. Under the old Set dedup the
     sum read 5 and the minimum-10 row rejected. *)
  let twin_fives = [ txout pkh_b (value_map 5); txout pkh_b (value_map 5) ] in
  let datum_min10 =
    vault_datum ~beneficiary:pkh_b ~custodian:pkh_c ~deadline:2000 ~minimum:10
  in
  let datum_min11 =
    vault_datum ~beneficiary:pkh_b ~custodian:pkh_c ~deadline:2000 ~minimum:11
  in
  assert_accept ~label:(label ^ "-accept") arts
    (ctx ~datum:good_datum ~signatories:[ fb pkh_b ] ~lower:(Finite 2000) ());
  assert_accept ~label:(label ^ "-accept-O1") arts_o1
    (ctx ~datum:good_datum ~signatories:[ fb pkh_b ] ~lower:(Finite 2000) ());
  assert_reject ~label:(label ^ "-wrong-signer") arts
    (ctx ~datum:good_datum ~signatories:[ fb pkh_a ] ~lower:(Finite 2000) ());
  assert_reject ~label:(label ^ "-early") arts
    (ctx ~datum:good_datum ~signatories:[ fb pkh_b ] ~lower:(Finite 1000) ());
  assert_reject ~label:(label ^ "-underpayment") arts
    (ctx
       ~datum:
         (vault_datum ~beneficiary:pkh_b ~custodian:pkh_c ~deadline:2000
            ~minimum:6)
       ~signatories:[ fb pkh_b ] ~lower:(Finite 2000) ());
  assert_accept ~label:(label ^ "-twin-outputs-sum") arts
    (ctx_outputs ~datum:datum_min10 ~signatories:[ fb pkh_b ]
       ~lower:(Finite 2000) ~outputs:twin_fives ());
  assert_accept ~label:(label ^ "-twin-outputs-sum-O1") arts_o1
    (ctx_outputs ~datum:datum_min10 ~signatories:[ fb pkh_b ]
       ~lower:(Finite 2000) ~outputs:twin_fives ());
  assert_reject ~label:(label ^ "-twin-outputs-short") arts
    (ctx_outputs ~datum:datum_min11 ~signatories:[ fb pkh_b ]
       ~lower:(Finite 2000) ~outputs:twin_fives ())

(* Extension F (lane 90 r2): inputs/mint traversal. [Minting $ CELL]
   narrows to the Minting purpose (tag + currencySymbol); the
   TxInfo.inputs.txid/index and TxInfo.mint.policy/quantity views walk
   per-row lists in ledger walk order; `=` compares a row list against a
   scalar element-wise (a quoted 64-hex txid decodes like the older
   route); `&` fuses two element-wise equalities; LIST where MASK selects
   per-row quantities for the older masked-quantity leg. *)
let mint_once_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  by_txid: ctx`tx[`inputs;`txid] = \"" ^ String.make 64 '1' ^ "\";";
      "  by_index: ctx`tx[`inputs;`index] = 0;";
      "  authority_matches: by_txid & by_index;";
      "  authority_once: (+/ int[authority_matches]) = 1;";
      "  under_current: ctx`tx[`mint;`policy] = m`currencySymbol;";
      "  current_asset_count: (+/ int[under_current]) = 1;";
      "  selected_qty: ctx`tx[`mint;`quantity] where under_current;";
      "  current_quantity: +/ selected_qty;";
      "  mint_exactly_one: current_asset_count & (current_quantity = 1);";
      "  ok: authority_once & mint_exactly_one;";
      "  require[\"one-shot mint\"; ok];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_form_mint_once _ =
  assert_check_positive_aux "form-mint-once" mint_once_source

let mint_diag_source line3 =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  " ^ line3;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_unknown_input_view _ =
  assert_refusal_at ~label:"diag-unknown-input-view" ~code:"KARD-E2827"
    ~line:3
    (mint_diag_source "n: ctx`tx[`inputs;`nope];")

let test_diag_row_width_mismatch _ =
  assert_refusal_at ~label:"diag-row-width-mismatch" ~code:"KARD-E2823"
    ~line:3
    (mint_diag_source "n: ctx`tx[`inputs;`txid] = 5;")

let test_diag_row_ordering _ =
  assert_refusal_at ~label:"diag-row-ordering" ~code:"KARD-E2823" ~line:3
    (mint_diag_source "n: ctx`tx[`inputs;`txid] > \"ab\";")

let test_diag_mixed_and _ =
  assert_refusal_at ~label:"diag-mixed-and" ~code:"KARD-E2823" ~line:4
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: [0x"
         ^ String.make 56 'a'
         ^ "] in ctx`tx`signatories;";
         "  m: s & (ctx`tx[`inputs;`index] = 0);";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_where_scalar_mask _ =
  assert_refusal_at ~label:"diag-where-scalar-mask" ~code:"KARD-E2823"
    ~line:3
    (mint_diag_source "q: ctx`tx[`mint;`quantity] where 1;")

(* Extension F lockstep (lane 90 r9 F1): element-wise & pairs rows of one
   ledger list and LIST where MASK masks one list. Operands from
   different lists (inputs vs mint) have no defined pairing and refuse
   located (KRD-08) instead of pairing silently. *)
let cross_domain_and_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  a: ctx`tx[`inputs;`index] = 0;";
      "  b: ctx`tx[`mint;`quantity] = 1;";
      "  n: +/ (a & b);";
      "  require[\"cross\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_cross_domain_and _ =
  assert_refusal_at ~label:"diag-cross-domain-and" ~code:"KARD-E2823"
    ~line:6 cross_domain_and_source

let cross_domain_where_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  mask: ctx`tx[`inputs;`index] = 0;";
      "  q: +/ (ctx`tx[`mint;`quantity] where mask);";
      "  require[\"w\"; q = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_cross_domain_where _ =
  assert_refusal_at ~label:"diag-cross-domain-where" ~code:"KARD-E2823"
    ~line:5 cross_domain_where_source

(* Extension F lockstep (lane 90 r9 F1): a filtered where result is
   shorter than the walk, so masking it again has no defined alignment
   (front-pairing accepts where back-pairing rejects). Only full walks
   mask; conjoin the masks and filter once. *)
let nested_where_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  inner: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`quantity] <> 7);";
      "  q: +/ (inner where (ctx`tx[`mint;`quantity] = 5));";
      "  require[\"w1\"; q = 5];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_nested_where _ =
  assert_refusal_at ~label:"diag-nested-where" ~code:"KARD-E2823"
    ~line:5 nested_where_source

(* Extension F lockstep (lane 90 r9 F1): a filtered where result is
   shorter than the walk, so pairing it against another vector with
   element-wise & has no defined row alignment either (front-pairing
   accepts where back-pairing rejects). The leg over the named
   filtered list refuses located; conjoin the legs over the full
   walk and filter once. *)
let filtered_and_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`quantity] <> 7);";
      "  mask: ctx`tx[`mint;`quantity] = 5;";
      "  n: +/ ((sel = 5) & mask);";
      "  require[\"w\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_filtered_and _ =
  assert_refusal_at ~label:"diag-filtered-and" ~code:"KARD-E2823"
    ~line:6 filtered_and_source

(* Fusing boundary (lane 90 r9 ITEM 3, FC04 P2b): a filtered where
   result does not cross a combinator boundary — it is shorter than
   the walk, so a callee parameter cannot pair its rows (and the
   emitter materializes no binding for a where value, so the inlined
   parameter would read an unbound name). Reduce it where it is built
   and pass the scalar (KRD-08). *)
let where_lambda_arg_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "total:{[xs]";
      "  +/ xs;";
      "};";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`quantity] <> 7);";
      "  q: total[sel];";
      "  require[\"w\"; q = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_where_lambda_arg _ =
  assert_refusal_at ~label:"diag-where-lambda-arg" ~code:"KARD-E2905"
    ~line:8 where_lambda_arg_source

let test_diag_bad_txid_literal _ =
  assert_refusal_at ~label:"diag-bad-txid-literal" ~code:"KARD-E2823"
    ~line:3
    (mint_diag_source
       ("n: ctx`tx[`inputs;`txid] = \"" ^ String.make 64 'z' ^ "\";"))

let test_diag_near_txid_literal _ =
  assert_refusal_at ~label:"diag-near-txid-literal" ~code:"KARD-E2823"
    ~line:3
    (mint_diag_source
       ("n: ctx`tx[`inputs;`txid] = \"" ^ String.make 63 '1' ^ "\";"))

(* ADDENDUM 10 (user decision 2026-11-23): the input-txid slot is a strict
   key slot. Only a 64-hex literal (32 bytes) or a declared constant /
   script parameter of txid type is accepted; any other quoted literal
   refuses located KARD-E2823 with "got N characters" (64 non-hex keeps
   the "does not decode" wording). *)
let assert_txid_refusal_at ~label ~line ~expect src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code KARD-E2823 in: " ^ message)
        (contains_sub ~sub:"KARD-E2823" message);
      assert_bool
        (label ^ ": expected located span at line " ^ string_of_int line
         ^ " in: " ^ message)
        (contains_sub ~sub:(Printf.sprintf "line %d," line) message);
      assert_bool
        (label ^ ": expected " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

let txid_eq_source lit =
  mint_diag_source ("n: ctx`tx[`inputs;`txid] = \"" ^ lit ^ "\";")

let txid_eq_source_left lit =
  mint_diag_source ("n: \"" ^ lit ^ "\" = ctx`tx[`inputs;`txid];")

let test_diag_txid_width_table _ =
  let cases =
    [ ("empty", "", "got 0 characters");
      ("len-1", "1", "got 1 characters");
      ("abc123", "abc123", "got 6 characters");
      ("len-31", String.make 31 '1', "got 31 characters");
      ("len-32", String.make 32 '1', "got 32 characters");
      ("len-62", String.make 62 '1', "got 62 characters");
      ("len-63", String.make 63 '1', "got 63 characters");
      ("len-65", String.make 65 '1', "got 65 characters");
      ("len-66", String.make 66 '1', "got 66 characters");
      ("len-128", String.make 128 '1', "got 128 characters");
      ("nonhex-64", String.make 64 'z', "got a 64-character string that does not decode") ]
  in
  List.iter
    (fun (name, lit, expect) ->
      assert_txid_refusal_at ~label:("diag-txid-width-" ^ name) ~line:3
        ~expect
        (txid_eq_source lit);
      assert_txid_refusal_at ~label:("diag-txid-width-left-" ^ name) ~line:3
        ~expect
        (txid_eq_source_left lit))
    cases

let test_diag_txid_const_and_param _ =
  (* A short quoted literal through a declared constant is still a quoted
     literal and refuses with its width. *)
  let const_short =
    String.concat "\n"
      [ "imports:`PlutusV3;";
        "p:{[ctx]";
        "  authority_id: \"abc123\";";
        "  n: ctx`tx[`inputs;`txid] = authority_id;";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  assert_txid_refusal_at ~label:"diag-txid-const-short" ~line:4
    ~expect:"got 6 characters" const_short;
  (* A script parameter carrying a short quoted literal refuses at the use
     site with the same width diagnostic. *)
  let param_short =
    String.concat "\n"
      [ "imports:`PlutusV3;";
        "chk:{[c;t]";
        "  n: c`tx[`inputs;`txid] = t;";
        "  1b";
        " };";
        "p:{[ctx]";
        "  r: chk[ctx; \"abc123\"];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  assert_txid_refusal_at ~label:"diag-txid-param-short" ~line:3
    ~expect:"got 6 characters" param_short

(* ADDENDUM 10, lane 90 r23 (B1/B2): one provenance mechanism closes every
   route by which a quoted literal reaches the input-txid slot: the
   membership needle, a bound list, a helper argument, and nested helpers.
   The span is the comparison/membership operator (inside the helper for
   helper routes), as in the r22 direct route. *)
let txid_in_source lit =
  mint_diag_source ("n: ctx`tx[`inputs;`txid] in [\"" ^ lit ^ "\"];")

let txid_in_bound_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  ks: [\"" ^ lit ^ "\"; \"def\"];";
      "  n: ctx`tx[`inputs;`txid] in ks;";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_in_helper_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "chk:{[c;t]";
      "  c`tx[`inputs;`txid] in [t]";
      " };";
      "p:{[ctx]";
      "  r: chk[ctx; \"" ^ lit ^ "\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_bound_helper_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "inner:{[l;t]";
      "  l = t";
      " };";
      "p:{[ctx]";
      "  ins: ctx`tx[`inputs;`txid];";
      "  n: inner[ins; \"" ^ lit ^ "\"];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_nested_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "inner:{[c;t]";
      "  c`tx[`inputs;`txid] = t";
      " };";
      "outer:{[c;t]";
      "  inner[c; t]";
      " };";
      "p:{[ctx]";
      "  n: outer[ctx; \"" ^ lit ^ "\"];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_nested_list_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "inner:{[l;t]";
      "  l = t";
      " };";
      "outer:{[c;t]";
      "  inner[c`tx[`inputs;`txid]; t]";
      " };";
      "p:{[ctx]";
      "  n: outer[ctx; \"" ^ lit ^ "\"];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_width_cases =
  [ ("empty", "", "got 0 characters");
    ("len-1", "1", "got 1 characters");
    ("abc123", "abc123", "got 6 characters");
    ("len-31", String.make 31 '1', "got 31 characters");
    ("len-32", String.make 32 '1', "got 32 characters");
    ("len-62", String.make 62 '1', "got 62 characters");
    ("len-63", String.make 63 '1', "got 63 characters");
    ("len-65", String.make 65 '1', "got 65 characters");
    ("len-66", String.make 66 '1', "got 66 characters");
    ("len-128", String.make 128 '1', "got 128 characters");
    ("nonhex-64", String.make 64 'z', "got a 64-character string that does not decode") ]

let assert_txid_o1_refusal ~label ~line ~expect src =
  match
    (try
       Ok
         (Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:(label ^ "-O1.karda") src)
     with Invalid_argument message -> Error message)
  with
  | Ok _ -> assert_failure (label ^ ": expected -O1 refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code KARD-E2823 in: " ^ message)
        (contains_sub ~sub:"KARD-E2823" message);
      assert_bool
        (label ^ ": expected located span at line " ^ string_of_int line
         ^ " in: " ^ message)
        (contains_sub ~sub:(Printf.sprintf "line %d," line) message);
      assert_bool
        (label ^ ": expected " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message)

let test_diag_txid_in_width_table _ =
  List.iter
    (fun (name, lit, expect) ->
      assert_txid_refusal_at ~label:("diag-txid-in-width-" ^ name) ~line:3
        ~expect (txid_in_source lit);
      assert_txid_refusal_at ~label:("diag-txid-in-helper-width-" ^ name)
        ~line:3 ~expect (txid_in_helper_source lit))
    txid_width_cases;
  (* -O1 refuses the same way on the membership routes. *)
  assert_txid_o1_refusal ~label:"diag-txid-in-width-o1-abc123" ~line:3
    ~expect:"got 6 characters" (txid_in_source "abc123");
  assert_txid_o1_refusal ~label:"diag-txid-in-helper-width-o1-abc123" ~line:3
    ~expect:"got 6 characters" (txid_in_helper_source "abc123")

let test_diag_txid_in_bound_list _ =
  List.iter
    (fun (name, lit, expect) ->
      assert_txid_refusal_at ~label:("diag-txid-in-bound-" ^ name) ~line:4
        ~expect (txid_in_bound_source lit))
    [ ("empty", "", "got 0 characters");
      ("abc123", "abc123", "got 6 characters");
      ( "nonhex-64", String.make 64 'z',
        "got a 64-character string that does not decode" ) ]

let test_diag_txid_helper_routes _ =
  (* Bound txid list into a one-level helper (=). *)
  assert_txid_refusal_at ~label:"diag-txid-bound-helper" ~line:3
    ~expect:"got 6 characters" (txid_bound_helper_source "abc123");
  (* Two-level helper: the literal travels two call arguments. *)
  assert_txid_refusal_at ~label:"diag-txid-nested" ~line:3
    ~expect:"got 6 characters" (txid_nested_source "abc123");
  (* Two-level helper carrying the txid view itself. *)
  assert_txid_refusal_at ~label:"diag-txid-nested-list" ~line:3
    ~expect:"got 6 characters" (txid_nested_list_source "abc123");
  (* Width corners on the nested routes. *)
  assert_txid_refusal_at ~label:"diag-txid-nested-empty" ~line:3
    ~expect:"got 0 characters" (txid_nested_source "");
  assert_txid_refusal_at ~label:"diag-txid-nested-64non" ~line:3
    ~expect:"got a 64-character string that does not decode"
    (txid_nested_source (String.make 64 'z'));
  assert_txid_refusal_at ~label:"diag-txid-bound-helper-64non" ~line:3
    ~expect:"got a 64-character string that does not decode"
    (txid_bound_helper_source (String.make 64 'z'));
  (* -O1 refuses the same way on the nested routes. *)
  assert_txid_o1_refusal ~label:"diag-txid-nested-o1-abc123" ~line:3
    ~expect:"got 6 characters" (txid_nested_source "abc123")

(* ADDENDUM 12 (8), lane 90 r24: the txid slot as an allow-list by
   origin. Every txid comparison or membership — the spent inputs'
   txids AND the script's own TxOutRef txid — accepts only a 64-hex
   literal, a txid-typed constant/parameter, or a ledger read. Any
   other compile-time-known byte value refuses located KARD-E2823. *)
let txid_key28 = String.make 56 'a'

let txid_key_eq_source =
  mint_diag_source ("n: ctx`tx[`inputs;`txid] = 0x" ^ txid_key28 ^ ";")

let txid_key_in_source =
  mint_diag_source
    ("n: ctx`tx[`inputs;`txid] in [0x" ^ txid_key28 ^ "; 0x" ^ txid_key28
   ^ "];")

let txid_key_bound_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  k: 0x" ^ txid_key28 ^ ";";
      "  n: ctx`tx[`inputs;`txid] = k;";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_key_arm_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  on[ctx`redeemer;";
      "     Go: [n: ctx`tx[`inputs;`txid] = 0x" ^ txid_key28
      ^ "; require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_key_own_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: field[sp`txOutRef; 0] = 0x" ^ txid_key28 ^ ";";
      "  require[\"t\"; n];";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_key_slot _ =
  let expect =
    "a payment-key literal (0x followed by 56 hex characters, 28 bytes) \
     is not a transaction id"
  in
  (* A 28-byte key against the input-txid slot: direct, membership,
     bound, dispatch-arm, and own-TxOutRef routes. *)
  assert_txid_refusal_at ~label:"diag-txid-key-eq" ~line:3 ~expect
    txid_key_eq_source;
  assert_txid_refusal_at ~label:"diag-txid-key-in" ~line:3 ~expect
    txid_key_in_source;
  assert_txid_refusal_at ~label:"diag-txid-key-bound" ~line:4 ~expect
    txid_key_bound_source;
  assert_txid_refusal_at ~label:"diag-txid-key-arm" ~line:5 ~expect
    txid_key_arm_source;
  assert_txid_refusal_at ~label:"diag-txid-key-own" ~line:4 ~expect
    txid_key_own_source;
  (* -O1 refuses the same way on the direct route. *)
  assert_txid_o1_refusal ~label:"diag-txid-key-eq-o1" ~line:3 ~expect
    txid_key_eq_source

let txid_concat_source =
  mint_diag_source
    "n: ctx`tx[`inputs;`txid] = bytes[`concat(\"abc\";\"123\")];"

let txid_slice_source =
  mint_diag_source
    ("n: ctx`tx[`inputs;`txid] = bytes[`slice(\"" ^ String.make 64 '1'
   ^ "\";0;3)];")

let txid_sha_source =
  mint_diag_source "n: ctx`tx[`inputs;`txid] = sha256[\"abc\"];"

let txid_unknown_concat_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  o: field[sp`txOutRef; 0];";
      "  c: bytes[`concat(o;\"ab\")];";
      "  n: ctx`tx[`inputs;`txid] = c;";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** Lane 90 r27 (review r25 B1/B2): a first over a list whose head is
    a ledger cell is a ledger read path — the selected value IS the
    ledger cell — so it compares against the input txid view. *)
let txid_first_ledger_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [t: ByteString; k: Integer];";
      "  on[ctx`redeemer;";
      "     Go: [l: [t; \"abc\"];";
      "          n: ctx`tx[`inputs;`txid] = first[l];";
      "          require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_known_views _ =
  (* Concat/slice/sha256 results of known bytes refuse at the slot. *)
  assert_txid_refusal_at ~label:"diag-txid-concat" ~line:3
    ~expect:"a compile-time-known bytes[`concat] result (6 bytes) is not a transaction id"
    txid_concat_source;
  assert_txid_refusal_at ~label:"diag-txid-slice" ~line:3
    ~expect:"a compile-time-known bytes[`slice] result (3 bytes) is not a transaction id"
    txid_slice_source;
  assert_txid_refusal_at ~label:"diag-txid-sha" ~line:3
    ~expect:"a compile-time-known bytes[`sha256] result (32 bytes) is not a transaction id"
    txid_sha_source;
  (* -O1 refuses the same way on the concat route. *)
  assert_txid_o1_refusal ~label:"diag-txid-concat-o1" ~line:3
    ~expect:"a compile-time-known bytes[`concat] result (6 bytes) is not a transaction id"
    txid_concat_source;
  (* Lane 90 r27 (review r25 B1): a concat with a ledger-read input
     is still a computed value, not a ledger read path — it refuses,
     even though the other side is the input txid view. *)
  assert_txid_refusal_at ~label:"diag-txid-unknown-concat" ~line:6
    ~expect:"a compile-time-known value is not a transaction id"
    txid_unknown_concat_source;
  (* A first over a list whose head is a ledger cell is a ledger read
     path: it compares. *)
  assert_check_positive_aux "txid-first-ledger-head" txid_first_ledger_source

let txid_own_short_source which =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: " ^ which ^ " = \"abc123\";";
      "  require[\"t\"; n];";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_own_64_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: field[sp`txOutRef; 0] = \"" ^ String.make 64 '1' ^ "\";";
      "  require[\"t\"; n];";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_own_vs_in_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: ctx`tx[`inputs;`txid] = field[sp`txOutRef; 0];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_own_ref _ =
  (* The script's own TxOutRef txid is a txid slot too: a short quoted
     literal refuses whether read as the outref cell or the bytes below
     it, on either side of the comparison. *)
  assert_txid_refusal_at ~label:"diag-txid-own-short" ~line:4
    ~expect:"got 6 characters"
    (txid_own_short_source "field[sp`txOutRef; 0]");
  assert_txid_refusal_at ~label:"diag-txid-own-deep-short" ~line:4
    ~expect:"got 6 characters"
    (txid_own_short_source "field[field[sp`txOutRef; 0]; 0]");
  assert_txid_refusal_at ~label:"diag-txid-own-left-short" ~line:4
    ~expect:"got 6 characters"
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  sp: Spending $ ctx`scriptInfo;";
         "  n: \"abc123\" = field[sp`txOutRef; 0];";
         "  require[\"t\"; n];";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  (* -O1 refuses the same way on the direct ownref route. *)
  assert_txid_o1_refusal ~label:"diag-txid-own-short-o1" ~line:4
    ~expect:"got 6 characters"
    (txid_own_short_source "field[sp`txOutRef; 0]");
  (* A 64-hex literal and a ledger read still compare. *)
  assert_check_positive_aux "txid-own-64" txid_own_64_source;
  assert_check_positive_aux "txid-own-vs-in" txid_own_vs_in_source

let txid_arm_short_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  t: \"abc123\";";
      "  on[ctx`redeemer;";
      "     Go: [n: ctx`tx[`inputs;`txid] = t;";
      "          require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_arm_helper_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "chk:{[l;t]";
      "  l in [t]";
      " };";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  ins: ctx`tx[`inputs;`txid];";
      "  on[ctx`redeemer;";
      "     Go: [n: chk[ins; \"abc123\"];";
      "          require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_nested_arm_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  t: \"" ^ lit ^ "\";";
      "  on[ctx`redeemer;";
      "     Go: [on[ctx`redeemer;";
      "          Go: [n: ctx`tx[`inputs;`txid] = t;";
      "               require[\"t\"; (+/ int[n]) >= 1];];";
      "          other: reject \"y\"];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let txid_arm_64_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  h: \"" ^ String.make 64 '1' ^ "\";";
      "  on[ctx`redeemer;";
      "     Go: [n: ctx`tx[`inputs;`txid] = h;";
      "          require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_dispatch_arm _ =
  (* Review r23 B1: names bound before the dispatch — and helper calls
     from arms — resolve through the outer prefix chain, so a short
     literal refuses on every route reachable inside arms, including
     nested dispatch. The span is the operator at the use. *)
  assert_txid_refusal_at ~label:"diag-txid-arm-short" ~line:6
    ~expect:"got 6 characters" txid_arm_short_source;
  assert_txid_refusal_at ~label:"diag-txid-arm-helper-short" ~line:3
    ~expect:"got 6 characters" txid_arm_helper_source;
  assert_txid_refusal_at ~label:"diag-txid-nested-arm-short" ~line:7
    ~expect:"got 6 characters" (txid_nested_arm_source "abc123");
  (* -O1 refuses the same way inside the arm. *)
  assert_txid_o1_refusal ~label:"diag-txid-arm-short-o1" ~line:6
    ~expect:"got 6 characters" txid_arm_short_source;
  (* A 64-hex literal bound before the dispatch still decodes in arms. *)
  assert_check_positive_aux "txid-arm-64" txid_arm_64_source

let test_eval_txid_ownref_verdicts _ =
  (* The own TxOutRef txid compares by value: the input-txid walk
     against the own outref accepts exactly when some input spends it;
     a decoded 64-hex literal tests the live outref bytes. Both at
     default and -O1. The teaching spending context spends "in_tx". *)
  let label = "eval-txid-ownref" in
  let wrap body_lines =
    String.concat "\n"
      ([ "imports:`PlutusV3;" ] @ body_lines
      @ [ "compiledValidator:PlutusV3.anyValidator[p];";
          "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])
  in
  let vs_in_source =
    wrap
      [ "p:{[ctx]";
        "  sp: Spending $ ctx`scriptInfo;";
        "  n: ctx`tx[`inputs;`txid] = field[sp`txOutRef; 0];";
        "  require[\"t\"; (+/ int[n]) >= 1];";
        "  1b";
        " };" ]
  in
  let own_64_source =
    wrap
      [ "p:{[ctx]";
        "  sp: Spending $ ctx`scriptInfo;";
        "  n: field[sp`txOutRef; 0] = \"" ^ String.make 64 '1' ^ "\";";
        "  require[\"t\"; n];";
        " };" ]
  in
  let check_route label src ~accept =
    let arts =
      artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src)
    in
    let arts_o1 = compile_o1 ~label src in
    let ctx =
      spending_ctx ~datum:None ~tag_override:None ~signatories:[]
        ~lower_closed:true (Finite 2000) ()
    in
    (if accept then assert_accept else assert_reject)
      ~label:(label ^ "-spending") arts ctx;
    (if accept then assert_accept else assert_reject)
      ~label:(label ^ "-spending-O1") arts_o1 ctx
  in
  (* The teaching context spends "in_tx": the input walk meets the own
     outref, while the 64-hex literal decodes to 0x11…11 and misses. *)
  check_route (label ^ "-vs-in") vs_in_source ~accept:true;
  check_route (label ^ "-own-64") own_64_source ~accept:false

(* ADDENDUM 12 (8), lane 90 r25 (review r24 REVISE): the txid slot as a
   real allow-list by leaves. A value reaching the slot passes only as
   a 64-hex literal (decoded) or with a ledger/datum/redeemer leaf;
   every other compile-time-known value refuses located KARD-E2823,
   whatever its constructor. The reviewer z_* probes pin each class:
   computed slice bounds (B1), first over a literal list (B2), a haystack
   holding the own txid (B3), the own TxOutRef id through cast/$ (B4).
   Refusal spans stay on the comparison/membership operator, as in r24. *)
let r25_hex64 = String.make 64 '1'

let r25_slice_inline bound =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  n: ctx`tx[`inputs;`txid] = bytes[`slice(\"" ^ r25_hex64
      ^ "\";0;" ^ bound ^ ")];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_slice_bound_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  w: 1+2;";
      "  n: ctx`tx[`inputs;`txid] = bytes[`slice(\"" ^ r25_hex64
      ^ "\";0;w)];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_cat_nested_source =
  mint_diag_source
    "n: ctx`tx[`inputs;`txid] = bytes[`concat(\"ab\";bytes[`slice(\"cd\";0;0+1)])];"

let r25_sha_nested_source =
  mint_diag_source
    "n: ctx`tx[`inputs;`txid] = sha256[bytes[`slice(\"abc\";0;1+2)]];"

let r25_slice_in_source =
  mint_diag_source
    ("n: ctx`tx[`inputs;`txid] in [bytes[`slice(\"" ^ r25_hex64
     ^ "\";0;1+2)]];")

let r25_spending_source lines =
  String.concat "\n"
    ([ "imports:`PlutusV3;"; "p:{[ctx]";
       "  sp: Spending $ ctx`scriptInfo;" ]
    @ lines
    @ [ " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let r25_slice_own_source =
  r25_spending_source
    [ "  n: field[sp`txOutRef; 0] = bytes[`slice(\"" ^ r25_hex64
      ^ "\";0;1+2)];";
      "  require[\"t\"; n];" ]

let r25_slice_arm_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  on[ctx`redeemer;";
      "     Go: [n: ctx`tx[`inputs;`txid] = bytes[`slice(\"" ^ r25_hex64
      ^ "\";0;1+2)]; require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_slice_helper_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "inner:{[c;t]";
      "  c`tx[`inputs;`txid] = t";
      " };";
      "p:{[ctx]";
      "  n: inner[ctx; bytes[`slice(\"" ^ r25_hex64
      ^ "\";0;1+2)]];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_computed_bounds _ =
  (* Review r24 B1: a slice whose bound is an integer expression over
     known leaves (1+2, 2*3, bytes[`len], a bound name) is still a known
     value and refuses — inline, bound, nested, as an `in` element,
     against the own txid, in a dispatch arm, and through a helper. *)
  let slice3 =
    "a compile-time-known bytes[`slice] result (3 bytes) is not a \
     transaction id"
  in
  assert_txid_refusal_at ~label:"diag-txid-slice-add" ~line:3 ~expect:slice3
    (r25_slice_inline "1+2");
  assert_txid_refusal_at ~label:"diag-txid-slice-mul" ~line:3
    ~expect:"a compile-time-known bytes[`slice] result (6 bytes) is not a transaction id"
    (r25_slice_inline "2*3");
  assert_txid_refusal_at ~label:"diag-txid-slice-len" ~line:3 ~expect:slice3
    (r25_slice_inline "bytes[`len(\"abc\")]");
  assert_txid_refusal_at ~label:"diag-txid-slice-32" ~line:3
    ~expect:"a compile-time-known bytes[`slice] result (32 bytes) is not a transaction id"
    (r25_slice_inline "16+16");
  assert_txid_refusal_at ~label:"diag-txid-slice-bound" ~line:4
    ~expect:slice3 r25_slice_bound_source;
  assert_txid_refusal_at ~label:"diag-txid-cat-nested" ~line:3
    ~expect:"a compile-time-known bytes[`concat] result (3 bytes) is not a transaction id"
    r25_cat_nested_source;
  assert_txid_refusal_at ~label:"diag-txid-sha-nested" ~line:3
    ~expect:"a compile-time-known bytes[`sha256] result (32 bytes) is not a transaction id"
    r25_sha_nested_source;
  assert_txid_refusal_at ~label:"diag-txid-slice-in" ~line:3 ~expect:slice3
    r25_slice_in_source;
  assert_txid_refusal_at ~label:"diag-txid-slice-own" ~line:4 ~expect:slice3
    r25_slice_own_source;
  assert_txid_refusal_at ~label:"diag-txid-slice-arm" ~line:5 ~expect:slice3
    r25_slice_arm_source;
  assert_txid_refusal_at ~label:"diag-txid-slice-helper" ~line:3
    ~expect:slice3 r25_slice_helper_source;
  (* -O1 refuses the same way on the direct computed-bound route. *)
  assert_txid_o1_refusal ~label:"diag-txid-slice-add-o1" ~line:3
    ~expect:slice3 (r25_slice_inline "1+2")

let r25_first_source decl =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  l: [\"abc123\"; \"x\"];";
      "  " ^ decl;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_first_own_source =
  r25_spending_source
    [ "  l: [\"abc123\"; \"x\"];";
      "  n: field[sp`txOutRef; 0] = first[l];";
      "  require[\"t\"; n];" ]

let r25_first_key_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  l: [0x" ^ String.make 56 'a' ^ "; 0x" ^ String.make 56 'b' ^ "];";
      "  n: ctx`tx[`inputs;`txid] = first[l];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_first_64_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  l: [\"" ^ r25_hex64 ^ "\"; \"x\"];";
      "  n: ctx`tx[`inputs;`txid] = first[l];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r25_first_helper_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "chk:{[c;t]";
      "  c`tx[`inputs;`txid] = t";
      " };";
      "p:{[ctx]";
      "  l: [\"abc123\"; \"x\"];";
      "  n: chk[ctx; first[l]];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_txid_first _ =
  (* Review r24 B2: `first` over a literal list is its head element — a
     short head refuses with the width message on every route, a key
     head refuses as a key, and a 64-hex head decodes like the direct
     form (pluc: accepts exactly 0x11*32, rejects 64 ASCII bytes). *)
  let short = "got 6 characters" in
  assert_txid_refusal_at ~label:"diag-txid-first-call" ~line:4 ~expect:short
    (r25_first_source "n: ctx`tx[`inputs;`txid] = first[l];");
  assert_txid_refusal_at ~label:"diag-txid-first-bound" ~line:5 ~expect:short
    (r25_first_source
       "t: first l;\n  n: ctx`tx[`inputs;`txid] = t;\n  require[\"t\"; (+/ int[n]) >= 1];");
  assert_txid_refusal_at ~label:"diag-txid-first-in" ~line:5 ~expect:short
    (r25_first_source
       "t: first[l];\n  n: ctx`tx[`inputs;`txid] in [t];\n  require[\"t\"; (+/ int[n]) >= 1];");
  assert_txid_refusal_at ~label:"diag-txid-first-own" ~line:5 ~expect:short
    r25_first_own_source;
  assert_txid_refusal_at ~label:"diag-txid-first-keys" ~line:4
    ~expect:"a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id"
    r25_first_key_source;
  assert_txid_refusal_at ~label:"diag-txid-first-helper" ~line:3
    ~expect:short r25_first_helper_source;
  (* -O1 refuses the same way on the direct first route. *)
  assert_txid_o1_refusal ~label:"diag-txid-first-call-o1" ~line:4
    ~expect:short
    (r25_first_source "n: ctx`tx[`inputs;`txid] = first[l];");
  (* A 64-hex head decodes: one literal, one meaning. *)
  assert_check_positive_aux "txid-first-64" r25_first_64_source

let r25_hay_needle_source needle lines =
  r25_spending_source
    ([ "  o: field[sp`txOutRef; 0];" ] @ lines
    @ [ "  n: " ^ needle ^ ";"; "  require[\"t\"; n];" ])

let test_diag_txid_haystack_own _ =
  (* Review r24 B3: a haystack holding the own txid gates the needle
     element-wise — a short, key, or known-list needle refuses, a 64-hex
     needle decodes — whether the haystack is inline, bound, or holds a
     second element. *)
  let short = "got 6 characters" in
  assert_txid_refusal_at ~label:"diag-txid-hay-own" ~line:5 ~expect:short
    (r25_hay_needle_source "\"abc123\" in [o]" []);
  assert_txid_refusal_at ~label:"diag-txid-hay-own-inline" ~line:4
    ~expect:short
    (r25_spending_source [ "  n: \"abc123\" in [field[sp`txOutRef; 0]];";
                          "  require[\"t\"; n];" ]);
  assert_txid_refusal_at ~label:"diag-txid-hay-own-bound" ~line:6
    ~expect:short
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  h: [o];";
         "  n: \"abc123\" in h;";
         "  require[\"t\"; n];" ]);
  assert_txid_refusal_at ~label:"diag-txid-hay-own-key" ~line:5
    ~expect:"a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id"
    (r25_hay_needle_source ("0x" ^ String.make 56 'a' ^ " in [o]") []);
  (* Lane 90 r33 (review r30 N3): a short needle inside the list is
     judged element-wise now, so it keeps the precise width message
     instead of the whole-list computed message. *)
  assert_txid_refusal_at ~label:"diag-txid-hay-own-list" ~line:5
    ~expect:"got 6 characters"
    (r25_hay_needle_source "[\"abc123\"] in [o]" []);
  (* -O1 refuses the same way on the needle route. *)
  assert_txid_o1_refusal ~label:"diag-txid-hay-own-o1" ~line:5 ~expect:short
    (r25_hay_needle_source "\"abc123\" in [o]" []);
  (* A 64-hex needle decodes against the live haystack. *)
  assert_check_positive_aux "txid-hay-own-64"
    (r25_hay_needle_source ("\"" ^ r25_hex64 ^ "\" in [o]") [])

let r33_hay_source needle =
  r25_spending_source
    [ "  o: field[sp`txOutRef; 0];";
      "  n: " ^ needle ^ ";";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b" ]

let test_diag_txid_needle_list_64 _ =
  (* Lane 90 r33 (review r30 N3): a needle list of fully
     compile-time-known bytes decodes element-wise — a 64-hex needle
     inside the list decodes to the same 32 bytes as the direct form
     (one literal, one meaning; probe-side pluc: accepts exactly
     0x11*32, rejects 64 ASCII bytes). A short needle in the list
     still refuses with the width message, and a list hiding a ledger
     or txid read keeps the whole-list judge. *)
  assert_check_positive_aux "txid-needle-list-64"
    (r33_hay_source ("[\"" ^ r25_hex64 ^ "\"] in [o]"));
  assert_txid_refusal_at ~label:"diag-txid-needle-list-short" ~line:5
    ~expect:"got 6 characters"
    (r33_hay_source "[\"abc123\"] in [o]");
  assert_txid_refusal_at ~label:"diag-txid-needle-list-key" ~line:5
    ~expect:
      "a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id"
    (r33_hay_source ("[0x" ^ String.make 56 'a' ^ "] in [o]"))

let r25_cast_source cast needle =
  r25_spending_source
    [ "  r: " ^ cast ^ ";";
      "  n: " ^ needle ^ ";";
      "  require[\"t\"; n];" ]

let r25_cast_fn = "cast[PlutusV3.TxOutRef; sp`txOutRef]"

let r25_cast_dollar = "PlutusV3.TxOutRef $ sp`txOutRef"

let test_diag_txid_cast_own _ =
  (* Review r24 B4: any value whose origin is the own TxOutRef id is a
     txid source — positional, cast-fn, and $ spellings alike. Short
     and key literals refuse, 64-hex decodes, ledger reads compare.
     Lane 90 r25 N1: the $ spelling casts the ledger cell directly, so
     an unused $ binding checks and evaluates cleanly. *)
  let short = "got 6 characters" in
  let key =
    "a payment-key literal (0x followed by 56 hex characters, 28 bytes) is not a transaction id"
  in
  List.iter
    (fun (tag, cast) ->
      assert_txid_refusal_at ~label:("diag-txid-" ^ tag ^ "-short") ~line:5
        ~expect:short (r25_cast_source cast "r`id = \"abc123\"");
      assert_txid_refusal_at ~label:("diag-txid-" ^ tag ^ "-left") ~line:5
        ~expect:short (r25_cast_source cast "\"abc123\" = r`id");
      assert_txid_refusal_at ~label:("diag-txid-" ^ tag ^ "-in") ~line:5
        ~expect:short (r25_cast_source cast "r`id in [\"abc123\"]");
      assert_txid_refusal_at ~label:("diag-txid-" ^ tag ^ "-key") ~line:5
        ~expect:key
        (r25_cast_source cast ("r`id = 0x" ^ String.make 56 'a'));
      assert_check_positive_aux ("txid-" ^ tag ^ "-64")
        (r25_cast_source cast ("r`id = \"" ^ r25_hex64 ^ "\""));
      assert_check_positive_aux ("txid-" ^ tag ^ "-vs-in")
        (r25_spending_source
           [ "  r: " ^ cast ^ ";";
             "  n: ctx`tx[`inputs;`txid] = r`id;";
             "  require[\"t\"; (+/ int[n]) >= 1];";
             "  1b" ]))
    [ ("castfn", r25_cast_fn); ("dollar", r25_cast_dollar) ];
  assert_check_positive_aux "txid-dollar-unused"
    (r25_spending_source [ "  r: PlutusV3.TxOutRef $ sp`txOutRef;"; "  1b" ]);
  (* -O1 refuses the same way on both id spellings. *)
  assert_txid_o1_refusal ~label:"diag-txid-castfn-short-o1" ~line:5
    ~expect:short (r25_cast_source r25_cast_fn "r`id = \"abc123\"");
  assert_txid_o1_refusal ~label:"diag-txid-dollar-short-o1" ~line:5
    ~expect:short
    (r25_cast_source r25_cast_dollar "r`id = \"abc123\"")

(* Lane 90 r33 (review r30 B1): the own txid by origin, not by type
   name. Field 0 of ANY cast over the spending outref is the txid —
   the runtime cast checks only tag and arity — so a user-module cast
   ([StakeDatumV1.StakeDatum], tag 0 arity 2, like the outref) gates
   exactly like the [PlutusV3.TxOutRef] spelling: short, `<>`, `in`
   and concat forms refuse located KARD-E2823, a 64-hex literal
   decodes, and ledger-vs-ledger compares. Both the [cast[...]] and
   the [$] spellings take the direct (no-unwrap) cast over the outref,
   so both spellings share every cell below (probe-side pluc: both
   64-hex forms accept exactly 0x11*32 and reject 64 ASCII "1"s, short
   ids, and every other battery cell). *)
let r33_user_cast_fn = "cast[StakeDatumV1.StakeDatum; sp`txOutRef]"

let r33_user_cast_dollar = "StakeDatumV1.StakeDatum $ sp`txOutRef"

let r33_user_cast_source cast needle =
  String.concat "\n"
    ([ "imports:`PlutusV3`StakeDatumV1;";
       "p:{[ctx]";
       "  sp: Spending $ ctx`scriptInfo;";
       "  r: " ^ cast ^ ";" ]
    @ [ "  n: " ^ needle ^ ";";
        "  require[\"t\"; n];" ]
    @ [ " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_txid_user_cast_own _ =
  let short = "got 6 characters" in
  List.iter
    (fun (tag, cast) ->
      assert_txid_refusal_at ~label:("diag-txid-user-" ^ tag ^ "-short")
        ~line:5 ~expect:short
        (r33_user_cast_source cast "r`owner = \"abc123\"");
      assert_txid_refusal_at ~label:("diag-txid-user-" ^ tag ^ "-left")
        ~line:5 ~expect:short
        (r33_user_cast_source cast "\"abc123\" = r`owner");
      assert_txid_refusal_at ~label:("diag-txid-user-" ^ tag ^ "-ne")
        ~line:5 ~expect:short
        (r33_user_cast_source cast "r`owner <> \"abc123\"");
      assert_txid_refusal_at ~label:("diag-txid-user-" ^ tag ^ "-in")
        ~line:5 ~expect:short
        (r33_user_cast_source cast "\"abc123\" in [r`owner]");
      assert_txid_refusal_at ~label:("diag-txid-user-" ^ tag ^ "-cat")
        ~line:5 ~expect:short
        (r33_user_cast_source cast
           "bytes[`concat(r`owner;\"\")] = \"abc123\"");
      assert_check_positive_aux
        ("txid-user-" ^ tag ^ "-64")
        (r33_user_cast_source cast ("r`owner = \"" ^ r25_hex64 ^ "\""));
      assert_check_positive_aux
        ("txid-user-" ^ tag ^ "-vs-in")
        (String.concat "\n"
           [ "imports:`PlutusV3`StakeDatumV1;";
             "p:{[ctx]";
             "  sp: Spending $ ctx`scriptInfo;";
             "  r: " ^ cast ^ ";";
             "  n: ctx`tx[`inputs;`txid] = r`owner;";
             "  require[\"t\"; (+/ int[n]) >= 1];";
             "  1b";
             " };";
             "compiledValidator:PlutusV3.anyValidator[p];";
             "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]))
    [ ("castfn", r33_user_cast_fn); ("dollar", r33_user_cast_dollar) ];
  (* -O1 refuses the same way on both user-cast spellings. *)
  assert_txid_o1_refusal ~label:"diag-txid-user-castfn-short-o1" ~line:5
    ~expect:short
    (r33_user_cast_source r33_user_cast_fn "r`owner = \"abc123\"");
  assert_txid_o1_refusal ~label:"diag-txid-user-dollar-short-o1" ~line:5
    ~expect:short
    (r33_user_cast_source r33_user_cast_dollar "r`owner = \"abc123\"")

let r27_disp_source go_lines =
  String.concat "\n"
    ([ "imports:`PlutusV3;";
       "p:{[ctx]";
       "  Go: Constr 0 [t: ByteString; k: Integer];";
       "  on[ctx`redeemer;";
       "     Go: [" ]
    @ go_lines
    @ [ "];";
        "     other: reject \"x\"];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_txid_strict_r27 _ =
  (* Lane 90 r27 (review r25 B1): a computed value is not a ledger
     read path, even when every leaf is read from the ledger — a
     zero-width slice of a ledger field still computes, a slice with
     a ledger bound still computes, and a sha256 of ledger bytes
     still computes. Each refuses located KARD-E2823, in a binding,
     inline, and as an `in` element. *)
  let known = "a compile-time-known value is not a transaction id" in
  assert_txid_refusal_at ~label:"diag-txid-mixed-bound" ~line:7
    ~expect:known
    (r27_disp_source
       [ "          z: bytes[`concat(\"abc\";bytes[`slice(t;0;0)])];";
         "          n: ctx`tx[`inputs;`txid] = z;";
         "          require[\"t\"; (+/ int[n]) >= 1];" ]);
  assert_txid_refusal_at ~label:"diag-txid-mixed-inline" ~line:6
    ~expect:known
    (r27_disp_source
       [ "          n: ctx`tx[`inputs;`txid] = \
          bytes[`concat(\"abc\";bytes[`slice(t;0;0)])];";
         "          require[\"t\"; (+/ int[n]) >= 1];" ]);
  assert_txid_refusal_at ~label:"diag-txid-mixed-in" ~line:6 ~expect:known
    (r27_disp_source
       [ "          n: ctx`tx[`inputs;`txid] in \
          [bytes[`concat(\"abc\";bytes[`slice(t;0;0)])]];";
         "          require[\"t\"; (+/ int[n]) >= 1];" ]);
  assert_txid_refusal_at ~label:"diag-txid-slice-ledger-bound" ~line:6
    ~expect:known
    (r27_disp_source
       [ "          n: ctx`tx[`inputs;`txid] = bytes[`slice(\"abc\";0;k)];";
         "          require[\"t\"; (+/ int[n]) >= 1];" ]);
  assert_txid_refusal_at ~label:"diag-txid-sha-ledger-mix" ~line:6
    ~expect:known
    (r27_disp_source
       [ "          n: ctx`tx[`inputs;`txid] = \
          sha256[bytes[`concat(\"abc\";bytes[`slice(t;0;0)])]];";
         "          require[\"t\"; (+/ int[n]) >= 1];" ]);
  (* Lane 90 r27 (review r25 B2): the trigger uses origin, not
     spelling — the own txid behind first[[o]], [first[l]] or
     concat(o;"") is still a txid comparison, and EACH side is gated,
     so a computed form of the own txid refuses even against a ledger
     read. *)
  let short = "got 6 characters" in
  assert_txid_refusal_at ~label:"diag-txid-own-first-alias" ~line:6
    ~expect:short
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  l: [o];";
         "  n: first[l] = \"abc123\";";
         "  require[\"t\"; n];" ]);
  assert_txid_refusal_at ~label:"diag-txid-own-cat-empty" ~line:5
    ~expect:short
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  n: bytes[`concat(o;\"\")] = \"abc123\";";
         "  require[\"t\"; n];" ]);
  assert_txid_refusal_at ~label:"diag-txid-own-computed-vs-ledger" ~line:5
    ~expect:known
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  n: bytes[`concat(o;\"\")] = field[sp`txOutRef; 0];";
         "  require[\"t\"; n];" ]);
  assert_txid_refusal_at ~label:"diag-txid-own-computed-in" ~line:5
    ~expect:known
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  n: o in [bytes[`concat(o;\"\")]];";
         "  require[\"t\"; n];" ]);
  (* A first over a list whose head is the own txid is a ledger read
     path, and a 64-hex literal on the other side still decodes to the
     same 32 bytes (one literal, one meaning). *)
  assert_check_positive_aux "txid-own-first-alias-64"
    (r25_spending_source
       [ "  o: field[sp`txOutRef; 0];";
         "  l: [o];";
         "  n: first[l] = \"" ^ r25_hex64 ^ "\";";
         "  require[\"t\"; n];" ])

(* ADDENDUM 12 (8), lane 90 r30 (review r27 REVISE B1/B2): ONE semantic
   txid analysis over the normalised form. The trigger is the abstract
   value, not the spelling: a bound outref, a helper parameter or
   result, or [first[constrFields[...]]] is the own txid, and a scalar
   computed from the own txid against the mint-policy rows is a txid
   comparison. Each affected spelling refuses located KARD-E2823 (or
   decodes, for 64-hex) by construction. *)
let r30_short = "abc123"

let r30_bound_source lit =
  r25_spending_source
    [ "  ref: sp`txOutRef;";
      "  o: field[ref; 0];";
      "  n: o = \"" ^ lit ^ "\";";
      "  require[\"t\"; n];" ]

let r30_bound_in_source lit =
  r25_spending_source
    [ "  ref: sp`txOutRef;";
      "  n: \"" ^ lit ^ "\" in [field[ref; 0]];";
      "  require[\"t\"; n];" ]

let r30_helper_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "h:{[r]";
      "  field[r; 0]";
      " };";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: h[sp`txOutRef] = \"" ^ lit ^ "\";";
      "  require[\"t\"; n];";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r30_helper_cmp_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "h:{[r;x]";
      "  field[r; 0] = x";
      " };";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  n: h[sp`txOutRef; \"" ^ lit ^ "\"];";
      "  require[\"t\"; n];";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let r30_constrfields_source lit =
  r25_spending_source
    [ "  n: first[constrFields[sp`txOutRef]] = \"" ^ lit ^ "\";";
      "  require[\"t\"; n];" ]

let r30_constrfields_bound_source lit =
  r25_spending_source
    [ "  c: sp`txOutRef;";
      "  n: first[constrFields[c]] = \"" ^ lit ^ "\";";
      "  require[\"t\"; n];" ]

let r30_constrfields_in_source lit =
  r25_spending_source
    [ "  n: \"" ^ lit ^ "\" in [first[constrFields[sp`txOutRef]]];";
      "  require[\"t\"; n];" ]

let r30_constrfields_ne_source lit =
  r25_spending_source
    [ "  n: first[constrFields[sp`txOutRef]] <> \"" ^ lit ^ "\";";
      "  require[\"t\"; n];" ]

let r30_mint_scalar_source =
  r25_spending_source
    [ "  o: field[sp`txOutRef; 0];";
      "  n: ctx`tx[`mint;`policy] = bytes[`slice(o;0;0)];";
      "  require[\"t\"; (+/ int[n]) >= 1];" ]

let r30_mint_scalar_left_source =
  r25_spending_source
    [ "  o: field[sp`txOutRef; 0];";
      "  n: bytes[`slice(o;0;0)] = ctx`tx[`mint;`policy];";
      "  require[\"t\"; (+/ int[n]) >= 1];" ]

let r30_mint_concat_source =
  r25_spending_source
    [ "  o: field[sp`txOutRef; 0];";
      "  n: ctx`tx[`mint;`policy] = bytes[`concat(o;\"\")];";
      "  require[\"t\"; (+/ int[n]) >= 1];" ]

let r30_cast_bound_source lit =
  r25_spending_source
    [ "  ref: sp`txOutRef;";
      "  r: cast[PlutusV3.TxOutRef; ref];";
      "  n: r`id = \"" ^ lit ^ "\";";
      "  require[\"t\"; n];" ]

let test_diag_txid_r30_semantic _ =
  let short = "got 6 characters" in
  (* B1: the own txid behind a bound outref, a helper parameter, or
     [first[constrFields[...]]] is still a txid comparison: a short
     literal refuses located KARD-E2823. *)
  assert_txid_refusal_at ~label:"diag-txid-r30-bound" ~line:6 ~expect:short
    (r30_bound_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-bound-in" ~line:5
    ~expect:short (r30_bound_in_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-helper" ~line:7
    ~expect:short (r30_helper_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-helper-cmp" ~line:3
    ~expect:short (r30_helper_cmp_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-constrfields" ~line:4
    ~expect:short (r30_constrfields_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-constrfields-bound" ~line:5
    ~expect:short (r30_constrfields_bound_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-constrfields-in" ~line:4
    ~expect:short (r30_constrfields_in_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-constrfields-ne" ~line:4
    ~expect:short (r30_constrfields_ne_source r30_short);
  assert_txid_refusal_at ~label:"diag-txid-r30-cast-bound" ~line:6
    ~expect:short (r30_cast_bound_source r30_short);
  (* B2: the element-wise arm triggers on a txid-derived scalar too:
     a zero-width slice (or a concat) of the own txid against the mint
     rows refuses located KARD-E2823 in both orders. *)
  assert_txid_refusal_at ~label:"diag-txid-r30-mint-scalar" ~line:5
    ~expect:"a compile-time-known value is not a transaction id"
    r30_mint_scalar_source;
  assert_txid_refusal_at ~label:"diag-txid-r30-mint-scalar-left" ~line:5
    ~expect:"a compile-time-known value is not a transaction id"
    r30_mint_scalar_left_source;
  assert_txid_refusal_at ~label:"diag-txid-r30-mint-concat" ~line:5
    ~expect:"a compile-time-known value is not a transaction id"
    r30_mint_concat_source;
  (* -O1 refuses the same way on the bound, helper, constrFields and
     mint-scalar routes. *)
  assert_txid_o1_refusal ~label:"diag-txid-r30-bound-o1" ~line:6
    ~expect:short (r30_bound_source r30_short);
  assert_txid_o1_refusal ~label:"diag-txid-r30-helper-o1" ~line:7
    ~expect:short (r30_helper_source r30_short);
  assert_txid_o1_refusal ~label:"diag-txid-r30-constrfields-o1" ~line:4
    ~expect:short (r30_constrfields_source r30_short);
  assert_txid_o1_refusal ~label:"diag-txid-r30-mint-scalar-o1" ~line:5
    ~expect:"a compile-time-known value is not a transaction id"
    r30_mint_scalar_source;
  (* A 64-hex literal through the same spellings still decodes to the
     same 32 bytes (one literal, one meaning): each compiles. *)
  assert_check_positive_aux "txid-r30-bound-64"
    (r30_bound_source r25_hex64);
  assert_check_positive_aux "txid-r30-helper-64"
    (r30_helper_source r25_hex64);
  assert_check_positive_aux "txid-r30-constrfields-64"
    (r30_constrfields_source r25_hex64);
  assert_check_positive_aux "txid-r30-constrfields-bound-64"
    (r30_constrfields_bound_source r25_hex64);
  assert_check_positive_aux "txid-r30-cast-bound-64"
    (r30_cast_bound_source r25_hex64)

let test_eval_txid_r30_verdicts _ =
  (* The new spellings read the live own txid: the teaching context
     spends its own outref ("in_tx", 0), so the input-txid walk meets
     every spelling of it. Both at default and -O1. *)
  let check label src =
    let arts =
      artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src)
    in
    let arts_o1 = compile_o1 ~label src in
    let ctx =
      spending_ctx ~datum:None ~tag_override:None ~signatories:[]
        ~lower_closed:true (Finite 2000) ()
    in
    assert_accept ~label:(label ^ "-spending") arts ctx;
    assert_accept ~label:(label ^ "-spending-O1") arts_o1 ctx
  in
  check "eval-txid-r30-bound-vs-in"
    (r25_spending_source
       [ "  ref: sp`txOutRef;";
         "  o: field[ref; 0];";
         "  n: ctx`tx[`inputs;`txid] = o;";
         "  require[\"t\"; (+/ int[n]) >= 1];";
         "  1b" ]);
  check "eval-txid-r30-helper-vs-in"
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[r]";
         "  field[r; 0]";
         " };";
         "p:{[ctx]";
         "  sp: Spending $ ctx`scriptInfo;";
         "  n: ctx`tx[`inputs;`txid] = h[sp`txOutRef];";
         "  require[\"t\"; (+/ int[n]) >= 1];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  check "eval-txid-r30-constrfields-vs-in"
    (r25_spending_source
       [ "  n: ctx`tx[`inputs;`txid] = first[constrFields[sp`txOutRef]];";
         "  require[\"t\"; (+/ int[n]) >= 1];";
         "  1b" ])

(* ------------------------------------------------------------------ *)
(* Lane 90 r32 (ADDENDUM 12 (1)): the fixed-width ledger field gate.   *)
(* A comparison or membership between a NON-txid fixed-width ledger   *)
(* field and compile-time-known bytes of a different width can never  *)
(* match and refuses located KARD-E2823: mint-policy rows (28),       *)
(* signatory elements (28), declared PubKeyHash reads (28), and       *)
(* bytes[`len] views of the own txid (32) and of declared keys (28).  *)
(* Right-width, ledger-vs-ledger and unknown-width pairs keep         *)
(* compiling; FAM-2 key slots keep their codes; paid-to filter keys   *)
(* and single-needle list membership stay as the teaching pattern.    *)
(* ------------------------------------------------------------------ *)

(** An anyValidator program running one body line, plus the reduction
    a Boolean vector leg needs. *)
let w32_any_source line =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  " ^ line;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let w32_vec_source cmp =
  w32_any_source
    ("n: ctx`tx[`mint;`policy] = " ^ cmp ^ ";\n  require[\"t\"; (+/ int[n]) >= 1];")

let w32_vec_left_source cmp =
  w32_any_source
    ("n: " ^ cmp ^ " = ctx`tx[`mint;`policy];\n  require[\"t\"; (+/ int[n]) >= 1];")

let w32_mint_bound_source lit =
  w32_any_source
    ("s: \"" ^ lit ^ "\";\n  n: ctx`tx[`mint;`policy] = s;\n  require[\"t\"; (+/ int[n]) >= 1];")

let w32_mint_helper_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "h:{[x]";
      "  x";
      " };";
      "p:{[ctx]";
      "  n: ctx`tx[`mint;`policy] = h[\"" ^ lit ^ "\"];";
      "  require[\"t\"; (+/ int[n]) >= 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let w32_mint_arm_source lit =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  on[ctx`redeemer;";
      "     Go: [n: ctx`tx[`mint;`policy] = \"" ^ lit ^ "\";";
      "          require[\"t\"; (+/ int[n]) >= 1];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let w32_sig_source needle =
  w32_any_source
    ("c: " ^ needle ^ ";\n  ok: c in ctx`tx`signatories;\n  require[\"t\"; ok];")

let w32_sig_arm_source =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  Go: Constr 0 [];";
      "  on[ctx`redeemer;";
      "     Go: [c: bytes[`concat(\"ab\";\"cd\")];";
      "          ok: c in ctx`tx`signatories;";
      "          require[\"t\"; ok];];";
      "     other: reject \"x\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** A rewarding program with a BeneficiaryDatumV1 credential comparing
    one body line: the declared-key-hash gate. *)
let w32_rewarding_source body =
  String.concat "\n"
    [ "/ reward claim policy: the stake key holder signs.";
      "imports:`PlutusV3`BeneficiaryDatumV1;";
      "claimReward:{[tx;cred]";
      "  " ^ body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.rewardingValidator[";
      "  BeneficiaryDatumV1.BeneficiaryDatum;";
      "  claimReward";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** A spending program reading the own TxOutRef id for len views. *)
let w32_len_source body =
  String.concat "\n"
    [ "imports:`PlutusV3;";
      "p:{[ctx]";
      "  sp: Spending $ ctx`scriptInfo;";
      "  o: field[sp`txOutRef; 0];";
      "  " ^ body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_diag_mint_policy_width _ =
  let expect3 =
    "a mint policy id is 28 bytes; this compile-time-known value is 3 \
     bytes, so the check can never match"
  in
  (* Direct, <>, scalar-left, bound, helper and dispatch-arm routes. *)
  assert_txid_refusal_at ~label:"diag-mintpol-short" ~line:3 ~expect:expect3
    (w32_vec_source "\"abc\"");
  assert_txid_refusal_at ~label:"diag-mintpol-ne" ~line:3 ~expect:expect3
    (w32_any_source
       "n: ctx`tx[`mint;`policy] <> \"abc\";\n  require[\"t\"; (+/ int[n]) >= 1];");
  assert_txid_refusal_at ~label:"diag-mintpol-left" ~line:3 ~expect:expect3
    (w32_vec_left_source "\"abc\"");
  assert_txid_refusal_at ~label:"diag-mintpol-bound" ~line:4 ~expect:expect3
    (w32_mint_bound_source "abc");
  assert_txid_refusal_at ~label:"diag-mintpol-helper" ~line:6 ~expect:expect3
    (w32_mint_helper_source "abc");
  assert_txid_refusal_at ~label:"diag-mintpol-arm" ~line:5 ~expect:expect3
    (w32_mint_arm_source "abc");
  (* Every other wrong width refuses the same way: empty, slice, sha256,
     27, 29, 32 and 64 bytes. *)
  assert_txid_refusal_at ~label:"diag-mintpol-empty" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 0 \
       bytes, so the check can never match"
    (w32_vec_source "\"\"");
  assert_txid_refusal_at ~label:"diag-mintpol-slice" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 3 \
       bytes, so the check can never match"
    (w32_vec_source "bytes[`slice(\"abcdef\";0;3)]");
  assert_txid_refusal_at ~label:"diag-mintpol-sha" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 32 \
       bytes, so the check can never match"
    (w32_vec_source "sha256[\"abc\"]");
  assert_txid_refusal_at ~label:"diag-mintpol-27" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 27 \
       bytes, so the check can never match"
    (w32_vec_source ("\"" ^ String.make 27 'a' ^ "\""));
  assert_txid_refusal_at ~label:"diag-mintpol-29" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 29 \
       bytes, so the check can never match"
    (w32_vec_source ("\"" ^ String.make 29 'a' ^ "\""));
  assert_txid_refusal_at ~label:"diag-mintpol-64" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 64 \
       bytes, so the check can never match"
    (w32_vec_source ("\"" ^ String.make 64 '1' ^ "\""));
  (* -O1 refuses the same way on the direct and helper routes. *)
  assert_txid_o1_refusal ~label:"diag-mintpol-short-o1" ~line:3 ~expect:expect3
    (w32_vec_source "\"abc\"");
  assert_txid_o1_refusal ~label:"diag-mintpol-helper-o1" ~line:6
    ~expect:expect3 (w32_mint_helper_source "abc");
  (* Right-width bytes keep compiling: a 28-byte literal, a 0x key, a
     28-byte concat, and a ledger-vs-ledger pair (the own txid, whose
     slot the txid gate owns — both sides are reads, so the width gate
     passes through). *)
  assert_check_positive_aux "mintpol-28-ok"
    (w32_vec_source ("\"" ^ String.make 28 'a' ^ "\""));
  assert_check_positive_aux "mintpol-key-ok"
    (w32_vec_source ("0x" ^ String.make 56 'a'));
  assert_check_positive_aux "mintpol-concat28-ok"
    (w32_vec_source
       ("bytes[`concat(\"" ^ String.make 14 'a' ^ "\";\"" ^ String.make 14 'b'
      ^ "\")]"));
  assert_check_positive_aux "mintpol-own-txid-ok"
    (w32_any_source
       "sp: Spending $ ctx`scriptInfo;\n  o: field[sp`txOutRef; 0];\n  n: ctx`tx[`mint;`policy] = o;\n  require[\"t\"; (+/ int[n]) >= 1];")

let test_diag_signatory_needle_width _ =
  let expect4 =
    "a transaction signatory is 28 bytes; this compile-time-known value \
     is 4 bytes, so the check can never match"
  in
  (* A scalar computed needle of the wrong width refuses: direct, bound,
     helper and dispatch-arm routes, plus slice, sha256 and first-head
     (the list-member route) spellings. *)
  assert_txid_refusal_at ~label:"diag-signl-concat" ~line:4 ~expect:expect4
    (w32_sig_source "bytes[`concat(\"ab\";\"cd\")]");
  assert_txid_refusal_at ~label:"diag-signl-bound" ~line:4 ~expect:expect4
    (w32_any_source
       "b: bytes[`concat(\"ab\";\"cd\")];\n  ok: b in ctx`tx`signatories;\n  require[\"t\"; ok];");
  assert_txid_refusal_at ~label:"diag-signl-helper" ~line:6 ~expect:expect4
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[x]";
         "  x";
         " };";
         "p:{[ctx]";
         "  ok: h[bytes[`concat(\"ab\";\"cd\")]] in ctx`tx`signatories;";
         "  require[\"t\"; ok];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_txid_refusal_at ~label:"diag-signl-arm" ~line:6 ~expect:expect4
    w32_sig_arm_source;
  assert_txid_refusal_at ~label:"diag-signl-slice" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 3 bytes, so the check can never match"
    (w32_sig_source "bytes[`slice(\"abcdef\";0;3)]");
  assert_txid_refusal_at ~label:"diag-signl-sha" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 32 bytes, so the check can never match"
    (w32_sig_source "sha256[\"abc\"]");
  assert_txid_refusal_at ~label:"diag-signl-first" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 2 bytes, so the check can never match"
    (w32_sig_source "first[[\"ab\"]]");
  (* -O1 refuses the same way on the direct route. *)
  assert_txid_o1_refusal ~label:"diag-signl-concat-o1" ~line:4 ~expect:expect4
    (w32_sig_source "bytes[`concat(\"ab\";\"cd\")]");
  (* Right-width, ledger and unknown needles keep compiling: a 0x key,
     a 28-byte concat, a declared key (the purpose-reward pattern) and
     a bound unknown. *)
  assert_check_positive_aux "signl-key-ok"
    (w32_any_source
       ("ok: 0x" ^ String.make 56 'a' ^ " in ctx`tx`signatories;\n  require[\"t\"; ok];"));
  assert_check_positive_aux "signl-concat28-ok"
    (w32_sig_source
       ("bytes[`concat(\"" ^ String.make 14 'a' ^ "\";\"" ^ String.make 14 'b'
      ^ "\")]"));
  assert_check_positive_aux "signl-declared-ok"
    (w32_rewarding_source
       "require[\"unauthorized\";cred`beneficiary in tx`signatories];")

let test_diag_key_slot_string_lists _ =
  (* Lane 90 r33 (review r30 B3, FAM-2): key slots take only a 0x key, a
     declared key, or a ledger read. A quoted string refuses as a scalar
     needle (already), as every element of a list-left needle, and as a
     paid_to filter key — even through a binding, and even when the
     characters are hex. A 0x needle list and a datum-key paid_to key
     keep compiling (probe-side pluc: the 0x rows accept with the key
     and reject without). *)
  let assert_o1_refusal ~label ~code ~line src =
    match
      (try
         Ok
           (Surface.compile_auto_with
              ~requested_optimization:Cabol_common.Optimization_level.O1
              ~path:(label ^ "-O1.karda") src)
       with Invalid_argument message -> Error message)
    with
    | Ok _ -> assert_failure (label ^ ": expected -O1 refusal, compiled cleanly")
    | Error message ->
        assert_bool
          (label ^ ": expected code " ^ code ^ " in: " ^ message)
          (contains_sub ~sub:code message);
        assert_bool
          (label ^ ": expected located span at line " ^ string_of_int line
           ^ " in: " ^ message)
          (contains_sub ~sub:(Printf.sprintf "line %d," line) message)
  in
  assert_refusal_at ~label:"diag-keylist-ben" ~code:"KARD-E2825" ~line:3
    (w32_any_source "ok: [\"ben\"] in ctx`tx`signatories;\n  require[\"t\"; ok];");
  assert_refusal_at ~label:"diag-keylist-multi" ~code:"KARD-E2825" ~line:3
    (w32_any_source
       "ok: [\"ben\";\"bob\"] in ctx`tx`signatories;\n  require[\"t\"; ok];");
  assert_refusal_at ~label:"diag-keylist-bound" ~code:"KARD-E2825" ~line:4
    (w32_any_source
       "a: [\"ben\"];\n  ok: a in ctx`tx`signatories;\n  require[\"t\"; ok];");
  assert_refusal_at ~label:"diag-keylist-hex56str" ~code:"KARD-E2825" ~line:3
    (w32_any_source
       ("ok: [\"" ^ String.make 56 'a' ^ "\"] in ctx`tx`signatories;\n  require[\"t\"; ok];"));
  assert_refusal_at ~label:"diag-paidto-ben" ~code:"KARD-E2827" ~line:3
    (w32_any_source
       "paid: ctx`tx[`outputs;`paid_to(\"ben\")];\n  ok: paid >= 40;\n  require[\"t\"; ok];");
  assert_refusal_at ~label:"diag-paidto-hex56str" ~code:"KARD-E2827" ~line:3
    (w32_any_source
       ("paid: ctx`tx[`outputs;`paid_to(\"" ^ String.make 56 'a'
      ^ "\")];\n  ok: paid >= 40;\n  require[\"t\"; ok];"));
  (* -O1 refuses the same way on the list and paid_to routes. *)
  assert_o1_refusal ~label:"diag-keylist-ben-o1" ~code:"KARD-E2825" ~line:3
    (w32_any_source "ok: [\"ben\"] in ctx`tx`signatories;\n  require[\"t\"; ok];");
  assert_o1_refusal ~label:"diag-paidto-ben-o1" ~code:"KARD-E2827" ~line:3
    (w32_any_source
       "paid: ctx`tx[`outputs;`paid_to(\"ben\")];\n  ok: paid >= 40;\n  require[\"t\"; ok];");
  (* A 0x needle list, a 0x paid_to key and a datum paid_to key keep
     compiling. *)
  assert_check_positive_aux "keylist-0x-ok"
    (w32_any_source
       ("n: [0x" ^ String.make 56 'a'
      ^ "] in ctx`tx`signatories;\n  require[\"t\"; (+/ int[n]) >= 1];"));
  assert_check_positive_aux "paidto-0x-ok"
    (w32_any_source
       ("paid: ctx`tx[`outputs;`paid_to(0x" ^ String.make 56 'a'
      ^ ")];\n  ok: paid >= 40;\n  require[\"t\"; ok];"));
  assert_check_positive_aux "paidto-datum-ok"
    (w32_rewarding_source
       "paid: tx[`outputs;`paid_to(cred`beneficiary)];\n  ok: paid >= 0;\n  require[\"t\"; ok];")

let test_diag_declared_key_width _ =
  let expect4 =
    "a declared key hash is 28 bytes; this compile-time-known value is 4 \
     bytes, so the check can never match"
  in
  (* A declared PubKeyHash read against computed bytes of another width
     refuses: direct, bound, helper and dispatch-arm routes, <>, sha256
     and first-head spellings. *)
  assert_txid_refusal_at ~label:"diag-pkh-concat" ~line:5 ~expect:expect4
    (w32_rewarding_source "b: bytes[`concat(\"ab\";\"cd\")];\n  ok: cred`beneficiary = b;\n  require[\"t\"; ok];");
  assert_txid_refusal_at ~label:"diag-pkh-direct" ~line:4 ~expect:expect4
    (w32_rewarding_source
       "ok: cred`beneficiary = bytes[`concat(\"ab\";\"cd\")];\n  require[\"t\"; ok];");
  assert_txid_refusal_at ~label:"diag-pkh-ne" ~line:4 ~expect:expect4
    (w32_rewarding_source
       "ok: cred`beneficiary <> bytes[`concat(\"ab\";\"cd\")];\n  require[\"t\"; ok];");
  assert_txid_refusal_at ~label:"diag-pkh-helper" ~line:7 ~expect:expect4
    (String.concat "\n"
       [ "/ reward claim policy.";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "h:{[x]";
         "  x";
         " };";
         "claimReward:{[tx;cred]";
         "  ok: cred`beneficiary = h[bytes[`concat(\"ab\";\"cd\")]];";
         "  require[\"t\"; ok];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.rewardingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  claimReward";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_txid_refusal_at ~label:"diag-pkh-sha" ~line:4
    ~expect:
      "a declared key hash is 28 bytes; this compile-time-known value is \
       32 bytes, so the check can never match"
    (w32_rewarding_source
       "ok: cred`beneficiary = sha256[\"abc\"];\n  require[\"t\"; ok];");
  assert_txid_refusal_at ~label:"diag-pkh-first" ~line:4
    ~expect:
      "a declared key hash is 28 bytes; this compile-time-known value is \
       2 bytes, so the check can never match"
    (w32_rewarding_source
       "ok: cred`beneficiary = first[[\"ab\"]];\n  require[\"t\"; ok];");
  (* -O1 refuses the same way on the direct route. *)
  assert_txid_o1_refusal ~label:"diag-pkh-direct-o1" ~line:4 ~expect:expect4
    (w32_rewarding_source
       "ok: cred`beneficiary = bytes[`concat(\"ab\";\"cd\")];\n  require[\"t\"; ok];");
  (* Right-width, ledger-vs-ledger and unknown pairs keep compiling: a
     28-byte concat, a 0x key, the field against itself, and an unknown
     (declared Bytes) field. *)
  assert_check_positive_aux "pkh-concat28-ok"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`concat(\"" ^ String.make 14 'a'
      ^ "\";\"" ^ String.make 14 'b' ^ "\")];\n  require[\"t\"; ok];"));
  assert_check_positive_aux "pkh-key-ok"
    (w32_rewarding_source
       ("ok: cred`beneficiary = 0x" ^ String.make 56 'a' ^ ";\n  require[\"t\"; ok];"));
  assert_check_positive_aux "pkh-ledger-ok"
    (w32_rewarding_source
       "b: cred`beneficiary;\n  ok: b = cred`beneficiary;\n  require[\"t\"; ok];")

let test_diag_len_view_width _ =
  let expect3 =
    "the transaction id is 32 bytes; this compile-time-known length is 3, \
     so the check can never match"
  in
  (* bytes[`len] of the own txid against a wrong bound refuses: direct,
     arithmetic-bound, <>, bound, helper and dispatch-arm routes. *)
  assert_txid_refusal_at ~label:"diag-len-short" ~line:5 ~expect:expect3
    (w32_len_source "n: bytes[`len(o)] = 3;\n  require[\"t\"; n];");
  assert_txid_refusal_at ~label:"diag-len-add" ~line:5 ~expect:expect3
    (w32_len_source "n: bytes[`len(o)] = 1 + 2;\n  require[\"t\"; n];");
  assert_txid_refusal_at ~label:"diag-len-ne" ~line:5 ~expect:expect3
    (w32_len_source "n: bytes[`len(o)] <> 3;\n  require[\"t\"; n];");
  assert_txid_refusal_at ~label:"diag-len-bound" ~line:6 ~expect:expect3
    (w32_len_source "l: bytes[`len(o)];\n  n: l = 3;\n  require[\"t\"; n];");
  assert_txid_refusal_at ~label:"diag-len-helper" ~line:7 ~expect:expect3
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[x]";
         "  bytes[`len(x)]";
         " };";
         "p:{[ctx]";
         "  sp: Spending $ ctx`scriptInfo;";
         "  n: h[field[sp`txOutRef; 0]] = 3;";
         "  require[\"t\"; n];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_txid_refusal_at ~label:"diag-len-arm" ~line:7 ~expect:expect3
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  Go: Constr 0 [];";
         "  sp: Spending $ ctx`scriptInfo;";
         "  on[ctx`redeemer;";
         "     Go: [o: field[sp`txOutRef; 0];";
         "          n: bytes[`len(o)] = 3;";
         "          require[\"t\"; n];];";
         "     other: reject \"x\"];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  (* A declared key hash reads 28 through len too. *)
  assert_txid_refusal_at ~label:"diag-len-pkh" ~line:5
    ~expect:
      "a declared key hash is 28 bytes; this compile-time-known length is \
       3, so the check can never match"
    (w32_rewarding_source
       "b: cred`beneficiary;\n  n: bytes[`len(b)] = 3;\n  require[\"t\"; n];");
  (* -O1 refuses the same way on the direct route. *)
  assert_txid_o1_refusal ~label:"diag-len-short-o1" ~line:5 ~expect:expect3
    (w32_len_source "n: bytes[`len(o)] = 3;\n  require[\"t\"; n];");
  (* The width itself, a literal length, and a user-literal subject keep
     compiling: len is only gated on ledger fields. *)
  assert_check_positive_aux "len-32-ok"
    (w32_len_source "n: bytes[`len(o)] = 32;\n  require[\"t\"; n];");
  assert_check_positive_aux "len-pkh-28-ok"
    (w32_rewarding_source
       "b: cred`beneficiary;\n  n: bytes[`len(b)] = 28;\n  require[\"t\"; n];");
  assert_check_positive_aux "len-literal-ok"
    (w32_any_source "n: bytes[`len(\"abc\")] = 3;\n  require[\"t\"; n];");
  assert_check_positive_aux "len-key-ok"
    (w32_any_source
       ("n: bytes[`len(0x" ^ String.make 56 'a' ^ ")] = 28;\n  require[\"t\"; n];"))

(** Lane 90 r35 (review r33 B1), lane 90 r37 (review r36 B1):
    [bytes[`slice(x;from;to_)]] is the half-open range [from,to), not a
    length. The gate judges [max 0 (min (to-from) (n - max 0 from))]
    bytes (one definition shared with the closed folder and the emitter
    lowering, [Locked_check.slice_result_len], matching pluc's
    take-after-drop law on every sign combination): a [from] past the
    start and a [to] past the operand end refuse with the true width, a
    negative bound resolves the same way (a negative start drops
    nothing, a negative length takes nothing), and a 28-byte slice
    compiles on every fixed-width route. *)
let test_diag_slice_end_index_width _ =
  let a64 = String.make 64 'a' in
  (* Mint policy: slice(A64;2;28) is 26 bytes, slice("abcdef";2;28) is 4
     bytes, slice("abc";0;28) is 3 bytes — all refuse. *)
  assert_txid_refusal_at ~label:"diag-slice-mint-2-28" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 26 \
       bytes, so the check can never match"
    (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";2;28)]"));
  assert_txid_refusal_at ~label:"diag-slice-mint-short-2-28" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 4 \
       bytes, so the check can never match"
    (w32_vec_source "bytes[`slice(\"abcdef\";2;28)]");
  assert_txid_refusal_at ~label:"diag-slice-mint-short-0-28" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 3 \
       bytes, so the check can never match"
    (w32_vec_source "bytes[`slice(\"abc\";0;28)]");
  (* An inverted range slices nothing: 0 bytes refuse. *)
  assert_txid_refusal_at ~label:"diag-slice-mint-inverted" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 0 \
       bytes, so the check can never match"
    (w32_vec_source "bytes[`slice(\"abcdef\";5;2)]");
  (* Lane 90 r37 (review r36 B1): negative bounds resolve through the
     same definition — a negative start drops nothing (the take length
     stays to-from), a negative length takes nothing. slice(A64;-2;1)
     is 3 bytes, slice(A64;5;-1) is 0 bytes: both refuse. *)
  assert_txid_refusal_at ~label:"diag-slice-mint-negfrom" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 3 \
       bytes, so the check can never match"
    (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";-2;1)]"));
  assert_txid_refusal_at ~label:"diag-slice-mint-neglen" ~line:3
    ~expect:
      "a mint policy id is 28 bytes; this compile-time-known value is 0 \
       bytes, so the check can never match"
    (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";5;-1)]"));
  assert_txid_refusal_at ~label:"diag-slice-sig-negfrom" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 3 bytes, so the check can never match"
    (w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";-2;1)]"));
  assert_txid_refusal_at ~label:"diag-slice-sig-neglen" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 0 bytes, so the check can never match"
    (w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";5;-1)]"));
  assert_txid_refusal_at ~label:"diag-slice-pkh-negfrom" ~line:4
    ~expect:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 3 bytes, so the check can never match"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(\"" ^ a64 ^ "\";-2;1)];\n  require[\"t\"; ok];"));
  (* The negative-bound control stays live: slice(A64;-2;26) is 28
     bytes and compiles on the mint route at default and -O1. *)
  assert_check_positive_aux "slice-mint-negfrom-28-ok"
    (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";-2;26)]"));
  ignore
    (compile_o1 ~label:"diag-slice-mint-negfrom-28-o1"
       (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";-2;26)]")));
  (* A 28-byte slice compiles: slice(A64;2;30), on the mint route at
     default and -O1. *)
  assert_check_positive_aux "slice-mint-2-30-ok"
    (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";2;30)]"));
  ignore
    (compile_o1 ~label:"diag-slice-mint-2-30-o1"
       (w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";2;30)]")));
  (* Signatory needle: 26 refuses, 28 compiles. *)
  assert_txid_refusal_at ~label:"diag-slice-sig-2-28" ~line:4
    ~expect:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 26 bytes, so the check can never match"
    (w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";2;28)]"));
  assert_check_positive_aux "slice-sig-2-30-ok"
    (w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";2;30)]"));
  (* Declared key hash: 26 refuses, 28 compiles. *)
  assert_txid_refusal_at ~label:"diag-slice-pkh-2-28" ~line:4
    ~expect:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 26 bytes, so the check can never match"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(\"" ^ a64 ^ "\";2;28)];\n  require[\"t\"; ok];"));
  assert_check_positive_aux "slice-pkh-2-30-ok"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(\"" ^ a64 ^ "\";2;30)];\n  require[\"t\"; ok];"))

let test_diag_slice_corner_table _ =
  (* Lane 90 r37 (review r36 B1): the slice corner table — folder =
     emitter = pluc on every sign combination, including negatives.
     Each row compiles a closed R1 program comparing the slice against
     the hardcoded take-after-drop literal: the compile warns (the
     folder folds the closed policy exactly), and the pinned pluc
     accepts the artifact on the unit argument (the emitter lowers
     what the folder folded). The checker analysis on the same corners
     is pinned by the refusal widths above ([diag-slice-*-negfrom],
     [diag-slice-*-neglen], [diag-slice-mint-negfrom-28-ok]) and by the
     R1 warning battery. *)
  let pluc_path =
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
  in
  if not (Sys.file_exists pluc_path) then
    skip_if true ("slice corner table: pinned pluc missing: " ^ pluc_path);
  let r1_warns ~label src =
    match compile_auto ~path:(label ^ ".karda") src with
    | Ok outcome ->
        assert_bool
          (label ^ ": exactly one KARD-W001")
          (List.length
             (List.filter
                (fun (d : Diagnostic.t) ->
                  String.equal d.Diagnostic.code "KARD-W001")
                outcome.diagnostics)
          = 1);
        (match outcome.artifacts with
        | Some arts -> arts.Backend_artifacts.uplc_text
        | None -> assert_failure (label ^ ": no artifacts"))
    | Error message ->
        assert_failure (label ^ ": refused: " ^ message)
  in
  let pluc_accept ~label uplc =
    let prog_path = Filename.temp_file "karda_slice_corner_" ".uplc" in
    let oc = open_out_bin prog_path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr oc)
      (fun () -> output_string oc uplc);
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove prog_path with Sys_error _ -> ()))
      (fun () ->
        let rc =
          Sys.command
            (Printf.sprintf "%s %s --arg '(con unit ())' >/dev/null 2>&1"
               pluc_path (Filename.quote prog_path))
        in
        assert_equal ~msg:(label ^ ": pluc accepts") 0 rc)
  in
  let corners =
    [ (* (operand bytes, from, to, expected length) *)
      (7, -2, 3, 5);
      (7, 2, -1, 0);
      (7, 0, 0, 0);
      (7, 0, 7, 7);
      (7, 0, 70, 7);
      (7, 5, 2, 0);
      (7, -5, -2, 3);
      (7, -5, 105, 7);
      (7, 7, 7, 0);
      (7, 3, 3, 0);
      (7, -2, 1, 3);
      (64, -2, 1, 3);
      (64, 5, -1, 0);
      (64, -2, 26, 28);
      (64, 2, 30, 28);
      (64, 2, 28, 26);
      (64, 36, 64, 28);
      (64, 36, 100, 28);
      (64, 60, 100, 4);
      (64, 70, 98, 0);
      (64, 0, 0, 0);
      (9, -1, 3, 4) ]
  in
  List.iter
    (fun (n, from, to_, expect) ->
      let label =
        Printf.sprintf "slice-corner-n%d-%d-%d" n from to_
      in
      let operand = String.make n 'a' in
      let expect_lit = String.make expect 'a' in
      let src =
        Printf.sprintf
          "imports:`PlutusV3;\nalwaysAccept:{[] bytes[`slice(\"%s\";%d;%d)]=\"%s\"};\ncompiledValidator:PlutusV3.validator[alwaysAccept];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
          operand from to_ expect_lit
      in
      let uplc = r1_warns ~label src in
      pluc_accept ~label uplc)
    corners

(** Lane 90 r38 (review r37 B1): bound arithmetic in [Z], out-of-range
    bounds fault. The checker rows: [slice(A28;-2;MAXI)] is the 28-byte
    identity (MAXI - -2 = 2^62+1 fits the builtin's integer range) and
    compiles in every key slot; a start or length outside the signed
    64-bit range ([2147483648 * 2147483648 * 2] = 2^63,
    [MAXI + MAXI + 2] = 2^63, [2^63 + 28]) faults at runtime, so the
    dead check refuses located — exactly as the pinned pluc evaluates
    [sliceByteString]. The R1 rows pin the folder: a faulting slice
    folds silent (no [KARD-W001]) and rejects under pluc, while a
    program lambda shadowing [sha256]/[sha3_256] folds as the program
    defines it ([KARD-W001] present, pluc accepts). *)
let test_diag_slice_overflow_r38 _ =
  let a28 = String.make 28 'a' in
  let a64 = String.make 64 'a' in
  let maxi = "4611686018427387903" in
  let wrap = "2147483648 * 2147483648 * 2" in
  (* Live: slice(A28;-2;MAXI) is the 28-byte identity — compiles at
     default and -O1 in the signatory slot. *)
  let live_sig =
    w32_sig_source ("bytes[`slice(\"" ^ a28 ^ "\";-2;" ^ maxi ^ ")]")
  in
  assert_check_positive_aux "slice-overflow-live-sig" live_sig;
  ignore (compile_o1 ~label:"slice-overflow-live-sig" live_sig);
  (* Live: the 0x-key twin compiles too. *)
  let live_0x =
    w32_sig_source
      ("bytes[`slice(0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3;-1;"
     ^ maxi ^ ")]")
  in
  assert_check_positive_aux "slice-overflow-live-0x" live_0x;
  ignore (compile_o1 ~label:"slice-overflow-live-0x" live_0x);
  (* Dead: 2^63 start faults — refuses located at default and -O1. *)
  let dead_sig =
    w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";" ^ wrap ^ ";28)]")
  in
  assert_txid_refusal_at ~label:"slice-overflow-dead-sig" ~line:4
    ~expect:"faults at runtime" dead_sig;
  assert_txid_o1_refusal ~label:"slice-overflow-dead-sig" ~line:4
    ~expect:"faults at runtime" dead_sig;
  (* Dead: the bound-variable twin (from = MAXI + MAXI + 2 = 2^63). *)
  let dead_add =
    w32_any_source
      ("f: " ^ maxi ^ " + " ^ maxi ^ " + 2;\n  c: bytes[`slice(\"" ^ a64
     ^ "\";f;f + 28)];\n  ok: c in ctx`tx`signatories;\n  require[\"t\"; ok];")
  in
  assert_txid_refusal_at ~label:"slice-overflow-dead-add" ~line:5
    ~expect:"faults at runtime" dead_add;
  assert_txid_o1_refusal ~label:"slice-overflow-dead-add" ~line:5
    ~expect:"faults at runtime" dead_add;
  (* Dead: the declared-key twin refuses located. *)
  let dead_pkh =
    w32_rewarding_source
      ("ok: cred`beneficiary = bytes[`slice(\"" ^ a64 ^ "\";" ^ wrap
     ^ ";28)];\n  require[\"t\"; ok];")
  in
  assert_txid_refusal_at ~label:"slice-overflow-dead-pkh" ~line:4
    ~expect:"faults at runtime" dead_pkh;
  (* Dead: the paid-to twin refuses with the key-slot code. *)
  let dead_paid_src =
    w32_any_source
      ("paid: ctx`tx[`outputs;`paid_to(bytes[`slice(\"" ^ a64 ^ "\";" ^ wrap
     ^ ";28)])];\n  ok: paid >= 40;\n  require[\"t\"; ok];")
  in
  assert_refusal ~label:"slice-overflow-dead-paid" ~code:"KARD-E2827"
    ~contains:"faults at runtime" dead_paid_src;
  (* Dead: a 2^63 + 28 length bound is known (not unknown) and refuses;
     both [=] (never matches) and [<>] (never fails). *)
  let len_body op =
    "n: bytes[`len(cred`beneficiary)] " ^ op ^ " " ^ wrap ^ " + 28;\n  require[\"t\"; n];"
  in
  assert_txid_refusal_at ~label:"slice-overflow-len-eq" ~line:4
    ~expect:"this compile-time-known length is 9223372036854775836"
    (w32_rewarding_source (len_body "="));
  assert_txid_refusal_at ~label:"slice-overflow-len-ne" ~line:4
    ~expect:"this compile-time-known length is 9223372036854775836"
    (w32_rewarding_source (len_body "<>"));
  (* Dead: a len view over a faulting slice faults too. *)
  let len_fault =
    w32_rewarding_source
      ("n: bytes[`len(bytes[`slice(\"" ^ a64 ^ "\";" ^ wrap
       ^ ";28)])] = 28;\n  require[\"t\"; n];")
  in
  assert_txid_refusal_at ~label:"slice-overflow-len-fault" ~line:4
    ~expect:"faults at runtime" len_fault

(** Lane 90 r39 (review r38 B1): the fault rule composes. A [len] /
    [at] / [int] view of a faulting slice used inside a bound is itself
    a fault, and a slice of a ledger/datum value with
    compile-time-known out-of-range bounds is a fault — never
    "unknown". Every row below refuses located (KARD-E2823) at default
    and -O1; the live twins still compile at both levels. *)
let test_diag_slice_nested_fault_r39 _ =
  let a28 = String.make 28 'a' in
  let a64 = String.make 64 'a' in
  let wrap = "2147483648 * 2147483648 * 2" in
  let fault_slice = "bytes[`slice(\"" ^ a64 ^ "\";" ^ wrap ^ ";1)]" in
  let views =
    [ ("len", "bytes[`len(" ^ fault_slice ^ ")]");
      ("at", "bytes[`at(" ^ fault_slice ^ ";0)]");
      ("int", "bytes[`int(" ^ fault_slice ^ ")]") ]
  in
  (* A len/at/int view of a faulting slice inside a bound faults the
     bound: the signatory-membership twin. *)
  List.iter
    (fun (tag, view) ->
      let src =
        w32_sig_source
          ("bytes[`slice(\"" ^ a28 ^ "\";0;28 + " ^ view ^ ")]")
      in
      let label = "slice-nested-fault-sig-" ^ tag in
      assert_txid_refusal_at ~label ~line:4 ~expect:"faults at runtime"
        src;
      assert_txid_o1_refusal ~label ~line:4 ~expect:"faults at runtime"
        src)
    views;
  (* The declared-key twin. *)
  List.iter
    (fun (tag, view) ->
      let src =
        w32_rewarding_source
          ("ok: cred`beneficiary = bytes[`slice(\"" ^ a28 ^ "\";0;28 + "
         ^ view ^ ")];\n  require[\"t\"; ok];")
      in
      let label = "slice-nested-fault-pkh-" ^ tag in
      assert_txid_refusal_at ~label ~line:4 ~expect:"faults at runtime"
        src;
      assert_txid_o1_refusal ~label ~line:4 ~expect:"faults at runtime"
        src)
    views;
  (* The len-comparison twin: [len(ledger)] = 28 + faulting view. *)
  List.iter
    (fun (tag, view) ->
      let src =
        w32_rewarding_source
          ("n: bytes[`len(cred`beneficiary)] = 28 + " ^ view
         ^ ";\n  require[\"t\"; n];")
      in
      let label = "slice-nested-fault-len-" ^ tag in
      assert_txid_refusal_at ~label ~line:4 ~expect:"faults at runtime"
        src;
      assert_txid_o1_refusal ~label ~line:4 ~expect:"faults at runtime"
        src)
    views;
  (* A slice of a ledger value with out-of-range bounds faults whatever
     the operand is. *)
  let ledger_slice =
    "bytes[`slice(cred`beneficiary;" ^ wrap ^ ";28)]"
  in
  let ledger_sig =
    w32_rewarding_source
      ("ok: " ^ ledger_slice ^ " in tx`signatories;\n  require[\"t\"; ok];")
  in
  assert_txid_refusal_at ~label:"slice-nested-fault-ledger-sig" ~line:4
    ~expect:"faults at runtime" ledger_sig;
  assert_txid_o1_refusal ~label:"slice-nested-fault-ledger-sig" ~line:4
    ~expect:"faults at runtime" ledger_sig;
  let ledger_pkh =
    w32_rewarding_source
      ("ok: cred`beneficiary = " ^ ledger_slice
     ^ ";\n  require[\"t\"; ok];")
  in
  assert_txid_refusal_at ~label:"slice-nested-fault-ledger-pkh" ~line:4
    ~expect:"faults at runtime" ledger_pkh;
  assert_txid_o1_refusal ~label:"slice-nested-fault-ledger-pkh" ~line:4
    ~expect:"faults at runtime" ledger_pkh;
  (* Live twins: in-range bounds on a ledger read still compile. *)
  let live_ledger =
    w32_rewarding_source
      "ok: bytes[`slice(cred`beneficiary;0;28)] in tx`signatories;\n  require[\"t\"; ok];"
  in
  assert_check_positive_aux "slice-nested-fault-live-ledger" live_ledger;
  ignore (compile_o1 ~label:"slice-nested-fault-live-ledger" live_ledger);
  let live_known =
    w32_sig_source
      ("bytes[`slice(\"" ^ a28 ^ "\";0;28 + bytes[`len(\"" ^ a28
     ^ "\")])]")
  in
  assert_check_positive_aux "slice-nested-fault-live-known" live_known;
  ignore (compile_o1 ~label:"slice-nested-fault-live-known" live_known)

(** Lane 90 r40 (review r39 B1): ONE fault rule for every byte/int
    operator. A faulting slice SUBJECT is itself a fault even when a
    bound is unknown (r39 dropped r38's [Fault]-operand-first arm); a
    ledger slice whose KNOWN start is outside Int64 is a fault with the
    other bound unknown; [at] with a known out-of-range index is a
    fault. Every row below refuses located (KARD-E2823) at default and
    -O1; the live twins still compile at both levels. *)
let test_diag_slice_fault_r40 _ =
  let a28 = String.make 28 'a' in
  let a64 = String.make 64 'a' in
  let huge = "2147483648 * 2147483648 * 2" in
  let below_min = "-9223372036854775809" in
  let lenb = "bytes[`len(cred`beneficiary)]" in
  let fs = "bytes[`slice(\"" ^ a64 ^ "\";" ^ huge ^ ";28)]" in
  let refuse_both ?(line = 4) ~label src =
    assert_txid_refusal_at ~label ~line ~expect:"faults at runtime" src;
    assert_txid_o1_refusal ~label ~line ~expect:"faults at runtime" src
  in
  (* Faulting subject with an unknown bound (the r38 rule r39 dropped). *)
  refuse_both ~label:"slice-fault-r40-subj-sig-unkto"
    (w32_rewarding_source
       ("require[\"t\"; bytes[`slice(" ^ fs ^ ";0;" ^ lenb ^ ")] in tx`signatories];"));
  refuse_both ~label:"slice-fault-r40-subj-sig-unkfrom"
    (w32_rewarding_source
       ("require[\"t\"; bytes[`slice(" ^ fs ^ ";" ^ lenb ^ " * 0;28)] in tx`signatories];"));
  refuse_both ~label:"slice-fault-r40-subj-pkh-unkto"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(" ^ fs ^ ";0;" ^ lenb
        ^ ")];\n  require[\"t\"; ok];"));
  refuse_both ~label:"slice-fault-r40-subj-pkh-unkboth"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(" ^ fs ^ ";" ^ lenb ^ " * 0;"
        ^ lenb ^ ")];\n  require[\"t\"; ok];"));
  refuse_both ~label:"slice-fault-r40-subj-len-unkto"
    (w32_rewarding_source
       ("n: " ^ lenb ^ " = bytes[`len(bytes[`slice(" ^ fs ^ ";0;" ^ lenb
        ^ ")])];\n  require[\"t\"; n];"));
  refuse_both ~label:"slice-fault-r40-subj-bound-unkto" ~line:5
    (w32_rewarding_source
       ("c: bytes[`slice(" ^ fs ^ ";0;" ^ lenb ^ ")];\n  require[\"t\"; c in tx`signatories];"));
  refuse_both ~label:"slice-fault-r40-subj-txid-unkto"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(bytes[`slice(\"" ^ a64 ^ "\";"
        ^ huge ^ ";32)];0;" ^ lenb ^ ")];\n  require[\"t\"; ok];"));
  (* Ledger operand: known start outside Int64, other bound unknown. *)
  refuse_both ~label:"slice-fault-r40-ledger-sig-ffrom-unkto"
    (w32_rewarding_source
       ("require[\"t\"; bytes[`slice(cred`beneficiary;" ^ huge ^ ";" ^ lenb
        ^ ")] in tx`signatories];"));
  refuse_both ~label:"slice-fault-r40-ledger-pkh-ffrom-unkto"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(cred`beneficiary;" ^ huge ^ ";"
        ^ lenb ^ ")];\n  require[\"t\"; ok];"));
  refuse_both ~label:"slice-fault-r40-ledger-pkh-belowmin-unkto"
    (w32_rewarding_source
       ("ok: cred`beneficiary = bytes[`slice(cred`beneficiary;" ^ below_min
        ^ ";" ^ lenb ^ ")];\n  require[\"t\"; ok];"));
  (* [at] with a known out-of-range index on a known-width subject. *)
  List.iter
    (fun (tag, idx) ->
      refuse_both ~label:("slice-fault-r40-at-sig-" ^ tag)
        (w32_sig_source
           ("bytes[`slice(\"" ^ a28 ^ "\";0;28 + 0 * bytes[`at(\"" ^ a28
            ^ "\";" ^ idx ^ ")])]"));
      refuse_both ~label:("slice-fault-r40-at-len-" ^ tag)
        (w32_rewarding_source
           ("n: " ^ lenb ^ " = 28 + 0 * bytes[`at(\"" ^ a28 ^ "\";" ^ idx
            ^ ")];\n  require[\"t\"; n];")))
    [ ("oob", "28"); ("neg", "-1"); ("huge", huge) ];
  (* [at] with a known negative index on an unknown-width subject. *)
  refuse_both ~label:"slice-fault-r40-at-ledger-neg"
    (w32_rewarding_source
       ("n: " ^ lenb ^ " = 28 + 0 * bytes[`at(cred`beneficiary;-1)];\n  require[\"t\"; n];"));
  (* Live twins: unknown bounds on a live slice, in-range [at]. *)
  let live_twin =
    w32_rewarding_source
      ("ok: cred`beneficiary = bytes[`slice(bytes[`slice(\"" ^ a28
       ^ "\";-9223372036854775808;-9223372036854775780)];0;" ^ lenb
       ^ ")];\n  require[\"t\"; ok];")
  in
  assert_check_positive_aux "slice-fault-r40-live-twin" live_twin;
  ignore (compile_o1 ~label:"slice-fault-r40-live-twin" live_twin);
  let live_ledger =
    w32_rewarding_source
      ("ok: cred`beneficiary = bytes[`slice(cred`beneficiary;0;9223372036854775807)];\n  require[\"t\"; ok];")
  in
  assert_check_positive_aux "slice-fault-r40-live-ledger" live_ledger;
  ignore (compile_o1 ~label:"slice-fault-r40-live-ledger" live_ledger);
  let live_at =
    w32_sig_source
      ("bytes[`slice(\"" ^ a28 ^ "\";0;28 + 0 * bytes[`at(\"" ^ a28
       ^ "\";27)])]")
  in
  assert_check_positive_aux "slice-fault-r40-live-at" live_at;
  ignore (compile_o1 ~label:"slice-fault-r40-live-at" live_at)

(** Lane 90 r41 (review r40 B1): a known [bytes[`at]] index outside the
    builtin's integer range is a fault on an Unknown-width (ledger)
    subject too, matching the slice-start rule. The three dead probes
    below refuse located (KARD-E2823) at default and -O1 (the check leg
    drives the same [Surface.compile_auto] route as default); the live
    twins — in-range indices 27 and 0, and the huge-but-fitting max-Int64
    index — still compile at both levels. The live twins' accept verdicts
    ([Rewarding(a28)] and [Rewarding(K)]) and the max64 reject-everywhere
    verdict are verified with the pinned pluc (see the r41 report). *)
let test_diag_slice_fault_r41 _ =
  let at_len idx =
    w32_rewarding_source
      ("require[\"t\"; bytes[`len(cred`beneficiary)] = 28 + 0 * \
        bytes[`at(cred`beneficiary;" ^ idx ^ ")]];")
  in
  let refuse_both ~label src =
    assert_txid_refusal_at ~label ~line:4 ~expect:"faults at runtime" src;
    assert_txid_o1_refusal ~label ~line:4 ~expect:"faults at runtime" src
  in
  (* Dead: known index >= 2^63 as an expression, as a literal, and 2^64. *)
  refuse_both ~label:"slice-fault-r41-at-ledger-2p63"
    (at_len "2147483648 * 2147483648 * 2");
  refuse_both ~label:"slice-fault-r41-at-ledger-2p63-lit"
    (at_len "9223372036854775808");
  refuse_both ~label:"slice-fault-r41-at-ledger-2p64"
    (at_len "18446744073709551616");
  (* Live: in-range indices and the max-Int64 index still compile. *)
  List.iter
    (fun (tag, idx) ->
      let src = at_len idx in
      assert_check_positive_aux ("slice-fault-r41-live-at-" ^ tag) src;
      ignore (compile_o1 ~label:("slice-fault-r41-live-at-" ^ tag) src))
    [ ("27", "27"); ("0", "0"); ("max64", "9223372036854775807") ]

(** Lane 90 r38 (review r37 B1): the R1 folder rows — faulting slices
    fold silent and reject under pluc; shadowing lambdas fold as the
    program defines them. *)
let test_r1_slice_fault_and_shadow_r38 _ =
  let pluc_path =
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
  in
  if not (Sys.file_exists pluc_path) then
    skip_if true ("r38 fold rows: pinned pluc missing: " ^ pluc_path);
  let w001_count ~label src =
    match compile_auto ~path:(label ^ ".karda") src with
    | Error message -> assert_failure (label ^ ": refused: " ^ message)
    | Ok outcome ->
        let n =
          List.length
            (List.filter
               (fun (d : Diagnostic.t) ->
                 String.equal d.Diagnostic.code "KARD-W001")
               outcome.diagnostics)
        in
        (match outcome.artifacts with
        | Some arts -> (n, arts.Backend_artifacts.uplc_text)
        | None -> assert_failure (label ^ ": no artifacts"))
  in
  let pluc_run ~label:_ uplc =
    let prog_path = Filename.temp_file "karda_r38_" ".uplc" in
    let oc = open_out_bin prog_path in
    Fun.protect
      ~finally:(fun () -> close_out_noerr oc)
      (fun () -> output_string oc uplc);
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove prog_path with Sys_error _ -> ()))
      (fun () ->
        Sys.command
          (Printf.sprintf "%s %s --arg '(con unit ())' >/dev/null 2>&1"
             pluc_path (Filename.quote prog_path)))
  in
  let closed body =
    Printf.sprintf
      "imports:`PlutusV3;\na:{[] %s};\ncompiledValidator:PlutusV3.validator[a];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
      body
  in
  (* The live identity through the fault boundary: slice(A28;-2;MAXI)
     is A28 — warns, and pluc accepts. *)
  let a28 = String.make 28 'a' in
  let live_body =
    Printf.sprintf "bytes[`slice(\"%s\";-2;4611686018427387903)]=\"%s\"" a28
      a28
  in
  let n_live, uplc_live = w001_count ~label:"r38-live" (closed live_body) in
  assert_equal ~msg:"live identity warns" 1 n_live;
  assert_equal ~msg:"live identity: pluc accepts" 0
    (pluc_run ~label:"r38-live" uplc_live);
  (* The fault: a 2^63 start faults — silent, and pluc rejects. *)
  let fault_body =
    "bytes[`slice(\"abcdefg\";2147483648 * 2147483648 * 2;3)] = \"\""
  in
  let n_fault, uplc_fault =
    w001_count ~label:"r38-fault" (closed fault_body)
  in
  assert_equal ~msg:"faulting slice is silent" 0 n_fault;
  assert_bool "faulting slice: pluc rejects"
    (pluc_run ~label:"r38-fault" uplc_fault <> 0);
  (* A program lambda shadowing sha3_256 folds as the program defines
     it — warns, and pluc accepts. The sha256 twin behaves the same. *)
  List.iter
    (fun prim ->
      let shadow_src =
        Printf.sprintf "imports:`PlutusV3;\n%s:{[x] x};\na:{[] %s[\"abc\"] = \"abc\"};\ncompiledValidator:PlutusV3.validator[a];\nPlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"
          prim prim
      in
      let n, uplc = w001_count ~label:("r38-shadow-" ^ prim) shadow_src in
      assert_equal ~msg:(prim ^ " shadow warns") 1 n;
      assert_equal ~msg:(prim ^ " shadow: pluc accepts") 0
        (pluc_run ~label:("r38-shadow-" ^ prim) uplc))
    [ "sha3_256"; "sha256" ]

let test_diag_key_slot_abstract_value _ =
  (* Lane 90 r35 (review r33 B2): key slots and fixed widths run on the
     abstract value, not the literal syntax. Every spelling below refuses
     located at default: bound names, helper results, dispatch-arm
     bindings, [first] heads and computed bytes (concat/sha256/slice) in
     needles and paid_to keys, lists of declared keys against the
     signatories, and [len] of a declared key against a wrong bound. Real
     keys, declared key params and ledger reads keep compiling, as does a
     28-byte computed value (bytewise, as before). *)
  let a64 = String.make 64 'a' in
  let paid_src key =
    w32_any_source
      ("paid: ctx`tx[`outputs;`paid_to(" ^ key ^ ")];\n  ok: paid >= 40;\n  require[\"t\"; ok];")
  in
  let paid_key_3 = "this compile-time-known key is 3 bytes, not 28" in
  (* paid_to filter key: first head, concat, sha256, slice, bound first,
     helper concat. *)
  assert_refusal ~label:"diag-paidto-first" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src "first[[\"ben\"]]");
  assert_refusal ~label:"diag-paidto-cat" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src "bytes[`concat(\"be\";\"n\")]");
  assert_refusal ~label:"diag-paidto-sha" ~code:"KARD-E2827"
    ~contains:"this compile-time-known key is 32 bytes, not 28"
    (paid_src "sha256[\"abc\"]");
  assert_refusal ~label:"diag-paidto-slice" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src ("bytes[`slice(\"" ^ a64 ^ "\";0;3)]"));
  assert_refusal ~label:"diag-paidto-bound-first" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (w32_any_source
       ("k: first[[\"ben\"]];\n  paid: ctx`tx[`outputs;`paid_to(k)];\n  ok: paid >= 40;\n  require[\"t\"; ok];"));
  assert_refusal ~label:"diag-paidto-helper-cat" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[x] x};";
         "p:{[ctx]";
         "  require[\"t\"; ctx`tx[`outputs;`paid_to(h[bytes[`concat(\"be\";\"n\")]])] >= 40];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  (* Lane 90 r37 (review r36 B2): a two-level [first] is the same dead
     key through every spelling — direct, bound, and helper-wrapped —
     because the width analysis recurses on the abstract value. *)
  assert_refusal ~label:"diag-paidto-first2" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src "first[[first[[\"ben\"]]]]");
  assert_refusal ~label:"diag-paidto-first2-bound" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (w32_any_source
       ("k: first[[\"ben\"]];\n  j: first[[k]];\n  paid: ctx`tx[`outputs;`paid_to(j)];\n  ok: paid >= 40;\n  require[\"t\"; ok];"));
  assert_refusal ~label:"diag-paidto-first2-helper" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[x] first[[x]]};";
         "p:{[ctx]";
         "  require[\"t\"; ctx`tx[`outputs;`paid_to(h[first[[\"ben\"]]])] >= 40];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_refusal ~label:"diag-paidto-first2-cat" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src
       "first[[first[[bytes[`concat(\"be\";\"n\")]]]]]");
  (* A quoted string bound to a name keeps the FAM-2 key message. *)
  assert_refusal ~label:"diag-paidto-bound-str" ~code:"KARD-E2827"
    ~contains:"a quoted string, not a key"
    (w32_any_source
       ("k: \"ben\";\n  paid: ctx`tx[`outputs;`paid_to(k)];\n  ok: paid >= 40;\n  require[\"t\"; ok];"));
  (* A 28-byte computed key keeps filtering bytewise. *)
  assert_check_positive_aux "paidto-concat28-ok"
    (paid_src
       ("bytes[`concat(\"" ^ String.make 14 'a' ^ "\";\"" ^ String.make 14 'a'
      ^ "\")]"));
  (* Needle lists against the signatories: bound names, helper result,
     dispatch-arm binding, first head, concat, sha256, slice. *)
  let needle_3 = "this compile-time-known needle is 3 bytes, not 28" in
  assert_refusal ~label:"diag-needle-two-bound" ~code:"KARD-E2825"
    ~contains:"a quoted string in this list"
    (w32_any_source
       ("a: \"ben\";\n  b: \"bob\";\n  require[\"t\"; &/ ([a; b] in ctx`tx`signatories)];\n  1b;"));
  assert_refusal ~label:"diag-needle-helper" ~code:"KARD-E2825"
    ~contains:"a quoted string in this list"
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "h:{[x]";
         "  x";
         " };";
         "p:{[ctx]";
         "  require[\"t\"; &/ ([h[\"ben\"]] in ctx`tx`signatories)];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_refusal ~label:"diag-needle-arm-bound" ~code:"KARD-E2825"
    ~contains:"a quoted string in this list"
    (String.concat "\n"
       [ "imports:`PlutusV3;";
         "p:{[ctx]";
         "  Go: Constr 0 [];";
         "  a: \"ben\";";
         "  on[ctx`redeemer; Go: [require[\"t\"; &/ ([a] in ctx`tx`signatories)];]; other: reject \"x\"];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]);
  assert_refusal ~label:"diag-needle-first" ~code:"KARD-E2825"
    ~contains:needle_3
    (w32_any_source
       "require[\"t\"; &/ ([first[[\"ben\"]]] in ctx`tx`signatories)];\n  1b;");
  assert_refusal ~label:"diag-needle-cat" ~code:"KARD-E2825"
    ~contains:needle_3
    (w32_any_source
       "require[\"t\"; &/ ([bytes[`concat(\"be\";\"n\")]] in ctx`tx`signatories)];\n  1b;");
  assert_refusal ~label:"diag-needle-sha" ~code:"KARD-E2825"
    ~contains:"this compile-time-known needle is 32 bytes, not 28"
    (w32_any_source
       "require[\"t\"; &/ ([sha256[\"abc\"]] in ctx`tx`signatories)];\n  1b;");
  assert_refusal ~label:"diag-needle-slice" ~code:"KARD-E2825"
    ~contains:needle_3
    (w32_any_source
       ("require[\"t\"; &/ ([bytes[`slice(\"" ^ a64
      ^ "\";0;3)]] in ctx`tx`signatories)];\n  1b;"));
  assert_refusal ~label:"diag-needle-bound-cat" ~code:"KARD-E2825"
    ~contains:"this compile-time-known needle is 4 bytes, not 28"
    (w32_any_source
       ("c: bytes[`concat(\"ab\";\"cd\")];\n  require[\"t\"; &/ ([c] in ctx`tx`signatories)];\n  1b;"));
  (* Lane 90 r37 (review r36 B2): two-level [first] needles are dead at
     every depth — direct, bound-list-headed, and scalar. *)
  assert_refusal ~label:"diag-needle-first2" ~code:"KARD-E2825"
    ~contains:needle_3
    (w32_any_source
       "require[\"t\"; &/ ([first[[first[[\"ben\"]]]]] in ctx`tx`signatories)];\n  1b;");
  assert_refusal ~label:"diag-needle-first2-scalar" ~code:"KARD-E2823"
    ~contains:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 3 bytes, so the check can never match"
    (w32_any_source
       ("c: first[[first[[\"ben\"]]]];\n  ok: c in ctx`tx`signatories;\n  require[\"t\"; ok];"));
  assert_refusal ~label:"diag-needle-first2-bound-list" ~code:"KARD-E2823"
    ~contains:
      "a transaction signatory is 28 bytes; this compile-time-known \
       value is 3 bytes, so the check can never match"
    (w32_any_source
       ("l: [first[[\"ben\"]]];\n  ok: first[l] in ctx`tx`signatories;\n  require[\"t\"; ok];"));
  (* A list with a live element keeps comparing: a 28-byte computed
     needle next to a dead one is not a dead check. *)
  assert_check_positive_aux "needle-live-mixed-ok"
    (w32_any_source
       ("require[\"t\"; &/ ([bytes[`concat(\"" ^ String.make 14 'a'
      ^ "\";\"" ^ String.make 14 'a' ^ "\")]; \"ben\"] in ctx`tx`signatories)];\n  1b;"));
  (* Scalar needles against a declared-key haystack: concat, sha256,
     bound and helper spellings refuse with the width code. *)
  let pkh_3 = "a declared key hash is 28 bytes; this compile-time-known value is 3 bytes" in
  assert_refusal ~label:"diag-pkhlist-cat" ~code:"KARD-E2823"
    ~contains:pkh_3
    (w32_rewarding_source
       "require[\"t\"; bytes[`concat(\"be\";\"n\")] in [cred`beneficiary]];\n  1b;");
  assert_refusal ~label:"diag-pkhlist-sha" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known value is 32 bytes"
    (w32_rewarding_source
       "require[\"t\"; sha256[\"abc\"] in [cred`beneficiary]];\n  1b;");
  assert_refusal ~label:"diag-pkhlist-bound" ~code:"KARD-E2825"
    ~contains:"a quoted string in this list"
    (w32_rewarding_source
       "a: \"ben\";\n  require[\"t\"; &/ ([a] in [cred`beneficiary])];\n  1b;");
  assert_refusal ~label:"diag-pkhlist-bound-cat" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known value is 4 bytes"
    (w32_rewarding_source
       "c: bytes[`concat(\"ab\";\"cd\")];\n  require[\"t\"; c in [cred`beneficiary]];\n  1b;");
  (* Lane 90 r37 (review r36 B2): the same dead widths refuse through
     two [first] levels against a declared key — scalar equality,
     rewarding credential, and mint policy. *)
  assert_refusal ~label:"diag-pkhlist-first2" ~code:"KARD-E2823"
    ~contains:pkh_3
    (w32_rewarding_source
       "require[\"t\"; first[[first[[\"ben\"]]]] in [cred`beneficiary]];\n  1b;");
  assert_refusal ~label:"diag-pkhlist-first2-cat" ~code:"KARD-E2823"
    ~contains:pkh_3
    (w32_rewarding_source
       "require[\"t\"; first[[first[[bytes[`concat(\"be\";\"n\")]]]]] in [cred`beneficiary]];\n  1b;");
  assert_refusal ~label:"diag-pkh-first2-cat" ~code:"KARD-E2823"
    ~contains:pkh_3
    (w32_rewarding_source
       "ok: cred`beneficiary = first[[first[[bytes[`concat(\"be\";\"n\")]]]]];\n  require[\"t\"; ok];");
  assert_refusal ~label:"diag-mint-first2-cat" ~code:"KARD-E2823"
    ~contains:
      "a mint policy id is 28 bytes; this compile-time-known value is 3 \
       bytes, so the check can never match"
    (w32_vec_source "first[[first[[bytes[`concat(\"be\";\"n\")]]]]] ");
  (* Lane 90 r37 (review r36 B2): a haystack holding a 0x key is a
     28-byte slot — a 0x literal is exactly 28 bytes by parse, so a
     known needle of another width can never match. The mixed
     declared-key/0x haystack judges the same way. *)
  assert_refusal ~label:"diag-haystack-0x-cat" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 3 bytes, so the check can never match"
    (w32_any_source
       ("require[\"t\"; bytes[`concat(\"be\";\"n\")] in [0x" ^ String.make 56 'a'
      ^ "]];\n  1b;"));
  assert_refusal ~label:"diag-haystack-0x-sha" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 32 bytes, so the check can never match"
    (w32_any_source
       ("require[\"t\"; sha256[\"abc\"] in [0x" ^ String.make 56 'a' ^ "; 0x"
      ^ String.make 56 'b' ^ "]];\n  1b;"));
  assert_refusal ~label:"diag-haystack-0x-bound" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 3 bytes, so the check can never match"
    (w32_any_source
       ("l: [0x" ^ String.make 56 'a'
      ^ "];\n  require[\"t\"; bytes[`concat(\"be\";\"n\")] in l];\n  1b;"));
  (* Lane 90 r37 (review r36 B2): the mixed declared-key/0x haystack
     under spending, and a two-level [first] against a declared datum
     key — both refuse with the width code. *)
  let spending_pkh_source body =
    String.concat "\n"
      [ "imports:`PlutusV3`BeneficiaryDatumV1;";
        "p:{[tx;datum]";
        "  " ^ body;
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  p";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  assert_refusal ~label:"diag-haystack-mixed-spending" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 3 bytes, so the check can never match"
    (spending_pkh_source
       ("require[\"t\"; bytes[`concat(\"be\";\"n\")] in [datum`beneficiary; 0x"
      ^ String.make 56 'a' ^ "]];"));
  assert_refusal ~label:"diag-datum-first2" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 3 bytes, so the check can never match"
    (spending_pkh_source
       "require[\"t\"; datum`beneficiary = first[[first[[\"ben\"]]]]];");
  (* Declared keys and literal key lists keep comparing bytewise: a
     declared needle, a declared needle list, and a right-width
     computed needle against a 0x list all compile. A wrong-width
     computed needle against a 0x list is a dead check and refuses
     (lane 90 r37: the 0x haystack is a 28-byte slot). *)
  assert_check_positive_aux "pkhlist-declared-ok"
    (w32_rewarding_source
       "require[\"t\"; cred`beneficiary in [cred`beneficiary]];\n  1b;");
  assert_check_positive_aux "sig-declared-list-ok"
    (w32_rewarding_source
       "require[\"t\"; &/ ([cred`beneficiary] in tx`signatories)];\n  1b;");
  assert_check_positive_aux "keylist-literal-haystack-ok"
    (w32_any_source
       ("require[\"t\"; bytes[`concat(\"" ^ String.make 14 'a' ^ "\";\""
      ^ String.make 14 'a' ^ "\")] in [0x" ^ String.make 56 'a'
      ^ "]];\n  1b;"));
  assert_refusal ~label:"diag-haystack-0x-cat4" ~code:"KARD-E2823"
    ~contains:
      "a declared key hash is 28 bytes; this compile-time-known value \
       is 4 bytes, so the check can never match"
    (w32_any_source
       ("require[\"t\"; bytes[`concat(\"ab\";\"cd\")] in [0x" ^ String.make 56 'a'
      ^ "]];\n  1b;"));
  (* [len] of a declared key against a wrong bound refuses, direct and
     bound; the width itself compiles. *)
  assert_refusal ~label:"diag-lendirect-32" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known length is 32"
    (w32_rewarding_source
       "require[\"t\"; bytes[`len(cred`beneficiary)] = 32];\n  1b;");
  assert_refusal ~label:"diag-lendirect-3" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known length is 3"
    (w32_rewarding_source
       "require[\"t\"; bytes[`len(cred`beneficiary)] = 3];\n  1b;");
  assert_refusal ~label:"diag-lenbound-32" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known length is 32"
    (w32_rewarding_source
       "n: bytes[`len(cred`beneficiary)];\n  require[\"t\"; n = 32];\n  1b;");
  assert_check_positive_aux "lendirect-28-ok"
    (w32_rewarding_source
       "require[\"t\"; bytes[`len(cred`beneficiary)] = 28];\n  1b;");
  (* -O1 refuses the same way on the paid_to, needle-list,
     declared-haystack and len routes. *)
  let assert_o1_contains ~label ~code ~contains src =
    match
      (try
         Ok
           (Surface.compile_auto_with
              ~requested_optimization:Cabol_common.Optimization_level.O1
              ~path:(label ^ "-O1.karda") src)
       with Invalid_argument message -> Error message)
    with
    | Ok _ -> assert_failure (label ^ ": expected -O1 refusal, compiled cleanly")
    | Error message ->
        assert_bool
          (label ^ ": expected code " ^ code ^ " in: " ^ message)
          (contains_sub ~sub:code message);
        assert_bool
          (label ^ ": expected " ^ contains ^ " in: " ^ message)
          (contains_sub ~sub:contains message)
  in
  assert_o1_contains ~label:"diag-paidto-first-o1" ~code:"KARD-E2827"
    ~contains:paid_key_3
    (paid_src "first[[\"ben\"]]");
  assert_o1_contains ~label:"diag-needle-two-bound-o1" ~code:"KARD-E2825"
    ~contains:"a quoted string in this list"
    (w32_any_source
       ("a: \"ben\";\n  b: \"bob\";\n  require[\"t\"; &/ ([a; b] in ctx`tx`signatories)];\n  1b;"));
  assert_o1_contains ~label:"diag-pkhlist-cat-o1" ~code:"KARD-E2823"
    ~contains:pkh_3
    (w32_rewarding_source
       "require[\"t\"; bytes[`concat(\"be\";\"n\")] in [cred`beneficiary]];\n  1b;");
  assert_o1_contains ~label:"diag-lendirect-32-o1" ~code:"KARD-E2823"
    ~contains:"a declared key hash is 28 bytes; this compile-time-known length is 32"
    (w32_rewarding_source
       "require[\"t\"; bytes[`len(cred`beneficiary)] = 32];\n  1b;")

let test_diag_token_name_cap _ =
  (* Token names are already capped at 32 bytes at the mint-view
     argument: a longer hex name refuses located KARD-E2827, a 64-hex
     (32-byte) name compiles. *)
  (match
     compile_auto ~path:"token-cap-long.karda"
       (w32_any_source
          "n: ctx`tx[`mint;`asset(`script;\"aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899aa\")];\n  require[\"t\"; n >= 1];")
   with
   | Ok _ -> assert_failure "diag-token-cap-long: expected refusal, compiled cleanly"
   | Error message ->
       assert_bool
         ("diag-token-cap-long: expected code KARD-E2827 in: " ^ message)
         (contains_sub ~sub:"KARD-E2827" message);
       assert_bool
         ("diag-token-cap-long: expected located span at line 3 in: "
        ^ message)
         (contains_sub ~sub:"line 3," message));
  assert_check_positive_aux "token-cap-32-ok"
    (w32_any_source
       "n: ctx`tx[`mint;`asset(`script;\"aabbccddeeff00112233445566778899aabbccddeeff00112233445566778899\")];\n  require[\"t\"; n >= 1];")

let test_eval_w32_verdicts _ =
  (* Right-width cells evaluate on live ledger bytes: a 28-byte policy
     accepts exactly its own mint row, a 28-byte signatory needle
     accepts exactly its own signer, a 28-byte concat accepts exactly
     its own declared key, and len of the own txid reads the live id
     (the teaching context spends ("in_tx", 0), so len is 5 there).
     Both at default and -O1. *)
  let policy28 = Bytes.of_string (String.make 28 'a') in
  let other28 = Bytes.of_string (String.make 28 'b') in
  let mint_of policy =
    U.Map [(U.B policy, U.Map [(U.B Bytes.empty, i 1)])]
  in
  let mint_src =
    w32_vec_source ("\"" ^ String.make 28 'a' ^ "\"")
  in
  let mint_arts = artifacts_of ~label:"w32-mint" (compile_auto ~path:"w32_mint.karda" mint_src) in
  let mint_arts_o1 = compile_o1 ~label:"w32-mint" mint_src in
  let mint_ctx policy =
    spending_ctx ~datum:None ~tag_override:None ~signatories:[]
      ~mint:(Some (mint_of policy)) ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"w32-mint-accept" mint_arts (mint_ctx policy28);
  assert_accept ~label:"w32-mint-accept-O1" mint_arts_o1 (mint_ctx policy28);
  assert_reject ~label:"w32-mint-reject" mint_arts (mint_ctx other28);
  assert_reject ~label:"w32-mint-reject-O1" mint_arts_o1 (mint_ctx other28);
  let sig_src =
    w32_sig_source
      ("bytes[`concat(\"" ^ String.make 14 'a' ^ "\";\"" ^ String.make 14 'a'
     ^ "\")]")
  in
  let sig_arts = artifacts_of ~label:"w32-sig" (compile_auto ~path:"w32_sig.karda" sig_src) in
  let sig_arts_o1 = compile_o1 ~label:"w32-sig" sig_src in
  let sig_ctx key =
    spending_ctx ~datum:None ~tag_override:None ~signatories:[ U.B key ]
      ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"w32-sig-accept" sig_arts (sig_ctx policy28);
  assert_accept ~label:"w32-sig-accept-O1" sig_arts_o1 (sig_ctx policy28);
  assert_reject ~label:"w32-sig-reject" sig_arts (sig_ctx other28);
  assert_reject ~label:"w32-sig-reject-O1" sig_arts_o1 (sig_ctx other28);
  let pkh_datum key = constr 0 [ U.B key ] in
  let pkh_ctx key =
    spending_ctx ~datum:(Some (pkh_datum key)) ~tag_override:None
      ~signatories:[] ~lower_closed:true (Finite 2000) ()
  in
  (* The declared key read evaluates under a spending hosting too — the
     datum shape is the same Constr 0 [28 bytes; int]. *)
  let pkh_src_spending =
    String.concat "\n"
      [ "imports:`PlutusV3`BeneficiaryDatumV1;";
        "p:{[tx;datum]";
        "  ok: datum`beneficiary = bytes[`concat(\"" ^ String.make 14 'a'
        ^ "\";\"" ^ String.make 14 'a' ^ "\")];";
        "  require[\"t\"; ok];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  p";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let pkh_sp_arts =
    artifacts_of ~label:"w32-pkh-sp" (compile_auto ~path:"w32_pkh_sp.karda" pkh_src_spending)
  in
  let pkh_sp_arts_o1 = compile_o1 ~label:"w32-pkh-sp" pkh_src_spending in
  assert_accept ~label:"w32-pkh-accept" pkh_sp_arts (pkh_ctx policy28);
  assert_accept ~label:"w32-pkh-accept-O1" pkh_sp_arts_o1 (pkh_ctx policy28);
  assert_reject ~label:"w32-pkh-reject" pkh_sp_arts (pkh_ctx other28);
  assert_reject ~label:"w32-pkh-reject-O1" pkh_sp_arts_o1 (pkh_ctx other28);
  (* The teaching context spends ("in_tx", 0), a 5-byte id, so = 32
     rejects there: len reads the live id, not a constant. A wrong bound
     (= 5 here) never compiles (the refusal cells above), so there is no
     compile-then-accept wrong-bound cell; the accept side (= 32 on a
     32-byte id) is proven by pluc (see the lane report). *)
  let len_ctx =
    spending_ctx ~datum:None ~tag_override:None ~signatories:[]
      ~lower_closed:true (Finite 2000) ()
  in
  let len_src_32 =
    w32_len_source "n: bytes[`len(o)] = 32;\n  require[\"t\"; n];"
  in
  let len_32_arts =
    artifacts_of ~label:"w32-len-32" (compile_auto ~path:"w32_len_32.karda" len_src_32)
  in
  let len_32_arts_o1 = compile_o1 ~label:"w32-len-32" len_src_32 in
  assert_reject ~label:"w32-len-reject" len_32_arts len_ctx;
  assert_reject ~label:"w32-len-reject-O1" len_32_arts_o1 len_ctx

let test_eval_slice_end_index_verdicts _ =
  (* Lane 90 r35 (review r33 B1): a 28-byte [from,to) slice is a live
     check on every fixed-width route — it accepts exactly the
     28-byte value and rejects other widths. The 26-byte and 3-byte
     spellings never compile (the refusal cells above), so there is no
     compile-then-accept dead cell; these accept/reject pairs are the
     live side. Both at default and -O1. *)
  let a64 = String.make 64 'a' in
  let policy28 = Bytes.of_string (String.make 28 'a') in
  let other28 = Bytes.of_string (String.make 28 'b') in
  let mint_src = w32_vec_source ("bytes[`slice(\"" ^ a64 ^ "\";2;30)]") in
  let mint_arts =
    artifacts_of ~label:"slice-mint-28" (compile_auto ~path:"slice_mint_28.karda" mint_src)
  in
  let mint_arts_o1 = compile_o1 ~label:"slice-mint-28" mint_src in
  let mint_of policy = U.Map [(U.B policy, U.Map [(U.B Bytes.empty, i 1)])] in
  let mint_ctx policy =
    spending_ctx ~datum:None ~tag_override:None ~signatories:[]
      ~mint:(Some (mint_of policy)) ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"slice-mint-accept" mint_arts (mint_ctx policy28);
  assert_accept ~label:"slice-mint-accept-O1" mint_arts_o1 (mint_ctx policy28);
  assert_reject ~label:"slice-mint-reject" mint_arts (mint_ctx other28);
  assert_reject ~label:"slice-mint-reject-O1" mint_arts_o1 (mint_ctx other28);
  let sig_src = w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";2;30)]") in
  let sig_arts =
    artifacts_of ~label:"slice-sig-28" (compile_auto ~path:"slice_sig_28.karda" sig_src)
  in
  let sig_arts_o1 = compile_o1 ~label:"slice-sig-28" sig_src in
  let sig_ctx key =
    spending_ctx ~datum:None ~tag_override:None ~signatories:[ U.B key ]
      ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"slice-sig-accept" sig_arts (sig_ctx policy28);
  assert_accept ~label:"slice-sig-accept-O1" sig_arts_o1 (sig_ctx policy28);
  assert_reject ~label:"slice-sig-reject" sig_arts (sig_ctx other28);
  assert_reject ~label:"slice-sig-reject-O1" sig_arts_o1 (sig_ctx other28);
  (* Lane 90 r37 (review r36 B1): the negative-bound live side — a
     slice(A64;-2;26) signatory needle is 28 bytes and accepts exactly
     that key at default and -O1. *)
  let negsig_src =
    w32_sig_source ("bytes[`slice(\"" ^ a64 ^ "\";-2;26)]")
  in
  let negsig_arts =
    artifacts_of ~label:"slice-negsig-28"
      (compile_auto ~path:"slice_negsig_28.karda" negsig_src)
  in
  let negsig_arts_o1 = compile_o1 ~label:"slice-negsig-28" negsig_src in
  assert_accept ~label:"slice-negsig-accept" negsig_arts (sig_ctx policy28);
  assert_accept ~label:"slice-negsig-accept-O1" negsig_arts_o1
    (sig_ctx policy28);
  assert_reject ~label:"slice-negsig-reject" negsig_arts (sig_ctx other28);
  assert_reject ~label:"slice-negsig-reject-O1" negsig_arts_o1
    (sig_ctx other28);
  (* The declared key read evaluates under a spending hosting too — the
     datum shape is the same Constr 0 [28 bytes; int]. *)
  let pkh_src_spending =
    String.concat "\n"
      [ "imports:`PlutusV3`BeneficiaryDatumV1;";
        "p:{[tx;datum]";
        "  ok: datum`beneficiary = bytes[`slice(\"" ^ a64 ^ "\";2;30)];";
        "  require[\"t\"; ok];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  p";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let pkh_arts =
    artifacts_of ~label:"slice-pkh-28"
      (compile_auto ~path:"slice_pkh_28.karda" pkh_src_spending)
  in
  let pkh_arts_o1 = compile_o1 ~label:"slice-pkh-28" pkh_src_spending in
  let pkh_datum key = constr 0 [ U.B key ] in
  let pkh_ctx key =
    spending_ctx ~datum:(Some (pkh_datum key)) ~tag_override:None
      ~signatories:[] ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"slice-pkh-accept" pkh_arts (pkh_ctx policy28);
  assert_accept ~label:"slice-pkh-accept-O1" pkh_arts_o1 (pkh_ctx policy28);
  assert_reject ~label:"slice-pkh-reject" pkh_arts (pkh_ctx other28);
  assert_reject ~label:"slice-pkh-reject-O1" pkh_arts_o1 (pkh_ctx other28)

let test_eval_key_slot_abstract_verdicts _ =
  (* Lane 90 r35 (review r33 B2): the programs the abstract-value gates
     leave alone evaluate on live ledger bytes — a declared key as a
     scalar needle, as a needle list, and as a paid_to filter key, and a
     [len] view of a declared key at its width. Each accepts exactly its
     own key and rejects the others, at default and -O1. *)
  let key_a = Bytes.of_string (String.make 28 'a') in
  let key_b = Bytes.of_string (String.make 28 'b') in
  let pkh_datum key = constr 0 [ U.B key ] in
  let pkh_src_spending body =
    String.concat "\n"
      [ "imports:`PlutusV3`BeneficiaryDatumV1;";
        "p:{[tx;datum]";
        "  " ^ body;
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  BeneficiaryDatumV1.BeneficiaryDatum;";
        "  p";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let sig_ctx key =
    spending_ctx ~datum:(Some (pkh_datum key)) ~tag_override:None
      ~signatories:[ U.B key ] ~lower_closed:true (Finite 2000) ()
  in
  let sig_ctx_other key other =
    spending_ctx ~datum:(Some (pkh_datum key)) ~tag_override:None
      ~signatories:[ U.B other ] ~lower_closed:true (Finite 2000) ()
  in
  (* Scalar declared-key needle against the signatories. *)
  let sig_src =
    pkh_src_spending "ok: datum`beneficiary in tx`signatories;\n  require[\"t\"; ok];"
  in
  let sig_arts =
    artifacts_of ~label:"abstr-sig" (compile_auto ~path:"abstr_sig.karda" sig_src)
  in
  let sig_arts_o1 = compile_o1 ~label:"abstr-sig" sig_src in
  assert_accept ~label:"abstr-sig-accept" sig_arts (sig_ctx key_a);
  assert_accept ~label:"abstr-sig-accept-O1" sig_arts_o1 (sig_ctx key_a);
  assert_reject ~label:"abstr-sig-reject" sig_arts (sig_ctx_other key_a key_b);
  assert_reject ~label:"abstr-sig-reject-O1" sig_arts_o1 (sig_ctx_other key_a key_b);
  (* Declared-key needle list against the signatories. *)
  let list_src =
    pkh_src_spending
      "require[\"t\"; &/ ([datum`beneficiary] in tx`signatories)];"
  in
  let list_arts =
    artifacts_of ~label:"abstr-list" (compile_auto ~path:"abstr_list.karda" list_src)
  in
  let list_arts_o1 = compile_o1 ~label:"abstr-list" list_src in
  assert_accept ~label:"abstr-list-accept" list_arts (sig_ctx key_a);
  assert_accept ~label:"abstr-list-accept-O1" list_arts_o1 (sig_ctx key_a);
  assert_reject ~label:"abstr-list-reject" list_arts (sig_ctx_other key_a key_b);
  assert_reject ~label:"abstr-list-reject-O1" list_arts_o1
    (sig_ctx_other key_a key_b);
  (* [len] of a declared key at its own width accepts on live bytes. *)
  let len_src =
    pkh_src_spending
      "n: bytes[`len(datum`beneficiary)] = 28;\n  require[\"t\"; n];"
  in
  let len_arts =
    artifacts_of ~label:"abstr-len" (compile_auto ~path:"abstr_len.karda" len_src)
  in
  let len_arts_o1 = compile_o1 ~label:"abstr-len" len_src in
  let len_ctx =
    spending_ctx ~datum:(Some (pkh_datum key_a)) ~tag_override:None
      ~signatories:[] ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"abstr-len-accept" len_arts len_ctx;
  assert_accept ~label:"abstr-len-accept-O1" len_arts_o1 len_ctx

let test_eval_txid_dollar_datum_verdicts _ =
  (* Lane 90 r27 (review r25 B3): the `$` cast over a datum or
     redeemer subject keeps the Just unwrap (BASE behaviour); only
     the spending outref takes the direct ledger cast. A
     ledger-typed datum Just(TxOutRef(T,7)) casts and reads idx 7;
     idx 8 rejects. A redeemer Constr 0 [TxOutRef(T,7)] casts the
     same way; the raw TxOutRef (tag 0 arity 2, not a Just node)
     rejects. Both at default and -O1. *)
  let wrap body_lines =
    String.concat "\n"
      ([ "imports:`PlutusV3;" ] @ body_lines
      @ [ "compiledValidator:PlutusV3.anyValidator[p];";
          "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])
  in
  let datum_src =
    wrap
      [ "p:{[ctx]";
        "  s: Spending $ ctx`scriptInfo;";
        "  d: PlutusV3.TxOutRef $ s`datum;";
        "  require[\"t\"; d`idx = 7];";
        "  1b";
        " };" ]
  in
  let redeemer_src =
    wrap
      [ "p:{[ctx]";
        "  d: PlutusV3.TxOutRef $ ctx`redeemer;";
        "  require[\"t\"; d`idx = 7];";
        "  1b";
        " };" ]
  in
  let txoutref txid ix = constr 0 [ b txid; i ix ] in
  let datum_arts = artifacts_of ~label:"dollar-datum" (compile_auto ~path:"dollar_datum.karda" datum_src) in
  let datum_arts_o1 = compile_o1 ~label:"dollar-datum" datum_src in
  let redeemer_arts = artifacts_of ~label:"dollar-redeemer" (compile_auto ~path:"dollar_redeemer.karda" redeemer_src) in
  let redeemer_arts_o1 = compile_o1 ~label:"dollar-redeemer" redeemer_src in
  let spending_datum d =
    spending_ctx ~datum:(Some d) ~tag_override:None ~signatories:[]
      ~lower_closed:true (Finite 2000) ()
  in
  assert_accept ~label:"dollar-datum-idx7" datum_arts
    (spending_datum (txoutref "datum_tx" 7));
  assert_accept ~label:"dollar-datum-idx7-O1" datum_arts_o1
    (spending_datum (txoutref "datum_tx" 7));
  assert_reject ~label:"dollar-datum-idx8" datum_arts
    (spending_datum (txoutref "datum_tx" 8));
  assert_reject ~label:"dollar-datum-idx8-O1" datum_arts_o1
    (spending_datum (txoutref "datum_tx" 8));
  assert_reject ~label:"dollar-datum-none" datum_arts
    (spending_ctx ~datum:None ~tag_override:None ~signatories:[]
       ~lower_closed:true (Finite 2000) ());
  let spending_redeemer r =
    spending_ctx ~redeemer:r ~datum:(Some (txoutref "datum_tx" 7))
      ~tag_override:None ~signatories:[] ~lower_closed:true (Finite 2000)
      ()
  in
  assert_accept ~label:"dollar-redeemer-constr" redeemer_arts
    (spending_redeemer (constr 0 [ txoutref "redeemer_tx" 7 ]));
  assert_accept ~label:"dollar-redeemer-constr-O1" redeemer_arts_o1
    (spending_redeemer (constr 0 [ txoutref "redeemer_tx" 7 ]));
  assert_reject ~label:"dollar-redeemer-raw" redeemer_arts
    (spending_redeemer (txoutref "redeemer_tx" 7));
  assert_reject ~label:"dollar-redeemer-raw-O1" redeemer_arts_o1
    (spending_redeemer (txoutref "redeemer_tx" 7))

let test_eval_txid_cast_own_verdicts _ =
  (* The own TxOutRef id read through cast/$ compares by value: the
     input-txid walk against r`id accepts exactly when some input spends
     it. Both at default and -O1. The teaching spending context spends
     "in_tx". *)
  let wrap body_lines =
    String.concat "\n"
      ([ "imports:`PlutusV3;" ] @ body_lines
      @ [ "compiledValidator:PlutusV3.anyValidator[p];";
          "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])
  in
  let check_route label src =
    let arts =
      artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src)
    in
    let arts_o1 = compile_o1 ~label src in
    let ctx =
      spending_ctx ~datum:None ~tag_override:None ~signatories:[]
        ~lower_closed:true (Finite 2000) ()
    in
    assert_accept ~label:(label ^ "-spending") arts ctx;
    assert_accept ~label:(label ^ "-spending-O1") arts_o1 ctx
  in
  check_route "eval-txid-castfn-vs-in"
    (wrap
       [ "p:{[ctx]";
         "  sp: Spending $ ctx`scriptInfo;";
         "  r: cast[PlutusV3.TxOutRef; sp`txOutRef];";
         "  n: ctx`tx[`inputs;`txid] = r`id;";
         "  require[\"t\"; (+/ int[n]) >= 1];";
         "  1b";
         " };" ]);
  check_route "eval-txid-dollar-vs-in"
    (wrap
       [ "p:{[ctx]";
         "  sp: Spending $ ctx`scriptInfo;";
         "  r: PlutusV3.TxOutRef $ sp`txOutRef;";
         "  n: ctx`tx[`inputs;`txid] = r`id;";
         "  require[\"t\"; (+/ int[n]) >= 1];";
         "  1b";
         " };" ])

let test_diag_minting_narrow_non_view _ =
  assert_refusal_at ~label:"diag-minting-narrow-non-view" ~code:"KARD-E2903"
    ~line:3
    (mint_diag_source "m: Minting $ 1b;")

(** A TxIn carrying a caller-built output reference (the resolved output
    is a teaching txout; the walks read field 0 only). *)
let txin_ref ~txid ~index =
  constr 0 [ constr 0 [ fb txid; i index ]; txout pkh_b (value_map 5) ]

(** A mint map from (policy-hex, [(token-name, quantity)]) rows. *)
let mint_map rows =
  U.Map
    (List.map
       (fun (pol, toks) ->
         (fb pol, U.Map (List.map (fun (tn, q) -> (b tn, i q)) toks)))
       rows)

(** The 16-field teaching TxInfo with caller-built inputs and mint. *)
let mint_txinfo ~inputs ~mint ~valid_range ~signatories () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist inputs; (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout pkh_b (value_map 5) ]; (* 2 outputs *)
      i 0; (* 3 fee *)
      mint; (* 4 mint *)
      empty_list; (* 5 certs *)
      empty_map; (* 6 wdrl *)
      valid_range; (* 7 validity *)
      dlist signatories; (* 8 signatories *)
      empty_map; (* 9 redeemers *)
      empty_map; (* 10 datums *)
      b "locked-route-teaching-tx"; (* 11 tx id *)
      empty_map; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** A minting ScriptContext: the script info carries the currency symbol
    alone (the Minting narrow reads it); the redeemer is the unit Constr
    (the one-shot program ignores it). *)
let minting_ctx ?(tag_override = None) ~policy ~inputs ~mint ~signatories
    ~lower () =
  let txinfo_data =
    mint_txinfo ~inputs ~mint
      ~valid_range:
        (interval_data ~lower_closed:true lower ~upper_closed:true Pos_inf)
      ~signatories ()
  in
  let script_info =
    match tag_override with
    | None -> constr 0 [ fb policy ]
    | Some wrong_tag -> constr wrong_tag [ fb policy ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; constr 0 []; script_info ]

let test_eval_mint_once_verdicts _ =
  (* Extension F: the FC04 one-shot shape — Minting narrow, the authority
     input walk and the mint-row policy/quantity walks — over real V3
     minting contexts. The frozen FC04 cells run probe-side under pluc
     (see the lane report); the teaching policy/txid literals here keep
     the committed cells self-contained. *)
  let label = "eval-mint-once" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") mint_once_source)
  in
  let arts_o1 = compile_o1 ~label mint_once_source in
  let txid = String.make 64 '1' in
  let policy = String.make 56 '7' in
  let other_policy = String.make 56 'd' in
  let authority = txin_ref ~txid ~index:0 in
  let ctx ?(inputs = [ authority ])
      ?(mint = mint_map [ (policy, [ ("nft", 1) ]) ])
      ?(tag_override = None) () =
    minting_ctx ~tag_override ~policy ~inputs ~mint ~signatories:[]
      ~lower:(Finite 0) ()
  in
  assert_accept ~label:(label ^ "-accept") arts (ctx ());
  assert_accept ~label:(label ^ "-accept-O1") arts_o1 (ctx ());
  assert_reject ~label:(label ^ "-missing-authority") arts
    (ctx ~inputs:[] ());
  assert_reject ~label:(label ^ "-duplicate-authority") arts
    (ctx ~inputs:[ authority; authority ] ());
  assert_reject ~label:(label ^ "-wrong-authority") arts
    (ctx ~inputs:[ txin_ref ~txid:(String.make 64 '2') ~index:0 ] ());
  assert_reject ~label:(label ^ "-mint-missing") arts
    (ctx ~mint:(mint_map []) ());
  assert_reject ~label:(label ^ "-mint-current-zero") arts
    (ctx ~mint:(mint_map [ (policy, [ ("nft", 0) ]) ]) ());
  assert_reject ~label:(label ^ "-mint-current-extra-zero") arts
    (ctx
       ~mint:(mint_map [ (policy, [ ("nft", 1); ("other", 0) ]) ])
       ());
  assert_accept ~label:(label ^ "-mint-alternate-token") arts
    (ctx ~mint:(mint_map [ (policy, [ ("alt", 1) ]) ]) ());
  assert_accept ~label:(label ^ "-mint-unrelated-policy") arts
    (ctx
       ~mint:
         (mint_map
            [ (policy, [ ("nft", 1) ]); (other_policy, [ ("x", 2) ]) ])
       ());
  assert_reject ~label:(label ^ "-mint-wrong-policy") arts
    (ctx ~mint:(mint_map [ (other_policy, [ ("nft", 1) ]) ]) ());
  assert_reject ~label:(label ^ "-mint-negative") arts
    (ctx ~mint:(mint_map [ (policy, [ ("nft", -1) ]) ]) ());
  assert_accept ~label:(label ^ "-input-noninterference") arts
    (ctx
       ~inputs:[ authority; txin_ref ~txid:(String.make 64 '3') ~index:5 ]
       ());
  assert_reject ~label:(label ^ "-wrong-purpose") arts
    (ctx ~tag_override:(Some 1) ())

let test_eval_txid_in_routes_verdicts _ =
  (* ADDENDUM 10, lane 90 r23 (B1/B2): a 64-hex literal on every new route
     decodes to 32 bytes exactly as the direct form does. Each program
     accepts the real input txid, rejects a different txid, and rejects
     the empty input list, at default and -O1. *)
  let txhex = String.make 64 '1' in
  let otherhex = String.make 64 '2' in
  let wrap body_lines =
    String.concat "\n"
      ([ "imports:`PlutusV3;" ] @ body_lines
      @ [ "compiledValidator:PlutusV3.anyValidator[p];";
          "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])
  in
  let in_source =
    wrap
      [ "p:{[ctx]";
        "  n: ctx`tx[`inputs;`txid] in [\"" ^ txhex ^ "\"];";
        "  require[\"t\"; (+/ int[n]) >= 1];";
        "  1b";
        " };" ]
  in
  let in_helper_source =
    wrap
      [ "chk:{[c;t]";
        "  c`tx[`inputs;`txid] in [t]";
        " };";
        "p:{[ctx]";
        "  n: chk[ctx; \"" ^ txhex ^ "\"];";
        "  require[\"t\"; (+/ int[n]) >= 1];";
        "  1b";
        " };" ]
  in
  let bound_helper_source =
    wrap
      [ "inner:{[l;t]";
        "  l = t";
        " };";
        "p:{[ctx]";
        "  ins: ctx`tx[`inputs;`txid];";
        "  n: inner[ins; \"" ^ txhex ^ "\"];";
        "  require[\"t\"; (+/ int[n]) >= 1];";
        "  1b";
        " };" ]
  in
  let nested_source =
    wrap
      [ "inner:{[c;t]";
        "  c`tx[`inputs;`txid] = t";
        " };";
        "outer:{[c;t]";
        "  inner[c; t]";
        " };";
        "p:{[ctx]";
        "  n: outer[ctx; \"" ^ txhex ^ "\"];";
        "  require[\"t\"; (+/ int[n]) >= 1];";
        "  1b";
        " };" ]
  in
  let check_route label src =
    let arts =
      artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src)
    in
    let arts_o1 = compile_o1 ~label src in
    let policy = String.make 56 '7' in
    let authority = txin_ref ~txid:txhex ~index:0 in
    let other = txin_ref ~txid:otherhex ~index:0 in
    let ctx ?(inputs = [ authority ]) () =
      minting_ctx ~tag_override:None ~policy ~inputs
        ~mint:(mint_map [ (policy, [ ("nft", 1) ]) ])
        ~signatories:[] ~lower:(Finite 0) ()
    in
    assert_accept ~label:(label ^ "-accept") arts (ctx ());
    assert_accept ~label:(label ^ "-accept-O1") arts_o1 (ctx ());
    assert_reject ~label:(label ^ "-wrong-txid") arts
      (ctx ~inputs:[ other ] ());
    assert_reject ~label:(label ^ "-no-inputs") arts (ctx ~inputs:[] ())
  in
  check_route "eval-txid-in-list" in_source;
  check_route "eval-txid-in-helper" in_helper_source;
  check_route "eval-txid-bound-helper" bound_helper_source;
  check_route "eval-txid-nested" nested_source

let test_eval_where_alias_fuses _ =
  (* Fusing alias transparency (lane 90 r9 ITEM 3, FC04 P2b): a bare-name
     binding denoting a where nest stores the nest itself — the emitter
     materializes no binding for a where value, so the alias must not
     leave a name that was never bound. The reduction fuses through
     the alias to the nest and evaluates as the sum (pre-fix the use
     read a never-emitted name and crashed unlocated at emission). *)
  let label = "eval-where-alias" in
  let src =
    String.concat "\n"
      [ "/ provenance header, one slash per line.";
        "imports:`PlutusV3;";
        "p:{[ctx]";
        "  m: Minting $ ctx`scriptInfo;";
        "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = m`currencySymbol);";
        "  b: sel;";
        "  q: +/ b;";
        "  require[\"aliased sum\"; q = 1];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.anyValidator[p];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src) in
  let arts_o1 = compile_o1 ~label src in
  let policy = String.make 56 '7' in
  let ctx ?(mint = mint_map [ (policy, [ ("nft", 1) ]) ]) () =
    minting_ctx ~tag_override:None ~policy ~inputs:[] ~mint ~signatories:[]
      ~lower:(Finite 0) ()
  in
  (* one matching token of quantity 1: the aliased reduction sums to 1 *)
  assert_accept ~label:(label ^ "-accept") arts (ctx ());
  assert_accept ~label:(label ^ "-accept-O1") arts_o1 (ctx ());
  (* quantity 2: the sum is 2, not 1 *)
  assert_reject ~label:(label ^ "-sum-two") arts
    (ctx ~mint:(mint_map [ (policy, [ ("nft", 2) ]) ]) ());
  (* no matching rows: the sum is 0, not 1 *)
  assert_reject ~label:(label ^ "-sum-zero") arts (ctx ~mint:(mint_map []) ())

(* Extension H (lane 90 r3): governance purpose narrowing. [Certifying $],
   [Voting $] and [Proposing $] mirror the spending/minting narrows: the
   purpose tag plus the adapter's ScriptInfo shape (tag 3/4/5, exact
   arity), with the subject cell left raw — the retired `purpose:`
   header never constrained the certificate/voter/procedure, so each
   narrow is a pure purpose gate. *)
let gov_narrow_source ~purpose =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: " ^ purpose ^ " $ ctx`scriptInfo;";
      "  require[\"governance gate\"; 1b];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_form_gov_narrow _ =
  assert_check_positive_aux "form-gov-narrow-certifying"
    (gov_narrow_source ~purpose:"Certifying");
  assert_check_positive_aux "form-gov-narrow-voting"
    (gov_narrow_source ~purpose:"Voting");
  assert_check_positive_aux "form-gov-narrow-proposing"
    (gov_narrow_source ~purpose:"Proposing")

let test_diag_gov_narrow_non_view _ =
  assert_refusal_at ~label:"diag-gov-narrow-non-view" ~code:"KARD-E2903"
    ~line:4
    (String.concat "\n"
       [ "/ provenance header, one slash per line.";
         "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: Certifying $ 1b;";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

(** Extension I (lane 90 r4): Rewarding now narrows, so the unknown
    purpose test spells a purpose outside the ledger's six (Staking is
    not a Plutus V3 ScriptInfo purpose). *)
let test_diag_gov_narrow_unknown_purpose _ =
  assert_refusal_at ~label:"diag-gov-narrow-unknown-purpose" ~code:"KARD-E2801"
    ~line:4
    (String.concat "\n"
       [ "/ provenance header, one slash per line.";
         "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: Staking $ ctx`scriptInfo;";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

(** A governance ScriptContext: the 16-field teaching TxInfo with empty
    signatories (the narrow reads only the script info) and a caller
    built ScriptInfo of the given tag and subject. *)
let gov_ctx ~tag ~subject () =
  let txinfo_data =
    txinfo
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 0) ~upper_closed:true
           Pos_inf)
      ~signatories:[] ()
  in
  constr P.ScriptContext.constr_tag
    [ txinfo_data; i 0; constr tag subject ]

let test_eval_gov_narrow_verdicts _ =
  (* Extension H + lane 90 r5 F1/F2: each governance program accepts only
     its own purpose. The subject shape is validated as on the older
     route (ruling 18): the index is an integer; the certificate tag is
     < 11, the voter tag < 3, the proposing credential tag in {0,1} and
     the GovernanceAction tag < 7; the procedure is Constr tag 0 with
     exact arity 3 (integer deposit, Constr arity-1 credential with a
     bytes key). Exotic-but-well-formed subjects (valid tags, unusual
     arities/values) accept. Every other purpose, an unknown ScriptInfo
     tag, a short subject arity, and a non-Constr script info reject. *)
  let compile_both ~label src =
    ( artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src),
      compile_o1 ~label src )
  in
  let check_program ~purpose ~tag ~subject ~alt_subject =
    let label = "eval-gov-narrow-" ^ String.lowercase_ascii purpose in
    let arts, arts_o1 = compile_both ~label (gov_narrow_source ~purpose) in
    let own () = gov_ctx ~tag ~subject () in
    let other ~tag ~subject () = gov_ctx ~tag ~subject () in
    List.iter
      (fun arts ->
        assert_accept ~label:(label ^ "-own-accept") arts (own ());
        assert_accept ~label:(label ^ "-subject-shape-free") arts
          (gov_ctx ~tag ~subject:alt_subject ());
        assert_reject ~label:(label ^ "-spending-reject") arts
          (other ~tag:1
             ~subject:[ constr 0 [ b "x"; i 0 ]; nothing ]
             ());
        assert_reject ~label:(label ^ "-unknown-tag-reject") arts
          (other ~tag:9 ~subject:[] ());
        assert_reject ~label:(label ^ "-short-arity-reject") arts
          (other ~tag ~subject:[] ());
        assert_reject ~label:(label ^ "-non-constr-reject") arts
          (constr P.ScriptContext.constr_tag
             [ txinfo
                 ~valid_range:
                   (interval_data ~lower_closed:true (Finite 0)
                      ~upper_closed:true Pos_inf)
                 ~signatories:[] ();
               i 0;
               b "not-constr" ]))
      [ arts; arts_o1 ]
  in
  check_program ~purpose:"Certifying" ~tag:3
    ~subject:[ i 0; constr 0 [ b "certificate-bytes"; nothing ] ]
    ~alt_subject:[ i 9; constr 7 [ i 1; b "exotic" ] ];
  check_program ~purpose:"Voting" ~tag:4
    ~subject:[ constr 0 [ b "voter-bytes" ] ]
    ~alt_subject:[ constr 2 [ b "exotic"; i 1 ] ];
  check_program ~purpose:"Proposing" ~tag:5
    ~subject:
      [ i 0; constr 0 [ i 0; constr 0 [ b "cred-bytes" ]; constr 6 [ i 1 ] ] ]
    ~alt_subject:
      [ i 9
      ; constr 0
          [ i 9; constr 1 [ b "exotic-key" ]; constr 0 [ i 1; b "exotic" ] ]
      ];
  (* Cross-purpose rejection in every direction. *)
  let cert_ctx () =
    gov_ctx ~tag:3
      ~subject:[ i 0; constr 0 [ b "certificate-bytes"; nothing ] ]
      ()
  in
  let vote_ctx () = gov_ctx ~tag:4 ~subject:[ constr 0 [ b "v" ] ] () in
  let prop_ctx () =
    gov_ctx ~tag:5
      ~subject:
        [ i 0; constr 0 [ i 0; constr 0 [ b "p" ]; constr 6 [ i 2 ] ] ]
      ()
  in
  let arts_cert, _ =
    compile_both ~label:"eval-gov-narrow-Certifying"
      (gov_narrow_source ~purpose:"Certifying")
  in
  let arts_vote, _ =
    compile_both ~label:"eval-gov-narrow-Voting"
      (gov_narrow_source ~purpose:"Voting")
  in
  let arts_prop, _ =
    compile_both ~label:"eval-gov-narrow-Proposing"
      (gov_narrow_source ~purpose:"Proposing")
  in
  assert_reject ~label:"cross-cert-rejects-voting" arts_cert (vote_ctx ());
  assert_reject ~label:"cross-cert-rejects-proposing" arts_cert (prop_ctx ());
  assert_reject ~label:"cross-vote-rejects-certifying" arts_vote (cert_ctx ());
  assert_reject ~label:"cross-vote-rejects-proposing" arts_vote (prop_ctx ());
  assert_reject ~label:"cross-prop-rejects-certifying" arts_prop (cert_ctx ());
  assert_reject ~label:"cross-prop-rejects-voting" arts_prop (vote_ctx ())

(** Lane 90 r4 + r5 F1/F2: the governance subject shapes. Each cell runs at
    default and -O1 (the survey pairs prove the full mutant space
    verdict-for-verdict). Tag domains match the older route exactly:
    TxCert < 11, Voter < 3, Credential in {0,1}, GovernanceAction < 7. *)
let test_eval_gov_narrow_subject_shapes _ =
  let compile_both ~label src =
    ( artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src),
      compile_o1 ~label src )
  in
  let arts_cert, arts_cert_o1 =
    compile_both ~label:"eval-gov-shape-Certifying"
      (gov_narrow_source ~purpose:"Certifying")
  in
  let arts_vote, arts_vote_o1 =
    compile_both ~label:"eval-gov-shape-Voting"
      (gov_narrow_source ~purpose:"Voting")
  in
  let arts_prop, arts_prop_o1 =
    compile_both ~label:"eval-gov-shape-Proposing"
      (gov_narrow_source ~purpose:"Proposing")
  in
  let well_cred = constr 0 [ b "cred-bytes" ] in
  let well_action = constr 6 [ i 1 ] in
  let well_proc = constr 0 [ i 0; well_cred; well_action ] in
  List.iter
    (fun arts ->
      assert_reject ~label:"cert-index-bytes-reject" arts
        (gov_ctx ~tag:3
           ~subject:[ b "not-an-int"; constr 0 [ b "c" ] ]
           ());
      assert_reject ~label:"cert-cert-int-reject" arts
        (gov_ctx ~tag:3 ~subject:[ i 0; i 1 ] ());
      (* F2: TxCert domain 0..10 accepts, 11 rejects, as the older route. *)
      assert_accept ~label:"cert-tag10-accept" arts
        (gov_ctx ~tag:3 ~subject:[ i 0; constr 10 [] ] ());
      assert_reject ~label:"cert-tag11-reject" arts
        (gov_ctx ~tag:3 ~subject:[ i 0; constr 11 [] ] ()))
    [ arts_cert; arts_cert_o1 ];
  List.iter
    (fun arts ->
      assert_reject ~label:"vote-voter-int-reject" arts
        (gov_ctx ~tag:4 ~subject:[ i 1 ] ());
      (* F2: Voter domain 0..2 accepts, 3 rejects, as the older route. *)
      assert_accept ~label:"vote-tag2-accept" arts
        (gov_ctx ~tag:4 ~subject:[ constr 2 [ b "pool-key" ] ] ());
      assert_reject ~label:"vote-tag3-reject" arts
        (gov_ctx ~tag:4 ~subject:[ constr 3 [ constr 0 [ b "c" ] ] ] ()))
    [ arts_vote; arts_vote_o1 ];
  List.iter
    (fun arts ->
      assert_reject ~label:"prop-index-bytes-reject" arts
        (gov_ctx ~tag:5 ~subject:[ b "not-an-int"; well_proc ] ());
      assert_reject ~label:"prop-proc-int-reject" arts
        (gov_ctx ~tag:5 ~subject:[ i 0; i 1 ] ());
      assert_reject ~label:"prop-proc-tag-reject" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 1 [ i 0; well_cred; well_action ] ]
           ());
      assert_reject ~label:"prop-proc-arity-reject" arts
        (gov_ctx ~tag:5 ~subject:[ i 0; constr 0 [ i 0; well_cred ] ] ());
      assert_reject ~label:"prop-deposit-bytes-reject" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 0 [ b "no-deposit"; well_cred; well_action ] ]
           ());
      assert_reject ~label:"prop-cred-arity-reject" arts
        (gov_ctx ~tag:5
           ~subject:
             [ i 0
             ; constr 0
                 [ i 0; constr 0 [ b "a"; b "b" ]; well_action ]
             ]
           ());
      assert_reject ~label:"prop-cred-intkey-reject" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 0 [ i 0; constr 3 [ i 9 ]; well_action ] ]
           ());
      assert_reject ~label:"prop-action-tag-reject" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 0 [ i 0; well_cred; constr 7 [ i 1 ] ] ]
           ());
      (* F1: every ledger GovernanceAction tag 0..6 accepts, 7 rejects. *)
      assert_accept ~label:"prop-action-tag0-accept" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 0 [ i 0; well_cred; constr 0 [] ] ]
           ());
      assert_accept ~label:"prop-action-tag5-accept" arts
        (gov_ctx ~tag:5
           ~subject:[ i 0; constr 0 [ i 0; well_cred; constr 5 [] ] ]
           ());
      (* F2: proposing credential tag in {0,1} accepts, 2 rejects. *)
      assert_reject ~label:"prop-cred-tag2-reject" arts
        (gov_ctx ~tag:5
           ~subject:
             [ i 0; constr 0 [ i 0; constr 2 [ b "cred" ]; constr 6 [ i 1 ] ] ]
           ());
      assert_accept ~label:"prop-cred-tag1-accept" arts
        (gov_ctx ~tag:5
           ~subject:
             [ i 0
             ; constr 0 [ i 0; constr 1 [ b "cred" ]; constr 6 [ i 1 ] ]
             ]
           ());
      assert_accept ~label:"prop-wellformed-accept" arts
        (gov_ctx ~tag:5 ~subject:[ i 0; well_proc ] ()))
    [ arts_prop; arts_prop_o1 ]

(** Extension I (lane 90 r4, relay B1; lane 90 r5 F2): the Rewarding narrow.
    Tag 2 plus the RewardingScript shape, and the credential validated as
    on the older route (ruling 18): Constr kind, tag in {0,1}, exact
    arity 1, bytes key hash — both ledger credential shapes accept (the
    Constr-0 PubKeyCredential and the Constr-1 ScriptCredential); tags
    2/3 reject. Every other purpose, an unknown tag, a short subject
    arity, a non-singular or non-bytes credential, and a non-Constr
    script info reject. *)
let rewarding_narrow_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  r: Rewarding $ ctx`scriptInfo;";
      "  require[\"rewarding gate\"; 1b];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_form_rewarding_narrow _ =
  assert_check_positive_aux "form-rewarding-narrow" rewarding_narrow_source

let test_diag_rewarding_narrow_non_view _ =
  assert_refusal_at ~label:"diag-rewarding-narrow-non-view" ~code:"KARD-E2903"
    ~line:4
    (String.concat "\n"
       [ "/ provenance header, one slash per line.";
         "imports:`PlutusV3;";
         "p:{[ctx]";
         "  r: Rewarding $ 1b;";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_eval_rewarding_narrow_verdicts _ =
  let label = "eval-rewarding-narrow" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") rewarding_narrow_source)
  in
  let arts_o1 = compile_o1 ~label rewarding_narrow_source in
  let pubkey_cred = constr 0 [ fb pkh_a ] in
  let script_cred = constr 1 [ b "script-hash-bytes" ] in
  List.iter
    (fun arts ->
      (* Both ledger credential shapes accept; tags 2/3 reject (F2). *)
      assert_accept ~label:(label ^ "-pubkey-accept") arts
        (gov_ctx ~tag:2 ~subject:[ pubkey_cred ] ());
      assert_accept ~label:(label ^ "-script-accept") arts
        (gov_ctx ~tag:2 ~subject:[ script_cred ] ());
      assert_reject ~label:(label ^ "-cred-tag2-reject") arts
        (gov_ctx ~tag:2 ~subject:[ constr 2 [ b "exotic-key" ] ] ());
      assert_reject ~label:(label ^ "-cred-tag3-reject") arts
        (gov_ctx ~tag:2 ~subject:[ constr 3 [ b "exotic-key" ] ] ());
      assert_reject ~label:(label ^ "-cred-arity-reject") arts
        (gov_ctx ~tag:2 ~subject:[ constr 0 [ b "a"; b "b" ] ] ());
      assert_reject ~label:(label ^ "-cred-intkey-reject") arts
        (gov_ctx ~tag:2 ~subject:[ constr 0 [ i 9 ] ] ());
      assert_reject ~label:(label ^ "-spending-reject") arts
        (gov_ctx ~tag:1
           ~subject:[ constr 0 [ b "x"; i 0 ]; nothing ]
           ());
      assert_reject ~label:(label ^ "-certifying-reject") arts
        (gov_ctx ~tag:3
           ~subject:[ i 0; constr 0 [ b "certificate-bytes"; nothing ] ]
           ());
      assert_reject ~label:(label ^ "-unknown-tag-reject") arts
        (gov_ctx ~tag:9 ~subject:[] ());
      assert_reject ~label:(label ^ "-short-arity-reject") arts
        (gov_ctx ~tag:2 ~subject:[] ());
      assert_reject ~label:(label ^ "-non-constr-reject") arts
        (constr P.ScriptContext.constr_tag
           [ txinfo
               ~valid_range:
                 (interval_data ~lower_closed:true (Finite 0)
                    ~upper_closed:true Pos_inf)
               ~signatories:[] ();
             i 0;
             b "not-constr" ]))
    [ arts; arts_o1 ]

(** B3 (lane 90 r4): the unread payload node is validated as on the older
    route (ruling 18 ledger-context class). A well-formed Nothing passes
    (the datum-less-spend rule: ignorers accept); a malformed Maybe node
    is a named reject. *)
let spending_payload_ignorer_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  require[\"payload ignored\"; 1b];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let spending_maybe_ctx ~maybe () =
  let txinfo_data =
    txinfo
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 2000) ~upper_closed:true
           Pos_inf)
      ~signatories:[ fb pkh_a ] ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag [ constr 0 [ b "in_tx"; i 0 ]; maybe ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(** Ledger-context off drops the B3 payload validations (ruling 18):
    the same malformed nodes the default route rejects are accepted, and
    well-formed rows stay accepted. *)
let compile_ledger_off ~label src =
  let cli =
    match
      Cabol_common.Check_policy.(add_unchecked empty_cli "ledger-context")
    with
    | Ok cli -> cli
    | Error message ->
        assert_failure (label ^ ": unchecked class: " ^ message)
  in
  let policy = Cabol_common.Check_policy.(merge ~cli ~source:[]) in
  let outcome =
    Karda.Surface.with_check_policy policy (fun () ->
        compile_auto ~path:(label ^ "-ledger-off.karda") src)
  in
  artifacts_of ~label:(label ^ "-ledger-off") outcome

let compile_ledger_off_o1 ~label src =
  let cli =
    match
      Cabol_common.Check_policy.(add_unchecked empty_cli "ledger-context")
    with
    | Ok cli -> cli
    | Error message ->
        assert_failure (label ^ ": unchecked class: " ^ message)
  in
  let policy = Cabol_common.Check_policy.(merge ~cli ~source:[]) in
  artifacts_of ~label:(label ^ "-ledger-off-O1")
    (try
       Ok
         (Karda.Surface.with_check_policy policy (fun () ->
              Surface.compile_auto_with
                ~requested_optimization:Cabol_common.Optimization_level.O1
                ~path:(label ^ "-ledger-off-O1.karda") src))
     with Invalid_argument message -> Error message)

(* Extension F unchecked-scope (lane 90 r9 F3): an upper validity fence
   under ledger-context OFF takes the unchecked walk, whose finite and
   infinite continuation copies are sibling lambdas. Each copy builds
   isolated (as validity_checked does): openings and view-memo entries
   recorded while building one copy stay in that copy, so a raw datum
   read after the fence compiles instead of failing with [BE-CPS-WF]
   Free variable in CPS. Cells pin the --unchecked=ledger-context flag
   form and the in-source unchecked header form, at default and -O1,
   with accept/reject verdicts on the compiled artifacts. *)
let upper_fence_datum_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  rawDatum: s`datum;";
      "  require[\"datum must be present\"; 0 = constrTag[rawDatum]];";
      "  maybeFields: constrFields[rawDatum];";
      "  require[\"datum must be present\"; 1 = count[maybeFields]];";
      "  datum: first[maybeFields];";
      "  require[\"before\"; ctx`tx[`validity;`to] <= 5000];";
      "  beneficiary: field[datum; 0];";
      "  signed: beneficiary in ctx`tx`signatories;";
      "  require[\"field vesting\"; signed];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let upper_fence_datum_ctx ~signatories upper =
  let txinfo_data =
    txinfo
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 0) ~upper_closed:true upper)
      ~signatories ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ];
        just (vesting_datum ~beneficiary:pkh_a ~deadline:2000) ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

let test_eval_upper_fence_datum_off _ =
  let label = "eval-upper-fence-datum" in
  let src_off = "unchecked:`ledgerContext;\n" ^ upper_fence_datum_source in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 upper_fence_datum_source));
      ("-O1", compile_o1 ~label upper_fence_datum_source);
      ("-off", compile_ledger_off ~label upper_fence_datum_source);
      ("-off-O1", compile_ledger_off_o1 ~label upper_fence_datum_source);
      ("-src-off", artifacts_of ~label:(label ^ "-src-off")
                      (compile_auto ~path:(label ^ "-src-off.karda") src_off));
      ("-src-off-O1", compile_o1 ~label:(label ^ "-src-off") src_off) ]
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-finite-signed") arts
        (upper_fence_datum_ctx ~signatories:[ fb pkh_a ] (Finite 4000));
      assert_reject ~label:(label ^ tag ^ "-posinf") arts
        (upper_fence_datum_ctx ~signatories:[ fb pkh_a ] Pos_inf);
      assert_reject ~label:(label ^ tag ^ "-unsigned") arts
        (upper_fence_datum_ctx ~signatories:[ fb pkh_b ] (Finite 4000)))
    sets

(* Program-scope TxInfo field floats (lane 90 r9 N1): a repeatedly read
   field is projected once at program scope, right after the TxInfo
   arity check that validated the shape. With ledger-context OFF the
   arity check is skipped but the float still binds, so a
   malformed-arity TxInfo faults at the float — even on a dispatch arm
   the taken path never reads — where the inline walk would have
   accepted (the taken arm reads nothing). Both configurations reject
   fail-closed (ON names the arity gate, OFF faults at the float);
   the stricter-OFF direction on malformed inputs in the opt-out class
   is pinned here. *)
let float_arms_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  A: Constr 0 [];";
      "  B: Constr 1 [];";
      "  Cc: Constr 2 [];";
      ("  s: Spending $ ctx`scriptInfo;");
      "  on[ctx`redeemer;";
      ("     A: [require[\"a\"; 0x" ^ pkh_a ^ " in ctx`tx`signatories];];");
      ("     B: [require[\"b\"; 0x" ^ pkh_b ^ " in ctx`tx`signatories];];");
      "     Cc: [require[\"c\"; 1b];];";
      "     other: reject \"unknown\"];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** An 8-field (malformed-arity) TxInfo: fields 0-7 of the teaching
    shape, so the signatories projection (field 8) has nothing to
    open. *)
let txinfo_8field ~valid_range () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin pkh_b (value_map 10) ];
      empty_list;
      dlist [ txout pkh_b (value_map 5) ];
      i 0;
      empty_map;
      empty_list;
      empty_map;
      valid_range ]

let float_arms_ctx () =
  let txinfo_data =
    txinfo_8field
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 0) ~upper_closed:true
           Pos_inf)
      ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo_data; constr 2 []; script_info ]

let test_eval_float_arms_malformed_off _ =
  let label = "eval-float-arms" in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 float_arms_source));
      ("-O1", compile_o1 ~label float_arms_source);
      ("-off", compile_ledger_off ~label float_arms_source);
      ("-off-O1", compile_ledger_off_o1 ~label float_arms_source) ]
  in
  List.iter
    (fun (tag, arts) ->
      assert_reject ~label:(label ^ tag ^ "-malformed-arity") arts
        (float_arms_ctx ()))
    sets

let test_eval_spending_narrow_payload_verdicts _ =
  let label = "eval-spending-payload" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") spending_payload_ignorer_source)
  in
  let arts_o1 = compile_o1 ~label spending_payload_ignorer_source in
  let arts_off = compile_ledger_off ~label spending_payload_ignorer_source in
  let good_just = just (constr 0 [ b "datum-bytes" ]) in
  let malformed =
    [ constr 5 [ b "x" ];
      constr 0 [ b "a"; b "b" ];
      constr 1 [ b "a" ];
      i 5;
      b "raw" ]
  in
  List.iter
    (fun arts ->
      assert_accept ~label:(label ^ "-just-accept") arts
        (spending_maybe_ctx ~maybe:good_just ());
      assert_accept ~label:(label ^ "-nothing-accept") arts
        (spending_maybe_ctx ~maybe:nothing ());
      assert_reject ~label:(label ^ "-wrong-tag-reject") arts
        (spending_maybe_ctx ~maybe:(constr 5 [ b "x" ]) ());
      assert_reject ~label:(label ^ "-just-arity-reject") arts
        (spending_maybe_ctx ~maybe:(constr 0 [ b "a"; b "b" ]) ());
      assert_reject ~label:(label ^ "-nothing-arity-reject") arts
        (spending_maybe_ctx ~maybe:(constr 1 [ b "a" ]) ());
      assert_reject ~label:(label ^ "-int-reject") arts
        (spending_maybe_ctx ~maybe:(i 5) ());
      assert_reject ~label:(label ^ "-bytes-reject") arts
        (spending_maybe_ctx ~maybe:(b "raw") ()))
    [ arts; arts_o1 ];
  (* Ledger-context off: the payload validations are gone — every
     malformed node accepts — while well-formed rows still accept. *)
  assert_accept ~label:(label ^ "-off-just-accept") arts_off
    (spending_maybe_ctx ~maybe:good_just ());
  assert_accept ~label:(label ^ "-off-nothing-accept") arts_off
    (spending_maybe_ctx ~maybe:nothing ());
  List.iter
    (fun maybe ->
      assert_accept ~label:(label ^ "-off-malformed-accept") arts_off
        (spending_maybe_ctx ~maybe ()))
    malformed

(** Lane 90 r10: an unread narrow binding keeps the purpose gate but drops
    its nominal casts under ledger-context off. The [s] binding above is
    never read, so the off artifact no longer validates the unread
    TxOutRef: malformed outref nodes accept (as on the older route),
    while the default route still named-rejects them (ruling-18
    strictness stands) and a non-Spending purpose still rejects
    everywhere (the tag require stays). Before the skip, the off builds
    below rejected the malformed outref rows (scratch si_probe,
    off=reject/evaluator); after, they accept like the older route. *)
let spending_outref_ctx ~outref ~maybe () =
  let txinfo_data =
    txinfo
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 2000) ~upper_closed:true
           Pos_inf)
      ~signatories:[ fb pkh_a ] ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag [ outref; maybe ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

let test_eval_spending_narrow_unused_cast_off _ =
  let label = "eval-spending-unused-cast" in
  let good_outref = constr 0 [ b "in_tx"; i 0 ] in
  let good_just = just (constr 0 [ b "datum-bytes" ]) in
  let malformed_outrefs =
    [ constr 0 [ b "in_tx"; b "not-an-int" ];
      constr 0 [ i 999; i 0 ];
      i 7 ]
  in
  let wrong_purpose_ctx () =
    let txinfo_data =
      txinfo
        ~valid_range:
          (interval_data ~lower_closed:true (Finite 2000)
             ~upper_closed:true Pos_inf)
        ~signatories:[ fb pkh_a ] ()
    in
    let script_info =
      constr P.ScriptInfo.minting_tag [ b "policy-bytes" ]
    in
    constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]
  in
  let sets =
    [ ("", artifacts_of ~label
          (compile_auto ~path:(label ^ ".karda")
             spending_payload_ignorer_source));
      ("-o1", compile_o1 ~label spending_payload_ignorer_source);
      ("-off", compile_ledger_off ~label spending_payload_ignorer_source);
      ("-off-O1", compile_ledger_off_o1 ~label spending_payload_ignorer_source) ]
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-wellformed-accept") arts
        (spending_outref_ctx ~outref:good_outref ~maybe:good_just ());
      assert_reject ~label:(label ^ tag ^ "-wrong-purpose-reject") arts
        (wrong_purpose_ctx ()))
    sets;
  List.iter
    (fun (tag, arts) ->
      List.iter
        (fun outref ->
          assert_reject ~label:(label ^ tag ^ "-lock-malformed-outref-reject")
            arts
            (spending_outref_ctx ~outref ~maybe:good_just ()))
        malformed_outrefs)
    (List.filter (fun (tag, _) -> tag = "" || tag = "-o1") sets);
  List.iter
    (fun (tag, arts) ->
      List.iter
        (fun outref ->
          assert_accept ~label:(label ^ tag ^ "-off-malformed-accept") arts
            (spending_outref_ctx ~outref ~maybe:good_just ()))
        malformed_outrefs)
    (List.filter (fun (tag, _) -> tag = "-off" || tag = "-off-O1") sets)

(** Lane 90 r10: a dead context-cell cast shadowed by a dead alias (the
    V2-skeleton shape — an unread narrow chain under a constant body) must
    still compile under ledger-context off. The emitted cast keeps the
    shadowed bind alive; the name-keyed fixpoint once let the alias
    silence the cast's mention and died with [unbound name rawCtx]. *)
let skeleton_shadow_source =
  String.concat "\n"
    [ "/ skeleton shadow.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  require[\"skeleton\"; 1b];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let skeleton_ctx () =
  let txinfo_data =
    mint_txinfo ~inputs:[] ~mint:(U.Map [])
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 0) ~upper_closed:true
           Pos_inf)
      ~signatories:[] ()
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; constr 0 [] ]

let test_eval_skeleton_shadow_off _ =
  let label = "eval-skeleton-shadow" in
  let sets =
    [ ("-off", compile_ledger_off ~label skeleton_shadow_source);
      ("-off-O1", compile_ledger_off_o1 ~label skeleton_shadow_source) ]
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-accept") arts (skeleton_ctx ()))
    sets

(** Lane 90 r10 F-A: an element-wise `=`/`<>` leg over a bare name
    bound to a `where` result resolves to the nest (the A2b inline path).
    Cells at default/-O1, checks ON and ledger-context off. *)
let where_alias_eq_source =
  String.concat "\n"
    [ "/ where-alias eq (F-A A2).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = m`currencySymbol);";
      "  ones: sel = 1;";
      "  n: +/ int[ones];";
      "  require[\"n\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let where_alias_ne_source =
  String.concat "\n"
    [ "/ where-alias ne (F-A A2c).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = m`currencySymbol);";
      "  twos: sel <> 1;";
      "  n: +/ int[twos];";
      "  require[\"n2\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let where_alias_inline_reduce_source =
  String.concat "\n"
    [ "/ where-alias inline reduce (F-A third leg).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = m`currencySymbol);";
      "  n: +/ int[sel = 1];";
      "  require[\"n3\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** Lane 90 r10 N3: scalar-left element-wise legs normalize list-first
    (equality is symmetric; the emitter's eq fold assumes the list on
    the left). Cells at default/-O1, checks ON and ledger-context off. *)
let scalar_left_eq_source =
  String.concat "\n"
    [ "/ scalar-left eq (N3 R1).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  n: +/ int[0 = ctx`tx[`inputs;`index]];";
      "  require[\"r1\"; n = 0];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let scalar_left_ne_source =
  String.concat "\n"
    [ "/ scalar-left ne (N3 R4 shape).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  n: +/ int[2 <> ctx`tx[`mint;`quantity]];";
      "  require[\"r5\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let where_alias_ctx ~policy ~mint () =
  minting_ctx ~policy ~inputs:[] ~mint ~signatories:[] ~lower:(Finite 0) ()

let test_eval_where_alias_eq _ =
  let label = "eval-where-alias-eq" in
  let policy = String.make 56 '7' in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 where_alias_eq_source));
      ("-O1", compile_o1 ~label where_alias_eq_source);
      ("-off", compile_ledger_off ~label where_alias_eq_source);
      ("-off-O1", compile_ledger_off_o1 ~label where_alias_eq_source) ]
  in
  let qty1 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 1) ]) ]) () in
  let qty2 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 2) ]) ]) () in
  let two_ones =
    where_alias_ctx ~policy
      ~mint:(mint_map [ (policy, [ ("a", 1); ("b", 1) ]) ]) ()
  in
  let empty = where_alias_ctx ~policy ~mint:(mint_map []) () in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-qty1-accept") arts qty1;
      assert_reject ~label:(label ^ tag ^ "-qty2-reject") arts qty2;
      assert_reject ~label:(label ^ tag ^ "-two-ones-reject") arts two_ones;
      assert_reject ~label:(label ^ tag ^ "-empty-reject") arts empty)
    sets

let test_eval_where_alias_ne _ =
  let label = "eval-where-alias-ne" in
  let policy = String.make 56 '7' in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 where_alias_ne_source));
      ("-O1", compile_o1 ~label where_alias_ne_source);
      ("-off", compile_ledger_off ~label where_alias_ne_source);
      ("-off-O1", compile_ledger_off_o1 ~label where_alias_ne_source) ]
  in
  let qty2 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 2) ]) ]) () in
  let qty1 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 1) ]) ]) () in
  let mixed =
    where_alias_ctx ~policy
      ~mint:(mint_map [ (policy, [ ("a", 1); ("b", 2) ]) ]) ()
  in
  let empty = where_alias_ctx ~policy ~mint:(mint_map []) () in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-qty2-accept") arts qty2;
      assert_accept ~label:(label ^ tag ^ "-mixed-accept") arts mixed;
      assert_reject ~label:(label ^ tag ^ "-qty1-reject") arts qty1;
      assert_reject ~label:(label ^ tag ^ "-empty-reject") arts empty)
    sets

let test_eval_where_alias_inline_reduce _ =
  let label = "eval-where-alias-inline" in
  let policy = String.make 56 '7' in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 where_alias_inline_reduce_source));
      ("-O1", compile_o1 ~label where_alias_inline_reduce_source);
      ("-off", compile_ledger_off ~label where_alias_inline_reduce_source);
      ("-off-O1", compile_ledger_off_o1 ~label where_alias_inline_reduce_source) ]
  in
  let qty1 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 1) ]) ]) () in
  let qty2 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 2) ]) ]) () in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-qty1-accept") arts qty1;
      assert_reject ~label:(label ^ tag ^ "-qty2-reject") arts qty2)
    sets

let test_eval_scalar_left_eq _ =
  let label = "eval-scalar-left-eq" in
  let policy = String.make 56 '7' in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 scalar_left_eq_source));
      ("-O1", compile_o1 ~label scalar_left_eq_source);
      ("-off", compile_ledger_off ~label scalar_left_eq_source);
      ("-off-O1", compile_ledger_off_o1 ~label scalar_left_eq_source) ]
  in
  let no_inputs =
    minting_ctx ~policy ~inputs:[] ~mint:(mint_map []) ~signatories:[]
      ~lower:(Finite 0) ()
  in
  let idx0 =
    minting_ctx ~policy
      ~inputs:[ txin_ref ~txid:(String.make 64 '1') ~index:0 ]
      ~mint:(mint_map []) ~signatories:[] ~lower:(Finite 0) ()
  in
  let idx5 =
    minting_ctx ~policy
      ~inputs:[ txin_ref ~txid:(String.make 64 '1') ~index:5 ]
      ~mint:(mint_map []) ~signatories:[] ~lower:(Finite 0) ()
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-no-inputs-accept") arts no_inputs;
      assert_accept ~label:(label ^ tag ^ "-idx5-accept") arts idx5;
      assert_reject ~label:(label ^ tag ^ "-idx0-reject") arts idx0)
    sets

let test_eval_scalar_left_ne _ =
  let label = "eval-scalar-left-ne" in
  let policy = String.make 56 '7' in
  let sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda")
                                 scalar_left_ne_source));
      ("-O1", compile_o1 ~label scalar_left_ne_source);
      ("-off", compile_ledger_off ~label scalar_left_ne_source);
      ("-off-O1", compile_ledger_off_o1 ~label scalar_left_ne_source) ]
  in
  let qty3 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 3) ]) ]) () in
  let qty2 = where_alias_ctx ~policy ~mint:(mint_map [ (policy, [ ("a", 2) ]) ]) () in
  let mixed23 =
    where_alias_ctx ~policy
      ~mint:(mint_map [ (policy, [ ("a", 2); ("b", 3) ]) ]) ()
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-qty3-accept") arts qty3;
      assert_accept ~label:(label ^ tag ^ "-mixed-accept") arts mixed23;
      assert_reject ~label:(label ^ tag ^ "-qty2-reject") arts qty2)
    sets

(** Lane 90 r11 B1: the fused single-needle count computes MEMBERSHIP
    (0/1), exactly like the unfused one-flag vector sum — 1 iff the
    needle is present, however many times the haystack repeats it.
    (The r10 fuse counted haystack occurrences: n = 2 on [k;k].)
    Cells over the ledger signatories: needle absent / present once /
    present many times (including interleaved); n = 0/1/2 compared
    with =, <=, >=, <>; default and -O1, checks ON and
    ledger-context off. Expectations compute membership (0/1)
    independently of the compiler. *)
let sn_ledger_source ~op ~const =
  String.concat "\n"
    [ "/ single-needle membership count (lane 90 r11 B1).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  k: 0x" ^ pkh_a ^ ";";
      "  needles: [k];";
      "  hits: needles in ctx`tx`signatories;";
      "  n: +/ int[hits];";
      "  require[\"sn\"; n " ^ op ^ " " ^ string_of_int const ^ "];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** The same fused shape with the needle inlined at the use site. *)
let sn_inline_source =
  String.concat "\n"
    [ "/ single-needle membership count, inline needle (lane 90 r11 B1).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  k: 0x" ^ pkh_a ^ ";";
      "  n: +/ int[[k] in ctx`tx`signatories];";
      "  require[\"sn inline\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(** The fused shape over plain bytes: lane 90 r33 (review r30 B3) — a
    quoted needle in the signatory key slot refuses (KARD-E2825), so
    this source is refusal-only on every config. *)
let sn_plain_source =
  String.concat "\n"
    [ "/ single-needle membership count, plain-bytes needle (lane 90 r11 B1).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  needles: [\"cust\"];";
      "  hits: needles in ctx`tx`signatories;";
      "  n: +/ int[hits];";
      "  require[\"sn plain\"; n = 1];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_eval_single_needle_count_ledger _ =
  let label = "eval-sn-ledger" in
  let key = fb pkh_a in
  let other = fb pkh_b in
  let rows =
    [ ("empty", []); ("other", [ other ]); ("once", [ key ]);
      ("once-other", [ other; key ]); ("twice", [ key; key ]);
      ("interleaved", [ other; key; other; key ]) ]
  in
  let present = function
    | "empty" | "other" -> 0
    | _ -> 1
  in
  let ctx signers =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:signers ~lower_closed:true
      (Finite 2000) ()
  in
  let run_source ~tag src accept =
    let sets =
      [ ("", artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src));
        ("-O1", compile_o1 ~label src);
        ("-off", compile_ledger_off ~label src);
        ("-off-O1", compile_ledger_off_o1 ~label src) ]
    in
    List.iter
      (fun (cfgtag, arts) ->
        List.iter
          (fun (name, signers) ->
            let l = Printf.sprintf "%s%s-%s-%s" label tag cfgtag name in
            if accept (present name) then assert_accept ~label:l arts (ctx signers)
            else assert_reject ~label:l arts (ctx signers))
          rows)
      sets
  in
  List.iter
    (fun (tag, op, const, accept) ->
      run_source ~tag:(tag ^ op ^ string_of_int const)
        (sn_ledger_source ~op ~const)
        accept)
    [ ("eq", "=", 0, fun v -> v = 0); ("eq", "=", 1, fun v -> v = 1);
      ("eq", "=", 2, fun v -> v = 2); ("le", "<=", 1, fun v -> v <= 1);
      ("ge", ">=", 1, fun v -> v >= 1); ("ge", ">=", 2, fun v -> v >= 2);
      ("ne", "<>", 1, fun v -> v <> 1) ];
  run_source ~tag:"inline-eq1" sn_inline_source (fun v -> v = 1);
  (* Lane 90 r33 (review r30 B3, FAM-2): a quoted needle in a key slot
     refuses at compile time (KARD-E2825) on every config — the
     bytewise-walk twins are retired; the 0x-needle rows above still
     cover runtime accept/reject. *)
  let plain_refuses ~tag result =
    match result with
    | Error message ->
        assert_bool
          (label ^ "-plain" ^ tag ^ ": expected KARD-E2825 in: " ^ message)
          (contains_sub ~sub:"KARD-E2825" message)
    | Ok _ ->
        assert_failure
          (label ^ "-plain" ^ tag ^ ": expected refusal, compiled cleanly")
  in
  let unchecked policy f =
    Karda.Surface.with_check_policy policy f
  in
  let off_policy =
    match
      Cabol_common.Check_policy.(add_unchecked empty_cli "ledger-context")
    with
    | Ok cli -> Cabol_common.Check_policy.(merge ~cli ~source:[])
    | Error message ->
        assert_failure (label ^ ": unchecked class: " ^ message)
  in
  plain_refuses ~tag:""
    (compile_auto ~path:(label ^ "-plain.karda") sn_plain_source);
  plain_refuses ~tag:"-O1"
    (try
       Ok
         (Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:(label ^ "-plain-O1.karda") sn_plain_source)
     with Invalid_argument message -> Error message);
  plain_refuses ~tag:"-off"
    (unchecked off_policy (fun () ->
         compile_auto ~path:(label ^ "-plain-ledger-off.karda")
           sn_plain_source));
  plain_refuses ~tag:"-off-O1"
    (unchecked off_policy (fun () ->
         try
           Ok
             (Surface.compile_auto_with
                ~requested_optimization:Cabol_common.Optimization_level.O1
                ~path:(label ^ "-plain-ledger-off-O1.karda") sn_plain_source)
         with Invalid_argument message -> Error message))

(** Lane 90 r11 B1: the fused single-needle membership over a
    datum-read haystack (ledger-reachable duplicates: the same key
    listed twice must still count 1). Cells at default and -O1,
    checks ON and ledger-context off. *)
let sn_datum_source ~op ~const =
  String.concat "\n"
    [ "/ single-needle membership count over a datum list (lane 90 r11 B1).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  raw: s`datum;";
      "  require[\"datum present\"; 0 = constrTag[raw]];";
      "  d: first[constrFields[raw]];";
      "  hay: field[d; 0];";
      "  k: 0x" ^ pkh_a ^ ";";
      "  needles: [k];";
      "  hits: needles in hay;";
      "  n: +/ int[hits];";
      "  require[\"sn datum\"; n " ^ op ^ " " ^ string_of_int const ^ "];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_eval_single_needle_count_datum _ =
  let label = "eval-sn-datum" in
  let key = fb pkh_a in
  let other = fb pkh_b in
  let rows =
    [ ("once", [ key ]); ("twice", [ key; key ]);
      ("dup-other", [ other; key; key ]); ("empty", []); ("other", [ other ]) ]
  in
  let present = function
    | "once" | "twice" | "dup-other" -> 1
    | _ -> 0
  in
  let ctx keys =
    spending_ctx
      ~datum:(Some (constr 0 [ dlist keys ]))
      ~tag_override:None ~signatories:[] ~lower_closed:true (Finite 2000)
      ()
  in
  List.iter
    (fun (tag, op, const, accept) ->
      let src = sn_datum_source ~op ~const in
      let sets =
        [ ("", artifacts_of ~label (compile_auto ~path:(label ^ tag ^ ".karda") src));
          ("-O1", compile_o1 ~label:(label ^ tag) src);
          ("-off", compile_ledger_off ~label:(label ^ tag) src);
          ("-off-O1", compile_ledger_off_o1 ~label:(label ^ tag) src) ]
      in
      List.iter
        (fun (cfgtag, arts) ->
          List.iter
            (fun (name, keys) ->
              let l =
                Printf.sprintf "%s-%s%s-%s" label tag cfgtag name
              in
              if accept (present name) then
                assert_accept ~label:l arts (ctx keys)
              else assert_reject ~label:l arts (ctx keys))
            rows)
        sets)
    [ ("eq1", "=", 1, fun v -> v = 1); ("eq2", "=", 2, fun v -> v = 2) ]

(** Lane 90 r11: cells for the exact small-count fuse (lane 90 r10
    ITEM 2, c43085ffb: [n = count l] for 2 <= n <= 8 lowers as a
    null-guarded spine probe inside a user require; anything else
    keeps the length walk) alongside the unfused out-of-range
    controls. Signatory counts, a disjunction, a bound (non-require)
    count, a datum-arity count and a redeemer-arity count; default
    and -O1, checks ON and ledger-context off. *)
let ec_sig_source cond =
  String.concat "\n"
    [ "/ exact small count over signatories (lane 90 r11).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  require[\"ec\"; " ^ cond ^ "];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let ec_datum_source =
  String.concat "\n"
    [ "/ exact small count over datum arity (lane 90 r11).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  raw: s`datum;";
      "  require[\"datum present\"; 0 = constrTag[raw]];";
      "  d: first[constrFields[raw]];";
      "  require[\"shape\"; 4 = count[constrFields[d]]];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let ec_redeemer_source =
  String.concat "\n"
    [ "/ exact small count over redeemer arity (lane 90 r11).";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  require[\"redeemer two fields\"; count[constrFields[ctx`redeemer]] = 2];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_eval_exact_small_count _ =
  let label = "eval-exact-count" in
  let sig_key j = fb (Printf.sprintf "%056x" j) in
  let sig_rows =
    List.init 11 (fun n ->
        (Printf.sprintf "n%d" n, List.init n sig_key))
  in
  let sig_ctx signers =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:signers ~lower_closed:true
      (Finite 2000) ()
  in
  let run_sig ~tag src accept =
    let sets =
      [ ("", artifacts_of ~label (compile_auto ~path:(label ^ tag ^ ".karda") src));
        ("-O1", compile_o1 ~label:(label ^ tag) src);
        ("-off", compile_ledger_off ~label:(label ^ tag) src);
        ("-off-O1", compile_ledger_off_o1 ~label:(label ^ tag) src) ]
    in
    List.iter
      (fun (cfgtag, arts) ->
        List.iter
          (fun (name, signers) ->
            let l = Printf.sprintf "%s-%s%s-%s" label tag cfgtag name in
            if accept (List.length signers) then
              assert_accept ~label:l arts (sig_ctx signers)
            else assert_reject ~label:l arts (sig_ctx signers))
          sig_rows)
      sets
  in
  run_sig ~tag:"eq3-left" (ec_sig_source "3 = count[ctx`tx`signatories]")
    (fun c -> c = 3);
  run_sig ~tag:"eq2-right" (ec_sig_source "count[ctx`tx`signatories] = 2")
    (fun c -> c = 2);
  run_sig ~tag:"eq8-right" (ec_sig_source "count[ctx`tx`signatories] = 8")
    (fun c -> c = 8);
  run_sig ~tag:"eq9-left" (ec_sig_source "9 = count[ctx`tx`signatories]")
    (fun c -> c = 9);
  run_sig ~tag:"eq1-right" (ec_sig_source "count[ctx`tx`signatories] = 1")
    (fun c -> c = 1);
  run_sig ~tag:"eq0-right" (ec_sig_source "count[ctx`tx`signatories] = 0")
    (fun c -> c = 0);
  run_sig ~tag:"or23"
    (ec_sig_source "(count[ctx`tx`signatories] = 2) | (3 = count[ctx`tx`signatories])")
    (fun c -> c = 2 || c = 3);
  run_sig ~tag:"bound3"
    (String.concat "\n"
       [ "/ exact small count, bound form (lane 90 r11).";
         "imports:`PlutusV3;";
         "p:{[ctx]";
         "  s: Spending $ ctx`scriptInfo;";
         "  c: count[ctx`tx`signatories] = 3;";
         "  require[\"bound\"; c];";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.anyValidator[p];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])
    (fun c -> c = 3);
  (* Datum arity: s`datum yields the Maybe cell (Constr 0 [datum]), so
     one first/constrFields step peels one level: d is the Constr 0 of
     arity n below, exactly the FC05/FC06-port datum-arity shape. *)
  let datum_rows =
    List.init 7 (fun n ->
        (Printf.sprintf "arity%d" n, constr 0 (List.init n (fun j -> i j))))
    @ [ ("first-int", constr 0 [ constr 0 [ i 5 ] ]); ("raw-int", i 4);
        ("raw-list", dlist [ i 1; i 2 ]) ]
  in
  let datum_ctx datum =
    spending_ctx ~datum:(Some datum) ~tag_override:None ~signatories:[]
      ~lower_closed:true (Finite 2000) ()
  in
  let datum_sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ "-datum.karda")
                                  ec_datum_source));
      ("-O1", compile_o1 ~label:(label ^ "-datum") ec_datum_source);
      ("-off", compile_ledger_off ~label:(label ^ "-datum") ec_datum_source);
      ("-off-O1", compile_ledger_off_o1 ~label:(label ^ "-datum") ec_datum_source) ]
  in
  List.iter
    (fun (cfgtag, arts) ->
      List.iter
        (fun (name, datum) ->
          let l = label ^ "-datum" ^ cfgtag ^ "-" ^ name in
          if name = "arity4" then assert_accept ~label:l arts (datum_ctx datum)
          else assert_reject ~label:l arts (datum_ctx datum))
        datum_rows)
    datum_sets;
  (* Redeemer arity. *)
  let redeemer_rows =
    List.init 5 (fun n ->
        (Printf.sprintf "arity%d" n, constr 0 (List.init n (fun j -> i j))))
    @ [ ("int", i 2) ]
  in
  let redeemer_ctx redeemer =
    spending_ctx
      ~datum:(Some (vesting_datum ~beneficiary:pkh_a ~deadline:2000))
      ~tag_override:None ~signatories:[] ~lower_closed:true (Finite 2000)
      ~redeemer ()
  in
  let redeemer_sets =
    [ ("", artifacts_of ~label (compile_auto ~path:(label ^ "-redeemer.karda")
                                  ec_redeemer_source));
      ("-O1", compile_o1 ~label:(label ^ "-redeemer") ec_redeemer_source);
      ("-off", compile_ledger_off ~label:(label ^ "-redeemer") ec_redeemer_source);
      ("-off-O1", compile_ledger_off_o1 ~label:(label ^ "-redeemer") ec_redeemer_source) ]
  in
  List.iter
    (fun (cfgtag, arts) ->
      List.iter
        (fun (name, redeemer) ->
          let l = label ^ "-redeemer" ^ cfgtag ^ "-" ^ name in
          if name = "arity2" then
            assert_accept ~label:l arts (redeemer_ctx redeemer)
          else assert_reject ~label:l arts (redeemer_ctx redeemer))
        redeemer_rows)
    redeemer_sets

(** Lane 90 r14 B1: the fused mint (count, sum) memo keys by resolved
    denotation, not spelling. A policy expression containing a name
    rebound one level down — or a helper lambda parameter at a second
    call site — must not reuse the first leg's walk. Each program below
    has an accept-on-mintA-only twin (c2eq0 / q2eq0 / r16) and an
    accept-on-mintA+B twin (c2eq1 / q2eq3 / r17); pre-fix HEAD flipped
    both twins (accept<->reject) at default and -O1, checks ON and
    ledger-context off, while R11 matched truth on every row. The
    sources below are byte-identical to the pluc-verified review
    probes (including the doubled imports line where the probe
    concatenates a helper prelude); expectations were cross-checked
    under the pinned pluc against R11 (see the lane report). *)
let shadow_pol_a = Bytes.make 28 'A'
let shadow_pol_b = Bytes.make 28 'B'

let shadow_mint_a = U.Map [ (U.B shadow_pol_a, U.Map [ (b "t", i 7) ]) ]

let shadow_mint_ab =
  U.Map
    [ (U.B shadow_pol_a, U.Map [ (b "t", i 7) ]);
      (U.B shadow_pol_b, U.Map [ (b "u", i 3) ]) ]

let shadow_datum =
  constr 0 [ U.B shadow_pol_a; constr 0 [ U.B shadow_pol_b ] ]

let shadow_vest pol = constr 0 [ U.B pol; i 1000 ]

let shadow_vest_datum =
  constr 0 [ just (shadow_vest shadow_pol_a); just (shadow_vest shadow_pol_b) ]

let shadow_ctx ~mint ~datum () =
  spending_ctx ~datum:(Some datum) ~tag_override:None ~signatories:[]
    ~mint:(Some mint) ~lower_closed:true (Finite 0) ()

let shadow_sets ~label ~tag src =
  [ ("", artifacts_of ~label (compile_auto ~path:(label ^ tag ^ ".karda") src));
    ("-O1", compile_o1 ~label:(label ^ tag) src);
    ("-off", compile_ledger_off ~label:(label ^ tag) src);
    ("-off-O1", compile_ledger_off_o1 ~label:(label ^ tag) src) ]

let shadow_run ~label ~tag ~datum src accept =
  let rows = [ ("mintA-only", shadow_mint_a); ("mintA+B", shadow_mint_ab) ] in
  let sets = shadow_sets ~label ~tag src in
  List.iter
    (fun (cfgtag, arts) ->
      List.iter
        (fun (name, mint) ->
          let l = Printf.sprintf "%s-%s%s-%s" label tag cfgtag name in
          if accept name then
            assert_accept ~label:l arts (shadow_ctx ~mint ~datum ())
          else assert_reject ~label:l arts (shadow_ctx ~mint ~datum ()))
        rows)
    sets

let shadow_prelude_body =
  [ "  s: Spending $ ctx`scriptInfo;";
    "  rawDatum: s`datum;";
    "  require[\"datum must be present\"; 0 = constrTag[rawDatum]];";
    "  maybeFields: constrFields[rawDatum];";
    "  require[\"datum must be present\"; 1 = count[maybeFields]];" ]

let shadow_tail =
  [ "  1b";
    " };";
    "compiledValidator:PlutusV3.anyValidator[p];";
    "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let shadow_plain_prelude = [ "imports:`PlutusV3;"; "p:{[ctx]" ]

(** The review's p_shadow2 program: the second leg reads field[d; 0]
    after d is rebound to field[d; 1]. *)
let shadow_rebind_count_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  c1: +/ int[ctx`tx[`mint;`policy] = field[d; 0]];";
        "  d: field[d; 1];";
        "  c2: +/ int[ctx`tx[`mint;`policy] = field[d; 0]];";
        "  require[\"c1\"; c1 = 1];";
        Printf.sprintf "  require[\"c2\"; c2 = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_rebind_count _ =
  let label = "eval-shadow-rebind-count" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"c2eq0"
    (shadow_rebind_count_source ~expected:0)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"c2eq1"
    (shadow_rebind_count_source ~expected:1)
    (fun name -> String.equal name "mintA+B")

(** The review's p_shadow2 sum form: quantity sums masked by the
    rebound policy. Truth on mintA-only is q2 = 0, on mintA+B q2 = 3. *)
let shadow_rebind_sum_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  q1: +/ (ctx`tx[`mint;`quantity] where \
         (ctx`tx[`mint;`policy] = field[d; 0]));";
        "  d: field[d; 1];";
        "  q2: +/ (ctx`tx[`mint;`quantity] where \
         (ctx`tx[`mint;`policy] = field[d; 0]));";
        "  require[\"q1\"; q1 = 7];";
        Printf.sprintf "  require[\"q2\"; q2 = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_rebind_sum _ =
  let label = "eval-shadow-rebind-sum" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"q2eq0"
    (shadow_rebind_sum_source ~expected:0)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"q2eq3"
    (shadow_rebind_sum_source ~expected:3)
    (fun name -> String.equal name "mintA+B")

(** The review's p_shadow2 helper-lambda form: the parameter denotes a
    different policy at each inlined call site. *)
let shadow_lambda_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;";
       "cnt:{[pols;pol]";
       "  +/ int[pols = pol]";
       " };";
       "p:{[ctx]" ]
    @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  c1: cnt[ctx`tx[`mint;`policy]; field[d; 0]];";
        "  d: field[d; 1];";
        "  c2: cnt[ctx`tx[`mint;`policy]; field[d; 0]];";
        "  require[\"c1\"; c1 = 1];";
        Printf.sprintf "  require[\"c2\"; c2 = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_lambda _ =
  let label = "eval-shadow-lambda" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"c2eq0"
    (shadow_lambda_source ~expected:0)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"c2eq1"
    (shadow_lambda_source ~expected:1)
    (fun name -> String.equal name "mintA+B")

(** Lane 90 r14 mutant M1: rebinding inside a nested scope — the helper
    rebinds its own parameter between the two fused legs, so the
    nested q inside field[q; 0] denotes a different value per leg. *)
let shadow_nested_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;";
       "cnt:{[pols;q;other]";
       "  c1: +/ int[pols = field[q; 0]];";
       "  q: other;";
       "  c2: +/ int[pols = field[q; 0]];";
       "  c1 * 16 + c2";
       " };";
       "imports:`PlutusV3;";
       "p:{[ctx]" ]
    @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  r: cnt[ctx`tx[`mint;`policy]; d; field[d; 1]];";
        Printf.sprintf "  require[\"r\"; r = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_nested_rebind _ =
  let label = "eval-shadow-nested-rebind" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"r16"
    (shadow_nested_source ~expected:16)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"r17"
    (shadow_nested_source ~expected:17)
    (fun name -> String.equal name "mintA+B")

(** Lane 90 r14 mutant M2: the same helper called with two different
    policy args and no rebinding — each inlined call site walks its
    own policy. *)
let shadow_two_calls_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;";
       "cnt:{[pols;pol]";
       "  +/ int[pols = pol]";
       " };";
       "imports:`PlutusV3;";
       "p:{[ctx]" ]
    @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pa: field[d; 0];";
        "  pb: field[field[d; 1]; 0];";
        "  c1: cnt[ctx`tx[`mint;`policy]; pa];";
        "  c2: cnt[ctx`tx[`mint;`policy]; pb];";
        "  require[\"c1\"; c1 = 1];";
        Printf.sprintf "  require[\"c2\"; c2 = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_two_calls _ =
  let label = "eval-shadow-two-calls" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"c2eq0"
    (shadow_two_calls_source ~expected:0)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"c2eq1"
    (shadow_two_calls_source ~expected:1)
    (fun name -> String.equal name "mintA+B")

(** Lane 90 r14 mutant M3: the same v`beneficiary spelling under two
    different $ narrows — v is rebound through a second VestingDatum
    narrow of a different Maybe cell. *)
let shadow_two_narrows_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3`VestingDatumV1;"; "p:{[ctx]" ]
    @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  x: field[d; 0];";
        "  v: VestingDatumV1.VestingDatum $ x;";
        "  c1: +/ int[ctx`tx[`mint;`policy] = v`beneficiary];";
        "  x: field[d; 1];";
        "  v: VestingDatumV1.VestingDatum $ x;";
        "  c2: +/ int[ctx`tx[`mint;`policy] = v`beneficiary];";
        "  require[\"c1\"; c1 = 1];";
        Printf.sprintf "  require[\"c2\"; c2 = %d];" expected ]
    @ shadow_tail)

let test_eval_shadow_two_narrows _ =
  let label = "eval-shadow-two-narrows" in
  let run = shadow_run ~label ~datum:shadow_vest_datum in
  run ~tag:"c2eq0"
    (shadow_two_narrows_source ~expected:0)
    (fun name -> String.equal name "mintA-only");
  run ~tag:"c2eq1"
    (shadow_two_narrows_source ~expected:1)
    (fun name -> String.equal name "mintA+B")

(** Lane 90 r15 B2: alias substitution captures a later rebinding. The
    checker freshens every SBind (and lambda parameter, dispatch arm
    field) to a unique internal binder at check time, so a stored
    expression denotes its definition's bindings and may be substituted
    at any use. Each program below has an accept-on-mintA-only twin
    (c2eq1 / qeq7 / ceq1) and a reject twin, or signatory twins for the
    membership shape; pre-fix HEAD flipped the mintA-only (resp. signed)
    rows. The sources below are byte-identical to the pluc-verified
    review probes (p_break.py) and lane mutants (p_b2mut.py);
    expectations were cross-checked under the pinned pluc against truth
    (see the lane report). *)

let b2_lit_a = String.make 28 'A'

let b2_lit_b = String.make 28 'B'

let b2_sig_a = String.concat "" (List.init 28 (fun _ -> "a1"))

let b2_sig_b = String.concat "" (List.init 28 (fun _ -> "b2"))

let b2_sig_ctx ~signatories () =
  spending_ctx ~datum:(Some shadow_datum) ~tag_override:None ~signatories
    ~lower_closed:true (Finite 0) ()

let b2_sig_run ~label ~tag src accept =
  let rows = [ ("signedA", [ fb b2_sig_a ]); ("signedB", [ fb b2_sig_b ]) ] in
  let sets = shadow_sets ~label ~tag src in
  List.iter
    (fun (cfgtag, arts) ->
      List.iter
        (fun (name, sigs) ->
          let l = Printf.sprintf "%s-%s%s-%s" label tag cfgtag name in
          if accept name then assert_accept ~label:l arts (b2_sig_ctx ~signatories:sigs ())
          else assert_reject ~label:l arts (b2_sig_ctx ~signatories:sigs ()))
        rows)
    sets

(** The review's P1: pol denotes field[d; 0] with d = first[maybeFields];
    the later rebinding of d must not change pol's value. *)
let b2_alias_capture_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pol: field[d; 0];";
        "  d: field[d; 1];";
        "  c: +/ int[ctx`tx[`mint;`policy] = pol];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_alias_capture _ =
  let label = "eval-alias-capture" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_alias_capture_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_alias_capture_source ~expected:1)
    (fun _ -> true)

(** The review's P1c: a chain of two aliases crossing the rebinding. *)
let b2_alias_chain_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pol: field[d; 0];";
        "  pol2: pol;";
        "  d: field[d; 1];";
        "  c: +/ int[ctx`tx[`mint;`policy] = pol2];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_alias_chain _ =
  let label = "eval-alias-chain" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_alias_chain_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_alias_chain_source ~expected:1)
    (fun _ -> true)

(** The review's P1L: a literal chain with no datum read at all. *)
let b2_literal_chain_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;"; "p:{[ctx]" ]
    @ [ "  b: \"" ^ b2_lit_a ^ "\";";
        "  pol: b;";
        "  b: \"" ^ b2_lit_b ^ "\";";
        "  c: +/ int[ctx`tx[`mint;`policy] = pol];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_literal_chain _ =
  let label = "eval-literal-chain" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_literal_chain_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_literal_chain_source ~expected:1)
    (fun _ -> true)

(** The review's P1s control: the same rebinding read through scalar
    equality (no vector leg) is correct with and without the fix. *)
let b2_alias_scalar_source =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pol: field[d; 0];";
        "  d: field[d; 1];";
        Printf.sprintf "  require[\"pol is still A\"; pol = \"%s\"];" b2_lit_a ]
    @ shadow_tail)

let test_eval_alias_scalar _ =
  let label = "eval-alias-scalar" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ctl" b2_alias_scalar_source (fun _ -> true)

(** The review's P13: the one-needle membership path over an alias chain
    crossing a rebinding of the inner name. *)
let b2_needle_chain_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;"; "p:{[ctx]" ]
    @ [ "  authorized: [0x" ^ b2_sig_a ^ "];";
        "  auth2: authorized;";
        "  authorized: [0x" ^ b2_sig_b ^ "];";
        "  signed: auth2 in ctx`tx`signatories;";
        "  flags: int[signed];";
        "  c: +/ flags;";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_needle_chain _ =
  let label = "eval-needle-chain" in
  let run = b2_sig_run ~label in
  run ~tag:"ceq0"
    (b2_needle_chain_source ~expected:0)
    (fun name -> String.equal name "signedB");
  run ~tag:"ceq1"
    (b2_needle_chain_source ~expected:1)
    (fun name -> String.equal name "signedA")

(** The review's P14: rebinding pa (not d) leaves the nest's scalar with
    no rebound free name — correct with and without the fix. *)
let b2_where_nest_source =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pa: field[d; 0];";
        "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = pa);";
        "  pa: field[field[d; 1]; 0];";
        "  q: +/ sel;";
        "  require[\"q\"; q = 7];" ]
    @ shadow_tail)

let test_eval_where_nest _ =
  let label = "eval-where-nest" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"qeq7" b2_where_nest_source (fun _ -> true)

(** The review's P14b: the where nest names d itself; rebinding d must
    not change the nest's value. *)
let b2_where_nest_d_source =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  sel: ctx`tx[`mint;`quantity] where (ctx`tx[`mint;`policy] = field[d; 0]);";
        "  d: field[d; 1];";
        "  q: +/ sel;";
        "  require[\"q\"; q = 7];" ]
    @ shadow_tail)

let test_eval_where_nest_d _ =
  let label = "eval-where-nest-d" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"qeq7" b2_where_nest_d_source (fun _ -> true)

(** Lane 90 r15 mutant M-a: rebinding inside a lambda body — y denotes
    the pre-rebinding x, so c counts A on both contexts. *)
let b2_lambda_rebind_source ~expected =
  String.concat "\n"
    ([ "imports:`PlutusV3;";
       "chk:{[pols;d]";
       "  x: field[d; 0];";
       "  y: x;";
       "  x: field[field[d; 1]; 0];";
       "  c: +/ int[pols = y];";
       Printf.sprintf "  require[\"c\"; c = %d];" expected;
       "  c";
       " };";
       "p:{[ctx]" ]
    @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  c: chk[ctx`tx[`mint;`policy]; d];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_lambda_rebind _ =
  let label = "eval-lambda-rebind" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_lambda_rebind_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_lambda_rebind_source ~expected:1)
    (fun _ -> true)

(** Lane 90 r15 mutant M-b: a three-step alias chain crossing the
    rebinding. *)
let b2_three_step_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pol: field[d; 0];";
        "  pol2: pol;";
        "  pol3: pol2;";
        "  d: field[d; 1];";
        "  c: +/ int[ctx`tx[`mint;`policy] = pol3];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_three_step _ =
  let label = "eval-three-step" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_three_step_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_three_step_source ~expected:1)
    (fun _ -> true)

(** Lane 90 r15 mutant M-c: a where nest over a rebound list alias,
    built after the rebinding through the earlier alias qb. *)
let b2_where_rebound_source =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pa: field[d; 0];";
        "  qb: pa;";
        "  qs: ctx`tx[`mint;`quantity];";
        "  d: field[d; 1];";
        "  sel: qs where (ctx`tx[`mint;`policy] = qb);";
        "  q: +/ sel;";
        "  require[\"q\"; q = 7];" ]
    @ shadow_tail)

let test_eval_where_rebound _ =
  let label = "eval-where-rebound" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"qeq7" b2_where_rebound_source (fun _ -> true)

(** Lane 90 r15 mutant M-d: the same name rebound twice; pol still
    denotes the first binding. *)
let b2_rebind_twice_source ~expected =
  String.concat "\n"
    (shadow_plain_prelude @ shadow_prelude_body
    @ [ "  d: first[maybeFields];";
        "  pol: field[d; 0];";
        "  d: field[d; 1];";
        "  d: field[d; 0];";
        "  c: +/ int[ctx`tx[`mint;`policy] = pol];";
        Printf.sprintf "  require[\"c\"; c = %d];" expected ]
    @ shadow_tail)

let test_eval_rebind_twice _ =
  let label = "eval-rebind-twice" in
  let run = shadow_run ~label ~datum:shadow_datum in
  run ~tag:"ceq0"
    (b2_rebind_twice_source ~expected:0)
    (fun _ -> false);
  run ~tag:"ceq1"
    (b2_rebind_twice_source ~expected:1)
    (fun _ -> true)

(** B3 (lane 90 r4): the unread Minting currency node is validated as on
    the older route — a non-bytes currency is a named reject. *)
let minting_payload_ignorer_source =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  m: Minting $ ctx`scriptInfo;";
      "  require[\"payload ignored\"; 1b];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let minting_currency_ctx ~currency () =
  let txinfo_data =
    mint_txinfo ~inputs:[] ~mint:(U.Map [])
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 0) ~upper_closed:true
           Pos_inf)
      ~signatories:[] ()
  in
  constr P.ScriptContext.constr_tag
    [ txinfo_data; constr 0 []; constr 0 [ currency ] ]

let test_eval_minting_narrow_payload_verdicts _ =
  let label = "eval-minting-payload" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") minting_payload_ignorer_source)
  in
  let arts_o1 = compile_o1 ~label minting_payload_ignorer_source in
  let arts_off = compile_ledger_off ~label minting_payload_ignorer_source in
  List.iter
    (fun arts ->
      assert_accept ~label:(label ^ "-bytes-accept") arts
        (minting_currency_ctx ~currency:(b "policy-bytes") ());
      assert_reject ~label:(label ^ "-int-reject") arts
        (minting_currency_ctx ~currency:(i 5) ());
      assert_reject ~label:(label ^ "-constr-reject") arts
        (minting_currency_ctx ~currency:(constr 0 []) ());
      assert_reject ~label:(label ^ "-list-reject") arts
        (minting_currency_ctx ~currency:(dlist []) ());
      assert_reject ~label:(label ^ "-map-reject") arts
        (minting_currency_ctx ~currency:(U.Map []) ()))
    [ arts; arts_o1 ];
  (* Ledger-context off: the currency check is gone — non-bytes accepts. *)
  assert_accept ~label:(label ^ "-off-bytes-accept") arts_off
    (minting_currency_ctx ~currency:(b "policy-bytes") ());
  assert_accept ~label:(label ^ "-off-int-accept") arts_off
    (minting_currency_ctx ~currency:(i 5) ())

let test_eval_multiplication_verdicts _ =
  (* B4: products over literals evaluate (3*4=12); `*` binds tighter
     than `+` (2+3*4=14, not 20); parentheses override ((2+3)*4=20). *)
  let compile_case ~label ~threshold =
    let src =
      multiply_source
        ~body:
          (Printf.sprintf
             "  s: Spending $ ctx`scriptInfo;\n  require[\"product\";%s];\n  1b\n"
             threshold)
    in
    ( artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src),
      compile_o1 ~label src )
  in
  let ctx () =
    spending_ctx ~datum:(Some (datum_at 2000)) ~tag_override:None
      ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ()
  in
  let check ~label ~threshold ~expected =
    let arts, arts_o1 = compile_case ~label ~threshold in
    (match expected with
    | `Accept ->
        assert_accept ~label:(label ^ "-accept") arts (ctx ());
        assert_accept ~label:(label ^ "-accept-O1") arts_o1 (ctx ())
    | `Reject ->
        assert_reject ~label:(label ^ "-reject") arts (ctx ());
        assert_reject ~label:(label ^ "-reject-O1") arts_o1 (ctx ()))
  in
  check ~label:"eval-mul-basic" ~threshold:"3 * 4 >= 12" ~expected:`Accept;
  check ~label:"eval-mul-short" ~threshold:"3 * 4 >= 13" ~expected:`Reject;
  check ~label:"eval-mul-precedence" ~threshold:"2 + 3 * 4 >= 14"
    ~expected:`Accept;
  check ~label:"eval-mul-parens" ~threshold:"(2 + 3) * 4 >= 20"
    ~expected:`Accept

(* Extension G (lane 90 r2): positional subset projection field[cell;n].
   The cell must be raw data (an unwrapped datum cell; never the script
   info — R2 narrowing still gates purpose reads — and never a key list
   or a nominal record, which keep their own readers); the index is a
   static literal 0-255. The projection decodes like a nominal read
   (any tag, arity at least n+1) so per-arm subset reads ignore the
   other arms' fields, exactly like the retired constr-case route's
   per-field reads. *)
let field_program ~reads =
  String.concat "\n"
    [ "/ provenance header, one slash per line.";
      "imports:`PlutusV3;";
      "p:{[ctx]";
      "  s: Spending $ ctx`scriptInfo;";
      "  rawDatum: s`datum;";
      "  require[\"datum must be present\"; 0 = constrTag[rawDatum]];";
      "  maybeFields: constrFields[rawDatum];";
      "  require[\"datum must be present\"; 1 = count[maybeFields]];";
      "  datum: first[maybeFields];";
      reads;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[p];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let field_accept_source =
  field_program
    ~reads:
      "  beneficiary: field[datum; 0];\n\
      \  deadline: field[datum; 1];\n\
      \  signed: beneficiary in ctx`tx`signatories;\n\
      \  timely: ctx`tx[`validity;`from] >= deadline;\n\
      \  ok: signed & timely;\n\
      \  require[\"field vesting\"; ok];"

let test_form_field_projection _ =
  assert_check_positive_aux "form-field" field_accept_source

let test_diag_field_computed_index _ =
  assert_refusal ~label:"field-computed-index" ~code:"KARD-E2905"
    ~contains:"literal"
    (field_program
       ~reads:
         "  n: count[constrFields[datum]];\n\
         \  v: field[datum; n];\n\
         \  require[\"field vesting\"; v = v];")

let test_diag_field_key_list _ =
  assert_refusal ~label:"field-key-list" ~code:"KARD-E2905" ~contains:"field"
    (field_program
       ~reads:
         ("  authorized: [0x" ^ pkh_a ^ "];\n\
          \  v: field[authorized; 0];\n\
         \  require[\"field vesting\"; v = v];"))

let test_diag_field_script_info _ =
  assert_refusal ~label:"field-script-info" ~code:"KARD-E2905"
    ~contains:"field"
    (field_program ~reads:"  v: field[s; 0];\n  require[\"field vesting\"; v = v];")

let test_diag_field_arity _ =
  assert_refusal ~label:"field-arity" ~code:"KARD-E2905" ~contains:"2 arguments"
    (field_program
       ~reads:"  v: field[datum];\n  require[\"field vesting\"; v = v];")

let test_diag_field_index_range _ =
  assert_refusal ~label:"field-index-range" ~code:"KARD-E2905"
    ~contains:"literal"
    (field_program
       ~reads:"  v: field[datum; 256];\n  require[\"field vesting\"; v = v];")

let test_eval_field_verdicts _ =
  let label = "eval-field" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") field_accept_source)
  in
  let arts_o1 = compile_o1 ~label field_accept_source in
  let good_datum = constr 0 [ fb pkh_a; i 2000 ] in
  let good_ctx ~signatories ~lower =
    spending_ctx ~datum:(Some good_datum) ~tag_override:None ~signatories
      ~lower_closed:true lower ()
  in
  List.iter
    (fun (tag, arts) ->
      assert_accept ~label:(label ^ tag ^ "-accept") arts
        (good_ctx ~signatories:[ fb pkh_b; fb pkh_a ] ~lower:(Finite 2000));
      assert_reject ~label:(label ^ tag ^ "-wrong-signer") arts
        (good_ctx ~signatories:[ fb pkh_b ] ~lower:(Finite 2000));
      assert_reject ~label:(label ^ tag ^ "-too-early") arts
        (good_ctx ~signatories:[ fb pkh_a ] ~lower:(Finite 1000)))
    [ ("", arts); ("-O1", arts_o1) ];
  (* A datum whose tag differs still projects positionally: the subset
     read ignores the tag exactly like the retired per-field reads. *)
  let tag1_datum = constr 1 [ fb pkh_a; i 2000 ] in
  assert_accept ~label:(label ^ "-tag-1-projects") arts
    (spending_ctx ~datum:(Some tag1_datum) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* Out-of-range and non-Constr cells fault at use, like the older
     route's per-field reads: the evaluator reports failure. *)
  let short_source =
    field_program
      ~reads:
        "  v: field[datum; 5];\n\
        \  require[\"field vesting\"; v = v];"
  in
  let short_arts =
    artifacts_of ~label:"field-oob"
      (compile_auto ~path:"field-oob.karda" short_source)
  in
  assert_reject ~label:(label ^ "-oob-faults") short_arts
    (good_ctx ~signatories:[ fb pkh_a ] ~lower:(Finite 2000))

(* A field can itself carry a list (the old route reads heads of nominal
   list fields the same way): count/first over a field projection decode
   through UnListData — a non-list field faults fail-closed. *)
let field_list_source =
  field_program
    ~reads:
      "  ks: field[datum; 1];\n\
      \  n: count[ks];\n\
      \  head: first[ks];\n\
      \  signed: head in ctx`tx`signatories;\n\
      \  ok: signed & (n >= 1);\n\
      \  require[\"field list\"; ok];"

let test_form_field_list_compose _ =
  assert_check_positive_aux "form-field-list" field_list_source

let test_eval_field_list_verdicts _ =
  let label = "eval-field-list" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") field_list_source)
  in
  let with_keys keys = constr 0 [ fb pkh_a; dlist (List.map fb keys) ] in
  assert_accept ~label:(label ^ "-accept") arts
    (spending_ctx ~datum:(Some (with_keys [ pkh_a; pkh_b ]))
       ~tag_override:None ~signatories:[ fb pkh_a ] ~lower_closed:true
       (Finite 2000) ());
  assert_reject ~label:(label ^ "-head-unsigned") arts
    (spending_ctx ~datum:(Some (with_keys [ pkh_b ])) ~tag_override:None
       ~signatories:[ fb pkh_a ] ~lower_closed:true (Finite 2000) ());
  (* An integer field is not a list: UnListData faults fail-closed. *)
  let int_field_source =
    field_program
      ~reads:
        "  ks: field[datum; 1];\n\
        \  n: count[ks];\n\
        \  require[\"field list\"; n >= 1];"
  in
  let int_arts =
    artifacts_of ~label:"field-int-list"
      (compile_auto ~path:"field-int-list.karda" int_field_source)
  in
  assert_reject ~label:(label ^ "-int-field-faults") int_arts
    (spending_ctx
       ~datum:(Some (constr 0 [ fb pkh_a; i 7 ]))
       ~tag_override:None ~signatories:[ fb pkh_a ] ~lower_closed:true
       (Finite 2000) ())

let () =
  run_test_tt_main
    (TestList
       [ "fixture-pin" >:: test_fixture_pin_bytes;
         "fixture-checks-and-evaluates" >:: test_fixture_checks;
         TestList
           [ "slash-comments" >:: test_form_slash_comments;
             "imports-resolution" >:: test_form_imports_resolution;
             "membership-idiom" >:: test_form_membership_idiom;
             "pubkeyhash-literal" >:: test_form_pubkeyhash_literal;
             "validity-inclusive-fence" >:: test_form_validity_inclusive_fence;
             "validity-strict-fence" >:: test_form_validity_strict_fence;
             "boolean-atoms" >:: test_form_boolean_atoms;
             "sha256-digest" >:: test_form_sha256_digest;
             "sha3-256-digest" >:: test_form_sha3_256_digest;
             "dispatch-constr" >:: test_form_dispatch_constr;
             "list-literal" >:: test_form_list_literal;
             "field-projection" >:: test_form_field_projection;
             "field-list-compose" >:: test_form_field_list_compose;
             "integer-addition-fence" >:: test_form_integer_addition_fence;
             "integer-multiplication" >:: test_form_integer_multiplication;
             "threshold-count" >:: test_form_threshold_count;
             "spending-narrow-cast" >:: test_form_spending_narrow_cast;
             "vault-cast" >:: test_form_vault_cast;
             "mint-once" >:: test_form_mint_once;
             "gov-narrow" >:: test_form_gov_narrow;
             "rewarding-narrow" >:: test_form_rewarding_narrow;
             "module-case-collision" >::
             test_form_module_case_collision_resolves;
             "helper-record" >:: test_form_helper_record;
             "backtick-symbols" >:: test_form_backtick_symbols ];
         TestList
           [ "percent-comment" >:: test_diag_percent_comment;
             "unknown-datum-key" >:: test_diag_unknown_datum_key;
             "unknown-tx-view" >:: test_diag_unknown_tx_view;
             "unknown-name" >:: test_diag_unknown_name;
             "require-vector" >:: test_diag_require_vector;
             "require-non-boolean" >:: test_diag_require_non_boolean;
             "policy-non-boolean" >:: test_diag_policy_non_boolean;
             "prefix-bar-reverse-refused"
             >:: test_diag_prefix_bar_reverse_refused;
             "cross-unit-comparison" >:: test_diag_cross_unit_comparison;
             "string-key-needle" >:: test_diag_string_key_needle;
             "short-hash-literal" >:: test_diag_short_hash_literal;
             "key-eq-string" >:: test_diag_key_eq_string;
             "bare-symbol-value" >:: test_diag_bare_symbol_value;
             "bool-datum-field-equality" >:: test_diag_bool_datum_field_equality;
             "unknown-module" >:: test_diag_unknown_module;
             "collision-sibling-type" >::
             test_diag_collision_sibling_type_refuses_located;
             "unknown-function-call" >:: test_diag_unknown_function_call;
             "sha256-int-operand" >:: test_diag_sha256_int_operand;
             "dispatch-unknown-variant" >:: test_diag_dispatch_unknown_variant;
             "dispatch-duplicate-arm" >:: test_diag_dispatch_duplicate_arm;
             "field-computed-index" >:: test_diag_field_computed_index;
             "field-key-list" >:: test_diag_field_key_list;
             "field-script-info" >:: test_diag_field_script_info;
             "field-arity" >:: test_diag_field_arity;
             "field-index-range" >:: test_diag_field_index_range;
             "list-empty" >:: test_diag_list_empty;
             "list-mixed" >:: test_diag_list_mixed;
             "unknown-datum-module" >:: test_diag_unknown_datum_module;
             "unknown-datum-type" >:: test_diag_unknown_datum_type;
             "narrow-non-view" >:: test_diag_narrow_non_view;
             "unknown-input-view" >:: test_diag_unknown_input_view;
             "row-width-mismatch" >:: test_diag_row_width_mismatch;
             "row-ordering" >:: test_diag_row_ordering;
             "mixed-and" >:: test_diag_mixed_and;
             "where-scalar-mask" >:: test_diag_where_scalar_mask;
             "cross-domain-and" >:: test_diag_cross_domain_and;
             "cross-domain-where" >:: test_diag_cross_domain_where;
             "nested-where" >:: test_diag_nested_where;
             "filtered-and" >:: test_diag_filtered_and;
             "where-lambda-arg" >:: test_diag_where_lambda_arg;
             "bad-txid-literal" >:: test_diag_bad_txid_literal;
             "near-txid-literal" >:: test_diag_near_txid_literal;
             "txid-width-table" >:: test_diag_txid_width_table;
             "txid-const-and-param" >:: test_diag_txid_const_and_param;
             "txid-in-width-table" >:: test_diag_txid_in_width_table;
             "txid-in-bound-list" >:: test_diag_txid_in_bound_list;
             "txid-helper-routes" >:: test_diag_txid_helper_routes;
             "txid-key-slot" >:: test_diag_txid_key_slot;
             "txid-known-views" >:: test_diag_txid_known_views;
             "txid-own-ref" >:: test_diag_txid_own_ref;
             "txid-dispatch-arm" >:: test_diag_txid_dispatch_arm;
             "txid-computed-bounds" >:: test_diag_txid_computed_bounds;
             "txid-first" >:: test_diag_txid_first;
             "txid-haystack-own" >:: test_diag_txid_haystack_own;
             "txid-needle-list-64" >:: test_diag_txid_needle_list_64;
             "txid-cast-own" >:: test_diag_txid_cast_own;
             "txid-user-cast-own" >:: test_diag_txid_user_cast_own;
             "txid-strict-r27" >:: test_diag_txid_strict_r27;
             "txid-r30-semantic" >:: test_diag_txid_r30_semantic;
             "mint-policy-width" >:: test_diag_mint_policy_width;
             "signatory-needle-width" >:: test_diag_signatory_needle_width;
             "key-slot-string-lists" >:: test_diag_key_slot_string_lists;
             "declared-key-width" >:: test_diag_declared_key_width;
             "len-view-width" >:: test_diag_len_view_width;
             "key-slot-abstract-value" >:: test_diag_key_slot_abstract_value;
             "slice-end-index-width" >:: test_diag_slice_end_index_width;
             "slice-corner-table" >:: test_diag_slice_corner_table;
             "slice-overflow-r38" >:: test_diag_slice_overflow_r38;
             "slice-nested-fault-r39" >:: test_diag_slice_nested_fault_r39;
             "slice-fault-r40" >:: test_diag_slice_fault_r40;
             "slice-fault-r41" >:: test_diag_slice_fault_r41;
             "r1-slice-fault-and-shadow-r38"
             >:: test_r1_slice_fault_and_shadow_r38;
             "token-name-cap" >:: test_diag_token_name_cap;
             "w32-verdicts" >:: test_eval_w32_verdicts;
             "slice-end-index-verdicts" >:: test_eval_slice_end_index_verdicts;
             "key-slot-abstract-verdicts" >:: test_eval_key_slot_abstract_verdicts;
             "minting-narrow-non-view" >:: test_diag_minting_narrow_non_view;
             "gov-narrow-non-view" >:: test_diag_gov_narrow_non_view;
             "gov-narrow-unknown-purpose" >:: test_diag_gov_narrow_unknown_purpose;
             "rewarding-narrow-non-view" >:: test_diag_rewarding_narrow_non_view;
             "multiplication-non-integer" >:: test_diag_multiplication_non_integer;
             "multiplication-posix" >:: test_diag_multiplication_posix;
             "int-nonvector" >:: test_diag_int_nonvector;
             "missing-export" >:: test_diag_missing_export;
             "missing-combinator" >:: test_diag_missing_combinator;
             "wrong-export-value" >:: test_diag_wrong_export_value;
             "policy-arity" >:: test_diag_policy_arity ];
         TestList
           [ "isolation" >:: test_eval_isolation;
           "signer-matrix" >:: test_eval_signer_matrix;
             "validity-matrix" >:: test_eval_validity_matrix;
             "strict-fence-discriminates" >::
             test_eval_strict_fence_discriminates;
             "datum-presence-fail-closed" >::
             test_eval_datum_presence_failclosed;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "multiplication-verdicts" >:: test_eval_multiplication_verdicts;
             "sha256-digest" >:: test_eval_sha256_digest;
             "sha3-256-digest" >:: test_eval_sha3_256_digest;
             "dispatch-verdicts" >:: test_eval_dispatch_verdicts;
             "list-threshold" >:: test_eval_list_threshold;
             "threshold-count" >:: test_eval_threshold_count;
             "htlc-claim-verdicts" >:: test_eval_htlc_claim_verdicts;
             "vault-claim-verdicts" >:: test_eval_vault_claim_verdicts;
             "field-verdicts" >:: test_eval_field_verdicts;
             "field-list-verdicts" >:: test_eval_field_list_verdicts;
             "upper-fence-datum-off" >:: test_eval_upper_fence_datum_off;
             "float-arms-malformed-off" >:: test_eval_float_arms_malformed_off;
             "mint-once-verdicts" >:: test_eval_mint_once_verdicts;
             "txid-in-routes-verdicts" >:: test_eval_txid_in_routes_verdicts;
             "txid-ownref-verdicts" >:: test_eval_txid_ownref_verdicts;
             "txid-r30-verdicts" >:: test_eval_txid_r30_verdicts;
             "txid-cast-own-verdicts" >:: test_eval_txid_cast_own_verdicts;
             "txid-dollar-datum-verdicts"
             >:: test_eval_txid_dollar_datum_verdicts;
            "where-alias-fuses" >:: test_eval_where_alias_fuses;
             "gov-narrow-verdicts" >:: test_eval_gov_narrow_verdicts;
             "gov-narrow-subject-shapes" >:: test_eval_gov_narrow_subject_shapes;
             "rewarding-narrow-verdicts" >:: test_eval_rewarding_narrow_verdicts;
             "spending-payload-verdicts" >:: test_eval_spending_narrow_payload_verdicts;
             "spending-unused-cast-off" >::
             test_eval_spending_narrow_unused_cast_off;
             "skeleton-shadow-off" >:: test_eval_skeleton_shadow_off;
             "where-alias-eq" >:: test_eval_where_alias_eq;
             "where-alias-ne" >:: test_eval_where_alias_ne;
             "where-alias-inline" >:: test_eval_where_alias_inline_reduce;
             "scalar-left-eq" >:: test_eval_scalar_left_eq;
             "scalar-left-ne" >:: test_eval_scalar_left_ne;
             "single-needle-count-ledger" >::
             test_eval_single_needle_count_ledger;
             "single-needle-count-datum" >::
             test_eval_single_needle_count_datum;
             "exact-small-count" >:: test_eval_exact_small_count;
             "minting-payload-verdicts" >:: test_eval_minting_narrow_payload_verdicts;
             "module-case-collision-threshold" >::
             test_eval_module_case_collision_threshold;
             "bound-datum-field-decodes" >:: test_eval_bound_datum_field_decodes;
             "doubly-aliased-vector-fuses" >::
             test_eval_doubly_aliased_vector_fuses;
             "bound-signatories-view-member" >::
             test_eval_bound_signatories_view_member;
             "bound-view-reduce-sum" >:: test_eval_bound_view_reduce_sum;
             "bound-view-needle-sum" >:: test_eval_bound_view_needle_sum;
             "shadow-rebind-count" >:: test_eval_shadow_rebind_count;
             "shadow-rebind-sum" >:: test_eval_shadow_rebind_sum;
             "shadow-lambda" >:: test_eval_shadow_lambda;
             "shadow-nested-rebind" >:: test_eval_shadow_nested_rebind;
             "shadow-two-calls" >:: test_eval_shadow_two_calls;
             "shadow-two-narrows" >:: test_eval_shadow_two_narrows;
             "alias-capture" >:: test_eval_alias_capture;
             "alias-chain" >:: test_eval_alias_chain;
             "literal-chain" >:: test_eval_literal_chain;
             "alias-scalar" >:: test_eval_alias_scalar;
             "needle-chain" >:: test_eval_needle_chain;
             "where-nest" >:: test_eval_where_nest;
             "where-nest-d" >:: test_eval_where_nest_d;
             "lambda-rebind" >:: test_eval_lambda_rebind;
             "three-step" >:: test_eval_three_step;
             "where-rebound" >:: test_eval_where_rebound;
             "rebind-twice" >:: test_eval_rebind_twice ];
         "fc00-fc07-regression" >:: test_fc00_fc07_regression;
         "locked-sourcemap-positions" >:: test_locked_sourcemap_positions ])
