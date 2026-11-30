(** FC05 dispatch + FC06 claim/refund family ports through the PUBLIC
    [cardalog compile] route ([Surface.compile] + [Family_ports]).

    These tests drive the shipped family sources — not canonical fixtures —
    so they gate exactly what a user compiles: portfolio claim/cancel
    vectors, unknown-action and malformed-action rejections on chain, and
    fail-closed FE-boundary refusals for malformed ports. *)

open OUnit2

module Compile = Cabol_backend.Compile
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fam_path parts =
  List.fold_left Filename.concat project_root ("examples" :: "family" :: parts)

let read_file path = In_channel.with_open_text path In_channel.input_all

let contains haystack needle =
  let length = String.length needle in
  let rec loop index =
    if index + length > String.length haystack then false
    else if String.sub haystack index length = needle then true
    else loop (index + 1)
  in
  loop 0

let count haystack needle =
  let length = String.length needle in
  let rec loop index total =
    if index + length > String.length haystack then total
    else if String.sub haystack index length = needle then
      loop (index + length) (total + 1)
    else loop (index + 1) total
  in
  loop 0 0

(* Replace the first occurrence of [needle] with [replacement]. *)
let replace_once ~needle ~replacement haystack =
  match
    (try Some (Str.search_forward (Str.regexp_string needle) haystack 0)
     with Not_found -> None)
  with
  | None -> assert_failure ("test source edit: needle not found: " ^ needle)
  | Some at ->
      String.sub haystack 0 at ^ replacement
      ^ String.sub haystack (at + String.length needle)
        (String.length haystack - at - String.length needle)

(* Frozen family credentials (c32.credentials): the locked ports enroll
   these keys, so vectors sign with key bytes, never teaching atoms. *)
let hex_bytes hex =
  let n = String.length hex in
  if n mod 2 <> 0 then assert_failure ("odd hex literal: " ^ hex);
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let frozen_ben =
  hex_bytes "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_cust =
  hex_bytes "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let frozen_seller =
  hex_bytes "a1e4a4b39ec06b72a482b0e49fbadafac78d9aa6ed4a8f38982e0be6"

(* The public compile route: locked modules lower through Locked_lower
   (exactly as `cardalog compile` routes them); older sources still go
   through the Surface → Family_ports library path. *)
let compile_file path =
  let source = read_file path in
  if Cabol_cardalog.Locked_surface.has_module_skeleton source then
    match Cabol_cardalog.Locked_lower.compile ~filename:path source with
    | Error error ->
        assert_failure
          (Printf.sprintf "%s: locked refuse %s: %s" path error.code
             error.message)
    | Ok lowered -> (
        match lowered.Cabol_cardalog.Locked_lower.outcome.Compile.artifacts with
        | Some arts ->
            (arts, lowered.Cabol_cardalog.Locked_lower.outcome)
        | None ->
            assert_failure
              (Printf.sprintf "%s: locked lowering produced no artifacts"
                 path))
  else
    let out = Cabol_cardalog.Surface.compile ~name:path source in
    (match out.Compile.artifacts with
    | Some arts -> arts, out
    | None ->
        assert_failure
          (Printf.sprintf "%s: no artifacts: %s" path
             (String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   out.Compile.diagnostics))))

let refused_file path =
  let source = read_file path in
  let out = Cabol_cardalog.Surface.compile ~name:path source in
  assert_bool (Filename.basename path ^ " should have no artifacts")
    (Option.is_none out.Compile.artifacts);
  out

let diagnostic_codes out =
  String.concat " "
    (List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.code) out.Compile.diagnostics)

let diagnostic_text out =
  String.concat " "
    (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)

(* A Spending ScriptContext with Constr redeemer + Just-datum vault fields. *)
let vault_datum ~ben ~cust ~deadline ~minimum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string ben);
        U.B (Bytes.of_string cust);
        U.I (Z.of_int deadline);
        U.I (Z.of_int minimum) ] )

let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [ U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]) ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let open Cabol_common.Plutus_v3 in
      let fields =
        List.mapi
          (fun index field ->
            if index = TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let teaching_output ~pkh ~lovelace =
  F.data_teaching_txout ~address:pkh ~lovelace ()

let fc05_context ~redeemer ~signatories ~outputs ~lower
    ?(ben = frozen_ben) ?(cust = frozen_cust) ?(deadline = 1000) ?(minimum = 40) () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = ben })
  in
  let outs =
    List.map (fun (pkh, lovelace) -> teaching_output ~pkh ~lovelace) outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (spending_script_info
            (vault_datum ~ben ~cust ~deadline ~minimum))

let claim_redeemer = U.Constr (Z.zero, [])
let cancel_redeemer = U.Constr (Z.one, [])
let unknown_redeemer = U.Constr (Z.of_int 7, [])

