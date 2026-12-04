(* EP-F1 M2 — fixture verdicts: the locked fixture compiles to CPS and
   accepts exactly the spending-just-datum policy; every verdict is
   compared with the older-surface port's artifact on the same context.

   Contexts are hand-written real-chain-shaped V3 script contexts. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let locked_fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.clog"

(** Pre-rewrite FC01 claim (m8 narrowing: spending just-datum). The shipped
    claim.clog is a locked module since the FAM-1 rewrite; the
    locked-vs-older agreement cells run on this byte-identical pre-rewrite
    program (9ac9e44bf^) until parity. *)
let legacy_fc01_claim =
  "% FC01 claim \xe2\x80\x94 m8 narrowing: spending just-datum, vesting_datum fields.\n"
  ^ ":- plutus(v3).\n" ^ ":- context(Ctx).\n" ^ "\n"
  ^ "script(Ctx, spending(_Ref, just(D))),\n"
  ^ "datum(D, vesting_datum(Beneficiary, Deadline)),\n"
  ^ "tx(Ctx, Tx),\n" ^ "signatories(Tx, Signers), member(Beneficiary, Signers),\n"
  ^ "validity_from(Tx, From), From >= Deadline.\n"

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

(* {1 Context builders} *)

let beneficiary = Bytes.of_string "0123456789012345678901234567"

let deadline = 1000

let i n = U.I (Z.of_int n)
let b bytes = U.B bytes
let constr tag fields = U.Constr (Z.of_int tag, fields)
let list items = U.DataList items

let closed_finite t = constr 0 [ constr 1 [ i t ]; constr 1 [] ]
let validity_range ~lower ~upper =
  constr 0 [ closed_finite lower; closed_finite upper ]

let txoutref = constr 0 [ b (Bytes.of_string "txid-0123456789abcdef"); i 0 ]

let vesting_datum ?(tag = 0) beneficiary deadline =
  constr tag [ b beneficiary; i deadline ]

let spending_info datum_option = constr 1 [ txoutref; datum_option ]
let just datum = constr 0 [ datum ]
let nothing = constr 1 []

let txinfo ~signatories ~lower ~upper =
  let out =
    constr 0
      [ b (Bytes.of_string "0123456789012345678901234567");
        U.Map [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i 1000) ]) ];
        constr 1 [];
        constr 1 [];
      ]
  in
  let txin =
    constr 0
      [ constr 0 [ b (Bytes.of_string "in-tx-0123456789abcdef"); i 0 ]; out ]
  in
  constr 0
    [ list [ txin ];
      list [];
      list [ out ];
      i 200;
      U.Map [];
      list [];
      U.Map [];
      validity_range ~lower ~upper;
      list (List.map b signatories);
      U.Map [];
      U.Map [];
      b (Bytes.of_string "synthetic-current-tx");
      U.Map [];
      list [];
      constr 1 [];
      constr 1 [];
    ]

let context ~signatories ~lower ~upper script_info =
  constr 0 [ txinfo ~signatories ~lower ~upper; i 0; script_info ]

let spending_context ~signatories ~lower ~upper datum_option =
  context ~signatories ~lower ~upper (spending_info datum_option)

let accept_context =
  spending_context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000
    (just (vesting_datum beneficiary deadline))

(* {1 Artifacts} *)

let locked_artifacts =
  lazy
    (let source = read_file locked_fixture_path in
     match
       Cabol_cardalog.Locked_lower.compile ~filename:locked_fixture_path source
     with
     | Error error ->
         assert_failure
           (Printf.sprintf "fixture must lower: %s: %s" error.Cabol_cardalog.Locked_lower.code
              error.Cabol_cardalog.Locked_lower.message)
     | Ok compiled -> (
         match compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
         | Some arts -> arts
         | None -> assert_failure "fixture compile returned no artifacts"))

let older_artifacts =
  lazy
    (let source = legacy_fc01_claim in
     let outcome =
       Cabol_cardalog.Surface.compile ~name:"FC01-claim-legacy" source
     in
     match outcome.Cabol_backend.Compile.artifacts with
     | Some arts -> arts
     | None ->
         let codes =
           String.concat ";"
             (List.map
                (fun (diagnostic : Cabol_backend.Diagnostic.t) -> diagnostic.code)
                outcome.Cabol_backend.Compile.diagnostics)
         in
         assert_failure ("older port must compile: " ^ codes))

type verdict = Accept | Reject

let verdict_of_eval = function
  | Eval.Success (Eval.VConst U.Unit) -> Accept
  | Eval.Success _ -> Reject
  | Eval.Failure _ -> Reject
  | Eval.Unsupported _ -> Reject

let verdict arts ctx = verdict_of_eval (Eval.evaluate_validator_with_data arts ctx)

let string_of_verdict = function Accept -> "accept" | Reject -> "reject"

(* Every verdict is compared with the older port's artifact on the same
   context; a divergence fails with both verdicts shown. *)
let check_case label ctx expected =
  let mine = verdict (Lazy.force locked_artifacts) ctx in
  let older = verdict (Lazy.force older_artifacts) ctx in
  assert_equal ~msg:(label ^ ": locked verdict") expected mine
    ~printer:string_of_verdict;
  assert_equal ~msg:(label ^ ": older-port agreement") older mine
    ~printer:string_of_verdict

(* {1 Cases} *)

let test_accept_signed_at_deadline _ =
  check_case "signed at deadline" accept_context Accept

