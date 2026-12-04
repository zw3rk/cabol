(* Lane 49 P1 + WP2 F1 (FAM-2, user decision 2026-11-03) — undeclared
   identifiers in key-hash slots are a located refusal, not silence and
   no longer a teaching atom.

   Lane 88 r22: every older-route spelling — admissions and precise
   located codes alike — refuses at the product route with the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked surface (one
   retire-pin per old spelling,
   [assert_cli_retired]/[assert_source_retires]). Every behavior with a
   locked spelling keeps its assertion on the locked twin (flat code →
   locked code noted inline); behaviors with no locked spelling retire
   the same way:

   - bare undeclared names (key slots, int slots, digest): flat
     [PASC-P5-E028] → locked [PASC-EP-E008] (int slots already refused
     [PASC-P5-E005] on the flat route; locked refuses [PASC-EP-E008]).
   - digit-leading 56-hex idents: the locked lexer splits leading
     digits (int token + ident), so the locked refusal is the parse
     error [PASC-EP-E002] (flat [PASC-P5-E005] → locked [PASC-EP-E002]).
   - hex-alphabet digest names: flat [PASC-P5-E005] → locked
     [PASC-EP-E008].
   - datum fields: flat [PASC-P5-E023] → locked [PASC-EP-E008].
   - context names: flat [PASC-P5-E002] → locked [PASC-EP-E008].
   - TxId operands: flat [PASC-P5-E010] → locked [PASC-EP-E008]
     (quoted-literal law); the 32-byte-law message detail has no locked
     equivalent.
   - accept-not-terminal: [PASC-P5-E012] → locked [PASC-EP-E007].
   - no locked spelling (all retire): quoted key literals (locked takes only
     [PaymentKeyHash('...')] consts or declared key constants);
     [MintsAssetAtLeast] currency symbols, [CountUnique] set names, set
     members, [OwnHashIs], [WithdrawsFrom] (the locked surface knows
     exactly SignedBy, StartsAtOrAfter, StartsAfter,
     ValuePaidToAtLeast, MintsExactlyOne, AuthoritySpent, Sha256,
     RewardCredIs and Sha256Of); case-arm nesting.

   Locked legs run through the public [Pascard] facade; retire-pins
   run through the product CLI and [Pascard.compile_source]. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module P = Cabol_pascard.Pascard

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

(* Lane 88 r22: [src] is an older-route program. It must refuse at
   the public CLI with the single located 1:1 [PASC-SURFACE-RETIRED]
   naming the locked surface, and produce no artifact. *)
let retired_code = "PASC-SURFACE-RETIRED"

let cli_path () =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when p <> "" && Sys.file_exists p -> p
  | _ ->
      let rec loop directory =
        if Sys.file_exists (Filename.concat directory "dune-project") then
          directory
        else
          let parent = Filename.dirname directory in
          if parent = directory then
            failwith
              "PASCARD_PUBLIC_CLI unset and project root not found — run \
               via @test/pascard/runtest"
          else loop parent
      in
      let root = loop (Filename.dirname Sys.executable_name) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else
        failwith
          "PASCARD_PUBLIC_CLI unset and pascard_main.exe not built — run \
           via @test/pascard/runtest"

(* Lane 88 r22: [src] is a non-locked program, so the product CLI
   reports the single located retirement diagnostic — never a precise
   older-route code. *)
let assert_cli_retired ~label src =
  let cli = cli_path () in
  let src_path = Filename.temp_file "undeclared_retired" ".pascard" in
  let oc = open_out_bin src_path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc src);
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let uplc_path = Filename.temp_file "undeclared_retired" ".uplc" in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let map_path = uplc_path ^ ".map" in
      (try Sys.remove map_path with Sys_error _ -> ());
      let out_path = Filename.temp_file "undeclared_retired" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >%s 2>&1" (Filename.quote cli)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log =
        let ic = open_in_bin out_path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (try Sys.remove out_path with Sys_error _ -> ());
      let no_uplc = not (Sys.file_exists uplc_path) in
      let no_map = not (Sys.file_exists map_path) in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove map_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log) (no_uplc && no_map);
      assert_bool
        (label ^ ": must carry [" ^ retired_code ^ "], got: " ^ log)
        (contains ~sub:("[" ^ retired_code ^ "]") log);
      assert_bool
        (label ^ ": located at 1:1, got: " ^ log)
        (contains ~sub:":1:1:" log);
      assert_bool
        (label ^ ": names the locked surface, got: " ^ log)
        (contains ~sub:"locked surface" log))