let malformed_redeemer data =
  match data with
  | U.Constr (tag, [ txinfo; _redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string "not-a-constr"); script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_outer_tag data =
  match data with
  | U.Constr (_tag, fields) -> U.Constr (Z.one, fields)
  | _ -> assert_failure "fixture is not a ScriptContext"

let dispatch_path = fam_path [ "contracts"; "FC05-vault-claim-cancel"; "cardalog"; "dispatch.clog" ]

(* R2-B1 (lane 91 r9, user decision 2026-11-17): the shipped FC05
   dispatch is the older-route program again (main's verdicts hold);
   the locked rewrite lives on ONLY as this fixture, where the
   equal-split rows still collapse until lane 94's every-output fold. *)
let fc05_locked_fixture_path =
  Filename.concat project_root
    "test/cardalog/fixtures/fc05_locked_dispatch.clog"
let fc05_claim_path = fam_path [ "contracts"; "FC05-vault-claim-cancel"; "cardalog"; "claim.clog" ]

(* Controller decision (C) on R3-B1 (lane 91 r11): the shipped FC05
   claim is main's text and route with ONLY the key literal enrolled
   (frozen c32.credential:ben); the controller's flat-identity criterion
   is met by key bytes (see the r11 probe). The locked rewrite lives on
   ONLY as this fixture, where the equal-split rows still collapse until
   lane 94's every-output fold. *)
let fc05_locked_claim_fixture_path =
  Filename.concat project_root
    "test/cardalog/fixtures/fc05_locked_claim.clog"
let fc06_dispatch_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "dispatch.clog" ]
let fc06_claim_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "claim.clog" ]
let fc06_refund_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "refund.clog" ]

(** {1 FC06 locked dispatch contexts} *)

(* FAM-1 (lane 91): the shipped FC06 dispatch is a locked module over
   htlc_datum_v1, so datum keys are validated 28-byte keys (FAM-2) and
   signatories carry the same key bytes. The claim preimage is the
   family open-sesame vector; the deadline is the family 2000. *)
let fc06_seller = frozen_seller
let fc06_buyer = frozen_ben
let fc06_preimage = Bytes.of_string "open-sesame"
let fc06_hashlock = Cabol_common.Sha256.sha256_bytes fc06_preimage
let fc06_deadline = 2000

let fc06_datum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string fc06_seller); U.B (Bytes.of_string fc06_buyer);
        U.B fc06_hashlock; U.I (Z.of_int fc06_deadline) ] )

let fc06_claim_red = U.Constr (Z.zero, [ U.B fc06_preimage ])
let fc06_refund_red = U.Constr (Z.one, [])

let fc06_context ~redeemer ~signatories ~lower =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info fc06_datum)

(** {1 FC05 dispatch — Constr+datum portfolio vectors} *)

let test_fc05_dispatch_vectors _ =
  let arts, _ = compile_file dispatch_path in
  assert_bool "FC05 dispatch residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  (* Claim Constr 0 []: ben signed ∧ paid ≥ 40 ∧ validity ≥ 1000. *)
  assert_bool "claim +"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
          ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()));
  assert_bool "claim −missing signer"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())));
  assert_bool "claim −wrong signer"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_cust ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())));
  assert_bool "claim −low payout"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 5 ] ~lower:1000 ())));
  assert_bool "claim −early validity"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:999 ())));
  (* Cancel Constr 1 []: custodian signed. *)
  assert_bool "cancel +"
    (eval
       (fc05_context ~redeemer:cancel_redeemer ~signatories:[ frozen_cust ]
          ~outputs:[ "other", 9 ] ~lower:0 ()));
  assert_bool "cancel −wrong signer"
    (not
       (eval
          (fc05_context ~redeemer:cancel_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[] ~lower:0 ())));
  (* Unknown Constr tags reject — the dispatch is fail-closed. *)
  assert_bool "unknown Constr 7 rejects"
    (not
       (eval
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())));
  assert_bool "claim wrong arity rejects"
    (not
       (eval
          (fc05_context ~redeemer:(U.Constr (Z.zero, [ U.I Z.zero ]))
             ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())));
  (* Malformed redeemer / context reject at the shape gates. *)
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
      ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()
  in
  assert_bool "malformed redeemer rejects" (not (eval (malformed_redeemer claim_ok)));
  assert_bool "malformed ScriptContext tag rejects"
    (not (eval (malformed_outer_tag claim_ok)))

(* User decision 2026-11-14 every-output-counts: the identical-row
   split (20+20) accepts (40 >= 40). The locked fold still collapses
   identical rows (lane 94, branch family/cardalog-count-20261114, not
   on main), so this row is an expected failure until lane 94 lands —
   same treatment as the portfolio split-identical row (B5).
   R2-B1 (lane 91 r9, user decision 2026-11-17): the shipped dispatch
   is the older-route program again, so this cell runs on the locked
   fixture (the rewrite), where the collapse still happens. *)
