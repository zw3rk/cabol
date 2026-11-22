(** GEN-11: named helper DAG around the enrolled sha256-only primitive.

    Karda has no Horn. The helper analog is the GEN-5 finite DAG of named
    bindings ([minted] then [ok: minted]) applied to GEN-6 [sha256'].
    Binding names stay free; no FC06 catalog ([hashlock], [htlc], [buyer],
    [fc06_*]) is required. Extra unexplained conjuncts in [require] stay
    fail-closed. Mixed [sha256' + validity] (literal or a datum field)
    lowers both enrolled legs rather than an FC06 residual. Tautology
    stays KARD-E2213.

    − named DAG around sha256-only compiles; matching preimage accepts,
      other bytes reject.
    + GEN-5 minted/ok still compiles (one-token mint accepts).
    − sha256' + validity lowers both enrolled legs (matching preimage and
      validity-from ≥ bound accept; wrong preimage or too-early validity
      reject; no FC06/HTLC residual).
    − sha256' + datum.unlock lowers both legs (Constr 0 field 0; matching
      preimage and validity_lower ≥ unlock accept).
    − tautology still KARD-E2213; extra unexplained binding in require
      fail-closes.
    − mixed spending signer + mint still fail-closes. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains text needle =
  let rec find i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || find (i + 1))
  in
  find 0

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error -> assert_failure (Syntax.string_of_parse_error error)

let catalog_needles =
  [
    "fc06";
    "htlc";
    "hashlock";
    "buyer";
    "seller";
    "fc06_";
    "fc04";
    "oneshot";
    "one-shot";
    "nft";
    "fc04_";
  ]

let uses_catalog_name src =
  let lower = String.lowercase_ascii src in
  List.exists (fun needle -> contains lower needle) catalog_needles

let assert_no_catalog ~label src =
  if !Surface.retirement_enabled then (

    assert_bool
      (label ^ ": source must not use FC04/FC06 catalog names")
      (not (uses_catalog_name src))
  ) else (

    assert_bool
      (label ^ ": source must not use FC04/FC06 catalog names")
      (not (uses_catalog_name src))
  )


(** FAM-1: every non-locked Karda route is retired. A retired source must not
    compile: [compile_auto] raises [Invalid_argument] whose message carries
    the KARD-SURFACE-RETIRED refusal naming the retired shape. Returns the
    refusal message so callers can pin extra standing properties. *)
let assert_retired ?shape ~path src =
  if !Surface.retirement_enabled then (
    match compile_auto ~path src with
    | Ok _ -> assert_failure (path ^ ": retired route must not compile")
    | Error message ->
        assert_bool (path ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              (path ^ ": retirement names the retired shape (" ^ phrase ^ "): "
             ^ message)
              (contains message phrase));
    message)
  else
    (* Retirement OFF: the older route runs as on main. Callers pin
       artifact properties, so return the compiled UPLC text here (and fail
       loudly when the older route refuses, since the transplanted OFF
       branches cover the legacy-refusal cases). *)
    (match compile_auto ~path src with
    | Error message ->
        assert_failure
          (path ^ ": older route must compile with retirement OFF, got: "
         ^ message)
    | Ok outcome -> (
        match outcome.Cabol_backend.Compile.artifacts with
        | None ->
            assert_failure
              (path
             ^ ": older route must emit an artifact with retirement OFF")
        | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text))

let fc06_name_needles = [ "fc06"; "htlc"; "hashlock"; "buyer"; "seller" ]

let contains_fc06_name text =
  let lower = String.lowercase_ascii text in
  List.exists (fun needle -> contains lower needle) fc06_name_needles

(** ASCII preimage and its SHA-256 digest from the GEN-6 / GEN-11 work order. *)
let secret = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let digest_of value = Cabol_common.Sha256.hex_string value

(** Preferred GEN-11 helper analog: named DAG around sha256-only. *)
let named_locked_source digest =
  "locked: sha256' redeemer`message = \"" ^ digest
  ^ "\"\n\
     ok: locked\n\
     require[\"lock\"] ok\n"

