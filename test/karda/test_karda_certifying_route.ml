(* Residual-closure R3 lane XK — the karda certifying purpose boundary
   (WO-R3-XK): the locked four-part module form extends additively with
   the certifyingValidator combinator —

     name:{[tx;cert] ...};
     c:PlutusV3.certifyingValidator[Module.Type; policy];

   The declared record is synthetic. PartiesDatumV1.Parties is Constr 0
   with two PubKeyHash fields (owner, recipient). It is not the ledger
   RegStaking certificate, whose fields are a Credential and a Maybe
   Lovelace. The certifying ScriptInfo is Constr 3 [Integer; certificate]
   (src/common/plutus_v3.ml ScriptInfo.certifying_tag). The combinator
   fixes that ScriptInfo shape (tag 3, exact arity 2) and checks the
   declared record's tag and exact field count against field 1. The
   policy reads the two declared hashes. Equality and inequality compare
   owner bytes with a different 28-byte literal.

   The lane's definition of done, per test kind (the MK minting exemplar
   test_karda_minting_route.ml):

   (a) check-positive — minimal certifyingValidator module files (Boolean
       atoms, the purpose-uniform validity fence, the declared-field
       reads);
   (b) located diagnostics — the exact KARD-E28xx code (AND line where
       span-located) for a malformed use of each new shape: unknown
       certificate key (the certificate noun), unknown name, unknown
       module / module not imported, undeclared declared record, policy
       arity ≠ 2 ("exactly [tx;cert]"), wrong export binding, missing
       combinator (the message names the certifying spelling), missing
       export, double purpose combinator, the parser's combinator-name
       refusal (the full spelling list), and cross-unit ordering;
   (c) value semantics — compiled residuals evaluated (BE-009 CEK) on
       concrete teaching V3 ScriptContexts carrying a certifying
       ScriptInfo: the declared two-hash record accepts, and constructor
       tags 1 and 2 reject; owner equality against a different 28-byte
       literal rejects and inequality accepts; the validity fence
       under the certifying purpose, the 0b boundary, the WRONG-PURPOSE
       cases in BOTH directions (the certifying residual rejects
       spending/rewarding/minting/voting/proposing ScriptInfos; the
       spending residual rejects a certifying ScriptInfo), the
       ScriptInfo-arity law (a one-field Constr 3 fails the exact-arity
       check), a declared arity the certifying shape cannot have (a
       three-field record under the two-field declared record) rejecting on every
       context, a malformed (non-Constr) ScriptInfo failing the decode,
       and the mint view under the certifying purpose failing closed
       (no derivable own policy id — FAM-2). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

(* FAM-2: the source-level key literal spells bytes as hex. *)
let hex_of s =
  let buf = Buffer.create (2 * String.length s) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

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

(** The 16-field teaching TxInfo (no mint; the certifying policy's reads
    are the declared certificate fields and the purpose-uniform tx
    views). *)
let txinfo ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin (ledger_address pkh_b) (value_map 10) ];
      (* 0 inputs *)
      empty_list; (* 1 ref inputs *)
      dlist [ txout (ledger_address pkh_b) (value_map 5) ];
      (* 2 outputs *)
      i 0; (* 3 fee *)
      U.Map []; (* 4 mint *)
      empty_list; (* 5 certs *)
      U.Map []; (* 6 wdrl *)
      interval_data ~lower_closed:true (Finite 2000);
      (* 7 valid range *)
      dlist signatories; (* 8 signatories *)
      U.Map []; (* 9 redeemers *)
      U.Map []; (* 10 datums *)
      b "certifying-route-teaching-tx"; (* 11 tx id *)
      U.Map []; (* 12 votes *)
      empty_list; (* 13 proposals *)
      nothing; (* 14 treasury *)
      nothing (* 15 donation *) ]