(* Lane 88 r22: [src] is an older-route program. It refuses at
   [P.compile_source] with exactly the single located retirement
   diagnostic and no artifact. *)
let assert_source_retires ~label src =
  let out = compile src in
  assert_equal ~msg:(label ^ ": no artifacts") None out.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  let first = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retired_code first.Diag.code;
  (match first.Diag.primary with
  | None -> assert_failure (label ^ ": retirement diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line_start") 1
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": primary line_end") 1 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": primary col_start") 1 loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": primary col_end") 2 loc.Diag.col_end)

(** Locked refusal content: [PASC-EP-E008] names the identifier in
    single quotes (the flat route used double quotes).
    Resolution runs before optimization, so every cell holds at default
    and at [-O 1]. The flat declare-const/PAS-08 guidance has no locked
    equivalent; the locked message names the identifier. *)
let assert_locked_undeclared_refuses ~label ~line ~name src =
  refuses_at_both_levels ~label ~code:"PASC-EP-E008" ~line src;
  let out = compile src in
  assert_bool (label ^ ": names the identifier")
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:("'" ^ name ^ "'") d.Diag.message)
       out.Compile.diagnostics)

(** [decls] is inserted verbatim after the params line ("" or ending with
    "\n"); the first body line is then deterministic for line asserts. *)
let shell decls body =
  Printf.sprintf
    {|program UndeclaredProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
%sbegin
%s  accept
end.|} decls body

(* Census bad05: SignedBy(owner) with owner undeclared. Lane 88 r22:
   the older-route spelling retires; the locked twin follows. *)
let bad_owner_src =
  {|program UndeclaredProbe;
params Context
begin
  require Context.Tx.SignedBy(owner);
  accept
end.|}

let locked_bad_owner_src =
  shell "" "  require(SignedBy(ctx.TxInfo, owner));\n"

let test_signed_by_undeclared_refuses _ =
  assert_locked_undeclared_refuses ~label:"SignedBy(owner)" ~line:6
    ~name:"owner" locked_bad_owner_src

let test_signed_by_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E028 at 4:31
     in r10). *)
  assert_cli_retired ~label:"SignedBy(owner) older route" bad_owner_src

(* The historical teaching signatory never compiles on either route. *)
let test_signed_by_undeclared_rejects_teaching_signatory _ =
  let out = compile locked_bad_owner_src in
  assert_equal ~msg:"SignedBy(owner): no artifacts" None
    out.Compile.artifacts;
  assert_bool "SignedBy(owner): E008 present"
    (List.exists
       (fun (d : Diag.t) ->
         d.Diag.severity = Diag.Error
         && String.equal d.Diag.code "PASC-EP-E008")
       out.Compile.diagnostics)

(* Hex-shaped undeclared names still refuse. The locked lexer splits a
   digit-leading hex run (int token + ident), so the locked refusal is
   the parse error [PASC-EP-E002] (flat [PASC-P5-E005] → locked
   [PASC-EP-E002]). *)
let hex_shaped_src =
  {|program UndeclaredProbe;
params Context
begin
  require Context.Tx.SignedBy(82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b);
  accept
end.|}

let locked_hex_shaped_src =
  shell ""
    "  require(SignedBy(ctx.TxInfo, 82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b));\n"

let test_hex_shaped_undeclared_refuses _ =
  assert_refuses ~label:"56-hex ident" ~code:"PASC-EP-E002" ~line:6
    locked_hex_shaped_src

let test_hex_shaped_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 4:31
     in r10). *)
  assert_cli_retired ~label:"56-hex ident older route" hex_shaped_src

(* Declared consts stay warning-free on the locked route (r13: with
   the Spending cast the signer leg needs). *)
let test_declared_const_no_warning _ =
  let src =
    Printf.sprintf
      {|program DeclaredProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, ben));
  accept
end.|}
      "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
  in
  let out = compile src in
  assert_bool "declared const compiles" (not (Diag.has_error out.Compile.diagnostics));
  assert_bool "declared const: no E008 refusal"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
          out.Compile.diagnostics))