let test_accept_signed_after_deadline _ =
  let ctx =
    spending_context ~signatories:[ beneficiary ] ~lower:1500 ~upper:2000000
      (just (vesting_datum beneficiary deadline))
  in
  check_case "signed after deadline" ctx Accept

let test_reject_unsigned _ =
  let ctx =
    spending_context ~signatories:[] ~lower:1000 ~upper:2000000
      (just (vesting_datum beneficiary deadline))
  in
  check_case "unsigned" ctx Reject

let test_reject_wrong_signer _ =
  let ctx =
    spending_context
      ~signatories:[ Bytes.of_string "zzzzzzzzzzzzzzzzzzzzzzzzzzzz" ]
      ~lower:1000 ~upper:2000000
      (just (vesting_datum beneficiary deadline))
  in
  check_case "wrong signer" ctx Reject

let test_reject_too_early _ =
  let ctx =
    spending_context ~signatories:[ beneficiary ] ~lower:500 ~upper:2000000
      (just (vesting_datum beneficiary deadline))
  in
  check_case "too early" ctx Reject

let test_reject_datum_absent _ =
  let ctx = spending_context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000 nothing in
  check_case "datum absent" ctx Reject

let test_reject_datum_other_index _ =
  let ctx =
    spending_context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000
      (just (vesting_datum ~tag:1 beneficiary deadline))
  in
  check_case "datum other index" ctx Reject

let test_reject_malformed_script_info _ =
  check_case "script info bad tag"
    (context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000 (constr 99 []))
    Reject;
  check_case "script info non-constr"
    (context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000 (i 5))
    Reject

let other_purposes =
  [ ("minting", constr 0 [ b (Bytes.of_string "policy0123456789012345678901") ]);
    ("rewarding", constr 2 [ constr 0 [ b beneficiary ] ]);
    ("certifying", constr 3 [ i 0; constr 0 [] ]);
    ("voting", constr 4 [ constr 0 [ constr 0 [ b beneficiary ] ] ]);
    ("proposing", constr 5 [ i 0; constr 0 [] ]);
  ]

let test_reject_other_purposes _ =
  List.iter
    (fun (label, script_info) ->
      check_case label
        (context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000 script_info)
        Reject)
    other_purposes

(* {1 Wider contexts}

   Contexts with a well-formed address in the TxOut, so only the varied
   part (signers, bounds, datum, arities) decides the verdict. *)

let ben_s = Bytes.to_string beneficiary
let other_s = "zzzzzzzzzzzzzzzzzzzzzzzzzzzz"
let by s = Bytes.of_string s
let fin ?(closed = true) t = constr 0 [ constr 1 [ i t ]; constr (if closed then 1 else 0) [] ]
let neg_inf = constr 0 [ constr 0 []; constr 1 [] ]
let pos_inf = constr 0 [ constr 2 []; constr 1 [] ]

let wide_txinfo ?(extra = []) ?range ?signatories ?sigs ~signers ~lower ~upper () =
  let out =
    constr 0
      [ constr 0 [ constr 0 [ b beneficiary ]; constr 1 [] ];
        U.Map [ (b (by ""), U.Map [ (b (by ""), i 1000) ]) ]; constr 0 []; constr 1 [] ]
  in
  let validity =
    match range with Some term -> term | None -> constr 0 [ lower; upper ]
  in
  let sigs =
    match sigs with
    | Some term -> term
    | None -> (
        match signatories with
        | Some items -> list items
        | None -> list (List.map (fun s -> b (by s)) signers))
  in
  constr 0
    ([ list [ constr 0 [ txoutref; out ] ]; list []; list [ out ]; i 200; U.Map []; list [];
       U.Map []; validity; sigs; U.Map []; U.Map []; b (by "synthetic-current-tx"); U.Map [];
       list []; constr 1 []; constr 1 [] ]
     @ extra)

let default_datum = vesting_datum beneficiary deadline

let wide ?(tx_extra = []) ?(ctx_extra = []) ?(signers = [ ben_s ]) ?(lower = fin 1000)
    ?(upper = fin 2000000) ?(info = spending_info (just default_datum)) ?range ?signatories
    ?sigs () =
  constr 0
    ([ wide_txinfo ~extra:tx_extra ~signers ~lower ~upper ?range ?signatories ?sigs (); i 0; info ]
     @ ctx_extra)

let datum_info fields = spending_info (just (constr 0 fields))

(* A second 28-byte key. The previous case used 27 bytes and expected
   acceptance; a payment_key_hash is 28 bytes, so that context was
   malformed against the declaration. Both ports still accept this one. *)
let other_key = "abcdefghijklmnopqrstuvwxyz01"

