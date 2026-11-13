(* R3 mint wave (residual-closure 2026-10-05, lane MP) — pascard era-clause
   mint-view dotted requires.

   Value-level, per COMMON-LAWS: every new form is compiled through the
   shipped public route ([Pascard.compile_source] → the Menhir era-clause
   owner) and evaluated on concrete Plutus V3 ScriptContext fixtures, not
   merely parsed. The mint views read the running script's own policy id
   from ScriptInfo (identity from context, FAM-2) and TxInfo's mint Value,
   so the positive fixtures carry the own-policy singleton mint and the
   negatives walk the fail-closed matrix (quantity 2, extra token, absent
   own policy, unspent/wrong-indexed authority reference, non-Minting
   ScriptInfo). Also pins the located diagnostics of every new refusal
   (PASC-E2330 purpose/surface gate, PASC-E2308 unknown dotted path,
   PASC-P5-E010 TxId decode) and the unchanged lattice behavior around
   them: SignedBy under a minting purpose stays lattice-sanctioned, and
   the undeclared-purpose legacy minting posture still compiles. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Diag = Cabol_backend.Diagnostic
module Fix = Cabol_kernel.Sc_fixture

let authority_txid_hex = String.make 64 '1'
let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
let alternate_policy_hex = String.make 56 'a'

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> bytes
  | None -> failwith ("test hex is not hex: " ^ hex)

(* The teaching fixtures key policies and ScriptInfo symbols by the same
   string (fc05-dispatch convention): the hex spelling stands in for the
   policy payload, so fixture and mint Value always agree. *)
let current_policy = current_policy_hex
let alternate_policy = alternate_policy_hex

(* The dotted AuthoritySpent leg stores the DECODED 32-byte payload; the
   fixture's TxOutRef TxId is the ASCII bytes of the given string, so the
   positive authority fixtures carry the decoded payload as that string. *)
let authority_txid_decoded = Bytes.to_string (decode_hex authority_txid_hex)

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

(** Compile [src]; fail the test with the diagnostics if it does not admit. *)
let compile_ok ~msg src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics)
    ->
        assert_bool
          (Printf.sprintf "%s: expected a UPLC residual" msg)
          (String.length arts.Arts.uplc_text > 0);
        arts
  | _ ->
      let diags =
        String.concat "; "
          (List.map Diag.to_string outcome.Cabol_backend.Compile.diagnostics)
      in
      assert_failure (Printf.sprintf "%s: compile failed: [%s]" msg diags)