let declared_const_old_src =
  Printf.sprintf
    {|program DeclaredProbe;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.|}
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

(* Lane 88 r22: the declared-const older spelling retires (admitted
   with an artifact while disarmed). *)
let test_declared_const_older_route_retired _ =
  assert_source_retires ~label:"declared const older route"
    declared_const_old_src

(* Lane 88 r22 (FAM-1, no locked spelling): quoted key literals retire
   — the locked surface takes only [PaymentKeyHash('...')] consts or
   declared key constants (admitted on the older route while
   disarmed). *)
let test_quoted_literal_no_locked_spelling_flagged _ =
  assert_source_retires ~label:"quoted literal older route"
    {|program UndeclaredProbe;
params Context
begin
  require Context.Tx.SignedBy("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b");
  accept
end.|}

(* Lane 88 r22 (FAM-1, no locked spelling): asset symbol/token slots.
   The locked surface has no [MintsAssetAtLeast] predicate (it knows
   exactly SignedBy, StartsAtOrAfter, StartsAfter, ValuePaidToAtLeast,
   MintsExactlyOne, AuthoritySpent, Sha256, RewardCredIs and Sha256Of).
   The older-route spelling retires (was precise E028 at 4:40 in
   r10). *)
let test_asset_symbol_no_locked_spelling_flagged _ =
  assert_cli_retired ~label:"currency symbol older route"
    {|program UndeclaredProbe;
params Context
begin
  require Context.Tx.MintsAssetAtLeast(sym, "544f4b454e", 1);
  accept
end.|}

(* Int slots refuse. *)
let int_slot_old_src =
  {|program UndeclaredProbe;
params Context
begin
  require Context.Validity.StartsAtOrAfter(noday);
  accept
end.|}

let test_int_undeclared_refuses _ =
  assert_locked_undeclared_refuses ~label:"deadline" ~line:6 ~name:"noday"
    (shell "" "  require(StartsAtOrAfter(ctx.TxInfo.Validity, noday));\n")

let test_int_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 4:44
     in r10). *)
  assert_cli_retired ~label:"deadline older route" int_slot_old_src

(* Datum fields refuse. *)
let datum_field_old_src =
  {|program UndeclaredProbe;
params Context
type D record
  beneficiary: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.nofield);
  accept
end.|}

let locked_datum_field_src =
  {|program DatumProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.nofield));
  accept
end.|}

let test_datum_field_undeclared_refuses _ =
  assert_locked_undeclared_refuses ~label:"Datum.nofield" ~line:18
    ~name:"nofield" locked_datum_field_src

let test_datum_field_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E023 at 7:37
     in r10). *)
  assert_cli_retired ~label:"Datum.nofield older route" datum_field_old_src

(* Context names resolve: a requirement naming a context the params line
   did not declare refuses on the locked route with [PASC-EP-E008]
   (flat [PASC-P5-E002] → locked [PASC-EP-E008]). *)
let context_old_src =
  {|program CtxProbe;
params Ctx
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  accept
end.|}

let locked_context_src =
  Printf.sprintf
    {|program CtxProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  owner: PaymentKeyHash =
    PaymentKeyHash('%s');
begin
  require(SignedBy(Context.TxInfo, owner));
  accept
end.|}
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let test_context_undeclared_refuses _ =
  assert_locked_undeclared_refuses ~label:"context" ~line:9 ~name:"Context"
    locked_context_src

let test_context_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E002 at 2:8
     in r10). *)
  assert_cli_retired ~label:"context older route" context_old_src

(* Lane 88 r22 (FAM-1, no locked spelling): CountUnique set names. The
   locked surface has no bounded sets or [CountUnique]. The older-route
   spelling retires (was precise E004 at 5:59 in r10). *)
let test_set_name_no_locked_spelling_flagged _ =
  assert_cli_retired ~label:"set name older route"
    {|program SetProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in NoSuchSet) >= 2;
  accept
end.|}

(* Lane 88 r22 (FAM-1, no locked spelling): set literal members. The
   locked surface has no [set(...)] syntax. The older-route spelling
   retires (was precise E028 at 4:40 in r10). *)
let test_set_member_no_locked_spelling_flagged _ =
  assert_cli_retired ~label:"set member older route"
    {|program SetMemberProbe;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const Authorizers: AuthorizerSet = set(alice, "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3");
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}