let wide_cases =
  [ ("signed at the deadline", wide (), Accept);
    ("two signers, beneficiary first", wide ~signers:[ ben_s; other_s ] (), Accept);
    ("two signers, beneficiary second", wide ~signers:[ other_s; ben_s ] (), Accept);
    ("three signers, beneficiary last",
     wide ~signers:[ other_s; "yyyyyyyyyyyyyyyyyyyyyyyyyyyy"; ben_s ] (), Accept);
    ("open lower bound at deadline - 1", wide ~lower:(fin ~closed:false 999) (), Accept);
    ("upper bound +inf", wide ~upper:pos_inf (), Accept);
    ("second 28-byte beneficiary, signed by it",
     wide ~signers:[ other_key ] ~info:(datum_info [ b (by other_key); i deadline ]) (), Accept);
    ("open lower bound at deadline - 2", wide ~lower:(fin ~closed:false 998) (), Reject);
    ("closed lower bound at deadline - 1", wide ~lower:(fin 999) (), Reject);
    ("lower bound -inf", wide ~lower:neg_inf (), Reject);
    ("lower bound +inf", wide ~lower:pos_inf (), Reject);
    ("datum with a third field", wide ~info:(datum_info [ b beneficiary; i deadline; i 0 ]) (), Reject);
    ("datum with one field", wide ~info:(datum_info [ b beneficiary ]) (), Reject);
    ("deadline is bytes", wide ~info:(datum_info [ b beneficiary; b (by "x") ]) (), Reject);
    ("Just with two fields",
     wide ~info:(spending_info (constr 0 [ default_datum; i 0 ])) (), Reject);
    ("spending info with three fields",
     wide ~info:(constr 1 [ txoutref; just default_datum; i 0 ]) (), Reject);
    ("TxInfo with 17 fields", wide ~tx_extra:[ i 0 ] (), Reject);
    ("context with four fields", wide ~ctx_extra:[ i 0 ] (), Reject) ]

let test_wide_contexts _ =
  List.iter (fun (label, ctx, expected) -> check_case label ctx expected) wide_cases

(* {1 Spent output reference}

   The locked spending boundary checks the spent [TxOutRef] from the
   library record: constructor tag 0, two fields, bytes then integer.
   The byte length and the integer's sign are not part of the record.
   These verdicts are the locked artifact alone: the older canonical
   port does not decode the reference. *)

let assert_unit label arts ctx =
  match Eval.evaluate_validator_with_data arts ctx with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected unit, got %s" label (Eval.string_of_outcome other))

let assert_error_term label arts ctx =
  match Eval.evaluate_validator_with_data arts ctx with
  | Eval.Failure "error term" -> ()
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected Failure \"error term\", got %s" label
           (Eval.string_of_outcome other))

let ref_bytes = b (Bytes.of_string "txid-0123456789abcdef")

let ctx_with_ref reference =
  context ~signatories:[ beneficiary ] ~lower:1000 ~upper:2000000
    (constr 1 [ reference; just (vesting_datum beneficiary deadline) ])

let spent_ref_cases =
  [ ("well-formed reference", txoutref, true);
    ("empty id and negative index", constr 0 [ b Bytes.empty; i (-1) ], true);
    ("reference tag 1", constr 1 [ ref_bytes; i 0 ], false);
    ("reference extra field", constr 0 [ ref_bytes; i 0; i 1 ], false);
    ("reference integer", i 7, false);
    ("reference missing field", constr 0 [ ref_bytes ], false);
    ("reference id is integer", constr 0 [ i 1; i 0 ], false);
    ("reference index is bytes", constr 0 [ ref_bytes; b (Bytes.of_string "x") ], false) ]

let check_spent_ref label arts =
  List.iter
    (fun (name, reference, accept) ->
      let ctx = ctx_with_ref reference in
      if accept then assert_unit (label ^ " / " ^ name) arts ctx
      else assert_error_term (label ^ " / " ^ name) arts ctx)
    spent_ref_cases

let test_spent_ref_on_fixture _ =
  check_spent_ref "fixture" (Lazy.force locked_artifacts)

let second_program =
  ":- module(spent_ref_probe, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n\
   go(script_context(_Tx, _R, spending_script(_Ref, _D))).\n"

let test_spent_ref_on_second_program _ =
  match Cabol_cardalog.Locked_lower.compile ~filename:"spent_ref_probe.clog" second_program with
  | Error error ->
      assert_failure
        (Printf.sprintf "second program must lower: %s: %s" error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message)
  | Ok compiled -> (
      match compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure "second program compile returned no artifacts"
      | Some arts -> check_spent_ref "second program" arts)

(* D2 reject-kind note (2026-11-05): the spent-reference kind checks are
   not D2-eligible (the reference flows into comparisons, so dropping
   the probe would be fail-open); all spent_ref_cases keep the named
   error at both levels, verified by a temporary default-vs-O1 harvest
   (8 rows x 2 programs, all identical). check_spent_ref is unchanged. *)

(* {1 Record ownership}

   The reviewer's probe programs. A scalar of the same name in another
   import, before or after the standard library, does not change the
   library record's field kinds. A kind the owning schema does not
   declare is a located refusal, not a different law. *)

let probe_path name =
  Filename.concat project_root (Filename.concat "test/cardalog/spent_ref" name)

let compile_probe filename =
  let path = probe_path filename in
  let source = read_file path in
  match Cabol_cardalog.Locked_lower.compile ~filename:path source with
  | Error error -> Error (path, error)
  | Ok compiled -> (
      match compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure (filename ^ ": compile returned no artifacts")
      | Some arts -> Ok arts)

let require_probe filename =
  match compile_probe filename with
  | Ok arts -> arts
  | Error (_, error) ->
      assert_failure
        (Printf.sprintf "%s must lower: %s: %s" filename error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message)

let bytes32 = Bytes.make 32 'x'

let ownership_cases =
  [ ("empty id and negative index", constr 0 [ b Bytes.empty; i (-1) ], true);
    ("32-byte id and index 0", constr 0 [ b bytes32; i 0 ], true);
    ("integer id", constr 0 [ i 7; i 0 ], false) ]

let check_ownership label filename =
  let arts = require_probe filename in
  List.iter
    (fun (name, reference, accept) ->
      let ctx = ctx_with_ref reference in
      if accept then assert_unit (label ^ " / " ^ name) arts ctx
      else assert_error_term (label ^ " / " ^ name) arts ctx)
    ownership_cases