(** Three-level DAG: hash helper, equality, then [ok] (GEN-5 qty analog). *)
let named_hashed_locked_source digest =
  "hashed: sha256' redeemer`message\n\
   locked: hashed = \"" ^ digest
  ^ "\"\n\
     ok: locked\n\
     require[\"lock\"] ok\n"

let gen5_nested_mint =
  "minted: (+/ tx`mint`quantity) = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

let mixed_sha256_validity digest =
  "digest: sha256' redeemer`message = \"" ^ digest
  ^ "\"\n\
     unlocked: tx`validity`from >= 1000\n\
     ok: digest & unlocked\n\
     require[\"lock\"] ok\n"

(** sha256' plus a datum-projected validity field (not the literal 1000 mix). *)
let mixed_sha256_datum_validity digest =
  "locked: sha256' redeemer`message = \"" ^ digest
  ^ "\"\n\
     unlocked: tx`validity`from >= datum`unlock\n\
     ok: locked & unlocked\n\
     require[\"lock\"] ok\n"

(** Extra unexplained conjunct in the require DAG: well-typed, not enrolled. *)
let extra_unexplained_source digest =
  "locked: sha256' redeemer`message = \"" ^ digest
  ^ "\"\n\
     ghost: 1 >= 1\n\
     ok: locked & ghost\n\
     require[\"lock\"] ok\n"

let mixed_spending_mint =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   minted: (+/ tx`mint`quantity) = 1\n\
   ok: signer_ok & minted\n\
   require[\"mixed\"] ok\n"

let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let assert_sha256_only ~label src digest =
  match Family_policy.recognise (parse src) with
  | None ->
      assert_failure (label ^ ": family_policy must recognise sha256-only")
  | Some legs ->
      (match legs.Family_policy.sha256 with
       | Some (hex, _) ->
           assert_equal ~msg:(label ^ ": digest hex") digest hex
       | None -> assert_failure (label ^ ": sha256 leg required"));
      assert_equal ~msg:(label ^ ": no message equality") None
        legs.Family_policy.message;
      assert_equal ~msg:(label ^ ": no authorized set") []
        legs.Family_policy.authorized;
      assert_equal ~msg:(label ^ ": no authority") None
        legs.Family_policy.authority;
      assert_bool (label ^ ": not minting") (not legs.Family_policy.mints_one);
      assert_bool (label ^ ": not always-accept")
        (not legs.Family_policy.always)

let assert_mints_one ~label src =
  match Family_policy.recognise (parse src) with
  | None -> assert_failure (label ^ ": family_policy must recognise mint-one")
  | Some legs ->
      assert_bool (label ^ ": mints_one") legs.Family_policy.mints_one;
      assert_equal ~msg:(label ^ ": no authority") None
        legs.Family_policy.authority;
      assert_equal ~msg:(label ^ ": no sha256") None legs.Family_policy.sha256;
      assert_bool (label ^ ": not always-accept")
        (not legs.Family_policy.always)

let test_known_secret_digest _ =
  assert_equal ~printer:(fun s -> s) secret_digest (digest_of secret);
  assert_equal ~printer:string_of_int 64 (String.length secret_digest)

module U = Cabol_uplc.Uplc_ast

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

let with_redeemer_bytes ctx payload =
  match ctx with
  | U.Constr (tag, txinfo :: _redeemer :: script_info :: rest) ->
      U.Constr (tag, txinfo :: U.B payload :: script_info :: rest)
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let spending_preimage ?(signatories = []) ?(validity_lower = 0) message =
  with_redeemer_bytes
    (spending ~signatories ~validity_lower ())
    (Bytes.of_string message)

let policy = "deadbeef"

let minting ~entries =
  Fixture.to_script_context_data
    ~mint:(Fixture.data_mint_value entries)
    (Fixture.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let one_token = minting ~entries:[ (policy, [ ("tok", 1) ]) ]

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_sha256_residual ~label arts =
  (match arts.Backend_artifacts.residual_mode with
   | Some Backend_artifacts.Residual -> ()
   | Some mode ->
       assert_failure
         (label ^ ": residual_mode is "
         ^ Backend_artifacts.string_of_residual_mode mode)
   | None -> assert_failure (label ^ ": residual_mode is missing"));
  assert_bool
    (label ^ ": UPLC must hash the redeemer (sha2_256)")
    (contains arts.Backend_artifacts.uplc_text "sha2_256")

let compile_hashlock_and_eval ~label src digest =
  assert_no_catalog ~label src;
  assert_sha256_only ~label src digest;
  let arts = artifacts_of ~label (compile_auto ~path:label src) in
  assert_sha256_residual ~label arts;
  assert_accept ~label:(label ^ ": matching preimage") arts
    (spending_preimage secret);
  assert_reject ~label:(label ^ ": wrong message") arts
    (spending_preimage "password");
  assert_reject ~label:(label ^ ": empty preimage") arts (spending_preimage "");
  assert_reject ~label:(label ^ ": hex digest supplied as preimage") arts
    (spending_preimage digest);
  assert_reject ~label:(label ^ ": raw digest supplied as preimage") arts
    (with_redeemer_bytes (spending ())
       (Cabol_common.Sha256.sha256_bytes (Bytes.of_string secret)));
  assert_reject ~label:(label ^ ": spending integer redeemer") arts
    (spending ());
  assert_reject ~label:(label ^ ": minting purpose") arts one_token;
  arts

(** Fail-closed text with no published artifact. Shape codes only — never an
    FC06 factory name. *)

let test_named_locked_dag_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    let src = named_locked_source secret_digest in
    (* FAM-1: the named sha256 DAG is retired with the canonical array route.
       The parse-level family shape still recognises sha256-only. *)
    assert_no_catalog ~label:"gen11-named-locked" src;
    assert_sha256_only ~label:"gen11-named-locked" src secret_digest;
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-named-locked.karda" src
    in
    assert_bool
      ("named locked DAG must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    let src = named_locked_source secret_digest in
    let _arts =
      compile_hashlock_and_eval ~label:"test/karda/gen11-named-locked.karda" src
        secret_digest
    in
    ()
  )


let test_named_hashed_then_locked_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    let src = named_hashed_locked_source secret_digest in
    (* FAM-1: the three-level hash DAG is retired with the canonical array
       route. The parse-level family shape still recognises sha256-only. *)
    assert_no_catalog ~label:"gen11-named-hashed-locked" src;
    assert_sha256_only ~label:"gen11-named-hashed-locked" src secret_digest;
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-named-hashed-locked.karda" src
    in
    assert_bool
      ("named hashed+locked DAG must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    let src = named_hashed_locked_source secret_digest in
    let _arts =
      compile_hashlock_and_eval
        ~label:"test/karda/gen11-named-hashed-locked.karda" src secret_digest
    in
    ()
  )


let zero_mint = minting ~entries:[]

let two_tokens = minting ~entries:[ (policy, [ ("tok", 2) ]) ]

let assert_minting_residual ~label arts =
  (match arts.Backend_artifacts.residual_mode with
   | Some Backend_artifacts.Residual -> ()
   | Some mode ->
       assert_failure
         (label ^ ": residual_mode is "
         ^ Backend_artifacts.string_of_residual_mode mode)
   | None -> assert_failure (label ^ ": residual_mode is missing"));
  assert_bool
    (label ^ ": UPLC must walk the mint Value (unMapData)")
    (contains arts.Backend_artifacts.uplc_text "unMapData")

let test_gen5_minted_ok_still_compiles _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen11-gen5-mint" gen5_nested_mint;
    assert_mints_one ~label:"gen11-gen5-mint" gen5_nested_mint;
    (* FAM-1: GEN-5 minted/ok is retired with the canonical array route. The
       parse-level family shape still recognises mint-one. *)
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-gen5-minted-ok.karda" gen5_nested_mint
    in
    assert_bool
      ("GEN-5 minted/ok must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    assert_no_catalog ~label:"gen11-gen5-mint" gen5_nested_mint;
    assert_mints_one ~label:"gen11-gen5-mint" gen5_nested_mint;
    let arts =
      artifacts_of ~label:"gen11-gen5-minted-ok"
        (compile_auto ~path:"test/karda/gen11-gen5-minted-ok.karda"
           gen5_nested_mint)
    in
    assert_minting_residual ~label:"gen11-gen5-minted-ok" arts;
    assert_accept ~label:"one-token mint" arts one_token;
    assert_reject ~label:"zero mint" arts zero_mint;
    assert_reject ~label:"quantity 2" arts two_tokens;
    assert_reject ~label:"spending purpose" arts
      (spending ~signatories:[ "ben" ] ())
  )


let test_sha256_plus_validity_lowers_both_legs _ =
  if !Surface.retirement_enabled then (

    let src = mixed_sha256_validity secret_digest in
    assert_no_catalog ~label:"sha256+validity" src;
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure
           "sha256' + validity must be recognised so lowering owns both legs"
     | Some legs ->
         assert_bool "mixed shape keeps the sha256 leg"
           (legs.Family_policy.sha256 <> None);
         assert_equal ~msg:"mixed shape keeps the validity leg" (Some 1000)
           legs.Family_policy.deadline;
         assert_equal ~msg:"mixed shape has no paid leg" None
           legs.Family_policy.paid);
    (* FAM-1: sha256'+validity is retired with the canonical array route before
       either enrolled leg lowers. *)
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-sha256-validity.karda" src
    in
    assert_bool
      ("mixed sha256+validity must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    let src = mixed_sha256_validity secret_digest in
    assert_no_catalog ~label:"sha256+validity" src;
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure
           "sha256' + validity must be recognised so lowering owns both legs"
     | Some legs ->
         assert_bool "mixed shape keeps the sha256 leg"
           (legs.Family_policy.sha256 <> None);
         assert_equal ~msg:"mixed shape keeps the validity leg" (Some 1000)
           legs.Family_policy.deadline;
         assert_equal ~msg:"mixed shape has no paid leg" None
           legs.Family_policy.paid);
    let arts =
      artifacts_of ~label:"sha256+validity"
        (compile_auto ~path:"test/karda/gen11-sha256-validity.karda" src)
    in
    assert_bool "mixed sha256+validity UPLC is nonempty"
      (String.length arts.uplc_text > 0);
    assert_bool
      ("mixed sha256+validity must not name an FC06 factory, got: "
     ^ arts.uplc_text)
      (not (contains_fc06_name arts.uplc_text));
    assert_accept ~label:"matching preimage and validity-from >= 1000" arts
      (spending_preimage ~validity_lower:1000 secret);
    assert_reject ~label:"wrong preimage at validity-from 1000" arts
      (spending_preimage ~validity_lower:1000 "password");
    assert_reject ~label:"matching preimage but validity-from below bound" arts
      (spending_preimage ~validity_lower:0 secret)
  )


let map_spending_datum f = function
  | U.Constr
      ( outer_tag,
        [ txinfo; redeemer;
          U.Constr
            ( script_tag,
              [ out_ref; U.Constr (maybe_tag, [ datum ]) ] ) ] ) ->
      U.Constr
        ( outer_tag,
          [ txinfo; redeemer;
            U.Constr
              ( script_tag,
                [ out_ref; U.Constr (maybe_tag, [ f datum ]) ] ) ] )
  | _ ->
      assert_failure "expected Spending ScriptContext with Just datum"

(** Constr 0 index 0 is the first unique [datum.<name>]; [unlock] alone is
    field 0, so the teaching datum is [Constr 0 [I unlock]]. *)

let with_unlock_datum ~unlock ctx =
  map_spending_datum
    (fun _ -> U.Constr (Z.zero, [ U.I (Z.of_int unlock) ]))
    ctx

let spending_preimage_unlock ?(validity_lower = 0) ~unlock message =
  with_unlock_datum ~unlock (spending_preimage ~validity_lower message)

let test_sha256_plus_datum_validity_lowers_both_legs _ =
  if !Surface.retirement_enabled then (

    let src = mixed_sha256_datum_validity secret_digest in
    assert_no_catalog ~label:"sha256+datum-validity" src;
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure
           "sha256' + datum validity field must be recognised so lowering owns \
            both legs"
     | Some legs ->
         (match legs.Family_policy.sha256 with
          | Some (hex, _) ->
              assert_equal ~msg:"keeps the sha256 digest" secret_digest hex
          | None -> assert_failure "mixed shape must keep the sha256 leg");
         assert_equal ~msg:"keeps the datum validity field"
           (Some "unlock") legs.Family_policy.validity_datum_field;
         assert_equal ~msg:"no literal deadline beside the datum field" None
           legs.Family_policy.deadline;
         assert_equal ~msg:"Constr 0 order is first unique datum name"
           [ "unlock" ] legs.Family_policy.datum_fields;
         assert_equal ~msg:"no paid leg" None legs.Family_policy.paid;
         assert_equal ~msg:"no authorized set" [] legs.Family_policy.authorized);
    (* FAM-1: sha256'+datum-validity is retired with the canonical array route
       before either enrolled leg lowers. *)
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-sha256-datum-validity.karda" src
    in
    assert_bool
      ("mixed sha256+datum-validity must not name an FC06 factory, got: "
     ^ message)
      (not (contains_fc06_name message))
  ) else (

    let src = mixed_sha256_datum_validity secret_digest in
    assert_no_catalog ~label:"sha256+datum-validity" src;
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure
           "sha256' + datum validity field must be recognised so lowering owns \
            both legs"
     | Some legs ->
         (match legs.Family_policy.sha256 with
          | Some (hex, _) ->
              assert_equal ~msg:"keeps the sha256 digest" secret_digest hex
          | None -> assert_failure "mixed shape must keep the sha256 leg");
         assert_equal ~msg:"keeps the datum validity field"
           (Some "unlock") legs.Family_policy.validity_datum_field;
         assert_equal ~msg:"no literal deadline beside the datum field" None
           legs.Family_policy.deadline;
         assert_equal ~msg:"Constr 0 order is first unique datum name"
           [ "unlock" ] legs.Family_policy.datum_fields;
         assert_equal ~msg:"no paid leg" None legs.Family_policy.paid;
         assert_equal ~msg:"no authorized set" [] legs.Family_policy.authorized);
    let arts =
      artifacts_of ~label:"sha256+datum-validity"
        (compile_auto ~path:"test/karda/gen11-sha256-datum-validity.karda" src)
    in
    assert_bool "mixed sha256+datum-validity UPLC is nonempty"
      (String.length arts.uplc_text > 0);
    assert_bool
      ("mixed sha256+datum-validity must not name an FC06 factory, got: "
     ^ arts.uplc_text)
      (not (contains_fc06_name arts.uplc_text));
    assert_bool "UPLC must hash the redeemer (sha2_256)"
      (contains arts.uplc_text "sha2_256");
    assert_accept
      ~label:"matching preimage and validity_lower >= datum.unlock" arts
      (spending_preimage_unlock ~validity_lower:2000 ~unlock:1000 secret);
    assert_reject ~label:"wrong preimage even when time is late" arts
      (spending_preimage_unlock ~validity_lower:2000 ~unlock:1000 "password");
    assert_reject ~label:"matching preimage but validity_lower < datum.unlock"
      arts
      (spending_preimage_unlock ~validity_lower:999 ~unlock:1000 secret);
    assert_reject
      ~label:"matching preimage but datum.unlock is still in the future" arts
      (spending_preimage_unlock ~validity_lower:2000 ~unlock:5000 secret);
    assert_reject
      ~label:"default vesting datum (bytes at Constr 0 field 0) is not unlock"
      arts (spending_preimage ~validity_lower:2000 secret)
  )