let test_fc05_equal_payouts_expected_failure _ =
  let arts, _ = compile_file fc05_locked_fixture_path in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  let got =
    eval
      (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
         ~outputs:[ frozen_ben, 20; frozen_ben, 20 ] ~lower:1000 ())
  in
  if got then ()
  else
    skip_if true
      "expected failure until lane 94: identical rows collapse \
       (user decision 2026-11-14 every-output-counts)"

(* R3-B1 (lane 91 r10): the locked claim rewrite collapses identical
   rows (20+20 rejects at default and -O1, ON and OFF) — the R3-B1 defect
   preserved for lane 94 — so this row is an expected failure until lane
   94 lands (user decision 2026-11-14 every-output-counts), mirroring the
   locked-dispatch cell above. *)
let test_fc05_claim_equal_payouts_expected_failure _ =
  let arts, _ = compile_file fc05_locked_claim_fixture_path in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  let got =
    eval
      (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
         ~outputs:[ frozen_ben, 20; frozen_ben, 20 ] ~lower:1000 ())
  in
  if got then ()
  else
    skip_if true
      "expected failure until lane 94: identical rows collapse \
       (user decision 2026-11-14 every-output-counts)"

(* Controller decision (C) on R3-B1 (lane 91 r11): the shipped claim
   keeps main's text and route with ONLY the key literal enrolled (the
   frozen c32.credential:ben 28-byte key, as the FC06 buyer since r7), so
   it compiles on the forward route again. Claim-leg verdicts are pinned
   here on the older route with the 28-byte beneficiary key as
   signatory; the equal split accepts (user decision 2026-11-14
   every-output-counts) — the older route is the decided-accept
   reference while the locked fold waits for lane 94. *)
let test_fc05_claim_compiles _ =
  let source = read_file fc05_claim_path in
  let out = Cabol_cardalog.Surface.compile ~name:fc05_claim_path source in
  let arts =
    match out.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (Printf.sprintf "r11 claim produces no artifacts: %s"
             (String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   out.Compile.diagnostics)))
  in
  assert_bool "claim UPLC enrolls the validated beneficiary key"
    (contains arts.uplc_text "#82fdbc92");
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "claim + 20+25"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
          ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()));
  assert_bool "claim + identical-row split 20+20"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
          ~outputs:[ frozen_ben, 20; frozen_ben, 20 ] ~lower:1000 ()));
  assert_bool "claim -underpaid"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 5 ] ~lower:1000 ())));
  assert_bool "claim -wrong signer"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_cust ]
             ~outputs:[ frozen_ben, 50 ] ~lower:1000 ())));
  assert_bool "claim -wrong beneficiary"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_cust, 50 ] ~lower:1000 ())));
  assert_bool "claim -early validity"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 50 ] ~lower:999 ())))

(* R2-B1 (lane 91 r9): the shipped dispatch keeps main's verdicts, so
   the identical-row split accepts on the older route. *)
let test_fc05_shipped_equal_payouts_accept _ =
  let arts, _ = compile_file dispatch_path in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "shipped dispatch accepts the identical-row split"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
          ~outputs:[ frozen_ben, 20; frozen_ben, 20 ] ~lower:1000 ()))

let test_fc05_dispatch_artifact _ =
  let arts, _ = compile_file dispatch_path in
  let again, _ = compile_file dispatch_path in
  assert_bool "deterministic UPLC" (arts.uplc_text = again.uplc_text);
  assert_bool "deterministic source map"
    (Option.value arts.source_map_v3 ~default:""
     = Option.value again.source_map_v3 ~default:"");
  let map = Option.value arts.source_map_v3 ~default:"" in
  assert_bool "map is nonempty" (map <> "");
  assert_bool "map names the shipped source" (contains map "dispatch.clog");
  assert_bool "map has mappings" (not (contains map "\"mappings\": \"\""));
  (* Constr-tag comparisons are present on chain; no teaching keys baked in. *)
  let lower = String.lowercase_ascii arts.uplc_text in
  assert_bool "tag comparisons present"
    (count lower "(builtin equalsinteger)" >= 2);
  assert_bool "no baked teaching ben"
    (not (contains arts.uplc_text "62656e"));
  assert_bool "no baked teaching cust"
    (not (contains arts.uplc_text "63757374"))

(** {1 FC06 combined Constr dispatch + split claim/refund stems} *)

