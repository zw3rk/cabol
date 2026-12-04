(* Residual-closure R3 lane MK — the karda minting purpose boundary
   (WO-R3-MK step 2): the locked four-part module form extends additively
   with the mintingValidator combinator —

     name:{[tx;policy] ...};
     c:PlutusV3.mintingValidator[Module.Type; policy];

   The declared record Module.Type is the DATUM-DECLARED POLICY ID: the
   minting ScriptInfo is itself a Constr (Constr 0 [CurrencySymbol],
   src/common/plutus_v3.ml ScriptInfo.minting_tag), the combinator fixes
   its Constr tag + exact arity against the imported record, and the
   policy's second parameter reads the declared fields off the ScriptInfo's
   own field list (field 0 = the context-derived own policy id, FAM-2;
   unknown keys refuse KARD-E2826 with the policy noun).

   The lane's definition of done, per test kind (mirrors the XR rewarding
   exemplar test_karda_rewarding_route.ml):

   (a) check-positive — minimal mintingValidator module files: the
       four-part form with the step-1 mint-view cap policy, the
       declared-field policy-id read, and Boolean atoms;
   (b) located diagnostics — the exact KARD-E28xx code (AND line where the
       law is span-located) for a malformed use of each new shape: unknown
       policy key (the policy noun), unknown name, undeclared declared
       record, module not imported, policy arity ≠ 2 ("exactly
       [tx;policy]"), wrong export binding, missing combinator (the
       message names the minting spelling), missing export, double purpose
       combinator, the parser's combinator-name refusal (the spelling list
       with mintingValidator), cross-unit comparisons against the policy
       id, and the bare policy id in a membership byte slot;
   (c) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts carrying a REAL minting
       ScriptInfo (Constr 0 [CurrencySymbol]): the mint-cap accept/reject
       matrix (own policy one/absent, another policy's tokens), the
       declared-field policy-id equality (own symbol vs a different
       symbol), the validity fence under the minting purpose, the 0b
       boundary, the WRONG-PURPOSE cases in BOTH directions (the minting
       residual rejects spending/rewarding/certifying ScriptInfos; the
       spending residual rejects a minting ScriptInfo), and the
       declared-shape law fail-closed (a two-field declared record under
       the one-field minting ScriptInfo rejects on every context). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* The teaching policy id is cast as the declared PubKeyHash, so it is
   28 bytes. A short ASCII id is rejected before the mint policy runs. *)
let own_policy = String.make 28 'p'
let other_policy = String.make 28 'q'

(* FAM-2: the source-level key literal spells bytes as hex. *)
let hex_of s =
  let buf = Buffer.create (2 * String.length s) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

(* the token name "nft", spelled hex on the surface (6e6674) *)
let tn_nft = Option.get (Residual_line_dsl.decode_hex "6e6674")

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders                                            *)
(* ------------------------------------------------------------------ *)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

type extended = Finite of int

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
  in
  constr P.Interval.Bound.constr_tag [ ext; constr (if closed then 1 else 0) [] ]

let interval_data ~(lower_closed : bool) (lower : extended) =
  let lower_bound = bound_data ~closed:lower_closed lower in
  let upper_bound =
    (* the teaching interval is always unbounded above (PosInf, closed) *)
    constr P.Interval.Bound.constr_tag
      [ constr P.Interval.Extended.pos_inf_tag []; constr 1 [] ]
  in
  constr P.Interval.constr_tag [ lower_bound; upper_bound ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]
let txout address value =
  constr P.TxOut.constr_tag
    [ address; value; no_output_datum; nothing ]
let txin address value =
  constr 0 [ constr 0 [ b "in_tx"; i 0 ]; txout address value ]