(** The positive payload is a synthetic Parties record: Constr 0 with
    two 28-byte hashes. It is not ledger RegStaking. Tag 1 and tag 2
    are other constructors, used only to reject the declared tag. *)
let pubkey_credential = constr 0 [ fb pkh_a ]
let declared_two_hashes = constr 0 [ fb pkh_b; fb pkh_a ]
let other_tag_one = constr 1 [ pubkey_credential; just (i 2_000_000) ]
let other_tag_two = constr 2 [ pubkey_credential; constr 0 [ fb pkh_b ] ]

(** A certifying ScriptContext: ScriptInfo = Constr 3 [index; certificate].
    [script_info_tag] swaps the whole purpose tag for the wrong-purpose
    fail-closed cases; [si_arity_one] builds the malformed one-field
    certifying shape for the exact-arity law. *)
let certifying_ctx ~(cert : U.data) ~(script_info_tag : int option)
    ~(signatories : U.data list) ?(si_arity_one = false) () =
  let txinfo_data = txinfo ~signatories () in
  let script_info =
    match script_info_tag with
    | Some wrong_tag -> constr wrong_tag [ i 0; cert ]
    | None when si_arity_one -> constr P.ScriptInfo.certifying_tag [ i 0 ]
    | None -> constr P.ScriptInfo.certifying_tag [ i 0; cert ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]

let ctx_of_script_info (script_info : U.data) : U.data =
  constr P.ScriptContext.constr_tag
    [ txinfo ~signatories:[] (); i 0; script_info ]

let minting_script_info = constr P.ScriptInfo.minting_tag [ fb pkh_a ]
let spending_script_info =
  constr P.ScriptInfo.spending_tag
    [ constr 0 [ b "in_tx"; i 0 ]; just (constr 0 [ fb pkh_a; i 2000 ]) ]
let rewarding_script_info =
  constr P.ScriptInfo.rewarding_tag [ constr 0 [ fb pkh_a ] ]
let voting_script_info = constr P.ScriptInfo.voting_tag [ constr 0 [ fb pkh_a ] ]
let proposing_script_info =
  constr P.ScriptInfo.proposing_tag [ i 0; constr 0 [ i 1_000_000; fb pkh_a ] ]

