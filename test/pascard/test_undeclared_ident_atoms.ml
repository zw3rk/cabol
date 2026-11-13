(* FAM-1 forward surface (locked): undeclared identifiers stay a located
   refusal, with locked codes. Key/int slots that exist on locked pin the
   locked refusal; retired-route-only positions (mint/value/hash/dispatch/
   set/context slots) pin the PASC-SURFACE-RETIRED refusal of the old
   shell. No producer of the P1 [PASC-P5-W001] teaching-atom warning
   remains. Through the public [Pascard] facade.

   Locked mapping (probed against the product route):
   - [SignedBy(ctx.TxInfo, owner)] with [owner] undeclared: [PASC-EP-E008]
     "'owner' is not bound here (declared script parameters: ctx)".
   - Undeclared deadline operand: [PASC-EP-E008] at the use.
   - Quoted literal in a key slot: [PASC-EP-E002] (not an expression).
   - Bare 56-hex in a key slot: [PASC-EP-E002] at the use.
   - Unknown datum field [Dd.nofield]: [PASC-EP-E008]
     "record D has no field 'nofield'".
   - Declared [PaymentKeyHash('hex')] consts compile warning-free. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

let compile src = P.compile_source src

let primary_line label (d : Diag.t) =
  match d.Diag.primary with
  | None -> assert_failure (label ^ ": diagnostic missing primary span")
  | Some loc -> loc.Diag.line_start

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

(** [decls] is inserted verbatim after the params line ("" or ending with
    "\n"); the first body line is then deterministic for line asserts. *)
let shell decls body =
  Printf.sprintf
    {|program UndeclaredProbe;
params Context
%sbegin
%s  accept
end.|} decls body

(** Locked self-contained shell: the body sits on line 13. [decls] is
    inserted verbatim after the params line. *)
let locked_shell ?(decls = "") body =
  Printf.sprintf
    {|program LockedProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
%s
var
  SpendScript: PlutusV3.SpendingScript;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

%s  accept
end.|} decls body

(** Locked shell with an inline datum record: the body sits on line 22. *)
let locked_datum_shell body =
  Printf.sprintf
    {|program LockedDatumProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

type
  D = record
    beneficiary: PaymentKeyHash;
  end;

var
  SpendScript: PlutusV3.SpendingScript;
  Dd: D;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  Dd :=
    SpendScript.Datum as D;

%s  accept
end.|} body

(** Retired-route-only position: the old shell is refused at the product
    route with exactly one PASC-SURFACE-RETIRED error at 1:1. *)
let assert_retired ~label src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": retired artifacts=None") None
    out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one retire error") 1
    (List.length errors);
  let diag = List.hd errors in
  assert_equal ~msg:(label ^ ": retire code") "PASC-SURFACE-RETIRED"
    diag.Diag.code;
  assert_equal ~msg:(label ^ ": retire line") 1 (primary_line label diag)

(** Locked unbound name: [PASC-EP-E008] at both levels, naming it. *)
let assert_locked_unbound ~label ~line ~name src =
  refuses_at_both_levels ~label ~code:"PASC-EP-E008" ~line src;
  let out = compile src in
  assert_bool (label ^ ": names the identifier")
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:("'" ^ name ^ "'") d.Diag.message)
       out.Compile.diagnostics)

let test_signed_by_undeclared_refuses _ =
  assert_locked_unbound ~label:"SignedBy(owner)" ~line:13 ~name:"owner"
    (locked_shell "  require(SignedBy(ctx.TxInfo, owner));\n")

(* The historical teaching signatory is still refused on locked. *)
let test_signed_by_undeclared_rejects_teaching_signatory _ =
  let out = compile (locked_shell "  require(SignedBy(ctx.TxInfo, owner));\n") in
  assert_equal ~msg:"SignedBy(owner): no artifacts" None
    out.Compile.artifacts;
  assert_bool "SignedBy(owner): E008 present"
    (List.exists
       (fun (d : Diag.t) ->
         d.Diag.severity = Diag.Error
         && String.equal d.Diag.code "PASC-EP-E008")
       out.Compile.diagnostics)