(* Sha256 digest of an undeclared name refuses. *)
let digest_old_src =
  {|program DigestProbe;
params Context
begin
  require Context.Redeemer.Sha256(secret);
  accept
end.|}

let test_digest_undeclared_refuses _ =
  assert_locked_undeclared_refuses ~label:"digest" ~line:6 ~name:"secret"
    (shell "" "  require(Sha256(ctx.TxInfo, secret));\n")

let test_digest_undeclared_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E028 at 4:35
     in r10). *)
  assert_cli_retired ~label:"digest older route" digest_old_src

(* Lane 88 r22 (FAM-1, no locked spelling): OwnHashIs expected
   credential. The locked surface has no [OwnHashIs] predicate. The
   older-route spelling retires (was precise E028 at 5:29 in r10). *)
let test_own_hash_expected_no_locked_spelling_flagged _ =
  assert_cli_retired ~label:"OwnHashIs older route"
    {|program UndeclaredProbe;
params Context
purpose spending
begin
  require Context.OwnHashIs(owner);
  accept
end.|}

(* Lane 88 r22 (FAM-1, no locked spelling): Withdraws credential. The
   locked surface has no [WithdrawsFrom] predicate. The older-route
   spelling retires (was precise E028 at 5:36 in r10). *)
let test_withdraws_cred_no_locked_spelling_flagged _ =
  assert_cli_retired ~label:"WithdrawsFrom older route"
    {|program UndeclaredProbe;
params Context
purpose rewarding
begin
  require Context.Tx.WithdrawsFrom(credz);
  accept
end.|}

(* R2 lane (review B1, 2026-11-03) — AuthoritySpent TxId operand law.
   Locked twin: a bare name refuses with [PASC-EP-E008] naming the
   quoted-literal law (flat [PASC-P5-E010] → locked [PASC-EP-E008]).
   Resolution runs before optimization, so every cell holds at default
   and at -O 1. *)

let txid_shell txid_src =
  Printf.sprintf
    {|program TxidProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, %s, 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_src

let txid_old_shell txid_src =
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
  refuses_at_both_levels ~label:"TxId(mytxid)" ~code:"PASC-EP-E008" ~line:10
    (txid_shell "mytxid");
  let out = compile (txid_shell "mytxid") in
  assert_bool "TxId(mytxid): names the quoted-literal law"
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:"quoted" d.Diag.message)
       out.Compile.diagnostics)

let test_txid_undeclared_name_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E010 at 5:37
     in r10). *)
  assert_cli_retired ~label:"TxId(mytxid) older route"
    (txid_old_shell "mytxid")

let test_txid_unquoted_hex_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  refuses_at_both_levels ~label:"TxId(hex64)" ~code:"PASC-EP-E008" ~line:10
    (txid_shell hex64);
  let out = compile (txid_shell hex64) in
  assert_bool "TxId(hex64): says to quote it"
    (List.exists
       (fun (d : Diag.t) -> contains ~sub:"quote" d.Diag.message)
       out.Compile.diagnostics)

let test_txid_unquoted_hex_retired _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  (* Lane 88 r22: the older spelling retires (was precise E005 at
     5:37 in r10). *)
  assert_cli_retired ~label:"TxId(hex64) older route" (txid_old_shell hex64)

let txid_const_old_src =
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

let locked_txid_const_src =
  Printf.sprintf
    {|program TxidConstProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
const
  tx: PaymentKeyHash =
    PaymentKeyHash('%s');
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, tx, 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}
    "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

(* A declared PaymentKeyHash const resolves to 28 known bytes, so lane
   88 r21 (ADDENDUM 12 (8)) refuses it with the new PASC-EP-E015 naming
   the const (was PASC-EP-E008 under the quoted-literal-only rule). *)
let test_txid_declared_const_refuses _ =
  refuses_at_both_levels ~label:"TxId(const)" ~code:"PASC-EP-E015" ~line:13
    locked_txid_const_src

let test_txid_declared_const_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E010 at 6:37
     in r10). *)
  assert_cli_retired ~label:"TxId(const) older route" txid_const_old_src