let test_scalar_before_library _ = check_ownership "scalar before library" "scalar_shadow.clog"

let test_scalar_after_library _ =
  check_ownership "scalar after library" "scalar_shadow_after.clog"

let test_ambiguous_scalar_kind_refused _ =
  let filename = "ambiguous_kind.clog" in
  let path = probe_path filename in
  match compile_probe filename with
  | Ok _ -> assert_failure "ambiguous scalar kind must be refused"
  | Error (_, error) ->
      let start = error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax.start_pos in
      assert_equal ~msg:"refusal code" "CLOG-E3103" error.Cabol_cardalog.Locked_lower.code;
      assert_equal ~msg:"refusal file" path start.Cabol_cardalog.Syntax.filename;
      assert_equal ~msg:"refusal line" 8 start.Cabol_cardalog.Syntax.line;
      let message = error.Cabol_cardalog.Locked_lower.message in
      List.iter
        (fun needle ->
          assert_bool
            (Printf.sprintf "diagnostic must mention %s; got %s" needle message)
            (let rec contains from =
               let n = String.length needle in
               from + n <= String.length message
               && (String.sub message from n = needle || contains (from + 1))
             in
             contains 0))
        [ "record `only_here`"; "schema `kind_boundary`"; "`borrowed_scalar`";
          "`borrowed_integer` as integer"; "`borrowed_bytes` as bytes";
          "does not take a field kind from another schema" ]

(* A second imported constructor of the same type name does not remove
   the check. The reviewer's extended program, and the same imports
   reversed. Valid controls keep empty bytes and a negative index.
   The three named reference failures and the wrong field kinds reject
   on the explicit error term. *)

let one_byte = b (Bytes.of_string "x")

let constructor_cases =
  [ ("empty id and negative index", constr 0 [ b Bytes.empty; i (-1) ], true);
    ("32-byte id and index 0", constr 0 [ b bytes32; i 0 ], true);
    ("reference tag 1", constr 1 [ b bytes32; i 0 ], false);
    ("reference extra field", constr 0 [ b bytes32; i 0; i 0 ], false);
    ("reference integer", i 7, false);
    ("id is integer", constr 0 [ i 7; i 0 ], false);
    ("index is bytes", constr 0 [ one_byte; b Bytes.empty ], false);
    ("both fields the wrong kind", constr 0 [ i 0; b Bytes.empty ], false) ]

let check_constructor label filename =
  let arts = require_probe filename in
  List.iter
    (fun (name, reference, accept) ->
      let ctx = ctx_with_ref reference in
      if accept then assert_unit (label ^ " / " ^ name) arts ctx
      else assert_error_term (label ^ " / " ^ name) arts ctx)
    constructor_cases

let test_constructor_after_library _ =
  check_constructor "constructor after library" "extended.clog"

let test_constructor_before_library _ =
  check_constructor "constructor before library" "extended_reversed.clog"

let test_unresolved_record_refused _ =
  let filename = "unresolved_record.clog" in
  let path = probe_path filename in
  match compile_probe filename with
  | Ok _ -> assert_failure "unresolved record ownership must be refused"
  | Error (_, error) ->
      let start = error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax.start_pos in
      assert_equal ~msg:"refusal code" "CLOG-E3103" error.Cabol_cardalog.Locked_lower.code;
      assert_equal ~msg:"refusal file" path start.Cabol_cardalog.Syntax.filename;
      assert_equal ~msg:"refusal line" 7 start.Cabol_cardalog.Syntax.line;
      let message = error.Cabol_cardalog.Locked_lower.message in
      List.iter
        (fun needle ->
          assert_bool
            (Printf.sprintf "diagnostic must mention %s; got %s" needle message)
            (let rec contains from =
               let n = String.length needle in
               from + n <= String.length message
               && (String.sub message from n = needle || contains (from + 1))
             in
             contains 0))
        [ "record `tx_out_ref`"; "schema `boundary_spending`"; "cardano_plutus_v3";
          "extra_record"; "does not lower unchecked" ]

(* {1 Boundary laws}

   The locked route checks every Data value it unwraps, and checks a
   declared byte width at that unwrap. These contexts are the locked
   artifact and a second program with the same head. The older port does
   not decode them, so the verdict is not compared with it. PasCard's
   fixture sees the same contexts. *)

let short_key = "012345678901234567890123456"

let same_route_source =
  ":- module(boundary_same, [claim/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- use_module(vesting_datum_v1).\n\
   :- plutus(v3).\n\
   :- export_validator(claim/1).\n\
   claim(script_context(TxInfo, _Redeemer,\n\
       spending_script(_TxOutRef, just(vesting_datum(Beneficiary, Deadline))))) :-\n\
       tx_signer(TxInfo, Beneficiary),\n\
       tx_validity_start(TxInfo, From),\n\
       From >= Deadline.\n"

let compile_locked ~filename source =
  match Cabol_cardalog.Locked_lower.compile ~filename source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s must lower: %s: %s" filename error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message)
  | Ok compiled -> (
      match compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (filename ^ ": compile returned no artifacts"))

let same_route_artifacts = lazy (compile_locked ~filename:"boundary_same.clog" same_route_source)

let pascard_fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.pascard"