(** The 16-field teaching TxInfo with the mint map (field 4). *)
let txinfo ~(mint : U.data) ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin (ledger_address pkh_b) (value_map 10) ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout (ledger_address pkh_b) (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      mint; (* 4 mint — the policy leg's read *)
      empty_list; (* 5 certs *)
      U.Map []; (* 6 wdrl *)
      interval_data ~lower_closed:true (Finite 2000);
      (* 7 valid range *)
      dlist signatories; (* 8 signatories *)
      U.Map []; (* 9 redeemers *)
      U.Map []; (* 10 datums *)
      b "minting-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** The minted value under one policy id. *)
let mint_of (policy_bytes : bytes) (assets : (bytes * int) list) : U.data =
  U.Map
    [ (U.B policy_bytes,
       U.Map (List.map (fun (name, qty) -> (U.B name, i qty)) assets)) ]

(** A minting ScriptContext: ScriptInfo = Constr 0 [CurrencySymbol].
    [script_info_tag] swaps the whole purpose tag for the wrong-purpose
    fail-closed cases. *)
let minting_ctx ~(symbol : bytes) ~(mint : U.data)
    ~(script_info_tag : int option) ~(signatories : U.data list) () =
  let txinfo_data = txinfo ~mint ~signatories () in
  let script_info =
    match script_info_tag with
    | None -> constr P.ScriptInfo.minting_tag [ U.B symbol ]
    | Some wrong_tag -> constr wrong_tag [ U.B symbol ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(** A spending ScriptContext (the wrong-purpose cross case): ScriptInfo =
    Constr 1 [TxOutRef; Maybe Datum] with the declared VestingDatum shape. *)
let spending_ctx ~(signatories : U.data list) () =
  let txinfo_data =
    txinfo ~mint:(U.Map []) ~signatories ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; just (constr 0 [ fb pkh_a; i 2000 ]) ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the XR exemplar)                            *)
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

let assert_refusal_at ~label ~code ~line ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect ^ " in: " ^ message)
        (contains_sub ~sub:expect message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* Sources (this lane's own minimal minting programs)                  *)
(* ------------------------------------------------------------------ *)

(** The minting four-part module form, parameterized per test.  The
    declared record BeneficiaryDatumV1.BeneficiaryDatum = Constr 0, one
    beneficiary: PubKeyHash field — exactly the minting ScriptInfo's own
    Constr shape (Constr 0 [CurrencySymbol]). *)
let minting_source ?(comment = "/ minting policy: mint at most one nft of this policy.")
    ?(imports = "imports:`PlutusV3`BeneficiaryDatumV1;")
    ?(body = "  require[\"mint cap\";tx[`mint;`asset(`script;\"6e6674\")] <= 1];\n  1b\n")
    ?(combinator = "")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(policy_name = "mintNft") () =
  let combinator =
    if combinator = "" then
      "compiledValidator:PlutusV3.mintingValidator[\n  BeneficiaryDatumV1.BeneficiaryDatum;\n  "
      ^ policy_name ^ "\n ];"
    else combinator
  in
  String.concat "\n"
    [ comment; imports; policy_name ^ ":{[tx;policy]"; body; " };"; "";
      "/ The combinator fixes the minting purpose and the declared policy-id record.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]

let cap_source = minting_source ()

let field_equality_source =
  (* the declared field read IS the ScriptInfo's currency symbol bytes;
     the 0x literal denotes the same 28 0x70 bytes (FAM-2) *)
  minting_source ~policy_name:"ownPolicy"
    ~body:
      (Printf.sprintf
         "  require[\"not my policy\";policy`beneficiary=0x%s];\n  1b\n"
         (hex_of own_policy))
    ()

let fence_source =
  minting_source ~policy_name:"timedMint"
    ~body:"  require[\"too early\";tx[`validity;`from]>=1000];\n  1b\n" ()

let arity2_source =
  (* a TWO-field declared record under the one-field minting ScriptInfo:
     the declared shape can never match — fail-closed on every context *)
  minting_source
    ~imports:"imports:`PlutusV3`VestingDatumV1;"
    ~combinator:
      "compiledValidator:PlutusV3.mintingValidator[\n  VestingDatumV1.VestingDatum;\n  mintNft\n ];"
    ()

(* ------------------------------------------------------------------ *)
(* (a) Check-positives                                                 *)
(* ------------------------------------------------------------------ *)

let assert_check_positive label src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Error message ->
      assert_failure (label ^ ": expected check-positive, refused: " ^ message)
  | Ok outcome ->
      assert_bool (label ^ ": artifacts present")
        (Option.is_some outcome.Compile.artifacts)

let test_form_minting_cap _ = assert_check_positive "form-mint-cap" cap_source

let test_form_minting_field_equality _ =
  assert_check_positive "form-mint-field-eq" field_equality_source

let test_form_minting_fence _ =
  assert_check_positive "form-mint-fence" fence_source

let test_form_minting_atoms _ =
  assert_check_positive "form-mint-0b" (minting_source ~body:"  0b\n" ());
  assert_check_positive "form-mint-1b" (minting_source ~body:"  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_unknown_policy_key _ =
  assert_refusal_at ~label:"diag-mint-policy-key" ~code:"KARD-E2826" ~line:4
    ~contains:"unknown policy key `nosuchfield"
    (minting_source ~body:"  require[\"x\";policy`nosuchfield];\n  1b\n" ());
  match compile_auto ~path:"diag-mint-policy-key-wording.karda"
          (minting_source ~body:"  require[\"x\";policy`nosuchfield];\n  1b\n" ())
  with
  | Error message ->
      assert_bool
        ("expected the declared policy record wording in: " ^ message)
        (contains_sub ~sub:
           "the declared policy record BeneficiaryDatum" message)
  | Ok _ -> assert_failure "diag-mint-policy-key-wording: expected refusal"

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-mint-name" ~code:"KARD-E2821" ~line:4
    ~contains:"unknown name `ghost"
    (minting_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_unknown_module _ =
  assert_refusal_at ~label:"diag-mint-module" ~code:"KARD-E2810" ~line:2
    ~contains:"unknown datum module"
    (minting_source ~imports:"imports:`PlutusV3`NoSuchModuleV1;" ())

let test_diag_module_not_imported _ =
  assert_refusal ~label:"diag-mint-not-imported" ~code:"KARD-E2810"
    ~contains:"is not imported by this artifact's imports: line"
    (minting_source ~imports:"imports:`PlutusV3`VestingDatumV1;" ())

let test_diag_undeclared_record _ =
  assert_refusal ~label:"diag-mint-record" ~code:"KARD-E2830"
    ~contains:"type NoSuchType is not declared by the imported module"
    (minting_source
       ~combinator:
         "compiledValidator:PlutusV3.mintingValidator[\n  BeneficiaryDatumV1.NoSuchType;\n  mintNft\n ];"
       ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-mint-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;policy]"
    (String.concat "\n"
       [ "/ one-parameter policy under the minting combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "mintNft:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.mintingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  mintNft";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-mint-export" ~code:"KARD-E2831"
    ~contains:"the registered value must be the mintingValidator binding"
    (minting_source
       ~export:"PlutusV3.exportValidator[`compiledValidator;mintNft];" ())

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-mint-missing-combinator" ~code:"KARD-E2832"
    ~contains:"mintingValidator"
    (String.concat "\n"
       [ "/ the four parts minus the combinator";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "mintNft:{[tx;policy]";
         "  1b";
         " };";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-mint-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "mintNft:{[tx;policy]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.mintingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  mintNft";
         " ];" ])

let test_diag_double_purpose_combinator _ =
  assert_refusal ~label:"diag-mint-double" ~code:"KARD-E2831"
    ~contains:"more than once"
    (String.concat "\n"
       [ "/ two purpose combinators: exactly one entry (KRD-05)";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "mintNft:{[tx;policy]";
         "  1b";
         " };";
         "other:PlutusV3.spendingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  mintNft";
         " ];";
         "compiledValidator:PlutusV3.mintingValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  mintNft";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_parser_combinator_name _ =
  (* M4-step3d: the parser's combinator table is deleted — any PlutusV3
     name parses and the checker resolves it through the library's
     declarations (E2830, was the parser E2801 with the 8-name list). *)
  assert_refusal ~label:"diag-mint-parser" ~code:"KARD-E2830"
    ~contains:"`magicValidator` is not declared by the PlutusV3 adapter library"
    (String.concat "\n"
       [ "/ an unknown combinator spelling";
         "imports:`PlutusV3`BeneficiaryDatumV1;";
         "mintNft:{[tx;policy]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.magicValidator[";
         "  BeneficiaryDatumV1.BeneficiaryDatum;";
         "  mintNft";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_cross_unit_ordering _ =
  (* the policy id is a declared PubKeyHash: ordering against an integer
     refuses (the like-units law names the key type under FAM-2) *)
  assert_refusal_at ~label:"diag-mint-cross-order" ~code:"KARD-E2823" ~line:4
    ~contains:"this comparison joins a payment key hash (PubKeyHash) with Integer"
    (minting_source ~body:"  require[\"x\";policy`beneficiary>=5];\n  1b\n" ())

let test_diag_bare_policy_membership _ =
  (* the bare policy id is not a byte value: it reads only through its
     declared views (the boundary never fabricates identity, FAM-2) *)
  assert_refusal_at ~label:"diag-mint-bare-membership" ~code:"KARD-E2825" ~line:4
    ~contains:"membership tests a byte key"
    (minting_source
       ~body:"  require[\"x\";policy in tx`signatories];\n  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts   *)
(* ------------------------------------------------------------------ *)

let test_eval_cap_matrix _ =
  let label = "eval-mint-cap" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") cap_source) in
  let ctx ?(script_info_tag = None) ?(symbol = own_policy)
      ~(mint : U.data) ?(signers = []) () =
    minting_ctx ~symbol:(Bytes.of_string symbol) ~mint ~script_info_tag
      ~signatories:signers ()
  in
  (* one token minted under the OWN policy (the ScriptInfo's symbol):
     within the cap — accept *)
  assert_accept ~label:(label ^ "-one") arts
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ]) ());
  (* nothing minted: 0 <= 1 — accept (absent assets read 0) *)
  assert_accept ~label:(label ^ "-absent") arts (ctx ~mint:(U.Map []) ());
  (* two tokens: the cap is violated — reject on the VALUE *)
  assert_reject ~label:(label ^ "-two") arts
    (ctx ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 2) ]) ());
  (* the same quantity minted under a DIFFERENT policy id: the view reads
     the OWN policy's slice (the ScriptInfo's symbol) only — 0 <= 1
     accepts *)
  assert_accept ~label:(label ^ "-other-policy") arts
    (ctx ~mint:(mint_of (Bytes.of_string other_policy) [ (tn_nft, 99) ]) ());
  (* a DIFFERENT currency symbol in the ScriptInfo moves the own slice *)
  assert_reject ~label:(label ^ "-other-symbol") arts
    (ctx ~symbol:other_policy
       ~mint:(mint_of (Bytes.of_string other_policy) [ (tn_nft, 2) ])
       ())

let test_eval_field_equality _ =
  (* the declared field read IS the ScriptInfo's currency symbol: bytewise
     equality against the teaching literal actually runs on it *)
  let label = "eval-mint-field" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") field_equality_source)
  in
  assert_accept ~label:(label ^ "-own") arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy)
       ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ])
       ~script_info_tag:None ~signatories:[] ());
  assert_reject ~label:(label ^ "-other") arts
    (minting_ctx ~symbol:(Bytes.of_string other_policy)
       ~mint:(mint_of (Bytes.of_string other_policy) [ (tn_nft, 1) ])
       ~script_info_tag:None ~signatories:[] ())

let test_eval_fence_matrix _ =
  (* the validity fence law carries over to the minting purpose *)
  let label = "eval-mint-fence" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") fence_source) in
  let ctx ?(lower_closed = true) (lower : extended) =
    let txinfo_data =
      match txinfo ~mint:(U.Map []) ~signatories:[] () with
      | U.Constr
          (_, [ inputs; refs; outs; fee; mint; certs; wdrl; _valid; signers;
                reds; datums; txid; votes; props; treasury; donation ]) ->
          U.Constr
            ( Z.of_int P.TxInfo.constr_tag,
              [ inputs; refs; outs; fee; mint; certs; wdrl;
                interval_data ~lower_closed lower; signers; reds; datums;
                txid; votes; props; treasury; donation ] )
      | _ -> assert false
    in
    constr P.ScriptContext.constr_tag
      [ txinfo_data; i 0;
        constr P.ScriptInfo.minting_tag [ U.B (Bytes.of_string own_policy) ] ]
  in
  assert_accept ~label:(label ^ "-at") arts (ctx (Finite 1000));
  assert_reject ~label:(label ^ "-before") arts (ctx (Finite 999));
  (* open lower bound t reads t+1 (KRD-09) *)
  assert_accept ~label:(label ^ "-open-999") arts
    (ctx ~lower_closed:false (Finite 999))

let test_eval_boolean_boundary _ =
  let label = "eval-mint-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (minting_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy)
       ~mint:(mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ])
       ~script_info_tag:None ~signatories:[] ())