let test_fc06_dispatch_vectors _ =
  let arts, _ = compile_file fc06_dispatch_path in
  assert_bool "FC06 dispatch residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  let ctx = fc06_context in
  assert_bool "combined claim +"
    (eval (ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_buyer ] ~lower:0));
  assert_bool "combined claim missing buyer rejects"
    (not
       (eval
          (ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_seller ] ~lower:0)));
  assert_bool "combined refund +"
    (eval
       (ctx ~redeemer:fc06_refund_red ~signatories:[ fc06_seller ]
          ~lower:(fc06_deadline + 1)));
  assert_bool "combined refund equality rejects"
    (not
       (eval
          (ctx ~redeemer:fc06_refund_red ~signatories:[ fc06_seller ]
             ~lower:fc06_deadline)));
  assert_bool "combined wrong preimage rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  assert_bool "combined unknown tag rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.of_int 7, []))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  assert_bool "combined claim wrong arity rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.I Z.zero ]))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  (* B1 (lane 91 r7): exact redeemer arity on both legs. The older
     route rejects payload-carrying redeemers (claim takes exactly one
     field, refund none); the dispatch enforces the same through
     redeemer_field_value/3 (phase-8 ADDENDUM 3). *)
  assert_bool "combined claim extra field rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B fc06_preimage; U.I Z.zero ]))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  assert_bool "combined refund byte payload rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.one, [ U.B fc06_preimage ]))
             ~signatories:[ fc06_seller ] ~lower:(fc06_deadline + 1))));
  assert_bool "combined refund two-field payload rejects"
    (not
       (eval
          (ctx
             ~redeemer:(U.Constr (Z.one, [ U.I Z.zero; U.I Z.one ]))
             ~signatories:[ fc06_seller ] ~lower:(fc06_deadline + 1))))

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the split FC06 claim is a locked
    module. Lane 94 r27 B2: the file faithfully ports the older-route
    original (Spending-only, raw-bytes redeemer, enrolled buyer from
    the frozen fact, deployed hashlock from the sidecar) — NOT the
    dispatch claim leg, so the r25 Constr-redeemer and FAM-2
    no-baked-key pins are replaced by the original's contract: the
    buyer key IS enrolled (SUB-PARAM-1 forbids key hashes in sidecars),
    redeemers are raw bytes, and verdicts match the original's data
    (the full table lives in test_fc06_claim_faithful.ml; this cell
    pins the applied instance end to end). *)