let pascard_artifacts =
  lazy
    (let source = read_file pascard_fixture_path in
     let outcome = Cabol_pascard.Pascard.compile_source source in
     match outcome.Cabol_backend.Compile.artifacts with
     | Some arts -> arts
     | None ->
         let codes =
           String.concat ";"
             (List.map
                (fun (diagnostic : Cabol_backend.Diagnostic.t) -> diagnostic.code)
                outcome.Cabol_backend.Compile.diagnostics)
         in
         assert_failure ("pascard fixture must compile: " ^ codes))

let pascard_artifacts_o1 =
  lazy
    (let source = read_file pascard_fixture_path in
     let outcome =
       Cabol_pascard.Pascard.compile_source_with
         ~requested_optimization:Cabol_common.Optimization_level.O1 source
     in
     match outcome.Cabol_backend.Compile.artifacts with
     | Some arts -> arts
     | None -> assert_failure "pascard fixture o1 must compile")

let datum_of key = datum_info [ b (by key); i deadline ]

let opened t = fin ~closed:false t

let boundary_cases =
  let key28 = ben_s in
  let accept_info = datum_of key28 in
  [ ("finite closed at the deadline", wide ~lower:(fin 1000) ~info:accept_info (), true);
    ("finite opened at deadline - 1", wide ~lower:(opened 999) ~info:accept_info (), true);
    ("finite opened at the deadline", wide ~lower:(opened 1000) ~info:accept_info (), true);
    ("finite closed one millisecond early", wide ~lower:(fin 999) ~info:accept_info (), false);
    ("finite opened two milliseconds early", wide ~lower:(opened 998) ~info:accept_info (), false);
    ("lower bound negative infinity, closed", wide ~lower:neg_inf (), false);
    ("lower bound negative infinity, opened",
     wide ~lower:(constr 0 [ constr 0 []; constr 0 [] ]) (), false);
    ("lower bound positive infinity, closed", wide ~lower:pos_inf (), false);
    ("lower bound positive infinity, opened",
     wide ~lower:(constr 0 [ constr 2 []; constr 0 [] ]) (), false);
    ("upper bound negative infinity", wide ~upper:neg_inf (), true);
    ("upper bound positive infinity", wide ~upper:pos_inf (), true);
    ("upper bound opened finite", wide ~upper:(opened 2000000) (), true);
    ("one signatory", wide ~signers:[ key28 ] (), true);
    ("two signatories, key second", wide ~signers:[ other_s; key28 ] (), true);
    ("three signatories",
     wide ~signers:[ other_s; "yyyyyyyyyyyyyyyyyyyyyyyyyyyy"; key28 ] (), true);
    ("empty transaction id and index 0",
     wide ~info:(constr 1 [ constr 0 [ b Bytes.empty; i 0 ]; just (vesting_datum beneficiary deadline) ])
       (),
     true);
    ("empty transaction id and negative index",
     wide
       ~info:
         (constr 1
            [ constr 0 [ b Bytes.empty; i (-1) ]; just (vesting_datum beneficiary deadline) ])
       (),
     true);
    ("datum is an integer", wide ~info:(spending_info (just (i 0))) (), false);
    ("datum missing a field", wide ~info:(datum_info [ b beneficiary ]) (), false);
    ("datum beneficiary is an integer", wide ~info:(datum_info [ i 0; i deadline ]) (), false);
    ("datum deadline is bytes", wide ~info:(datum_info [ b beneficiary; b (by "x") ]) (), false);
    ("maybe is an integer", wide ~info:(spending_info (i 0)) (), false);
    ("maybe just is empty", wide ~info:(spending_info (constr 0 [])) (), false);
    ("validity range is an integer", wide ~range:(i 0) (), false);
    ("validity range missing a field", wide ~range:(constr 0 [ fin 1000 ]) (), false);
    ("lower bound is an integer", wide ~lower:(i 0) (), false);
    ("lower bound missing a field", wide ~lower:(constr 0 [ constr 1 [ i 1000 ] ]) (), false);
    ("extended point is an integer", wide ~lower:(constr 0 [ i 0; constr 1 [] ]) (), false);
    ("finite point missing a field", wide ~lower:(constr 0 [ constr 1 []; constr 1 [] ]) (), false);
    ("finite time is bytes", wide ~lower:(constr 0 [ constr 1 [ b beneficiary ]; constr 1 [] ]) (),
     false);
    ("closure is an integer", wide ~lower:(constr 0 [ constr 1 [ i 1000 ]; i 0 ]) (), false);
    ("signatory list is an integer", wide ~sigs:(i 0) (), false);
    ("signatory element is an integer", wide ~signatories:[ i 0 ] (), false);
    ("extra integer after the signatory", wide ~signatories:[ b beneficiary; i 0 ] (), false);
    ("signatory is 27 bytes",
     wide ~signers:[ short_key ] ~info:(datum_of short_key) (), false);
    ("27-byte element after the signatory",
     wide ~signatories:[ b beneficiary; b (by short_key) ] (), false);
    ("transaction is an integer", constr 0 [ i 0; i 0; spending_info (just default_datum) ], false);
    ("transaction missing a field",
     constr 0
       [ constr 0
           [ list []; list []; list []; i 200; U.Map []; list []; U.Map []; fin 1000;
             list [ b beneficiary ]; U.Map []; U.Map []; b (by "synthetic-current-tx"); U.Map [];
             list []; constr 1 [] ];
         i 0; spending_info (just default_datum) ],
     false);
    ("script info is an integer", wide ~info:(i 0) (), false);
    ("script info missing a field", wide ~info:(constr 1 [ txoutref ]) (), false);
    ("script context is an integer", i 0, false);
    ("script context missing a field",
     constr 0 [ wide_txinfo ~signers:[ ben_s ] ~lower:(fin 1000) ~upper:(fin 2000000) (); i 0 ],
     false) ]