(** Expect compile refusal; return the diagnostics for further asserts. *)
let compile_refused ~msg src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(msg ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (msg ^ ": expected at least one error")
    (Diag.has_error outcome.Cabol_backend.Compile.diagnostics);
  outcome.Cabol_backend.Compile.diagnostics

(** The located-refusal pin: exactly one error with [code] whose primary
    span starts at [line]. *)
let assert_located_refusal ~msg ~code ~line src =
  let diags = compile_refused ~msg src in
  let matching =
    List.filter
      (fun (d : Diag.t) ->
        d.Diag.severity = Diag.Error
        && String.equal d.Diag.code code)
      diags
  in
  match matching with
  | [] ->
      assert_failure
        (msg ^ ": missing " ^ code ^ " among "
        ^ String.concat "; " (List.map Diag.to_string diags))
  | d :: _ -> (
      match d.Diag.primary with
      | None -> assert_failure (msg ^ ": diagnostic missing primary span")
      | Some loc ->
          assert_equal ~msg:(msg ^ ": primary line") line
            loc.Diag.line_start)

(* ------------------------------------------------------------------ *)
(* Fixture shaping (fc05-dispatch rails)                               *)
(* ------------------------------------------------------------------ *)

let minting_ctx ?policy ~entries ~input_refs () =
  Fix.to_script_context_data
    ~mint:(Fix.data_mint_value entries)
    ~input_refs
    (Fix.Minting
       { currency_symbol = Option.value policy ~default:current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0 })

let spending_ctx signatories =
  Fix.to_script_context_data ~signatories ~validity_lower:0
    (Fix.c01_accept_fixture ())

(** The PAS-17 shell-4 era-clause minting program: bare params, declared
    minting purpose, dotted mint-view legs. [legs] are the require lines. *)
let shell4 ~purpose_line ~legs =
  String.concat "\n"
    ([ "program FamilyMintView;";
       "plutus v3";
       (match purpose_line with Some p -> p | None -> "purpose minting");
       "params Context";
       "begin" ]
    @ List.map (fun leg -> "  " ^ leg) legs
    @ [ "  accept"; "end."; "" ])

let mints_one_leg = "require Context.Tx.MintsExactlyOne();"
let authority_leg =
  Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
    authority_txid_hex

(* ------------------------------------------------------------------ *)
(* Value-level: MintsExactlyOne on the era-clause route                *)
(* ------------------------------------------------------------------ *)

let test_mints_one_dotted_value_level _ =
  let arts =
    compile_ok ~msg:"era mints-one compiles"
      (shell4 ~purpose_line:None ~legs:[ mints_one_leg ])
  in
  (* Own policy, exactly one token of quantity one: accept. *)
  assert_unit ~msg:"own-policy singleton mint accepts"
    (eval arts
       (minting_ctx ~entries:[ (current_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] ()));
  (* Quantity 2 under the own policy: reject. *)
  assert_failure_outcome ~msg:"own-policy quantity 2 rejects"
    (eval arts
       (minting_ctx ~entries:[ (current_policy, [ ("nft", 2) ]) ]
          ~input_refs:[] ()));
  (* Two token names under the own policy: reject. *)
  assert_failure_outcome ~msg:"own-policy two tokens rejects"
    (eval arts
       (minting_ctx
          ~entries:[ (current_policy, [ ("nft", 1); ("other", 1) ]) ]
          ~input_refs:[] ()));
  (* The own policy mints nothing: reject. *)
  assert_failure_outcome ~msg:"absent own policy rejects"
    (eval arts
       (minting_ctx ~entries:[ (alternate_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] ()));
  (* A foreign policy minting alongside the own singleton does not
     constraint the own policy: accept (the walk classifies entries by
     own-policy key; foreign entries are skipped). *)
  assert_unit ~msg:"foreign policy alongside own singleton accepts"
    (eval arts
       (minting_ctx
          ~entries:
            [ (alternate_policy, [ ("junk", 5) ]);
              (current_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] ()));
  (* FAM-2: the policy id comes from ScriptInfo, not the artifact. A
     different ScriptInfo policy with the matching mint accepts, and the
     artifact embeds no policy digest at all. *)
  assert_unit ~msg:"alternate ScriptInfo policy accepts"
    (eval arts
       (minting_ctx
          ~policy:alternate_policy
          ~entries:[ (alternate_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] ()));
  assert_bool "artifact hardcodes no current-policy digest"
    (not (includes arts.Arts.uplc_text current_policy_hex));
  assert_bool "artifact hardcodes no alternate-policy digest"
    (not (includes arts.Arts.uplc_text alternate_policy_hex));
  (* Wrong purpose at runtime: a Spending ScriptInfo fails the minting
     S-02 guard (the guard is the Minting shape, whatever the source
     declared). *)
  assert_failure_outcome ~msg:"spending context rejects the minting guard"
    (eval arts (spending_ctx [ "ben" ]))

(* ------------------------------------------------------------------ *)
(* Value-level: AuthoritySpent dotted twin (the full FC04 idiom)       *)
(* ------------------------------------------------------------------ *)

let test_authority_txid_dotted_value_level _ =
  let arts =
    compile_ok ~msg:"era authority+mints idiom compiles"
      (shell4 ~purpose_line:None ~legs:[ authority_leg; mints_one_leg ])
  in
  let good = [ (current_policy, [ ("nft", 1) ]) ] in
  assert_bool "artifact embeds the decoded authority TxId payload"
    (includes arts.Arts.uplc_text authority_txid_hex);
  assert_unit ~msg:"authority spent at index 0 + singleton mint accepts"
    (eval arts
       (minting_ctx ~entries:good ~input_refs:[ (authority_txid_decoded, 0) ]
          ()));
  assert_failure_outcome ~msg:"wrong authority index rejects"
    (eval arts
       (minting_ctx ~entries:good ~input_refs:[ (authority_txid_decoded, 1) ]
          ()));
  assert_failure_outcome ~msg:"missing authority input rejects"
    (eval arts (minting_ctx ~entries:good ~input_refs:[] ()));
  assert_failure_outcome ~msg:"wrong purpose (spending) rejects"
    (eval arts (spending_ctx [ "ben" ]))

(* ------------------------------------------------------------------ *)
(* Located refusals                                                    *)
(* ------------------------------------------------------------------ *)

let test_wrong_purpose_located _ =
  assert_located_refusal ~msg:"mints-one under spending" ~code:"PASC-E2330"
    ~line:6
    (shell4 ~purpose_line:(Some "purpose spending") ~legs:[ mints_one_leg ])

let test_missing_purpose_located _ =
  let src =
    String.concat "\n"
      [ "program NoPurpose;";
        "plutus v3";
        "params Context";
        "begin";
        "  require Context.Tx.MintsExactlyOne();";
        "  accept";
        "end.";
        "" ]
  in
  assert_located_refusal ~msg:"mints-one with no purpose line"
    ~code:"PASC-E2330" ~line:5 src

let test_unknown_no_operand_path_located _ =
  assert_located_refusal ~msg:"unknown no-operand dotted path"
    ~code:"PASC-E2308" ~line:6
    (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.Whatever();" ])

let test_unknown_quoted_txid_path_located _ =
  assert_located_refusal ~msg:"unknown quoted-TxId dotted path"
    ~code:"PASC-E2308" ~line:6
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.Whatever(\"%s\", 0);"
             authority_txid_hex ])

let test_txid_decode_law_located _ =
  (* Short source TxId: the exact CU-201 class — refused located at the
     literal, never padded or fabricated. *)
  assert_located_refusal ~msg:"short txid" ~code:"PASC-P5-E010" ~line:6
    (shell4 ~purpose_line:None
       ~legs:[ "require Context.Tx.AuthoritySpent(\"abc123\", 0);" ]);
  (* 64 chars but not hex. *)
  assert_located_refusal ~msg:"nonhex txid" ~code:"PASC-P5-E010" ~line:6
    (shell4 ~purpose_line:None
       ~legs:
         [ Printf.sprintf "require Context.Tx.AuthoritySpent(\"%s\", 0);"
             (String.make 63 '1' ^ "g") ])

let test_record_surface_mint_view_refuses_located _ =
  (* The record surface's lattice has no mint views: located refusal
     naming the shell, not an unlocated plan error. *)
  let src =
    String.concat "\n"
      [ "program RecordMint;";
        "plutus v3";
        "purpose minting";
        "params Context: ScriptContext";
        "redeemer _";
        "begin";
        "  require Context.Tx.MintsExactlyOne();";
        "  accept";
        "end.";
        "" ]
  in
  assert_located_refusal ~msg:"mint view on the record surface"
    ~code:"PASC-E2330" ~line:7 src

(* ------------------------------------------------------------------ *)
(* Lattice stability around the new forms                              *)
(* ------------------------------------------------------------------ *)

(** SignedBy under a minting purpose is NOT gated by the mint-view law:
    the require stays lattice-sanctioned, and the plan-level Spending gate
    refuses exactly as before (unchanged message, no parse-class error). *)
let test_signedby_under_minting_stays_sanctioned _ =
  let diags =
    compile_refused ~msg:"minting + SignedBy"
      (shell4 ~purpose_line:None ~legs:[ "require Context.Tx.SignedBy(ben);" ])
  in
  let parse_classed =
    List.filter
      (fun (d : Diag.t) ->
        String.equal d.Diag.code "PASC-E2330"
        || String.equal d.Diag.code "PASC-E2308"
        || String.equal d.Diag.code "PASC-E2001")
      diags
  in
  assert_equal ~msg:"no mint-view/parse refusal for SignedBy" [] parse_classed;
  assert_bool
    "the unchanged plan-level Spending gate is the refusal"
    (List.exists
       (fun (d : Diag.t) ->
         String.equal d.Diag.code "PC-LOWER"
         && String.length d.Diag.message >= 8
         && String.sub d.Diag.message 0 8 = "PasCard "
         && includes d.Diag.message
              "require effective purpose Some Spending")
       diags)

(** The undeclared-purpose legacy minting posture is unchanged: a minting
    plan under no declared purpose still compiles (test_adv0821_s2 pins
    the same posture on the line-oriented route). *)
let test_undeclared_legacy_mint_posture_unchanged _ =
  let src =
    String.concat "\n"
      [ "program LegacyMint;";
        "plutus v3";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  let arts = compile_ok ~msg:"undeclared legacy mints-one still compiles" src in
  assert_unit ~msg:"undeclared legacy mints-one runtime accepts"
    (eval arts
       (minting_ctx ~entries:[ (current_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] (())))

(** Evidenced defect-fix flip (recorded in MP-REPORT): a DECLARED
    [purpose minting] program with the legacy minting legs used to be
    refused by the generic Spending-only plan gate ("canonical residual
    Cardano predicates require effective purpose Some Spending") while the
    same legs without a purpose line compiled — the wrong way round. The
    Minting-plan purpose law now compiles the declared spelling. *)
let test_declared_minting_legacy_spelling_compiles _ =
  let src =
    String.concat "\n"
      [ "program DeclaredMint;";
        "plutus v3";
        "purpose minting";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  let arts = compile_ok ~msg:"declared minting legacy mints-one compiles" src in
  assert_unit ~msg:"declared minting legacy mints-one runtime accepts"
    (eval arts
       (minting_ctx ~entries:[ (current_policy, [ ("nft", 1) ]) ]
          ~input_refs:[] (())));
  assert_failure_outcome ~msg:"quantity 2 still rejects under declared minting"
    (eval arts
       (minting_ctx ~entries:[ (current_policy, [ ("nft", 2) ]) ]
          ~input_refs:[] (())))

(** Second evidenced flip (disclosed per the round-1 review,
    lode/critical-review/residual-closure-r3/mp/REVIEW.md finding 1): a
    declared foreign purpose with the legacy minting legs did NOT keep
    any refusal — at base b23ed9314 this source COMPILED (exit 0) to an
    artifact byte-identical to the undeclared spelling's: a
    wrong-purpose acceptance hole (a Spending-declared source shipped a
    Minting-guarded validator). This lane CLOSES the hole: the same
    source now refuses, naming the minting law instead of compiling. *)
let test_declared_spending_legacy_mints_refused _ =
  let src =
    String.concat "\n"
      [ "program SpendingMint;";
        "plutus v3";
        "purpose spending";
        "params Context";
        "begin";
        "  require-mints-one";
        "  accept";
        "end.";
        "" ]
  in
  let diags = compile_refused ~msg:"declared spending + mints-one" src in
  assert_bool
    "the minting purpose law is the refusal"
    (List.exists
       (fun (d : Diag.t) ->
         String.equal d.Diag.code "PC-LOWER"
         && includes d.Diag.message "minting legs state a minting policy")
       diags)

let suite =
  "r3-mint-views" >:::
  [ "era mints-one value-level" >:: test_mints_one_dotted_value_level;
    "era authority+mints idiom value-level"
    >:: test_authority_txid_dotted_value_level;
    "wrong purpose located" >:: test_wrong_purpose_located;
    "missing purpose located" >:: test_missing_purpose_located;
    "unknown no-operand path located" >:: test_unknown_no_operand_path_located;
    "unknown quoted-TxId path located"
    >:: test_unknown_quoted_txid_path_located;
    "txid decode law located" >:: test_txid_decode_law_located;
    "record-surface mint view refuses located"
    >:: test_record_surface_mint_view_refuses_located;
    "SignedBy under minting stays lattice-sanctioned"
    >:: test_signedby_under_minting_stays_sanctioned;
    "undeclared legacy mint posture unchanged"
    >:: test_undeclared_legacy_mint_posture_unchanged;
    "declared minting legacy spelling compiles (evidenced flip)"
    >:: test_declared_minting_legacy_spelling_compiles;
    "declared spending legacy mints refused"
    >:: test_declared_spending_legacy_mints_refused ]

let () = run_test_tt_main suite