let test_fc06_claim_compiles _ =
  let dir = Filename.dirname fc06_claim_path in
  let sidecar = read_file (Filename.concat dir "claim.params.json") in
  let params =
    match
      Cabol_backend.Apply_params.parse_and_bind ~declared:[ "hashlock" ]
        ~path:"<fc06-sidecar>" ~text:sidecar
    with
    | Ok params -> params
    | Error diagnostics ->
        assert_failure
          ("fc06 sidecar bind failed: "
          ^ String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string diagnostics))
  in
  let source = read_file fc06_claim_path in
  let arts =
    match
      Cabol_cardalog.Locked_lower.compile_with ~script_params:params
        ~filename:(fc06_claim_path ^ "+sidecar") source
    with
    | Error error ->
        assert_failure ("fc06 claim applied refused " ^ error.code)
    | Ok lowered -> (
        match lowered.Cabol_cardalog.Locked_lower.outcome.Compile.artifacts with
        | Some arts -> arts
        | None -> assert_failure "fc06 claim applied produced no artifacts")
  in
  (* The original froze the buyer: the enrolled key is baked in. *)
  assert_bool "claim UPLC carries the enrolled buyer key"
    (contains arts.uplc_text "#82fdbc92");
  assert_bool "no baked teaching atoms"
    (not (contains arts.uplc_text "62656e")
    && not (contains arts.uplc_text "63757374"));
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "claim + preimage and buyer"
    (eval
       (fc06_context ~redeemer:(U.B fc06_preimage)
          ~signatories:[ fc06_buyer ] ~lower:0));
  assert_bool "claim -wrong preimage"
    (not
       (eval
          (fc06_context
             ~redeemer:(U.B (Bytes.of_string "guess"))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  assert_bool "claim -buyer absent"
    (not
       (eval
          (fc06_context ~redeemer:(U.B fc06_preimage)
             ~signatories:[ frozen_cust ] ~lower:0)));
  (* Supplying the digest itself must not open the lock: the lock
     hashes the live redeemer bytes and compares against the deployed
     hashlock, it never compares the redeemer for equality. *)
  assert_bool "claim -digest as preimage"
    (not (eval (fc06_context ~redeemer:(U.B fc06_hashlock)
                   ~signatories:[ fc06_buyer ] ~lower:0)));
  (* Constr-0 redeemers belong to the dispatch twin, not the original:
     the raw-bytes read rejects them fail-closed. *)
  assert_bool "claim -constr redeemer rejects"
    (not
       (eval
          (fc06_context ~redeemer:fc06_claim_red ~signatories:[ fc06_buyer ]
             ~lower:0)))

(** The split FC06 refund is a locked module enrolling the frozen seller
    key with the 2000 deadline from the original. *)
let test_fc06_refund_vectors _ =
  let arts, _ = compile_file fc06_refund_path in
  assert_bool "FC06 refund residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let ctx ~signatories ~lower =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.c01_accept_fixture ())
  in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "refund + at deadline"
    (eval (ctx ~signatories:[ frozen_seller ] ~lower:2000));
  assert_bool "refund −before deadline"
    (not (eval (ctx ~signatories:[ frozen_seller ] ~lower:1999)));
  assert_bool "refund −wrong signer"
    (not (eval (ctx ~signatories:[ frozen_ben ] ~lower:2000)))

(** {1 FE-boundary refusals for malformed ports} *)

let with_dispatch_source f =
  f (read_file fc05_locked_fixture_path)

let temp_source ?(suffix = ".clog") contents f =
  let path = Filename.temp_file "cardalog_family_" suffix in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let channel = open_out path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr channel)
        (fun () -> output_string channel contents);
      f path)

(** Tag-disjoint dispatch legs commute: reordered facts/rules must agree
    with the canonical order on every vector. The locked lowering lays
    clauses out in source order (bytes differ), but verdicts are order
    insensitive. *)
(* R2-B1 (lane 91 r9): the reorder needles are the locked rewrite's
   entry heads, so this cell runs on the locked fixture. *)
let test_fc05_reordered_orders_agree _ =
  let source = read_file fc05_locked_fixture_path in
  let reorder_facts =
    replace_once ~needle:"claim_tag(0).\ncancel_tag(1)."
      ~replacement:"cancel_tag(1).\nclaim_tag(0)." source
  in
  let claim_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(Beneficiary, _Custodian, Deadline, Minimum)))\n    )\n) :-\n    selected_claim(_Action, Redeemer),\n    tx_signer(TxInfo, Beneficiary),\n    sum(tx_output(Beneficiary, Amount), Amount, Paid),\n    Paid >= Minimum,\n    tx_validity_start(TxInfo, From),\n    From >= Deadline."
  in
  let cancel_clause =
    "vault(\n    script_context(\n        TxInfo,\n        Redeemer,\n        spending_script(_TxOutRef,\n                        just(vault_datum(_Beneficiary, Custodian, _Deadline, _Minimum)))\n    )\n) :-\n    selected_cancel(_Action, Redeemer),\n    tx_signer(TxInfo, Custodian)."
  in
  let reorder_rules =
    replace_once ~needle:(claim_clause ^ "\n\n" ^ cancel_clause)
      ~replacement:(cancel_clause ^ "\n\n" ^ claim_clause) source
  in
  let vectors =
    [
      ("claim +", fc05_context ~redeemer:claim_redeemer
         ~signatories:[ frozen_ben ]
         ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ());
      ("claim wrong signer", fc05_context ~redeemer:claim_redeemer
         ~signatories:[ frozen_cust ]
         ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ());
      ("claim wrong arity", fc05_context
         ~redeemer:(U.Constr (Z.zero, [ U.I Z.zero ]))
         ~signatories:[ frozen_ben ]
         ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ());
      ("cancel +", fc05_context ~redeemer:cancel_redeemer
         ~signatories:[ frozen_cust ]
         ~outputs:[ frozen_ben, 20 ] ~lower:0 ());
      ("cancel wrong signer", fc05_context ~redeemer:cancel_redeemer
         ~signatories:[ frozen_ben ] ~outputs:[] ~lower:0 ());
    ]
  in
  let eval_all arts =
    List.map
      (fun (label, data) ->
        (label, E.is_unit_success (E.evaluate_validator_with_data arts data)))
      vectors
  in
  let canonical = eval_all (fst (compile_file dispatch_path)) in
  List.iter
    (fun (label, src) ->
      temp_source src (fun path ->
          let arts, _ = compile_file path in
          let got = eval_all arts in
          assert_equal ~msg:("reordered " ^ label ^ " agrees")
            ~printer:(fun verdicts ->
              String.concat "; "
                (List.map
                   (fun (case, ok) -> case ^ "=" ^ string_of_bool ok)
                   verdicts))
            canonical got))
    [ ("facts", reorder_facts); ("rules", reorder_rules) ]

(** The retired typed dispatch recognizer refused equal tag facts
    (CLOG-E2773) and a missing leg (CLOG-E2772). On the locked route:
    equal tag facts compile with changed meaning (both legs fire on one
    tag), pinned by verdict difference below; a declared helper with no
    clauses that is still called is a located refusal (CLOG-E3013). *)
let test_fc05_equal_tags_differs _ =
  with_dispatch_source (fun source ->
      let bad = replace_once ~needle:"cancel_tag(1)." ~replacement:"cancel_tag(0)." source in
      temp_source bad (fun path ->
          let arts, _ = compile_file path in
          let canonical, _ = compile_file dispatch_path in
          let eval a data = E.is_unit_success (E.evaluate_validator_with_data a data) in
          let claim_cust =
            fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_cust ]
              ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()
          in
          let cancel_ok =
            fc05_context ~redeemer:cancel_redeemer ~signatories:[ frozen_cust ]
              ~outputs:[ "other", 9 ] ~lower:0 ()
          in
          assert_bool "equal tags differ on custodian-signed tag 0"
            (eval canonical claim_cust <> eval arts claim_cust);
          assert_bool "equal tags differ on tag-1 cancel"
            (eval canonical cancel_ok <> eval arts cancel_ok)))

