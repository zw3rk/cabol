(* Lane 89 r2 (FAM-1 parity): forward CONTRACT value views on the
   script redeemer and the script fields.

   The older narrowing/record routes read the bare redeemer as a key
   ([CTX.REDEEMER IN ...]), as a deadline ([... >= CTX.REDEEMER]), and as
   a narrowed record ([WITH CTX.REDEEMER AS ...]), and they read
   [REF.ID] / [POLICY] in key slots. The forward CONTRACT surface
   expresses the same reads as value views where the operand position
   demands Integer, PosixTime, or PaymentKeyHash:

   - [REQUIRE Ctx.ValidityStart >= Ctx.Redeemer] (time view: raw unIData)
   - [REQUIRE Ctx.Redeemer IN Ctx.Signers] (key view: raw unBData)
   - [REQUIRE Ctx.Script.Policy IN Ctx.Signers] (minting policy bytes)
   (Lane 89 r3: [Ctx.Script.Ref.Id] is TxId-typed — a 32-byte transaction
   id, not a PaymentKeyHash — so the key positions above refuse it at
   check time (ABAS-E2207/E2206); the old narrowing route keeps comparing
   REF.ID raw bytes.)
   - [SELECT CASE Ctx.Redeemer] with positional binds (narrowed record)

   Every group pins the old-route twin retired (located ABAS-SURFACE-RETIRED
   naming the forward CONTRACT model, no artifacts) and drives the
   forward program with matching accept/reject rows at default and -O1,
   pinning the forward verdicts. Key material follows each route's own
   discipline: 28-byte PaymentKeyHash values on the forward surface
   (FAM-2); the short labels of the older routes retired with them. *)

open OUnit2

module Ctx = Ep_purpose_context
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

let ben28 = String.make 28 'b'

let cust28 = String.make 28 'c'

let pol28 = String.make 28 'p'

let outcome_string arts data =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts data)

let compile_both label ~filename source =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename source
  in
  let arts =
    match out.Cabol_backend.Compile.artifacts with
    | Some artifact -> artifact
    | None ->
        assert_failure
          (label ^ " did not compile: "
          ^ Ctx.diagnostics_text out.Cabol_backend.Compile.diagnostics)
  in
  let out_o1 =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source_with
      ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
      source
  in
  let arts_o1 =
    match out_o1.Cabol_backend.Compile.artifacts with
    | Some artifact -> artifact
    | None ->
        assert_failure
          (label ^ " o1 did not compile: "
          ^ Ctx.diagnostics_text out_o1.Cabol_backend.Compile.diagnostics)
  in
  (arts, arts_o1)

let with_field ~index value = function
  | U.Constr (tag, fields) ->
      U.Constr
        (tag, List.mapi (fun i field -> if i = index then value else field) fields)
  | other -> other

let with_redeemer value = with_field ~index:1 value

let with_redeemer_bytes text = with_redeemer (U.B (Bytes.of_string text))

let with_redeemer_int n = with_redeemer (U.I (Z.of_int n))

(* A forward spending context: 28-byte keys (FAM-2), the spent output
   [tx_id] index 0, validity lower bound [lower]. *)
let fwd_spending ~beneficiary ~signatories ~lower ~tx_id =
  Fx.to_script_context_data ~signatories ~validity_lower:lower
    (Fx.Spending
       { tx_id; out_index = 0; redeemer_int = 0; deadline_posix_ms = 1000;
         lovelace_have = 1; lovelace_need = 1; datum_beneficiary = beneficiary })

(* Lane 96: the old-route spending/minting contexts (short labels, as the
   residual routes spelled them) retired with the routes; the forward
   twins use 28-byte keys (FAM-2) below. *)

let fwd_minting ~signatories ~policy =
  Fx.to_script_context_data ~signatories ~validity_lower:2000
    (Fx.Minting
       { currency_symbol = policy; redeemer_int = 0; lovelace_have = 1;
         lovelace_need = 1 })

(* Lane 96 (FAM-1 flip): the older narrowing/record routes retire (below);
   the forward twins keep their verdicts. A forward row pins its exact
   verdict string at default and at -O1 where the suite already did, and the
   accept direction ("Success(unit)") vs rejection (is_failure) elsewhere —
   the same idiom as the ref-id check_old pins below. *)