(** D2 reject-kind rule (2026-11-05): on the PasCard fixture a wrong
    kind at an immediately-unwrapped position drops the probe at the
    default level, so the guarded builtin faults; at -O1 the named
    check stays. The CardaLog locked and same-route gates keep every
    probe (their checks are not D2-eligible), so they stay named at
    both levels. Every row keeps its verdict. *)
let pascard_default_fault label =
  match label with
  | "datum is an integer" | "maybe is an integer"
  | "validity range is an integer" | "lower bound is an integer"
  | "extended point is an integer" | "closure is an integer"
  | "transaction is an integer" | "script info is an integer"
  | "script context is an integer" ->
      Some "Failure(\"unConstrData: expected Constr Data\")"
  | "datum beneficiary is an integer" | "signatory element is an integer"
  | "extra integer after the signatory" ->
      Some "Failure(\"unBData: expected B Data\")"
  | "datum deadline is bytes" | "finite time is bytes" ->
      Some "Failure(\"unIData: expected I Data\")"
  | "signatory list is an integer" ->
      Some "Failure(\"unListData: expected Data (DataList _)\")"
  | _ -> None

let test_boundary_agrees_with_pascard _ =
  let locked = Lazy.force locked_artifacts in
  let pascard = Lazy.force pascard_artifacts in
  let pascard_o1 = Lazy.force pascard_artifacts_o1 in
  let same = Lazy.force same_route_artifacts in
  List.iter
    (fun (label, ctx, accept) ->
      if accept then (
        assert_unit ("locked / " ^ label) locked ctx;
        assert_unit ("pascard / " ^ label) pascard ctx;
        assert_unit ("same route / " ^ label) same ctx)
      else (
        assert_error_term ("locked / " ^ label) locked ctx;
        assert_error_term ("same route / " ^ label) same ctx;
        (match pascard_default_fault label with
        | None -> assert_error_term ("pascard / " ^ label) pascard ctx
        | Some fault ->
            let got =
              Eval.string_of_outcome
                (Eval.evaluate_validator_with_data pascard ctx)
            in
            assert_equal ~msg:("pascard / " ^ label) ~printer:(fun s -> s)
              fault got);
        assert_error_term ("pascard-o1 / " ^ label) pascard_o1 ctx))
    boundary_cases

let boundary_probe name =
  Filename.concat project_root (Filename.concat "test/cardalog/boundary_id" name)

let compile_boundary filename =
  let path = boundary_probe filename in
  let source = read_file path in
  match Cabol_cardalog.Locked_lower.compile ~filename:path source with
  | Error error -> Error error
  | Ok compiled -> (
      match compiled.Cabol_cardalog.Locked_lower.outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure (filename ^ ": compile returned no artifacts")
      | Some arts -> Ok arts)

let boundary_ok filename =
  match compile_boundary filename with
  | Ok arts -> arts
  | Error error ->
      assert_failure
        (Printf.sprintf "%s must lower: %s: %s" filename error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message)

let test_owner_wins_over_foreign_scalar _ =
  let arts = boundary_ok "owner_wins.clog" in
  let claim fields = datum_info fields in
  assert_unit "owner bytes(28) accepts"
    arts
    (wide ~info:(claim [ b beneficiary; i deadline ]) ());
  assert_error_term "owner rejects 27 bytes"
    arts
    (wide ~signers:[ short_key ] ~info:(claim [ b (by short_key); i deadline ]) ());
  assert_error_term "owner rejects an integer beneficiary"
    arts
    (wide ~info:(claim [ i 0; i deadline ]) ());
  assert_error_term "owner rejects an integer signatory after the key"
    arts
    (wide ~signatories:[ b beneficiary; i 0 ] ~info:(claim [ b beneficiary; i deadline ]) ())

let test_list_owner_ignores_foreign_scalar _ =
  let arts = boundary_ok "list_shadow.clog" in
  assert_unit "library width accepts a 28-byte signatory" arts (wide ());
  assert_error_term "library width rejects an integer signatory" arts
    (wide ~signatories:[ i 0 ] ());
  assert_error_term "library width rejects an integer after a match" arts
    (wide ~signatories:[ b beneficiary; i 0 ] ());
  assert_error_term "library width rejects 27 bytes" arts (wide ~signers:[ short_key ] ())

let test_unresolved_borrowed_scalar_refused _ =
  let filename = "unresolved_scalar.clog" in
  let path = boundary_probe filename in
  match compile_boundary filename with
  | Ok _ -> assert_failure "an unresolved borrowed scalar must be refused"
  | Error error ->
      let start = error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax.start_pos in
      assert_equal ~msg:"refusal code" "CLOG-E3103" error.Cabol_cardalog.Locked_lower.code;
      assert_equal ~msg:"refusal file" path start.Cabol_cardalog.Syntax.filename;
      assert_equal ~msg:"refusal line" 8 start.Cabol_cardalog.Syntax.line;
      let message = error.Cabol_cardalog.Locked_lower.message in
      List.iter
        (fun needle ->
          assert_bool
            (Printf.sprintf "diagnostic must mention %s; got %s" needle message)
            (let rec contains from =
               let n = String.length needle in
               from + n <= String.length message
               && (String.sub message from n = needle || contains (from + 1))
             in
             contains 0))
        [ "`payment_key_hash`"; "schema `open_datum`"; "borrowed_pkh_bytes";
          "borrowed_pkh_integer"; "does not lower unchecked" ]