(* Bare 56-hex in a key slot is not a literal on locked: parse error. *)
let test_hex_shaped_undeclared_refuses _ =
  refuses_at_both_levels ~label:"56-hex ident" ~code:"PASC-EP-E002" ~line:13
    (locked_shell
       "  require(SignedBy(ctx.TxInfo, 82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b));\n")

(* Declared PaymentKeyHash('hex') consts compile warning-free on locked. *)
let test_declared_const_no_warning _ =
  let src =
    locked_shell
      ~decls:
        "const\n\
        \  ben: PaymentKeyHash =\n\
        \    PaymentKeyHash('82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b');\n\n"
      "  require(SignedBy(ctx.TxInfo, ben));\n"
  in
  let out = compile src in
  assert_bool "declared const compiles"
    (not (Diag.has_error out.Compile.diagnostics));
  assert_bool "declared const: artifact present"
    (out.Compile.artifacts <> None);
  assert_bool "declared const: no E008 refusal"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
          out.Compile.diagnostics))

(* Quoted literals are not key expressions on locked (LD-P3). *)
let test_quoted_literal_refuses _ =
  refuses_at_both_levels ~label:"quoted literal" ~code:"PASC-EP-E002"
    ~line:13
    (locked_shell
       "  require(SignedBy(ctx.TxInfo, \"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\"));\n")

(* Mint slots have no locked equivalent: the old shell retires. *)
let test_asset_symbol_undeclared_refuses _ =
  assert_retired ~label:"currency symbol"
    (shell ""
       "  require Context.Tx.MintsAssetAtLeast(sym, \"544f4b454e\", 1);\n")

(* Int slots refuse on locked. *)
let test_int_undeclared_refuses _ =
  assert_locked_unbound ~label:"deadline" ~line:13 ~name:"noday"
    (locked_shell "  require(StartsAtOrAfter(ctx.TxInfo.Validity, noday));\n")

(* Unknown datum fields refuse on locked, naming the record and field. *)
let test_datum_field_undeclared_refuses _ =
  let src =
    locked_datum_shell "  require(SignedBy(ctx.TxInfo, Dd.nofield));\n"
  in
  refuses_at_both_levels ~label:"Dd.nofield" ~code:"PASC-EP-E008" ~line:22
    src;
  let out = compile src in
  assert_bool "Dd.nofield: names the record and field"
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:"record D has no field 'nofield'" d.Diag.message)
       out.Compile.diagnostics)

(* Old context-name routing retired with the canonical route. *)
let test_context_undeclared_refuses _ =
  assert_retired ~label:"context"
    {|program CtxProbe;
params Ctx
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  accept
end.|}

(* CountUnique/set-of retired with the canonical route (LD-P2). *)
let test_set_name_undeclared_refuses _ =
  assert_retired ~label:"set name"
    {|program SetProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in NoSuchSet) >= 2;
  accept
end.|}