let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let with_terminal_newline text =
  if String.length text > 0 && text.[String.length text - 1] = '\n' then text
  else text ^ "\n"

let test_cli_compile_sha256_datum_validity_file _ =
  if !Surface.retirement_enabled then (

    let src = mixed_sha256_datum_validity secret_digest in
    assert_no_catalog ~label:"cli-sha256-datum-validity" src;
    let source = Filename.temp_file "karda-gen11-source-" ".karda" in
    let output = Filename.temp_file "karda-gen11-" ".uplc" in
    let stdout_path = Filename.temp_file "karda-gen11-" ".stdout" in
    let stderr_path = Filename.temp_file "karda-gen11-" ".stderr" in
    Fun.protect
      ~finally:(fun () ->
        List.iter
          (fun path -> try Sys.remove path with Sys_error _ -> ())
          [ source; output; stdout_path; stderr_path ])
      (fun () ->
        write_file source src;
        (try Sys.remove output with Sys_error _ -> ());
        let status =
          Sys.command
            (String.concat " "
               (List.map Filename.quote
                  [ Gen11_cli_path.path; "compile"; source; "-o"; output ])
            ^ " >" ^ Filename.quote stdout_path ^ " 2>"
            ^ Filename.quote stderr_path)
        in
        let stderr = read_file stderr_path in
        let combined = read_file stdout_path ^ stderr in
        (* FAM-1: the sha256'+datum-validity source is retired; the CLI
           refuses it with KARD-SURFACE-RETIRED and writes no UPLC. *)
        assert_bool
          ("karda compile FILE must refuse the retired route, stderr: " ^ stderr)
          (status <> 0);
        assert_bool
          ("CLI must report KARD-SURFACE-RETIRED, got: " ^ combined)
          (contains combined "KARD-SURFACE-RETIRED");
        assert_bool
          ("CLI must name the retired canonical array route, got: " ^ combined)
          (contains combined "retired canonical array route");
        assert_bool ("CLI must not name an FC06 factory, got: " ^ combined)
          (not (contains_fc06_name combined));
        assert_bool "karda compile FILE wrote no UPLC on refusal"
          (not (Sys.file_exists output)))
  ) else (

    let src = mixed_sha256_datum_validity secret_digest in
    assert_no_catalog ~label:"cli-sha256-datum-validity" src;
    let source = Filename.temp_file "karda-gen11-source-" ".karda" in
    let output = Filename.temp_file "karda-gen11-" ".uplc" in
    let stdout_path = Filename.temp_file "karda-gen11-" ".stdout" in
    let stderr_path = Filename.temp_file "karda-gen11-" ".stderr" in
    Fun.protect
      ~finally:(fun () ->
        List.iter
          (fun path -> try Sys.remove path with Sys_error _ -> ())
          [ source; output; stdout_path; stderr_path ])
      (fun () ->
        write_file source src;
        (try Sys.remove output with Sys_error _ -> ());
        let status =
          Sys.command
            (String.concat " "
               (List.map Filename.quote
                  [ Gen11_cli_path.path; "compile"; source; "-o"; output ])
            ^ " >" ^ Filename.quote stdout_path ^ " 2>"
            ^ Filename.quote stderr_path)
        in
        let stderr = read_file stderr_path in
        let combined = read_file stdout_path ^ stderr in
        assert_equal
          ~msg:("karda compile FILE must exit 0, stderr: " ^ stderr)
          0 status;
        assert_bool ("must not raise KARD-E2216, got: " ^ combined)
          (not (contains combined "KARD-E2216"));
        assert_bool ("CLI must not name an FC06 factory, got: " ^ combined)
          (not (contains_fc06_name combined));
        assert_bool "karda compile FILE wrote UPLC" (Sys.file_exists output);
        let cli_uplc = read_file output in
        assert_bool "CLI UPLC is nonempty" (String.length cli_uplc > 0);
        assert_bool
          ("CLI UPLC must not name an FC06 factory, got: " ^ cli_uplc)
          (not (contains_fc06_name cli_uplc));
        let arts =
          artifacts_of ~label:"cli-sha256-datum-validity"
            (compile_auto ~path:source src)
        in
        assert_equal ~msg:"CLI UPLC matches Surface.compile_auto"
          (with_terminal_newline arts.uplc_text)
          (with_terminal_newline cli_uplc))
  )


