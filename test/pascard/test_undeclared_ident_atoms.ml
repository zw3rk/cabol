(* Lane 49 P1 + WP2 F1 (FAM-2, user decision 2026-11-03) — undeclared
   identifiers in key-hash slots are a located refusal, not silence and
   no longer a teaching atom.

   Every expression position where an identifier is resolved is pinned:
   - bytes slots (SignedBy signer, paid beneficiary, asset symbol/token,
     set members, OwnHashIs/Withdraws credential, Sha256 digest): an
     undeclared NON-HEX name refuses with located [PASC-P5-E028]
     (undeclared identifier "x"; declare const x: PaymentKeyHash);
     hex-shaped names keep the [PASC-P5-E005] refusal; declared consts
     and quoted literals stay warning-free.
   - int slots (deadlines, bounds, thresholds): [PASC-P5-E005]
     "unknown integer constant".
   - datum fields: [PASC-P5-E023]; context names: [PASC-P5-E002];
     CountUnique set names: [PASC-P5-E004]; bare Identifier digest:
     [PASC-P5-E010].

   The P1 [PASC-P5-W001] teaching-atom warning is retired: no producer
   remains. Through the public [Pascard] facade. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

(* FAM-2 (user decision 2026-11-03): the P1 [PASC-P5-W001] warning is
   retired — no producer remains, so no warning helpers stay. Refusals
   carry [PASC-P5-E028] with a declare-const message. *)

let compile src = P.compile_source src

let primary_line label (d : Diag.t) =
  match d.Diag.primary with
  | None -> assert_failure (label ^ ": diagnostic missing primary span")
  | Some loc -> loc.Diag.line_start

let assert_refuses ~label ~code ~line src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Diag.t) ->
        d.Diag.severity = Diag.Error && String.equal d.Diag.code code)
      out.Compile.diagnostics
  in
  assert_bool
    (label ^ ": missing " ^ code ^ " in: "
    ^ String.concat "; "
        (List.map
           (fun (d : Diag.t) -> d.Diag.code ^ " @" ^ d.Diag.message)
           out.Compile.diagnostics))
    (matching <> []);
  List.iter
    (fun (d : Diag.t) ->
      assert_equal ~msg:(label ^ ": line") line (primary_line label d))
    matching

module Opt = Cabol_common.Optimization_level

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let refuses_at_both_levels ~label ~code ~line src =
  List.iter
    (fun level ->
      let out =
        match level with
        | None -> compile src
        | Some requested_optimization ->
            P.compile_source_with ~requested_optimization src
      in
      assert_equal
        ~msg:(label ^ ": no artifacts")
        None out.Compile.artifacts;
      let matching =
        List.filter
          (fun (d : Diag.t) ->
            d.Diag.severity = Diag.Error && String.equal d.Diag.code code)
          out.Compile.diagnostics
      in
      assert_bool
        (label ^ ": missing " ^ code ^ " in: "
        ^ String.concat "; "
            (List.map
               (fun (d : Diag.t) -> d.Diag.code ^ " @" ^ d.Diag.message)
               out.Compile.diagnostics))
        (matching <> []);
      List.iter
        (fun (d : Diag.t) ->
          assert_equal ~msg:(label ^ ": line") line (primary_line label d))
        matching)
    [ None; Some Opt.O1 ]

(** FAM-2 refusal content: [PASC-P5-E028] names the identifier, carries
    the declare-const spelling, and names PAS-08. Resolution runs before
    optimization, so every cell holds at default and at [-O 1]. *)
let assert_undeclared_refuses ~label ~line ~name src =
  refuses_at_both_levels ~label ~code:"PASC-P5-E028" ~line src;
  let out = compile src in
  assert_bool (label ^ ": names the identifier")
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:("\"" ^ name ^ "\"") d.Diag.message)
       out.Compile.diagnostics);
  assert_bool (label ^ ": carries the declare-const spelling")
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:("declare const " ^ name) d.Diag.message)
       out.Compile.diagnostics);
  assert_bool (label ^ ": names PAS-08")
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:"PAS-08" d.Diag.message)
       out.Compile.diagnostics)

(** [decls] is inserted verbatim after the params line ("" or ending with
    "\n"); the first body line is then deterministic for line asserts. *)