(* R2 lane (review B2, 2026-11-03) — Sha256 digest of an undeclared
   hex-alphabet name: flat [PASC-P5-E005] → locked [PASC-EP-E008].
   Non-hex names refuse the same way. Resolution runs before
   optimization: every cell holds at default and at -O 1. *)

let digest_shell digest_src =
  Printf.sprintf
    {|program DigestProbe;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, %s));
  accept
end.|} digest_src

let digest_old_shell digest_src =
  Printf.sprintf
    {|program DigestProbe;
params Context
begin
  require Context.Redeemer.Sha256(%s);
  accept
end.|} digest_src

let assert_locked_digest_hex_refuses ~label ~name src line =
  refuses_at_both_levels ~label ~code:"PASC-EP-E008" ~line src;
  let out = compile src in
  assert_bool (label ^ ": names the identifier")
    (List.exists
       (fun (d : Diag.t) ->
         contains ~sub:("'" ^ name ^ "'") d.Diag.message)
       out.Compile.diagnostics)

let test_digest_hex8_refuses _ =
  assert_locked_digest_hex_refuses ~label:"digest(deadbeef)" ~name:"deadbeef"
    (digest_shell "deadbeef") 6

let test_digest_hex8_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 4:35
     in r10). *)
  assert_cli_retired ~label:"digest(deadbeef) older route"
    (digest_old_shell "deadbeef")

let test_digest_hex4_refuses _ =
  assert_locked_digest_hex_refuses ~label:"digest(cafe)" ~name:"cafe"
    (digest_shell "cafe") 6

let test_digest_hex4_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 4:35
     in r10). *)
  assert_cli_retired ~label:"digest(cafe) older route"
    (digest_old_shell "cafe")

let test_digest_odd_hex_refuses _ =
  let src = digest_shell "abc" in
  assert_locked_digest_hex_refuses ~label:"digest(abc)" ~name:"abc" src 6;
  let out = compile src in
  assert_bool "digest(abc): no generic E022"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E022")
          out.Compile.diagnostics))

let test_digest_odd_hex_retired _ =
  (* Lane 88 r22: the older spelling retires (was precise E005 at 4:35
     in r10). *)
  assert_cli_retired ~label:"digest(abc) older route" (digest_old_shell "abc")

let test_digest_hex64_refuses _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_locked_digest_hex_refuses ~label:"digest(hex64)" ~name:hex64
    (digest_shell hex64) 6

let test_digest_hex64_retired _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  (* Lane 88 r22: the older spelling retires (was precise E005 at
     4:35 in r10). *)
  assert_cli_retired ~label:"digest(hex64) older route"
    (digest_old_shell hex64)

(* Lane 88 r22 (FAM-1, no locked spelling): the hex digest refused
   inside a case arm. The locked surface has no case arms (a [require]
   inside an [if] branch is a different shape — the branch form itself
   refuses). The top-level digest refusal is kept above; the older-route
   case-arm spelling retires (was precise E005 at 6:50 in r10). *)
let test_digest_case_hex_no_locked_spelling_flagged _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  assert_cli_retired ~label:"digest(case hex64) older route"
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

