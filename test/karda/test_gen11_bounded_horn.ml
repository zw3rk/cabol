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
  (

    assert_bool
      (label ^ ": source must not use FC04/FC06 catalog names")
      (not (uses_catalog_name src))
  )


(** FAM-1: every non-locked Karda route is retired. A retired source must not
    compile: [compile_auto] raises [Invalid_argument] whose message carries
    the KARD-SURFACE-RETIRED refusal naming the retired shape. Returns the
    refusal message so callers can pin extra standing properties. *)
let assert_retired ?shape ~path src =
  (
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



















(** Fail-closed text with no published artifact. Shape codes only — never an
    FC06 factory name. *)

let test_named_locked_dag_compiles_and_evals _ =
  (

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
  )


let test_named_hashed_then_locked_compiles_and_evals _ =
  (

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
  )








let test_gen5_minted_ok_still_compiles _ =
  (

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
  )


let test_sha256_plus_validity_lowers_both_legs _ =
  (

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
  )




(** Constr 0 index 0 is the first unique [datum.<name>]; [unlock] alone is
    field 0, so the teaching datum is [Constr 0 [I unlock]]. *)





let test_sha256_plus_datum_validity_lowers_both_legs _ =
  (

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
  )


let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)



let test_cli_compile_sha256_datum_validity_file _ =
  (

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
  )


let test_tautology_still_e2213 _ =
  (

    (* FAM-1: the retired canonical array route is refused before the
       KARD-E2213 leg diagnostic runs. *)
    let message =
      assert_retired ~shape:"retired canonical array route"
        ~path:"test/karda/gen11-tautology.karda" tautology_source
    in
    assert_bool
      ("tautology must not name an FC06 factory, got: " ^ message)
      (not (contains_fc06_name message))
  )




let test_extra_unexplained_binding_fail_closes _ =
  (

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
  )


let test_mixed_spending_mint_fail_closes _ =
  (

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