(* Set literals retired with the canonical route (LD-P2). *)
let test_set_member_undeclared_refuses _ =
  assert_retired ~label:"set member"
    {|program SetMemberProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(alice, "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}

(* Sha256 has no locked primitive: the old shell retires. *)
let test_digest_undeclared_refuses _ =
  assert_retired ~label:"digest"
    (shell "" "  require Context.Redeemer.Sha256(secret);\n")

(* Own-hash reads have no locked primitive: the old shell retires. *)
let test_own_hash_expected_undeclared_refuses _ =
  assert_retired ~label:"OwnHashIs"
    (shell "purpose spending\n" "  require Context.OwnHashIs(owner);\n")

(* Withdraws credential reads have no locked equivalent: retire. *)
let test_withdraws_cred_undeclared_refuses _ =
  assert_retired ~label:"WithdrawsFrom"
    (shell "purpose rewarding\n" "  require Context.Tx.WithdrawsFrom(credz);\n")

(* Mint traversal retired with the canonical route: the AuthoritySpent /
   MintsExactlyOne shells below pin the product-route retirement. *)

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
  assert_retired ~label:"TxId(mytxid)" (txid_shell "mytxid")

let test_txid_unquoted_hex_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_retired ~label:"TxId(hex64)" (txid_shell hex64)

let test_txid_declared_const_refuses _ =
  assert_retired ~label:"TxId(const)"
    {|program TxidConstProbe;
params Context
purpose minting
const tx: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
begin
  require Context.Tx.AuthoritySpent(tx, 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.|}

(* Sha256 has no locked primitive: every digest shell below pins the
   product-route retirement. *)

let digest_shell digest_src =
  Printf.sprintf
    {|program DigestProbe;
params Context
begin
  require Context.Redeemer.Sha256(%s);
  accept
end.|} digest_src

let test_digest_hex8_refuses _ =
  assert_retired ~label:"digest(deadbeef)" (digest_shell "deadbeef")

let test_digest_hex4_refuses _ =
  assert_retired ~label:"digest(cafe)" (digest_shell "cafe")

let test_digest_odd_hex_refuses _ =
  assert_retired ~label:"digest(abc)" (digest_shell "abc")

let test_digest_hex64_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_retired ~label:"digest(hex64)" (digest_shell hex64)

let test_digest_case_hex_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_retired ~label:"digest(case hex64)"
    (Printf.sprintf
       {|program CaseDigestProbe;
params Context
type Action = (Guess, Cancel);
begin
  case Context.Redeemer of
    Guess: begin require Context.Redeemer.Sha256(%s); accept end;
    Cancel: begin require Context.Tx.SignedBy("070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"); accept end
  end
end.|} hex64)

let test_txid_quoted_compiles _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_retired ~label:"TxId(quoted)" (txid_shell ("\"" ^ hex64 ^ "\""))

let () =
  run_test_tt_main
    ("test-undeclared-ident-atoms"
    >::: [
           "SignedBy(owner) refuses E008 naming it"
           >:: test_signed_by_undeclared_refuses;
           "SignedBy(owner) rejects the teaching signatory"
           >:: test_signed_by_undeclared_rejects_teaching_signatory;
           "56-hex ident refuses E002"
           >:: test_hex_shaped_undeclared_refuses;
           "declared const: no diagnostics"
           >:: test_declared_const_no_warning;
           "quoted literal refuses E002"
           >:: test_quoted_literal_refuses;
           "asset symbol shell retires"
           >:: test_asset_symbol_undeclared_refuses;
           "int deadline refuses E008"
           >:: test_int_undeclared_refuses;
           "datum field refuses E008 naming it"
           >:: test_datum_field_undeclared_refuses;
           "context shell retires"
           >:: test_context_undeclared_refuses;
           "set name shell retires"
           >:: test_set_name_undeclared_refuses;
           "set member shell retires"
           >:: test_set_member_undeclared_refuses;
           "digest shell retires"
           >:: test_digest_undeclared_refuses;
           "OwnHashIs shell retires"
           >:: test_own_hash_expected_undeclared_refuses;
           "WithdrawsFrom shell retires"
           >:: test_withdraws_cred_undeclared_refuses;
           "TxId(mytxid) shell retires"
           >:: test_txid_undeclared_name_refuses;
           "TxId(unquoted hex64) shell retires"
           >:: test_txid_unquoted_hex_refuses;
           "TxId(declared const) shell retires"
           >:: test_txid_declared_const_refuses;
           "TxId(quoted hex64) shell retires"
           >:: test_txid_quoted_compiles;
           "digest hex8 shell retires"
           >:: test_digest_hex8_refuses;
           "digest hex4 shell retires"
           >:: test_digest_hex4_refuses;
           "digest odd hex shell retires"
           >:: test_digest_odd_hex_refuses;
           "digest hex64 shell retires"
           >:: test_digest_hex64_refuses;
           "digest hex64 in case arm shell retires"
           >:: test_digest_case_hex_refuses;
         ])