let test_eval_wrong_purpose _ =
  (* the wrong-purpose law, BOTH directions: the minting boundary rejects
     spending/rewarding/certifying ScriptInfos, and the spending boundary
     rejects a minting ScriptInfo — the purpose is fixed at the combinator *)
  let label = "eval-mint-wrong-purpose" in
  let mint_arts =
    artifacts_of ~label:(label ^ "-mint")
      (compile_auto ~path:(label ^ "-mint.karda") cap_source)
  in
  let mint = mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ] in
  (* a spending ScriptInfo (Constr 1) under mintingValidator: reject *)
  assert_reject ~label:(label ^ "-mint-on-spending") mint_arts
    (spending_ctx ~signatories:[] ());
  (* a rewarding ScriptInfo (Constr 2) under mintingValidator: reject *)
  assert_reject ~label:(label ^ "-mint-on-rewarding") mint_arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy) ~mint
       ~script_info_tag:(Some P.ScriptInfo.rewarding_tag) ~signatories:[] ());
  (* a certifying-shaped ScriptInfo (Constr 3) under mintingValidator *)
  assert_reject ~label:(label ^ "-mint-on-certifying") mint_arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy) ~mint
       ~script_info_tag:(Some P.ScriptInfo.certifying_tag) ~signatories:[] ());
  (* the spending locked policy on a MINTING ScriptInfo (Constr 0): reject *)
  let spending_source =
    String.concat "\n"
      [ "/ the locked spending policy";
        "imports:`PlutusV3`VestingDatumV1;";
        "claimLogic:{[tx;datum]";
        "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];";
        "  1b";
        " };";
        "compiledValidator:PlutusV3.spendingValidator[";
        "  VestingDatumV1.VestingDatum;";
        "  claimLogic";
        " ];";
        "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]
  in
  let spend_arts =
    artifacts_of ~label:(label ^ "-spend")
      (compile_auto ~path:(label ^ "-spend.karda") spending_source)
  in
  assert_reject ~label:(label ^ "-spend-on-minting") spend_arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy) ~mint
       ~script_info_tag:None ~signatories:[ fb pkh_a ] ())