let shell decls body =
  Printf.sprintf
    {|program UndeclaredProbe;
params Context
%sbegin
%s  accept
end.|} decls body

(* Census bad05: SignedBy(owner) with owner undeclared. *)
let bad_owner_src =
  shell "" "  require Context.Tx.SignedBy(owner);\n"

let test_signed_by_undeclared_refuses _ =
  assert_undeclared_refuses ~label:"SignedBy(owner)" ~line:4 ~name:"owner"
    bad_owner_src

(* FAM-2: even the historical teaching signatory no longer compiles. *)
let test_signed_by_undeclared_rejects_teaching_signatory _ =
  let out = compile bad_owner_src in
  assert_equal ~msg:"SignedBy(owner): no artifacts" None
    out.Compile.artifacts;
  assert_bool "SignedBy(owner): E028 present"
    (List.exists
       (fun (d : Diag.t) ->
         d.Diag.severity = Diag.Error
         && String.equal d.Diag.code "PASC-P5-E028")
       out.Compile.diagnostics)

(* Hex-shaped undeclared names still refuse. *)
let test_hex_shaped_undeclared_refuses _ =
  assert_refuses ~label:"56-hex ident" ~code:"PASC-P5-E005" ~line:4
    (shell ""
       "  require Context.Tx.SignedBy(82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b);\n")

(* Declared consts and quoted literals stay warning-free. *)
let test_declared_const_no_warning _ =
  let src =
    Printf.sprintf
      {|program DeclaredProbe;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
      "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
  in
  let out = compile src in
  assert_bool "declared const compiles" (not (Diag.has_error out.Compile.diagnostics));
  assert_bool "declared const: no E028 refusal"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E028")
          out.Compile.diagnostics))

let test_quoted_literal_no_warning _ =
  let src =
    shell ""
      "  require Context.Tx.SignedBy(\"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\");\n"
  in
  let out = compile src in
  assert_bool "quoted literal compiles" (not (Diag.has_error out.Compile.diagnostics));
  assert_bool "quoted literal: no E028 refusal"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E028")
          out.Compile.diagnostics))

(* Asset symbol/token slots refuse (FAM-2). *)
let test_asset_symbol_undeclared_refuses _ =
  let src =
    shell ""
      "  require Context.Tx.MintsAssetAtLeast(sym, \"544f4b454e\", 1);\n"
  in
  assert_undeclared_refuses ~label:"currency symbol" ~line:4 ~name:"sym" src

(* Int slots refuse. *)
let test_int_undeclared_refuses _ =
  assert_refuses ~label:"deadline" ~code:"PASC-P5-E005" ~line:4
    (shell ""
       "  require Context.Validity.StartsAtOrAfter(noday);\n")

(* Datum fields refuse. *)
let test_datum_field_undeclared_refuses _ =
  assert_refuses ~label:"Datum.nofield" ~code:"PASC-P5-E023" ~line:7
    (shell "type D record\n  beneficiary: PaymentKeyHash;\nend;\n"
       "  require Context.Tx.SignedBy(Datum.nofield);\n")

(* Context names resolve: a requirement naming a context the params line
   did not declare refuses [PASC-P5-E002] at the use. (A bare [Ctx.Tx...]
   head never reaches resolution — the bridge only routes [Context.*]
   dotted requirements, refusing anything else as E010.) *)
let test_context_undeclared_refuses _ =
  let src =
    {|program CtxProbe;
params Ctx
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  accept
end.|}
  in
  let out = compile src in
  assert_equal ~msg:"context: no artifacts" None out.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Diag.t) ->
        d.Diag.severity = Diag.Error && String.equal d.Diag.code "PASC-P5-E002")
      out.Compile.diagnostics
  in
  assert_bool "context: E002 present" (matching <> []);
  assert_bool "context: E002 at the require use"
    (List.exists
       (fun (d : Diag.t) -> primary_line "context" d = 4)
       matching)

(* CountUnique set names refuse. *)
let test_set_name_undeclared_refuses _ =
  assert_refuses ~label:"set name" ~code:"PASC-P5-E004" ~line:5
    {|program SetProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in NoSuchSet) >= 2;
  accept
end.|}