let test_tautology_still_e2213 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: the retired canonical array route is refused before the
       KARD-E2213 leg diagnostic runs. *)
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-tautology.karda" tautology_source
    in
    assert_bool
      ("tautology must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    match compile_auto ~path:"test/karda/gen11-tautology.karda" tautology_source
    with
    | Ok _ -> assert_failure "well-typed x >= 1 must fail closed"
    | Error message ->
        assert_bool ("library expected KARD-E2213, got: " ^ message)
          (contains message "KARD-E2213");
        assert_bool "library keeps the canonical unsupported message"
          (contains message
             "canonical lowering through Surface.compile_auto is not yet supported");
        assert_bool
          ("tautology must not name an FC06 factory, got: " ^ message)
          (not (contains_fc06_name message))
  )


let fail_closed_text ~label src =
  assert_no_catalog ~label src;
  match compile_auto ~path:label src with
  | Error message ->
      assert_bool (label ^ ": empty refusal") (message <> "");
      assert_bool
        (label ^ ": must not name an FC06 factory, got: " ^ message)
        (not (contains_fc06_name message));
      message
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some _ ->
          assert_failure
            (label ^ ": must fail-close with no artifact (not an FC06 residual)")
      | None ->
          assert_bool (label ^ ": refused with a diagnostic")
            (Diagnostic.has_error outcome.diagnostics);
          let text =
            String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)
          in
          assert_bool
            (label ^ ": must not name an FC06 factory, got: " ^ text)
            (not (contains_fc06_name text));
          text)