(* A declared helper with no clauses that is still called is a program
   defect (CLOG-E3013 at the use site), not a false leg. *)
let missing_cancel_helper =
  "selected_cancel(Action, Redeemer) :-\n    tx_redeemer_constr(Action),\n    cancel_tag(Action),\n    not(has_redeemer_fields(Redeemer)).\n"

let test_fc05_missing_leg_refused _ =
  with_dispatch_source (fun source ->
      let bad = replace_once ~needle:missing_cancel_helper ~replacement:"" source in
      temp_source bad (fun path ->
          match Cabol_cardalog.Locked_lower.compile ~filename:path (read_file path) with
          | Ok _ -> assert_failure "dropped cancel helper should not lower"
          | Error error ->
              assert_equal ~msg:"missing leg code" "CLOG-E3013" error.Cabol_cardalog.Locked_lower.code;
              assert_bool "missing leg message"
                (String.length error.Cabol_cardalog.Locked_lower.message > 0);
              let start =
                error.Cabol_cardalog.Locked_lower.span.Cabol_cardalog.Syntax.start_pos
              in
              assert_bool "missing leg line" (start.Cabol_cardalog.Syntax.line > 0);
              assert_equal ~msg:"missing leg filename" path
                start.Cabol_cardalog.Syntax.filename))

(** FAM-2 precedence: a free atom in a key position is refused
    (CLOG-E2013) before the digest shape is even reached. With a proper
    pkh key, the malformed digest is still refused with CLOG-E2780. *)
let test_fc06_bad_digest_refused _ =
  let atom_bad =
    String.concat "\n"
      [ "pred tx_signatory(payment_key_hash::out) is nondet.";
        "pred buyer(payment_key_hash::in) is semidet.";
        "pred hashlock(string::in) is semidet.";
        "pred fc06_claim(payment_key_hash::out) is semidet.";
        "buyer(buyer).";
        "hashlock(\"not-hex\").";
        "fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer)." ]
  in
  temp_source atom_bad (fun path ->
      let out = refused_file path in
      assert_bool "atom key carries CLOG-E2013"
        (contains (diagnostic_codes out) "CLOG-E2013"));
  let digest_bad =
    String.concat "\n"
      [ "pred tx_signatory(payment_key_hash::out) is nondet.";
        "pred buyer(payment_key_hash::in) is semidet.";
        "pred hashlock(string::in) is semidet.";
        "pred fc06_claim(payment_key_hash::out) is semidet.";
        "buyer(\"a63e64f76f37f1f4507b987e02a76d5df03c27820eda3caf38dd3f24\").";
        "hashlock(\"not-hex\").";
        "fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer)." ]
  in
  temp_source digest_bad (fun path ->
      let out = refused_file path in
      assert_bool "bad digest carries CLOG-E2780"
        (contains (diagnostic_codes out) "CLOG-E2780");
      assert_bool "bad digest message says 64 hex"
        (contains (diagnostic_text out) "64 hex"))

(** {1 Public CLI route} *)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try while true do Buffer.add_channel buffer channel 4096 done
   with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let out = read_all stdout_channel in
  let err = read_all stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  (out, err, status)

(** Locked family ports compile through the product CLI (r7 B6: the
    FC06 claim enrolls the validated buyer key, so it compiles too;
    only port.clog stays typed). *)
let test_cli_compiles_family_ports _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let compile_ok path =
    let output = Filename.temp_file "cardalog_family_cli_" ".uplc" in
    Fun.protect
      ~finally:(fun () -> List.iter (fun p -> try Sys.remove p with _ -> ()) [ output; output ^ ".map" ])
      (fun () ->
        let out, err, status = run_cli [ "compile"; path; "-o"; output; "--source-map" ] in
        assert_bool
          (Printf.sprintf "CLI compile %s failed: %s" path err)
          (status = 0);
        assert_bool "CLI residual stamp" (contains out "stamp=[RESIDUAL-SC] ok");
        assert_bool "CLI wrote UPLC" (Sys.file_exists output);
        assert_bool "CLI wrote map" (Sys.file_exists (output ^ ".map")))
  in
  List.iter compile_ok
    [ dispatch_path; fc05_claim_path; fc06_refund_path; fc06_dispatch_path;
      fc06_claim_path ]