(* Set literal members refuse (FAM-2). *)
let test_set_member_undeclared_refuses _ =
  let src =
    {|program SetMemberProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(alice, "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}
  in
  assert_undeclared_refuses ~label:"set member" ~line:4 ~name:"alice" src

(* Sha256 digest of an undeclared name refuses (FAM-2). *)
let test_digest_undeclared_refuses _ =
  let src =
    shell ""
      "  require Context.Redeemer.Sha256(secret);\n"
  in
  assert_undeclared_refuses ~label:"digest" ~line:4 ~name:"secret" src

(* OwnHashIs expected credential refuses (FAM-2). *)
let test_own_hash_expected_undeclared_refuses _ =
  let src =
    shell "purpose spending\n" "  require Context.OwnHashIs(owner);\n"
  in
  assert_undeclared_refuses ~label:"OwnHashIs" ~line:5 ~name:"owner" src

(* Withdraws credential refuses (FAM-2). *)
let test_withdraws_cred_undeclared_refuses _ =
  let src =
    shell "purpose rewarding\n" "  require Context.Tx.WithdrawsFrom(credz);\n"
  in
  assert_undeclared_refuses ~label:"WithdrawsFrom" ~line:5 ~name:"credz" src

(* R2 lane (review B1, 2026-11-03) — AuthoritySpent TxId operand law
   (PAS-11 amended: the TxId is a quoted 64-hex literal). A bare name is
   never raw-spelling bytes: undeclared non-hex refuses E010 naming the
   identifier; undeclared hex-alphabet refuses E005 (quote it); a declared
   PaymentKeyHash const resolves to 28 bytes, so it refuses E010 (not
   the 32-byte TxId); the quoted 64-hex twin compiles warning-free.
   Resolution runs before optimization, so every cell holds at default
   and at -O 1. *)

let txid_shell txid_src =
  Printf.sprintf
    {|program TxidProbe;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent(%s, 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.|} txid_src

let test_txid_undeclared_name_refuses _ =
  refuses_at_both_levels ~label:"TxId(mytxid)" ~code:"PASC-P5-E010" ~line:5
    (txid_shell "mytxid");
  let out = compile (txid_shell "mytxid") in
  assert_bool "TxId(mytxid): names the identifier"
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:"mytxid" d.Diag.message)
       out.Compile.diagnostics)

let test_txid_unquoted_hex_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  refuses_at_both_levels ~label:"TxId(hex64)" ~code:"PASC-P5-E005" ~line:5
    (txid_shell hex64);
  let out = compile (txid_shell hex64) in
  assert_bool "TxId(hex64): says to quote it"
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:"quote" d.Diag.message)
       out.Compile.diagnostics)

let test_txid_declared_const_refuses _ =
  let src =
    Printf.sprintf
      {|program TxidConstProbe;
params Context
purpose minting
const tx: PaymentKeyHash = "%s";
begin
  require Context.Tx.AuthoritySpent(tx, 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.|}
      "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
  in
  refuses_at_both_levels ~label:"TxId(const)" ~code:"PASC-P5-E010" ~line:6
    src;
  let out = compile src in
  assert_bool "TxId(const): names the constant and the 32-byte law"
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:"\"tx\"" d.Diag.message
         && contains ~sub:"32-byte" d.Diag.message)
       out.Compile.diagnostics)

(* R2 lane (review B2, 2026-11-03) — Sha256 digest of an undeclared
   hex-alphabet name refuses E005 (quote it or declare a constant),
   like the asset slots; WP2 F1 (FAM-2, user decision 2026-11-03):
   non-hex names refuse E028 (cell "digest refuses E028" above).
   The odd-length case refuses here, naming the identifier, instead
   of the generic downstream E022. Resolution runs before
   optimization: every cell holds at default and at -O 1. *)

let digest_shell digest_src =
  Printf.sprintf
    {|program DigestProbe;
params Context
begin
  require Context.Redeemer.Sha256(%s);
  accept
end.|} digest_src

let assert_digest_hex_refuses ~label ~name src line =
  refuses_at_both_levels ~label ~code:"PASC-P5-E005" ~line src;
  let out = compile src in
  assert_bool (label ^ ": names the identifier")
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:("\"" ^ name ^ "\"") d.Diag.message)
       out.Compile.diagnostics);
  assert_bool (label ^ ": says to quote it or declare a constant")
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:"quoted" d.Diag.message
         && contains ~sub:"declared constant" d.Diag.message)
       out.Compile.diagnostics)