(* {1 Structural ownership}

   A foreign scalar does not replace a record the owning schema
   declares. Both import orders of the three vesting programs accept a
   well-formed context and still reject an early closed bound. A named
   unused context, transaction, or reference does the same. *)

let owner_record_programs =
  [ "shadow_tx_info_before.clog"; "shadow_tx_info_after.clog";
    "shadow_tx_out_ref_before.clog"; "shadow_tx_out_ref_after.clog";
    "shadow_validity_range_before.clog"; "shadow_validity_range_after.clog" ]

let test_owner_record_beats_foreign_scalar _ =
  let good = wide () in
  let early = wide ~lower:(fin 999) () in
  List.iter
    (fun filename ->
      let arts = boundary_ok filename in
      assert_unit (filename ^ " accepts a well-formed context") arts good;
      assert_error_term (filename ^ " rejects a closed bound one millisecond early") arts early)
    owner_record_programs

let unused_structural_programs =
  [ "unused_tx_before.clog"; "unused_tx_after.clog"; "unused_ref_before.clog";
    "unused_ref_after.clog"; "unused_ctx_before.clog"; "unused_ctx_after.clog" ]

let test_named_unused_structural_accepts _ =
  let good = wide () in
  let bad_ref = wide ~info:(constr 1 [ i 7; just default_datum ]) () in
  List.iter
    (fun filename ->
      let arts = boundary_ok filename in
      assert_unit (filename ^ " accepts a well-formed context") arts good;
      if filename <> "unused_ctx_before.clog" && filename <> "unused_ctx_after.clog" then
        assert_error_term (filename ^ " rejects an integer reference") arts bad_ref)
    unused_structural_programs

(* {1 Literal scalar patterns}

   A literal uses the field's scalar kind and width. A short bytes(5)
   literal and a string at an integer field are located refusals. A
   literal of the declared width accepts that value. *)

let assert_literal_refused filename needles =
  let path = boundary_probe filename in
  match compile_boundary filename with
  | Ok _ -> assert_failure (filename ^ " must be refused")
  | Error error ->
      let start = error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax.start_pos in
      assert_equal ~msg:"refusal code" "CLOG-E3103" error.Cabol_cardalog.Locked_lower.code;
      assert_equal ~msg:"refusal file" path start.Cabol_cardalog.Syntax.filename;
      let message = error.Cabol_cardalog.Locked_lower.message in
      List.iter
        (fun needle ->
          assert_bool
            (Printf.sprintf "diagnostic must mention %s; got %s" needle message)
            (let rec contains from =
               let n = String.length needle in
               from + n <= String.length message
               && (String.sub message from n = needle || contains (from + 1))
             in
             contains 0))
        needles

let test_short_bytes_literal_refused _ =
  assert_literal_refused "fixed_short_literal.clog"
    [ "1 bytes"; "bytes(5)" ]

let test_string_at_integer_literal_refused _ =
  assert_literal_refused "integer_string_literal.clog" [ "bytes"; "integer" ]

let fixed_info fields = datum_info fields

let test_width_literal_accepts _ =
  let arts = boundary_ok "fixed_valid_literal.clog" in
  assert_unit "five-byte literal accepts" arts (wide ~info:(fixed_info [ b (by "short"); i 0 ]) ());
  assert_error_term "one-byte value rejects" arts (wide ~info:(fixed_info [ b (by "x"); i 0 ]) ());
  assert_error_term "other five bytes reject" arts
    (wide ~info:(fixed_info [ b (by "other"); i 0 ]) ())

let test_well_typed_literals_accept _ =
  let arts = boundary_ok "fixed_both_literal.clog" in
  assert_unit "width and integer literal accept" arts
    (wide ~info:(fixed_info [ b (by "short"); i 0 ]) ());
  assert_error_term "wrong integer rejects" arts
    (wide ~info:(fixed_info [ b (by "short"); i 1 ]) ());
  assert_error_term "bytes at the integer literal reject" arts
    (wide ~info:(fixed_info [ b (by "short"); b (by "bad") ]) ())

(* The opened and closed tags are the only closures. Tag 3 and tag -1
   are not opened, so a finite point at the deadline does not succeed. *)
let test_declared_closure_tags _ =
  let arts = Lazy.force locked_artifacts in
  assert_unit "closed at the deadline" arts (wide ~lower:(fin 1000) ());
  assert_unit "opened one millisecond early" arts (wide ~lower:(fin ~closed:false 999) ());
  assert_error_term "closure tag 3" arts
    (wide ~lower:(constr 0 [ constr 1 [ i 1000 ]; constr 3 [] ]) ());
  assert_error_term "closure tag -1" arts
    (wide ~lower:(constr 0 [ constr 1 [ i 1000 ]; constr (-1) [] ]) ())

(* A literal output used to be copied from the first alternative onto
   the others, and the opened alternative's variable disappeared.
   `tx_validity_start(Tx, 1000)` compiles. Closed 1000 and opened 999
   accept; closed 999, opened 1000, an integer bound, and closure tag
   3 reject. Tag 3 is the unknown closure in this suite. *)