let assert_fwd_verdicts label (arts, arts_o1) want data =
  let check level arts =
    let got = outcome_string arts data in
    assert_equal ~msg:(label ^ " " ^ level ^ ": got " ^ got)
      ~printer:(fun x -> x) want got
  in
  check "default" arts;
  check "o1" arts_o1

let assert_fwd_accept label arts data =
  assert_fwd_verdicts label arts "Success(unit)" data

let assert_fwd_reject label (arts, arts_o1) data =
  let check level arts =
    let got = Eval.evaluate_validator_with_data arts data in
    assert_bool
      (label ^ " " ^ level ^ ": expected failure, got "
      ^ Eval.string_of_outcome got)
      (Eval.is_failure got)
  in
  check "default" arts;
  check "o1" arts_o1

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay i n = needle then true
    else loop (i + 1)
  in
  loop 0

(* Lane 96: the older narrowing/record twin retires on the bare public
   route with the located ABAS-SURFACE-RETIRED diagnostic naming the
   forward CONTRACT model, and no artifacts. *)
let assert_old_retired label ~filename source =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename source
  in
  assert_bool
    (label ^ ": must not produce artifacts")
    (Option.is_none out.Cabol_backend.Compile.artifacts);
  match out.Cabol_backend.Compile.diagnostics with
  | diag :: _ ->
      let text = Cabol_backend.Diagnostic.to_string diag in
      assert_bool
        (label ^ " names ABAS-SURFACE-RETIRED: " ^ text)
        (contains_substr text "ABAS-SURFACE-RETIRED");
      assert_bool
        (label ^ " names the forward model: " ^ text)
        (contains_substr text "vesting_fc01.abas")
  | [] -> assert_failure (label ^ ": retirement carried no diagnostic")

(* ---------- key view ---------- *)

let old_key_source =
  "PLUTUS V3\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
   \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
   \032 ACCEPT\n\
   END WITH\n"

let fwd_key_source =
  "CONTRACT KeyView\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Redeemer IN Ctx.Signers\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_key_view _ =
  assert_old_retired "old key view" ~filename:"old-key.abas" old_key_source;
  let fwd_arts = compile_both "forward key view" ~filename:"fwd-key.abas" fwd_key_source in
  let fwd_base =
    fwd_spending ~beneficiary:"" ~signatories:[ ben28 ] ~lower:2000 ~tx_id:"tx"
  in
  (* Matching key signs: accept. *)
  assert_fwd_accept "key/match"
    fwd_arts (with_redeemer_bytes ben28 fwd_base);
  (* Another key signs: reject. *)
  assert_fwd_reject "key/mismatch"
    fwd_arts (with_redeemer_bytes cust28 fwd_base);
  (* An integer redeemer is not a key: reject (raw unBData faults). *)
  assert_fwd_reject "key/int-redeemer"
    fwd_arts (with_redeemer_int 0 fwd_base)

(* ---------- time view ---------- *)

let old_time_source =
  "PLUTUS V3\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
   \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
   \032 ACCEPT\n\
   END WITH\n"

let fwd_time_source =
  "CONTRACT TimeView\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.ValidityStart >= Ctx.Redeemer\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_time_view _ =
  assert_old_retired "old time view" ~filename:"old-time.abas" old_time_source;
  let fwd_arts = compile_both "forward time view" ~filename:"fwd-time.abas" fwd_time_source in
  let at_fwd lower =
    fwd_spending ~beneficiary:"" ~signatories:[ ben28 ] ~lower ~tx_id:"tx"
  in
  assert_fwd_accept "time/at"
    fwd_arts (with_redeemer_int 2000 (at_fwd 2000));
  assert_fwd_reject "time/early"
    fwd_arts (with_redeemer_int 2000 (at_fwd 1999));
  assert_fwd_reject "time/late-deadline"
    fwd_arts (with_redeemer_int 5000 (at_fwd 2000));
  (* A bytes redeemer is not a time: reject (raw unIData faults). *)
  assert_fwd_reject "time/bytes-redeemer"
    fwd_arts (with_redeemer_bytes ben28 (at_fwd 2000))

(* ---------- ref.id view ---------- *)

let old_ref_source =
  "PLUTUS V3\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
   \032 REQUIRE REF.ID IN CTX.TX.SIGNATORIES\n\
   \032 ACCEPT\n\
   END WITH\n"