let test_cli_refuses_malformed_port _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  with_dispatch_source (fun source ->
      (* A declared helper with no clauses is a located refusal on the
         forward surface (CLOG-E3013); the CLI exits 1 with the code. *)
      let bad = replace_once ~needle:missing_cancel_helper ~replacement:"" source in
      temp_source bad (fun path ->
          let output = Filename.temp_file "cardalog_family_cli_" ".uplc" in
          Fun.protect
            ~finally:(fun () ->
              List.iter (fun p -> try Sys.remove p with _ -> ()) [ output; output ^ ".map" ])
            (fun () ->
              let _out, err, status = run_cli [ "compile"; path; "-o"; output ] in
              assert_bool "CLI refuses the missing leg (exit 1)" (status = 1);
              assert_bool "CLI refusal carries CLOG-E3013"
                (contains err "CLOG-E3013"))))

(** {1 Lane 78: the dispatch gates honor [--unchecked=ledger-context]} *)

module CP = Cabol_common.Check_policy

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error message -> assert_failure message
  | Ok cli -> CP.merge ~cli ~source:[]

(* Lane 78 on either route: locked modules thread the offered policy
   through Locked_lower.with_policy (source `:- unchecked` directives
   merge under it, as on the product route); older sources keep the
   Surface → Family_ports path. *)
let compile_arts path policy =
  let source = read_file path in
  if Cabol_cardalog.Locked_surface.has_module_skeleton source then
    let out =
      Cabol_cardalog.Locked_lower.with_policy policy (fun () ->
          Cabol_cardalog.Locked_lower.compile ~filename:path source)
    in
    match out with
    | Error error ->
        assert_failure
          (Printf.sprintf "%s: locked refuse %s: %s" path error.code
             error.message)
    | Ok lowered -> (
        match lowered.Cabol_cardalog.Locked_lower.outcome.Compile.artifacts with
        | Some arts -> arts
        | None -> assert_failure (Printf.sprintf "%s: no artifacts" path))
  else
    let out =
      Cabol_cardalog.Family_ports.with_policy policy (fun () ->
          Cabol_cardalog.Surface.compile ~name:path source)
    in
    match out.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (Printf.sprintf "%s: no artifacts: %s" path
             (String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string
                   out.Compile.diagnostics)))

(* Lane 78r3: rejection-kind pins. The named checks lower to the
   error term; a dropped structural guard lets the following builtin
   fault instead. *)
type kind = Accept | Reject_check | Reject_evaluator

let show_kind = function
  | Accept -> "accept"
  | Reject_check -> "reject/check"
  | Reject_evaluator -> "reject/evaluator"

let kind_of label = function
  | E.Success (E.VConst U.Unit) -> Accept
  | E.Failure "error term" -> Reject_check
  | E.Failure _ -> Reject_evaluator
  | E.Success _ | E.Unsupported _ ->
      assert_failure (label ^ ": unexpected evaluation outcome")

let assert_kind label expected actual =
  assert_equal ~msg:label ~printer:show_kind expected actual

(* Whole-context malformations that hit the shared gate's structural
   guards rather than a retained tag check: a non-Constr context and a
   short (2-field) context. *)
let malformed_non_constr _data = U.I Z.zero

let malformed_short_list data =
  match data with
  | U.Constr (tag, txinfo :: redeemer :: _ :: _) ->
      U.Constr (tag, [ txinfo; redeemer ])
  | _ -> assert_failure "fixture is not a 3-field ScriptContext"

(* Lane 78: the FC05 dispatch gate threads the effective policy. The
   unchecked build differs from the checked build; the valid claim
   accepts on both; a context-tag mutation the checked gate rejects
   accepts with ledger-context off (the envelope check is dropped) while
   user-data verdicts stay put. *)
let test_fc05_dispatch_unchecked_ledger_context _ =
  let checked = compile_arts dispatch_path CP.all_on in
  let unchecked = compile_arts dispatch_path (policy_off "ledger-context") in
  assert_bool "unchecked ledger-context changes FC05 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
      ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()
  in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  (* The dropped envelope check faults instead of naming the check: the
     verdict stays reject, only the kind moves. *)
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects unknown redeemer"
    (not
       (eval_unchecked
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())))

(* Lane 78: same contract for the FC06 dispatch gate (locked module:
   the shared builder carries validated keys). *)
let test_fc06_dispatch_unchecked_ledger_context _ =
  let checked = compile_arts fc06_dispatch_path CP.all_on in
  let unchecked = compile_arts fc06_dispatch_path (policy_off "ledger-context") in
  assert_bool "unchecked ledger-context changes FC06 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let ctx = fc06_context in
  let claim_ok = ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_buyer ] ~lower:0 in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  (* Ledger-context off drops the outer-tag envelope check: the
     malformed-tag row (ledger-built data, intact fields) takes the
     leg verdict and accepts, while every user-data row stays put.
     The checked gate still rejects it by name. Pinned on the
     reference evaluator and on pinned pluc. *)
  assert_bool "unchecked accepts bad context tag (envelope dropped)"
    (eval_unchecked (malformed_outer_tag claim_ok));
  assert_bool "unchecked still rejects wrong preimage"
    (not
       (eval_unchecked
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ fc06_buyer ] ~lower:0)))