let test_literal_endpoint_thresholds _ =
  let arts = boundary_ok "literal_endpoint.clog" in
  let unknown = constr 0 [ constr 1 [ i 1000 ]; constr 3 [] ] in
  assert_unit "closed 1000" arts (wide ~lower:(fin 1000) ());
  assert_unit "opened 999" arts (wide ~lower:(fin ~closed:false 999) ());
  assert_error_term "closed 999" arts (wide ~lower:(fin 999) ());
  assert_error_term "opened 1000" arts (wide ~lower:(fin ~closed:false 1000) ());
  assert_error_term "integer bound" arts (wide ~lower:(i 9) ());
  assert_error_term "closure tag 3" arts (wide ~lower:unknown ())

(* `pick(Box, 5)` rewrites the closed clause's repeated `X` to the
   literal 5 and leaves the opened clause's first field a variable.
   The opened datum accepts either integer in that field. *)
let attack_box a b tag = constr 0 [ i a; i b; constr tag [] ]

let attack_info a b tag = datum_info [ attack_box a b tag ]

let test_opened_alternative_keeps_its_variable _ =
  let arts = boundary_ok "share_bindings.clog" in
  let check label accept a b tag =
    let ctx = wide ~info:(attack_info a b tag) () in
    if accept then assert_unit label arts ctx else assert_error_term label arts ctx
  in
  check "opened 1 5" true 1 5 0;
  check "opened 4 5" true 4 5 0;
  check "closed 5 5" true 5 5 1;
  check "closed 1 5" false 1 5 1;
  check "opened 5 1" false 5 1 0;
  check "closure tag 3" false 1 5 3

(* Both outputs are the record's first field, so the second field does
   not decide `N <= M`. Opened and closed datums accept, including a
   first field larger than the second. An unknown closure tag and a
   non-record datum reject by the error term. *)
let test_cross_alias_keeps_both_outputs _ =
  let filename = "cross_alias.clog" in
  let path = boundary_probe filename in
  let source = read_file path in
  (match Cabol_cardalog.Locked_surface.check_program ~filename:path source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("cross_alias must check: " ^ Cabol_cardalog.Locked_surface.string_of_error error));
  let arts = boundary_ok filename in
  let check label accept a b tag =
    let ctx = wide ~info:(attack_info a b tag) () in
    if accept then assert_unit label arts ctx else assert_error_term label arts ctx
  in
  List.iter
    (fun (a, b) ->
      check (Printf.sprintf "opened %d %d" a b) true a b 0;
      check (Printf.sprintf "closed %d %d" a b) true a b 1)
    [ (1, 5); (4, 5); (5, 5); (5, 1); (2, 3) ];
  check "closure tag 3" false 1 5 3;
  assert_error_term "integer datum" arts (wide ~info:(datum_info [ i 9 ]) ());
  assert_error_term "bytes in an integer field" arts
    (wide ~info:(datum_info [ constr 0 [ b (by "bad"); i 5; constr 0 [] ] ]) ())

(* {1 Route} *)

let test_fixture_compiles _ =
  ignore (Lazy.force locked_artifacts);
  ignore (Lazy.force older_artifacts)

let suite =
  "epf1-fixture" >::: [
      "fixture compiles" >:: test_fixture_compiles;
      "accept signed at deadline" >:: test_accept_signed_at_deadline;
      "accept signed after deadline" >:: test_accept_signed_after_deadline;
      "reject unsigned" >:: test_reject_unsigned;
      "reject wrong signer" >:: test_reject_wrong_signer;
      "reject too early" >:: test_reject_too_early;
      "reject datum absent" >:: test_reject_datum_absent;
      "reject datum other index" >:: test_reject_datum_other_index;
      "reject malformed script info" >:: test_reject_malformed_script_info;
      "reject other purposes" >:: test_reject_other_purposes;
      "wider contexts (18)" >:: test_wide_contexts;
      "spent output reference on the fixture" >:: test_spent_ref_on_fixture;
      "spent output reference on a second program" >:: test_spent_ref_on_second_program;
      "scalar collision before the standard library" >:: test_scalar_before_library;
      "scalar collision after the standard library" >:: test_scalar_after_library;
      "ambiguous scalar kind is a located refusal" >:: test_ambiguous_scalar_kind_refused;
      "extra constructor after the standard library" >:: test_constructor_after_library;
      "extra constructor before the standard library" >:: test_constructor_before_library;
      "unresolved record ownership is a located refusal" >:: test_unresolved_record_refused;
      "boundary agrees with pascard" >:: test_boundary_agrees_with_pascard;
      "owning schema wins over a foreign scalar" >:: test_owner_wins_over_foreign_scalar;
      "signatory width ignores a foreign scalar" >:: test_list_owner_ignores_foreign_scalar;
      "unresolved borrowed scalar is a located refusal" >:: test_unresolved_borrowed_scalar_refused;
      "owner record beats a foreign scalar" >:: test_owner_record_beats_foreign_scalar;
      "named unused structural value accepts" >:: test_named_unused_structural_accepts;
      "short bytes literal is a located refusal" >:: test_short_bytes_literal_refused;
      "string literal at an integer field is a located refusal" >:: test_string_at_integer_literal_refused;
      "literal of the declared width accepts" >:: test_width_literal_accepts;
      "well-typed literals accept" >:: test_well_typed_literals_accept;
      "only declared closure tags succeed" >:: test_declared_closure_tags;
      "literal validity endpoint keeps both alternatives" >:: test_literal_endpoint_thresholds;
      "opened alternative keeps its own variable" >:: test_opened_alternative_keeps_its_variable;
      "repeated output keeps the head alias" >:: test_cross_alias_keeps_both_outputs;
    ]

let () = run_test_tt_main suite