let test_digest_hex8_refuses _ =
  assert_digest_hex_refuses ~label:"digest(deadbeef)" ~name:"deadbeef"
    (digest_shell "deadbeef") 4

let test_digest_hex4_refuses _ =
  assert_digest_hex_refuses ~label:"digest(cafe)" ~name:"cafe"
    (digest_shell "cafe") 4

let test_digest_odd_hex_refuses _ =
  let src = digest_shell "abc" in
  assert_digest_hex_refuses ~label:"digest(abc)" ~name:"abc" src 4;
  let out = compile src in
  assert_bool "digest(abc): no generic E022"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E022")
          out.Compile.diagnostics))

let test_digest_hex64_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_digest_hex_refuses ~label:"digest(hex64)" ~name:hex64
    (digest_shell hex64) 4

let test_digest_case_hex_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  let src =
    Printf.sprintf
      {|program CaseDigestProbe;
params Context
type Action = (Guess, Cancel);
begin
  case Context.Redeemer of
    Guess: begin require Context.Redeemer.Sha256(%s); accept end;
    Cancel: begin require Context.Tx.SignedBy("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"); accept end
  end
end.|} hex64
  in
  assert_digest_hex_refuses ~label:"digest(case hex64)" ~name:hex64 src 6

let test_txid_quoted_compiles _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  List.iter
    (fun level ->
      let out =
        match level with
        | None -> compile (txid_shell ("\"" ^ hex64 ^ "\""))
        | Some requested_optimization ->
            P.compile_source_with ~requested_optimization
              (txid_shell ("\"" ^ hex64 ^ "\""))
      in
      assert_bool "TxId(quoted): no error"
        (not (Diag.has_error out.Compile.diagnostics));
      assert_bool "TxId(quoted): no E028 refusal"
        (not
           (List.exists
              (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E028")
              out.Compile.diagnostics));
      assert_bool "TxId(quoted): artifact present"
        (out.Compile.artifacts <> None))
    [ None; Some Opt.O1 ]

let () =
  run_test_tt_main
    ("test-undeclared-ident-atoms"
    >::: [
           "SignedBy(owner) refuses E028 naming it"
           >:: test_signed_by_undeclared_refuses;
           "SignedBy(owner) rejects the teaching signatory"
           >:: test_signed_by_undeclared_rejects_teaching_signatory;
           "56-hex ident still E005"
           >:: test_hex_shaped_undeclared_refuses;
           "declared const: no diagnostics"
           >:: test_declared_const_no_warning;
           "quoted literal: no diagnostics"
           >:: test_quoted_literal_no_warning;
           "asset symbol refuses E028"
           >:: test_asset_symbol_undeclared_refuses;
           "int deadline refuses E005"
           >:: test_int_undeclared_refuses;
           "datum field refuses E023"
           >:: test_datum_field_undeclared_refuses;
           "context refuses E002"
           >:: test_context_undeclared_refuses;
           "set name refuses E004"
           >:: test_set_name_undeclared_refuses;
           "set member refuses E028"
           >:: test_set_member_undeclared_refuses;
           "digest refuses E028"
           >:: test_digest_undeclared_refuses;
           "OwnHashIs expected refuses E028"
           >:: test_own_hash_expected_undeclared_refuses;
           "WithdrawsFrom cred refuses E028"
           >:: test_withdraws_cred_undeclared_refuses;
           "TxId(mytxid) refuses E010 naming it"
           >:: test_txid_undeclared_name_refuses;
           "TxId(unquoted hex64) refuses E005 (quote it)"
           >:: test_txid_unquoted_hex_refuses;
           "TxId(declared const) refuses E010 (not 32 bytes)"
           >:: test_txid_declared_const_refuses;
           "TxId(quoted hex64) compiles clean"
           >:: test_txid_quoted_compiles;
           "digest hex8 refuses E005"
           >:: test_digest_hex8_refuses;
           "digest hex4 refuses E005"
           >:: test_digest_hex4_refuses;
           "digest odd hex refuses E005 naming it"
           >:: test_digest_odd_hex_refuses;
           "digest hex64 refuses E005"
           >:: test_digest_hex64_refuses;
           "digest hex64 in case arm refuses E005"
           >:: test_digest_case_hex_refuses;
         ])