let txid_quoted_old_src =
  Printf.sprintf
    {|program TxidProbe;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("%s", 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.|}
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

let test_txid_quoted_compiles _ =
  let hex64 =
    "a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  in
  List.iter
    (fun level ->
      let out =
        match level with
        | None -> compile (txid_shell ("'" ^ hex64 ^ "'"))
        | Some requested_optimization ->
            P.compile_source_with ~requested_optimization
              (txid_shell ("'" ^ hex64 ^ "'"))
      in
      assert_bool "TxId(quoted): no error"
        (not (Diag.has_error out.Compile.diagnostics));
      assert_bool "TxId(quoted): artifact present"
        (out.Compile.artifacts <> None))
    [ None; Some Opt.O1 ]

(* Lane 88 r22: the older TxId(quoted) spelling retires at both
   levels like every other non-locked spelling (admitted while
   disarmed; the locked twin still compiles above). *)
let test_txid_quoted_older_route_retired _ =
  List.iter
    (fun level ->
      let out =
        match level with
        | None -> compile txid_quoted_old_src
        | Some requested_optimization ->
            P.compile_source_with ~requested_optimization txid_quoted_old_src
      in
      assert_equal ~msg:"TxId(quoted) older route: no artifacts" None
        out.Compile.artifacts;
      let errors =
        List.filter
          (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
          out.Compile.diagnostics
      in
      assert_equal ~msg:"TxId(quoted) older route: exactly one Error"
        ~printer:string_of_int 1 (List.length errors);
      assert_equal
        ~msg:"TxId(quoted) older route: the retirement diagnostic"
        ~printer:(fun s -> s) retired_code (List.hd errors).Diag.code)
    [ None; Some Opt.O1 ]

let () =
  run_test_tt_main
    ("test-undeclared-ident-atoms"
    >::: [
           "SignedBy(owner) refuses E008 naming it"
           >:: test_signed_by_undeclared_refuses;
           "SignedBy(owner) older route stays precise"
           >:: test_signed_by_undeclared_retired;
           "SignedBy(owner) rejects the teaching signatory"
           >:: test_signed_by_undeclared_rejects_teaching_signatory;
           "56-hex ident still E002"
           >:: test_hex_shaped_undeclared_refuses;
           "56-hex ident older route stays precise"
           >:: test_hex_shaped_undeclared_retired;
           "declared const: no diagnostics"
           >:: test_declared_const_no_warning;
           "declared const older route admits"
           >:: test_declared_const_older_route_retired;
           "quoted literal has no locked spelling (FLAG)"
           >:: test_quoted_literal_no_locked_spelling_flagged;
           "asset symbol has no locked spelling (FLAG)"
           >:: test_asset_symbol_no_locked_spelling_flagged;
           "int deadline refuses E008"
           >:: test_int_undeclared_refuses;
           "int deadline older route stays precise"
           >:: test_int_undeclared_retired;
           "datum field refuses E008"
           >:: test_datum_field_undeclared_refuses;
           "datum field older route stays precise"
           >:: test_datum_field_undeclared_retired;
           "context refuses E008"
           >:: test_context_undeclared_refuses;
           "context older route stays precise"
           >:: test_context_undeclared_retired;
           "set name has no locked spelling (FLAG)"
           >:: test_set_name_no_locked_spelling_flagged;
           "set member has no locked spelling (FLAG)"
           >:: test_set_member_no_locked_spelling_flagged;
           "digest refuses E008"
           >:: test_digest_undeclared_refuses;
           "digest older route stays precise"
           >:: test_digest_undeclared_retired;
           "OwnHashIs expected has no locked spelling (FLAG)"
           >:: test_own_hash_expected_no_locked_spelling_flagged;
           "WithdrawsFrom cred has no locked spelling (FLAG)"
           >:: test_withdraws_cred_no_locked_spelling_flagged;
           "TxId(mytxid) refuses E008 naming the law"
           >:: test_txid_undeclared_name_refuses;
           "TxId(mytxid) older route stays precise"
           >:: test_txid_undeclared_name_retired;
           "TxId(unquoted hex64) refuses E008 (quote it)"
           >:: test_txid_unquoted_hex_refuses;
           "TxId(unquoted hex64) older route stays precise"
           >:: test_txid_unquoted_hex_retired;
           "TxId(declared const) refuses E008 (quoted-only)"
           >:: test_txid_declared_const_refuses;
           "TxId(declared const) older route stays precise"
           >:: test_txid_declared_const_retired;
           "TxId(quoted hex64) compiles clean"
           >:: test_txid_quoted_compiles;
           "TxId(quoted hex64) older route admits"
           >:: test_txid_quoted_older_route_retired;
           "digest hex8 refuses E008"
           >:: test_digest_hex8_refuses;
           "digest hex8 older route stays precise"
           >:: test_digest_hex8_retired;
           "digest hex4 refuses E008"
           >:: test_digest_hex4_refuses;
           "digest hex4 older route stays precise"
           >:: test_digest_hex4_retired;
           "digest odd hex refuses E008 naming it"
           >:: test_digest_odd_hex_refuses;
           "digest odd hex older route stays precise"
           >:: test_digest_odd_hex_retired;
           "digest hex64 refuses E008"
           >:: test_digest_hex64_refuses;
           "digest hex64 older route stays precise"
           >:: test_digest_hex64_retired;
           "digest hex64 in case arm has no locked spelling (FLAG)"
           >:: test_digest_case_hex_no_locked_spelling_flagged;
         ])