let test_eval_declared_shape_failclosed _ =
  (* the combinator fixes the declared record's shape ON the ScriptInfo: a
     two-field record under the one-field minting shape rejects on every
     context (arity 2 ≠ 1), and a non-Constr ScriptInfo fails the decode *)
  let label = "eval-mint-shape" in
  let arts =
    artifacts_of ~label (compile_auto ~path:(label ^ ".karda") arity2_source)
  in
  let mint = mint_of (Bytes.of_string own_policy) [ (tn_nft, 1) ] in
  assert_reject ~label:(label ^ "-arity-2") arts
    (minting_ctx ~symbol:(Bytes.of_string own_policy) ~mint
       ~script_info_tag:None ~signatories:[] ());
  (* a malformed ScriptInfo: raw bytes, not a Constr *)
  let malformed_ctx =
    let txinfo_data = txinfo ~mint ~signatories:[] () in
    constr P.ScriptContext.constr_tag
      [ txinfo_data; i 0; U.B (Bytes.of_string own_policy) ]
  in
  assert_reject ~label:(label ^ "-not-constr") arts malformed_ctx

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "minting-cap-form" >:: test_form_minting_cap;
             "minting-field-equality-form" >:: test_form_minting_field_equality;
             "minting-fence-form" >:: test_form_minting_fence;
             "minting-atoms" >:: test_form_minting_atoms ];
         TestList
           [ "unknown-policy-key" >:: test_diag_unknown_policy_key;
             "unknown-name" >:: test_diag_unknown_name;
             "unknown-module" >:: test_diag_unknown_module;
             "module-not-imported" >:: test_diag_module_not_imported;
             "undeclared-record" >:: test_diag_undeclared_record;
             "policy-arity" >:: test_diag_policy_arity;
             "wrong-export-value" >:: test_diag_wrong_export_value;
             "missing-combinator" >:: test_diag_missing_combinator;
             "missing-export" >:: test_diag_missing_export;
             "double-purpose-combinator" >::
             test_diag_double_purpose_combinator;
             "parser-combinator-name" >:: test_diag_parser_combinator_name;
             "cross-unit-ordering" >:: test_diag_cross_unit_ordering;
             "bare-policy-membership" >:: test_diag_bare_policy_membership ];
         TestList
           [ "cap-matrix" >:: test_eval_cap_matrix;
             "field-equality" >:: test_eval_field_equality;
             "fence-matrix" >:: test_eval_fence_matrix;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed ] ])