(* ------------------------------------------------------------------ *)
(* Compile / eval helpers (the MK exemplar)                            *)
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
(* Sources (this lane's own minimal certifying programs)               *)
(* ------------------------------------------------------------------ *)

(** The certifying four-part module form, parameterized per test.  The
    declared record PartiesDatumV1.Parties is a synthetic Constr 0 of
    two PubKeyHash fields (owner, recipient). It is not ledger
    RegStaking. *)
let certifying_source ?(comment = "/ certifying policy: the certificate is this declared two-hash record.")
    ?(imports = "imports:`PlutusV3`PartiesDatumV1;")
    ?(body = "  1b\n")
    ?(combinator = "")
    ?(export = "PlutusV3.exportValidator[`compiledValidator;compiledValidator];")
    ?(policy_name = "certPolicy") () =
  let combinator =
    if combinator = "" then
      "compiledValidator:PlutusV3.certifyingValidator[\n  PartiesDatumV1.Parties;\n  "
      ^ policy_name ^ "\n ];"
    else combinator
  in
  String.concat "\n"
    [ comment; imports; policy_name ^ ":{[tx;cert]"; body; " };"; "";
      "/ The combinator fixes the certifying purpose and the declared certificate record.";
      combinator; "";
      "/ Entry selection is explicit; the binding name has no special meaning.";
      export ]

let atoms_source = certifying_source ()

let field_read_source =
  (* owner is the 28-byte pkh_b (0xbb). The 0x literal denotes 28 0x61
     bytes (FAM-2: a quoted string is bytes, never a key), so equality
     rejects and inequality accepts. *)
  certifying_source ~policy_name:"credCheck"
    ~body:(Printf.sprintf "  require[\"credential matches\";cert`owner=0x%s];\n  1b\n"
             (hex_of (String.make 28 'a')))
    ()

let field_ne_source =
  certifying_source ~policy_name:"credNe"
    ~body:(Printf.sprintf "  require[\"foreign credential\";cert`owner<>0x%s];\n  1b\n"
             (hex_of (String.make 28 'a')))
    ()

let fence_source =
  certifying_source ~policy_name:"timedCert"
    ~body:"  require[\"too early\";tx[`validity;`from]>=1000];\n  1b\n" ()

let arity3_source =
  (* a three-field declared record against the two-field Parties record:
     the declared shape can never match — fail-closed on every context *)
  certifying_source
    ~imports:"imports:`PlutusV3`ListingDatumV1;"
    ~combinator:
      "compiledValidator:PlutusV3.certifyingValidator[\n  ListingDatumV1.Listing;\n  certPolicy\n ];"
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

let test_form_certifying_atoms _ =
  assert_check_positive "form-cert-1b" atoms_source;
  assert_check_positive "form-cert-0b" (certifying_source ~body:"  0b\n" ())

let test_form_certifying_field_reads _ =
  assert_check_positive "form-cert-field-eq" field_read_source;
  assert_check_positive "form-cert-field-ne" field_ne_source

let test_form_certifying_fence _ =
  assert_check_positive "form-cert-fence" fence_source

let test_form_certifying_mint_view_checks _ =
  (* the mint view is purpose-uniform at CHECK time (the R3-MK finding):
     it checks under the certifying combinator and fails closed at
     runtime (pinned in the value section below) *)
  assert_check_positive "form-cert-mint-view"
    (certifying_source ~policy_name:"mintRead"
       ~body:"  require[\"mint cap\";tx[`mint;`asset(`script;\"6e6674\")] <= 1];\n  1b\n"
       ())

(* ------------------------------------------------------------------ *)
(* (b) Located diagnostics                                             *)
(* ------------------------------------------------------------------ *)

let test_diag_unknown_certificate_key _ =
  assert_refusal_at ~label:"diag-cert-key" ~code:"KARD-E2826" ~line:4
    ~contains:"unknown certificate key `nosuchfield"
    (certifying_source ~body:"  require[\"x\";cert`nosuchfield];\n  1b\n" ());
  match compile_auto ~path:"diag-cert-key-wording.karda"
          (certifying_source ~body:"  require[\"x\";cert`nosuchfield];\n  1b\n" ())
  with
  | Error message ->
      assert_bool
        ("expected the declared certificate record wording in: " ^ message)
        (contains_sub ~sub:"the declared certificate record Parties" message)
  | Ok _ -> assert_failure "diag-cert-key-wording: expected refusal"

let test_diag_unknown_name _ =
  assert_refusal_at ~label:"diag-cert-name" ~code:"KARD-E2821" ~line:4
    ~contains:"unknown name `ghost"
    (certifying_source ~body:"  require[\"x\";ghost];\n  1b\n" ())

let test_diag_unknown_module _ =
  assert_refusal_at ~label:"diag-cert-module" ~code:"KARD-E2810" ~line:2
    ~contains:"unknown datum module"
    (certifying_source ~imports:"imports:`PlutusV3`NoSuchModuleV1;" ())

let test_diag_module_not_imported _ =
  assert_refusal ~label:"diag-cert-not-imported" ~code:"KARD-E2810"
    ~contains:"is not imported by this artifact's imports: line"
    (certifying_source ~imports:"imports:`PlutusV3`VestingDatumV1;" ())

let test_diag_undeclared_record _ =
  assert_refusal ~label:"diag-cert-record" ~code:"KARD-E2830"
    ~contains:"type NoSuchType is not declared by the imported module"
    (certifying_source
       ~combinator:
         "compiledValidator:PlutusV3.certifyingValidator[\n  PartiesDatumV1.NoSuchType;\n  certPolicy\n ];"
       ())

let test_diag_policy_arity _ =
  assert_refusal ~label:"diag-cert-arity" ~code:"KARD-E2830"
    ~contains:"exactly [tx;cert]"
    (String.concat "\n"
       [ "/ one-parameter policy under the certifying combinator";
         "imports:`PlutusV3`PartiesDatumV1;";
         "certPolicy:{[tx]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.certifyingValidator[";
         "  PartiesDatumV1.Parties;";
         "  certPolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_wrong_export_value _ =
  assert_refusal ~label:"diag-cert-export" ~code:"KARD-E2831"
    ~contains:"the registered value must be the certifyingValidator binding"
    (certifying_source
       ~export:"PlutusV3.exportValidator[`compiledValidator;certPolicy];" ())

let test_diag_missing_combinator _ =
  assert_refusal ~label:"diag-cert-missing-combinator" ~code:"KARD-E2832"
    ~contains:"certifyingValidator"
    (String.concat "\n"
       [ "/ the four parts minus the combinator";
         "imports:`PlutusV3`PartiesDatumV1;";
         "certPolicy:{[tx;cert]";
         "  1b";
         " };";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_missing_export _ =
  assert_refusal ~label:"diag-cert-missing-export" ~code:"KARD-E2832"
    ~contains:"registers no entry"
    (String.concat "\n"
       [ "/ the four parts minus the registration";
         "imports:`PlutusV3`PartiesDatumV1;";
         "certPolicy:{[tx;cert]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.certifyingValidator[";
         "  PartiesDatumV1.Parties;";
         "  certPolicy";
         " ];" ])

let test_diag_double_purpose_combinator _ =
  assert_refusal ~label:"diag-cert-double" ~code:"KARD-E2831"
    ~contains:"more than once"
    (String.concat "\n"
       [ "/ two purpose combinators: exactly one entry (KRD-05)";
         "imports:`PlutusV3`PartiesDatumV1;";
         "certPolicy:{[tx;cert]";
         "  1b";
         " };";
         "other:PlutusV3.spendingValidator[";
         "  PartiesDatumV1.Parties;";
         "  certPolicy";
         " ];";
         "compiledValidator:PlutusV3.certifyingValidator[";
         "  PartiesDatumV1.Parties;";
         "  certPolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_parser_combinator_name _ =
  (* M4-step3d: the parser's combinator table is deleted — any PlutusV3
     name parses and the checker resolves it through the library's
     declarations (E2830, was the parser E2801 with the 8-name list). *)
  assert_refusal ~label:"diag-cert-parser" ~code:"KARD-E2830"
    ~contains:"`magicValidator` is not declared by the PlutusV3 adapter library"
    (String.concat "\n"
       [ "/ an unknown combinator spelling";
         "imports:`PlutusV3`PartiesDatumV1;";
         "certPolicy:{[tx;cert]";
         "  1b";
         " };";
         "compiledValidator:PlutusV3.magicValidator[";
         "  PartiesDatumV1.Parties;";
         "  certPolicy";
         " ];";
         "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ])

let test_diag_cross_unit_ordering _ =
  (* the certificate's declared PubKeyHash field never orders against an
     integer (the like-units law names the key type under FAM-2) *)
  assert_refusal_at ~label:"diag-cert-cross-order" ~code:"KARD-E2823" ~line:4
    ~contains:"this comparison joins a payment key hash (PubKeyHash) with Integer"
    (certifying_source ~body:"  require[\"x\";cert`owner>=5];\n  1b\n" ())

(* ------------------------------------------------------------------ *)
(* (c) Value semantics — the accept/reject matrix on real V3 contexts  *)
(* ------------------------------------------------------------------ *)

let test_eval_cert_kind_matrix _ =
  (* The declared record is Constr 0 with two hashes. That payload
     accepts. Constructor tag 1 and tag 2 reject the declared tag.
     These payloads are not ledger RegStaking, UnRegStaking, or
     DelegStaking. *)
  let label = "eval-cert-kind" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") atoms_source) in
  assert_accept ~label:(label ^ "-declared-two-hash") arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ());
  assert_reject ~label:(label ^ "-tag-1") arts
    (certifying_ctx ~cert:other_tag_one ~script_info_tag:None
       ~signatories:[] ());
  assert_reject ~label:(label ^ "-tag-2") arts
    (certifying_ctx ~cert:other_tag_two ~script_info_tag:None
       ~signatories:[] ())

let test_eval_field_read_law _ =
  (* owner is 28 bytes of 0xbb. Equality with the 0x literal for 28
     0x61 bytes rejects (FAM-2); inequality with the same literal
     accepts. *)
  let label = "eval-cert-field" in
  let eq_arts =
    artifacts_of ~label:(label ^ "-eq")
      (compile_auto ~path:(label ^ "-eq.karda") field_read_source)
  in
  assert_reject ~label:(label ^ "-eq-distinct-bytes") eq_arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ());
  let ne_arts =
    artifacts_of ~label:(label ^ "-ne")
      (compile_auto ~path:(label ^ "-ne.karda") field_ne_source)
  in
  assert_accept ~label:(label ^ "-ne") ne_arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ())

let test_eval_fence_matrix _ =
  (* the validity fence law carries over to the certifying purpose *)
  let label = "eval-cert-fence" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") fence_source) in
  let ctx ?(lower_closed = true) (lower : extended) =
    let script_info =
      constr P.ScriptInfo.certifying_tag [ i 0; declared_two_hashes ]
    in
    let txinfo_data =
      match txinfo ~signatories:[] () with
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
    constr P.ScriptContext.constr_tag [ txinfo_data; i 0; script_info ]
  in
  assert_accept ~label:(label ^ "-at") arts (ctx (Finite 1000));
  assert_reject ~label:(label ^ "-before") arts (ctx (Finite 999));
  (* open lower bound t reads t+1 (KRD-09) *)
  assert_accept ~label:(label ^ "-open-999") arts
    (ctx ~lower_closed:false (Finite 999))

let test_eval_boolean_boundary _ =
  let label = "eval-cert-0b" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda") (certifying_source ~body:"  0b\n" ()))
  in
  assert_reject ~label:(label ^ "-rejects") arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ())

let test_eval_wrong_purpose _ =
  (* the wrong-purpose law, BOTH directions: the certifying boundary
     rejects every other purpose's ScriptInfo, and the spending boundary
     rejects a certifying ScriptInfo *)
  let label = "eval-cert-wrong-purpose" in
  let cert_arts =
    artifacts_of ~label:(label ^ "-cert")
      (compile_auto ~path:(label ^ "-cert.karda") atoms_source)
  in
  assert_reject ~label:(label ^ "-cert-on-minting") cert_arts
    (ctx_of_script_info minting_script_info);
  assert_reject ~label:(label ^ "-cert-on-spending") cert_arts
    (ctx_of_script_info spending_script_info);
  assert_reject ~label:(label ^ "-cert-on-rewarding") cert_arts
    (ctx_of_script_info rewarding_script_info);
  assert_reject ~label:(label ^ "-cert-on-voting") cert_arts
    (ctx_of_script_info voting_script_info);
  assert_reject ~label:(label ^ "-cert-on-proposing") cert_arts
    (ctx_of_script_info proposing_script_info);
  (* the spending locked policy on a CERTIFYING ScriptInfo: reject *)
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
  assert_reject ~label:(label ^ "-spend-on-certifying") spend_arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[ fb pkh_a ] ())

let test_eval_script_info_arity_law _ =
  (* the combinator fixes the certifying ScriptInfo shape: Constr 3 with
     EXACTLY two fields — a one-field certifying ScriptInfo fails the
     exact-arity check on every context *)
  let label = "eval-cert-si-arity" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") atoms_source) in
  assert_reject ~label:(label ^ "-one-field") arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~si_arity_one:true ~signatories:[] ())

let assert_error_term ~label arts ctx =
  (* the error term surfaces as the bare "error term" failure, while a
     builtin machine fault carries its own text (lane 48r2 S5: a bytes
     index must take the explicit-check path, never a fault) *)
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected Failure(\"error term\"), got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.string_of_outcome outcome = "Failure(\"error term\")")

let test_eval_index_kind_law _ =
  (* the index field is an Integer: bytes in the index position fail
     closed with the error term (lane 48r2 S5) *)
  let label = "eval-cert-index-kind" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") atoms_source) in
  assert_error_term ~label:(label ^ "-bytes-index") arts
    (ctx_of_script_info
       (constr P.ScriptInfo.certifying_tag [ b "not-an-index"; declared_two_hashes ]))

let test_eval_declared_shape_failclosed _ =
  (* a three-field declared record against the two-field Parties record
     rejects on every context (arity 3 ≠ 2), and a non-Constr certificate
     fails the decode *)
  let label = "eval-cert-shape" in
  let arts = artifacts_of ~label (compile_auto ~path:(label ^ ".karda") arity3_source) in
  assert_reject ~label:(label ^ "-arity-3") arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ());
  (* a malformed certificate: raw bytes, not a Constr *)
  assert_reject ~label:(label ^ "-not-constr") arts
    (certifying_ctx ~cert:(b "not-a-constr") ~script_info_tag:None
       ~signatories:[] ());
  (* a malformed ScriptInfo: raw bytes, not a Constr *)
  let malformed_ctx =
    constr P.ScriptContext.constr_tag
      [ txinfo ~signatories:[] (); i 0; b "not-a-context" ]
  in
  assert_reject ~label:(label ^ "-si-not-constr") arts malformed_ctx

let test_eval_mint_view_fails_closed _ =
  (* FAM-2: the mint view's own-policy derivation dispatches on the
     ScriptInfo — under the certifying purpose there is no derivable own
     policy id, so the policy fails closed (the mint view CHECKS — see
     the form test — but never evaluates green here) *)
  let label = "eval-cert-mint-fail-closed" in
  let arts =
    artifacts_of ~label
      (compile_auto ~path:(label ^ ".karda")
         (certifying_source ~policy_name:"mintRead"
            ~body:"  require[\"mint cap\";tx[`mint;`asset(`script;\"6e6674\")] <= 1];\n  1b\n"
            ()))
  in
  assert_reject ~label:(label ^ "-no-own-policy") arts
    (certifying_ctx ~cert:declared_two_hashes ~script_info_tag:None
       ~signatories:[] ())

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    (TestList
       [ TestList
           [ "certifying-atoms-form" >:: test_form_certifying_atoms;
             "certifying-field-reads-form" >:: test_form_certifying_field_reads;
             "certifying-fence-form" >:: test_form_certifying_fence;
             "certifying-mint-view-checks-form" >::
             test_form_certifying_mint_view_checks ];
         TestList
           [ "unknown-certificate-key" >:: test_diag_unknown_certificate_key;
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
             "cross-unit-ordering" >:: test_diag_cross_unit_ordering ];
         TestList
           [ "cert-kind-matrix" >:: test_eval_cert_kind_matrix;
             "field-read-law" >:: test_eval_field_read_law;
             "fence-matrix" >:: test_eval_fence_matrix;
             "boolean-boundary" >:: test_eval_boolean_boundary;
             "wrong-purpose-both-directions" >:: test_eval_wrong_purpose;
             "script-info-arity-law" >:: test_eval_script_info_arity_law;
             "index-kind-law" >:: test_eval_index_kind_law;
             "declared-shape-fail-closed" >::
             test_eval_declared_shape_failclosed;
             "mint-view-fails-closed" >:: test_eval_mint_view_fails_closed ] ])