let fwd_ref_source =
  "CONTRACT RefView\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Script.Ref.Id IN Ctx.Signers\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_ref_id_view _ =
  (* Lane 89 r3: the older narrowing route compares REF.ID raw bytes
     (kept as is); the forward Ref.Id view is TxId-typed, so the
     PaymentKeyHash positions are located check-time refusals.
     Lane 96 (FAM-1 flip): the old route retires; raw-bytes REF.ID
     comparison survives only as the retired diagnostic below. *)
  assert_old_retired "old ref.id view" ~filename:"old-ref.abas" old_ref_source

(* ---------- policy view ---------- *)

let old_policy_source =
  "PLUTUS V3\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS MINTING\n\
   \032 REQUIRE POLICY IN CTX.TX.SIGNATORIES\n\
   \032 ACCEPT\n\
   END WITH\n"

let fwd_policy_source =
  "CONTRACT PolicyView\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 MINTING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Script.Policy IN Ctx.Signers\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_policy_view _ =
  assert_old_retired "old policy view" ~filename:"old-policy.abas" old_policy_source;
  let fwd_arts = compile_both "forward policy view" ~filename:"fwd-policy.abas" fwd_policy_source in
  (* The fixture's own policy id signs: accept. *)
  assert_fwd_accept "policy/match"
    fwd_arts (fwd_minting ~signatories:[ pol28 ] ~policy:pol28);
  assert_fwd_reject "policy/mismatch"
    fwd_arts (fwd_minting ~signatories:[ ben28 ] ~policy:pol28)

(* ---------- narrowed record redeemer (SELECT twin) ---------- *)

let old_record_source =
  "PLUTUS V3\n\
   TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
   \032 WITH CTX.REDEEMER AS VestingDatum\n\
   \032   REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
   \032   REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
   \032   ACCEPT\n\
   \032 END WITH\n\
   END WITH\n"

let with_redeemer_record ?(tag = 0) who deadline =
  with_redeemer
    (U.Constr
       ( Z.of_int tag,
         [ U.B (Bytes.of_string who); U.I (Z.of_int deadline) ] ))

let fwd_match_source =
  "CONTRACT MatchView\n\
   TARGET PlutusV3\n\
   TYPE VestingClaim AS CONSTR 0 (beneficiary AS PaymentKeyHash, deadline AS PosixTime)\n\
   TYPE Other AS CONSTR 1 ()\n\
   TYPE VaultDatum AS RECORD\n\
   \032 beneficiary AS PaymentKeyHash\n\
   \032 deadline AS PosixTime\n\
   END TYPE\n\
   VALIDATOR V SPENDING\n\
   CONTEXT Ctx AS SCRIPTCONTEXT\n\
   WITH Ctx.SCRIPT AS SPENDING\n\
   \032 WITH DATUM AS VaultDatum\n\
   \032   SELECT CASE REDEEMER\n\
   \032     CASE VestingClaim (B AS PaymentKeyHash, D AS PosixTime)\n\
   \032       REQUIRE TRANSACTION_SIGNED_BY(B)\n\
   \032       REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(D)\n\
   \032       ACCEPT\n\
   \032     CASE ELSE\n\
   \032       REJECT \"unknown redeemer\"\n\
   \032   END SELECT\n\
   \032 END WITH\n\
   END WITH\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_match_redeemer _ =
  (* Lane 96 (FAM-1 flip): the old narrowed record route retires; only
     the forward dispatch keeps its verdicts. *)
  assert_old_retired "old record redeemer" ~filename:"old-record.abas" old_record_source;
  let fwd_arts =
    compile_both "forward match redeemer" ~filename:"fwd-match.abas" fwd_match_source
  in
  let fwd_base =
    fwd_spending ~beneficiary:ben28 ~signatories:[ ben28 ] ~lower:2000
      ~tx_id:"tx"
  in
  assert_fwd_accept "record/named-signs-in-time"
    fwd_arts (with_redeemer_record ben28 2000 fwd_base);
  assert_fwd_reject "record/other-named"
    fwd_arts (with_redeemer_record cust28 2000 fwd_base);
  assert_fwd_reject "record/deadline-missed"
    fwd_arts (with_redeemer_record ben28 5000 fwd_base);
  (* A wrong-tag redeemer: the forward dispatch falls to CASE ELSE. *)
  assert_fwd_verdicts "record/wrong-tag/fwd" fwd_arts "Failure(\"error term\")"
    (with_redeemer_record ~tag:1 ben28 2000 fwd_base);
  (* A wrong-width redeemer: the forward ELSE rejects (check kind). *)
  assert_fwd_verdicts "record/wrong-width/fwd" fwd_arts "Failure(\"error term\")"
    (with_redeemer (U.Constr (Z.of_int 1, [])) fwd_base);
  (* A non-Constr redeemer fails closed with the raw unConstr fault (the
     forward tag dispatch unwraps before matching). *)
  assert_fwd_reject "record/non-constr"
    fwd_arts
    (with_redeemer (U.I (Z.of_int 5)) fwd_base)

(* ---------- check-time boundaries ---------- *)

let check_code ~filename source =
  match Cabol_adabasic.Adabasic_canonical_cli.check_source ~filename source with
  | Ok _ -> None
  | Error error -> Some error.Cabol_adabasic.Syntax.code

let assert_check_code label ~filename source want =
  match check_code ~filename source with
  | Some code ->
      assert_equal ~msg:(label ^ ": code") ~printer:(fun x -> x) want code
  | None -> assert_failure (label ^ ": checked clean, wanted " ^ want)

let minting_ref_source =
  "CONTRACT BadRef\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 MINTING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Script.Ref.Id IN Ctx.Signers\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let spending_policy_source =
  "CONTRACT BadPolicy\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Script.Policy IN Ctx.Signers\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let arithmetic_redeemer_source =
  "CONTRACT BadArith\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.ValidityStart >= Ctx.Redeemer + 1\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let bare_ref_source =
  "CONTRACT BadBare\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 REQUIRE Ctx.Script.Ref = Ctx.Script.Ref\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_boundaries _ =
  (* REF.ID needs SPENDING; POLICY needs MINTING (wrong-purpose E2312). *)
  assert_check_code "ref-under-minting" ~filename:"bad-ref.abas" minting_ref_source
    "ABAS-E2312";
  assert_check_code "policy-under-spending" ~filename:"bad-policy.abas"
    spending_policy_source "ABAS-E2312";
  (* No arithmetic or equality on the bare redeemer: the older routes have
     no legs for those shapes. *)
  assert_check_code "redeemer-arithmetic" ~filename:"bad-arith.abas"
    arithmetic_redeemer_source "ABAS-E2207";
  (* A bare Ctx.Script.Ref is a namespace, not a value (LD-A2 E2401: no
     lowering reads it on any route). *)
  assert_check_code "bare-ref" ~filename:"bad-bare.abas" bare_ref_source
    "ABAS-E2401"

let test_ref_id_forward_refused _ =
  (* Lane 89 r3: the forward Ref.Id view is TxId-typed (the 32-byte spent
     transaction id), so the PaymentKeyHash positions are located
     refusals: ABAS-E2207 for membership, ABAS-E2317 for the 28-byte key
     literal in the equality slot (lane 99 r18 family txid rule). The
     older narrowing route keeps comparing REF.ID raw bytes (see
     test_ref_id_view above and test_eq_spent_ref). *)
  assert_check_code "ref-id-in-signers" ~filename:"fwd-ref.abas"
    fwd_ref_source "ABAS-E2207";
  assert_check_code "ref-id-eq-key" ~filename:"fwd-ref-eq.abas"
    ("CONTRACT RefEq\n\
     TARGET PlutusV3\n\
     VALIDATOR V\n\
     \032 SPENDING CONTEXT Ctx\n\
     \032 REQUIRE Ctx.Script.Ref.Id = PaymentKeyHash(\""
    ^ String.make 56 'a' ^ "\")\n\
     \032 ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n")
    "ABAS-E2317"

let suite =
  "cap-forward-views"
  >::: [
         "key-view" >:: test_key_view;
         "time-view" >:: test_time_view;
         "ref-id-view" >:: test_ref_id_view;
         "ref-id-forward-refused" >:: test_ref_id_forward_refused;
         "policy-view" >:: test_policy_view;
         "match-redeemer" >:: test_match_redeemer;
         "boundaries" >:: test_boundaries;
       ]

let () = run_test_tt_main suite