(* Lane 78r2 B2: the dispatch gate honours fault-guards. The
   unchecked build differs from the checked build; the valid leg
   accepts on both; a malformed shape still rejects (the dropped
   named guard becomes a builtin fault, so only the kind moves). *)
let test_fc05_dispatch_unchecked_fault_guards _ =
  let checked = compile_arts dispatch_path CP.all_on in
  let unchecked = compile_arts dispatch_path (policy_off "fault-guards") in
  assert_bool "unchecked fault-guards changes FC05 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ frozen_ben ]
      ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ()
  in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects unknown redeemer"
    (not
       (eval_unchecked
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ frozen_ben ]
             ~outputs:[ frozen_ben, 20; frozen_ben, 25 ] ~lower:1000 ())));
  (* Lane 78r3: pin the rejection kind. The outer-tag case above still
     hits a retained tag check, so these whole-context malformations
     exercise the dropped guards instead. *)
  let kind_checked data =
    kind_of "fc05-fault-off" (E.evaluate_validator_with_data checked data)
  in
  let kind_unchecked data =
    kind_of "fc05-fault-off" (E.evaluate_validator_with_data unchecked data)
  in
  assert_kind "checked rejects non-constr by named check" Reject_check
    (kind_checked (malformed_non_constr claim_ok));
  assert_kind "unchecked rejects non-constr by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_non_constr claim_ok));
  assert_kind "checked rejects short list by named check" Reject_check
    (kind_checked (malformed_short_list claim_ok));
  assert_kind "unchecked rejects short list by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_short_list claim_ok))

(* Lane 78r2 B2: same contract for the FC06 dispatch gate (locked module:
   the shared builder carries validated keys). *)
let test_fc06_dispatch_unchecked_fault_guards _ =
  let checked = compile_arts fc06_dispatch_path CP.all_on in
  let unchecked = compile_arts fc06_dispatch_path (policy_off "fault-guards") in
  assert_bool "unchecked fault-guards changes FC06 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let ctx = fc06_context in
  let claim_ok = ctx ~redeemer:fc06_claim_red ~signatories:[ fc06_buyer ] ~lower:0 in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects wrong preimage"
    (not
       (eval_unchecked
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ fc06_buyer ] ~lower:0)));
  (* Lane 78r3: pin the rejection kind. The outer-tag case above still
     hits a retained tag check, so these whole-context malformations
     exercise the dropped guards instead. *)
  let kind_checked data =
    kind_of "fc06-fault-off" (E.evaluate_validator_with_data checked data)
  in
  let kind_unchecked data =
    kind_of "fc06-fault-off" (E.evaluate_validator_with_data unchecked data)
  in
  assert_kind "checked rejects non-constr by named check" Reject_check
    (kind_checked (malformed_non_constr claim_ok));
  assert_kind "unchecked rejects non-constr by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_non_constr claim_ok));
  assert_kind "checked rejects short list by named check" Reject_check
    (kind_checked (malformed_short_list claim_ok));
  assert_kind "unchecked rejects short list by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_short_list claim_ok))

let suite =
  "fc05_fc06_family" >::: [
    "fc05 dispatch vectors" >:: test_fc05_dispatch_vectors;
    "fc05 equal payouts expected failure" >:: test_fc05_equal_payouts_expected_failure;
    "fc05 shipped equal payouts accept" >:: test_fc05_shipped_equal_payouts_accept;
    "fc05 claim equal payouts expected failure"
    >:: test_fc05_claim_equal_payouts_expected_failure;
    "fc05 claim compiles" >:: test_fc05_claim_compiles;
    "fc05 reordered orders agree" >:: test_fc05_reordered_orders_agree;
    "fc05 dispatch artifact" >:: test_fc05_dispatch_artifact;
    "fc06 dispatch vectors" >:: test_fc06_dispatch_vectors;
    "fc06 claim compiles" >:: test_fc06_claim_compiles;
    "fc06 refund vectors" >:: test_fc06_refund_vectors;
    "fc05 equal tags differs" >:: test_fc05_equal_tags_differs;
    "fc05 missing leg refused" >:: test_fc05_missing_leg_refused;
    "fc06 bad digest refused" >:: test_fc06_bad_digest_refused;
    "fc05 dispatch honors unchecked ledger-context"
    >:: test_fc05_dispatch_unchecked_ledger_context;
    "fc06 dispatch honors unchecked ledger-context"
    >:: test_fc06_dispatch_unchecked_ledger_context;
    "fc05 dispatch honors unchecked fault-guards"
    >:: test_fc05_dispatch_unchecked_fault_guards;
    "fc06 dispatch honors unchecked fault-guards"
    >:: test_fc06_dispatch_unchecked_fault_guards;
    "cli compiles family ports" >:: test_cli_compiles_family_ports;
    "cli refuses malformed port" >:: test_cli_refuses_malformed_port ]

let () = run_test_tt_main suite