let test_extra_unexplained_binding_fail_closes _ =
  if !Surface.retirement_enabled then (

    let src = extra_unexplained_source secret_digest in
    (* FAM-1: the extra conjunct refuses the sha256 family shape, and the
       retired canonical array route fires before any fallback typing. *)
    assert_no_catalog ~label:"gen11-extra-unexplained" src;
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-extra-unexplained.karda" src
    in
    assert_bool
      ("extra unexplained require conjunct must not name an FC06 factory, \
        got: " ^ message)
      (not (contains_fc06_name message))
  ) else (

    let src = extra_unexplained_source secret_digest in
    let text =
      fail_closed_text ~label:"test/karda/gen11-extra-unexplained.karda" src
    in
    (* After the extra conjunct refuses the sha256 family shape, fallback
       typing may surface KARD-E2001 (unknown [redeemer.message]) instead
       of generic E2213. Either is a shape code; neither is an FC06 name. *)
    assert_bool
      ("extra unexplained require conjunct must fail closed with a shape \
        code, got: " ^ text)
      (contains text "KARD-E")
  )


let test_mixed_spending_mint_fail_closes _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen11-mixed" mixed_spending_mint;
    assert_equal ~msg:"mixed signer+mint is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_mint));
    match
      compile_auto ~path:"test/karda/gen11-mixed-spending-mint.karda"
        mixed_spending_mint
    with
    | Error message ->
        assert_bool
          ("mixed spending+mint must fail closed, got: " ^ message)
          (message <> "");
        assert_bool
          ("mixed spending+mint must not name an FC06 factory, got: " ^ message)
          (not (contains_fc06_name message))
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "mixed spending+mint refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            assert_reject ~label:"mixed must not ignore mint" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+mint must fail-close rather than compile a \
               spending residual that ignores mint")
  ) else (

    assert_no_catalog ~label:"gen11-mixed" mixed_spending_mint;
    assert_equal ~msg:"mixed signer+mint is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_mint));
    match
      compile_auto ~path:"test/karda/gen11-mixed-spending-mint.karda"
        mixed_spending_mint
    with
    | Error message ->
        assert_bool
          ("mixed spending+mint must fail closed, got: " ^ message)
          (message <> "");
        assert_bool
          ("mixed spending+mint must not name an FC06 factory, got: " ^ message)
          (not (contains_fc06_name message))
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "mixed spending+mint refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            assert_reject ~label:"mixed must not ignore mint" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+mint must fail-close rather than compile a \
               spending residual that ignores mint")
  )


let suite =
  "karda_gen11_bounded_horn"
  >::: [
         "known sha256 of ASCII secret" >:: test_known_secret_digest;
         "named locked then ok compiles and evals"
         >:: test_named_locked_dag_compiles_and_evals;
         "named hashed then locked then ok compiles and evals"
         >:: test_named_hashed_then_locked_compiles_and_evals;
         "GEN-5 minted/ok still compiles" >:: test_gen5_minted_ok_still_compiles;
         "sha256' + validity lowers both enrolled legs"
         >:: test_sha256_plus_validity_lowers_both_legs;
         "sha256' + datum validity field lowers both enrolled legs"
         >:: test_sha256_plus_datum_validity_lowers_both_legs;
         "karda compile FILE of sha256' + datum validity"
         >:: test_cli_compile_sha256_datum_validity_file;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "extra unexplained binding in require fail-closes"
         >:: test_extra_unexplained_binding_fail_closes;
         "mixed spending+mint fail-closes"
         >:: test_mixed_spending_mint_fail_closes;
       ]

let () = run_test_tt_main suite
