(* EP-PASCARD PAS-26 port — typed script parameters on the params line.

   Characterization through the public entries ([Pascard.compile_source]
   with a sidecar and the shipped CLI), evaluated with
   [Cabol_backend.Eval_reference.evaluate_validator_with_data] on the
   six-purpose matrix from [Ep_test_context]. The value-level suite of
   the original lane stays in [test_r4p1p_params.ml]; this file adds what
   the port decides: purpose rules (a cast keeps its gate, no cast is
   R2), a parameter is a value wherever its type is allowed, malformed
   sidecar values fail closed, and one located refusal per malformed
   parameter-line class. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast
module Purpose = Cabol_kernel.Script_context

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via the dune test stanza (injected \
         test path)"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text path content =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let run_cli args =
  let out_p = Filename.temp_file "ep_par_out" ".txt" in
  let err_p = Filename.temp_file "ep_par_err" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s %s >%s 2>%s" (Filename.quote cli_path) args
         (Filename.quote out_p) (Filename.quote err_p))
  in
  let stdout = read_text out_p and stderr = read_text err_p in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
  (status, stdout, stderr)

let accept artifact label data =
  try Ctx.require_accept artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let reject artifact label data =
  try Ctx.require_reject artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

(* --- Sidecars (CBOR hex of the Data value). --- *)

let hex_of_string s =
  String.concat ""
    (List.init (String.length s) (fun i ->
         Printf.sprintf "%02x" (Char.code s.[i])))

(* A 28-byte byte string: 0x58 0x1c, then the bytes. *)
let cbor_pkh key28 = "581c" ^ hex_of_string key28

(* Unsigned integers up to 2^32 - 1: 0x1a, then four bytes. *)
let cbor_int n = Printf.sprintf "1a%08x" n

let sidecar entries =
  let entry (name, data) =
    Printf.sprintf "{\"name\": \"%s\", \"data\": \"%s\"}" name data
  in
  ("params.json", "{\"params\": [" ^ String.concat ", " (List.map entry entries) ^ "]}")

let compile_with ?params_sidecar src =
  Cabol_pascard.Pascard.compile_source ?params_sidecar src

let artifact_or_fail ~label out =
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let applied ~label ~entries src =
  artifact_or_fail ~label
    (compile_with ~params_sidecar:(sidecar entries) src)

(* --- Programs. --- *)

(* The locked fixture with one added parameter and one added leg. *)
let fixture_fee_src =
  {|program FamilyVestingClaimFee;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash;

var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;

  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  require(SignedBy(ctx.TxInfo, fee));
  accept
end.
|}

(* The register example: no cast, so a located purpose refusal (r13
   ADDENDUM 8(1)); the spending form below is the compiling twin. *)
let escrow_src =
  {|program EscrowGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; deadline: Integer;
begin
  require(SignedBy(ctx.TxInfo, fee));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
|}

(* The same program with a purpose cast and no datum cast: spending only.
   This is the form that keeps the purpose the state-machine route gave
   every typed-parameter program (spending only). *)
let escrow_spending_src =
  {|program EscrowSpend;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; deadline: Integer;
var
  SpendScript: PlutusV3.SpendingScript;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, fee));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, deadline));
  accept
end.
|}

(* Parameters as values: routine arguments, comparisons, an unread Data
   parameter. *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the procedure legs carry the
   Spending cast at the entry; no-cast SignedBy/StartsAtOrAfter is a
   located refusal. *)
let forms_src =
  {|program Forms;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; fee: PaymentKeyHash; limit: Integer; blob: Data;
var
  Spend: PlutusV3.SpendingScript;
procedure Need(who: PaymentKeyHash; t: PosixTime);
begin
  require(SignedBy(ctx.TxInfo, who));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, t));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Need(fee, limit);
  if limit > 100 then accept else reject
end.
|}

let contains hay needle =
  let n = String.length needle in
  let rec go i = i + n <= String.length hay && (String.sub hay i n = needle || go (i + 1)) in
  go 0

let other28 = Ctx.other28
let ben28 = Ctx.ben28

(* A spending context of the fixture, or the same transaction under
   another purpose. *)
let context_under ~base purpose =
  match purpose with
  | Purpose.Spending -> base
  | _ -> Ctx.with_script_info ~base (Ctx.script_info_of_purpose purpose)

(* --- (a) A cast keeps its purpose check. --- *)

let test_locked_param_keeps_purpose_check _ =
  let artifact =
    applied ~label:"fixture + fee" ~entries:[ ("fee", cbor_pkh ben28) ]
      fixture_fee_src
  in
  let good = Ctx.spending_data () in
  accept artifact "spending, beneficiary = fee signs, at the deadline" good;
  List.iter
    (fun purpose ->
      match purpose with
      | Purpose.Spending -> ()
      | _ ->
          (* The transaction satisfies every leg; only the purpose is
             wrong. *)
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (context_under ~base:good purpose);
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose ^ " (own context)")
            (Ctx.context_of_purpose purpose))
    Ctx.known_purposes;
  (* The fixture's own conditions still bind. *)
  reject artifact "validity before the deadline"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
  reject artifact "beneficiary does not sign"
    (Ctx.spending_data ~signatories:[ other28 ] ());
  (* The parameter leg binds too: the fee payer must sign as well. *)
  let fee_other =
    applied ~label:"fixture + fee=other" ~entries:[ ("fee", cbor_pkh other28) ]
      fixture_fee_src
  in
  reject fee_other "fee payer absent" good;
  accept fee_other "both sign"
    (Ctx.spending_data ~signatories:[ ben28; other28 ] ())

(* --- (b) No cast: a located purpose refusal (r13 ADDENDUM 8(1)).
   The r12 R2 rows accepted every purpose and are removed. --- *)

let test_no_cast_is_r2_any_purpose _ =
  let bound = 1_790_000_000 in
  let out =
    compile_with
      ~params_sidecar:
        (sidecar [ ("fee", cbor_pkh ben28); ("deadline", cbor_int bound) ])
      escrow_src
  in
  assert_bool "no-cast escrow: no artifact" (out.Cabol_backend.Compile.artifacts = None);
  (match
     List.filter
       (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
       out.Cabol_backend.Compile.diagnostics
   with
  | [ d ] ->
      assert_equal ~msg:"no-cast escrow: code" "PASC-EP-E008" d.Diag.code
        ~printer:(fun s -> s);
      assert_bool
        ("no-cast escrow: names the Spending cast; got: " ^ d.Diag.message)
        (contains d.Diag.message "(as PlutusV3.SpendingScript)")
  | ds ->
      assert_failure
        ("no-cast escrow: want one error, got "
        ^ string_of_int (List.length ds)))

let test_spending_cast_without_datum_gates_purpose _ =
  let bound = 1_790_000_000 in
  let artifact =
    applied ~label:"escrow + spending cast"
      ~entries:[ ("fee", cbor_pkh ben28); ("deadline", cbor_int bound) ]
      escrow_spending_src
  in
  let good = Ctx.spending_data ~signatories:[ ben28 ] ~validity_lower:bound () in
  accept artifact "spending" good;
  List.iter
    (fun purpose ->
      match purpose with
      | Purpose.Spending -> ()
      | _ ->
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (context_under ~base:good purpose))
    Ctx.known_purposes;
  reject artifact "spending, wrong signer"
    (Ctx.spending_data ~signatories:[ other28 ] ~validity_lower:bound ())

(* --- A parameter is a value of its type. --- *)

let test_parameters_as_values _ =
  let entries limit =
    [
      ("fee", cbor_pkh ben28);
      ("limit", cbor_int limit);
      ("blob", "a10102");  (* a map: opaque to the program *)
    ]
  in
  let artifact = applied ~label:"forms" ~entries:(entries 5000) forms_src in
  let good = Ctx.spending_data ~signatories:[ ben28 ] ~validity_lower:5000 () in
  (* Lane 88 r13 (ADDENDUM 8(1), audit): the entry cast gates purpose —
     only Spending accepts (the r12 rows accepted every purpose). *)
  List.iter
    (fun purpose ->
      (match purpose with
      | Purpose.Spending ->
          accept artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (context_under ~base:good purpose)
      | _ ->
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (context_under ~base:good purpose)))
    Ctx.known_purposes;
  reject artifact "routine argument limit: validity below it"
    (Ctx.spending_data ~signatories:[ ben28 ] ~validity_lower:4999 ());
  reject artifact "routine argument fee: signer absent"
    (Ctx.spending_data ~signatories:[ other28 ] ~validity_lower:5000 ());
  (* limit = 50: the comparison [limit > 100] fails whatever the
     transaction says. *)
  let low = applied ~label:"forms/low" ~entries:(entries 50) forms_src in
  reject low "comparison on a parameter"
    (Ctx.spending_data ~signatories:[ ben28 ] ~validity_lower:5000 ())

(* --- Malformed sidecar values fail closed. --- *)

let test_malformed_values_refused _ =
  (* Ruling of 2026-10-13: a sidecar value that does not fit the declared
     type is a compile-time BE-PARAM-TYPE error; no artifact exists. The
     run-time reject of such a value is therefore not reachable through
     compile any more. *)
  let bound = 1000 in
  let good = Ctx.spending_data ~signatories:[ ben28 ] ~validity_lower:bound () in
  let ok_fee = ("fee", cbor_pkh ben28) and ok_deadline = ("deadline", cbor_int bound) in
  (* Baseline: the well-formed pair accepts (spending form; the
     no-cast form refuses per ADDENDUM 8(1)). *)
  accept
    (applied ~label:"baseline" ~entries:[ ok_fee; ok_deadline ]
       escrow_spending_src)
    "well-formed values" good;
  let refused ~label ~param entries =
    let out =
      compile_with ~params_sidecar:(sidecar entries) escrow_spending_src
    in
    assert_bool (label ^ ": no artifact") (out.Cabol_backend.Compile.artifacts = None);
    match
      List.filter
        (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
        out.Cabol_backend.Compile.diagnostics
    with
    | [ d ] ->
        assert_equal ~msg:(label ^ ": code") "BE-PARAM-TYPE" d.Diag.code
          ~printer:(fun s -> s);
        assert_bool (label ^ ": names '" ^ param ^ "': " ^ d.Diag.message)
          (contains d.Diag.message ("parameter '" ^ param ^ "'"));
        assert_bool (label ^ ": located in the sidecar")
          (match d.Diag.primary with
          | Some loc -> loc.Diag.filename = "params.json"
          | None -> false)
    | ds -> assert_failure (label ^ ": want one error, got " ^ string_of_int (List.length ds))
  in
  refused ~label:"fee is an integer" ~param:"fee" [ ("fee", cbor_int 7); ok_deadline ];
  refused ~label:"fee is 3 bytes" ~param:"fee"
    [ ("fee", "43" ^ hex_of_string "abc"); ok_deadline ];
  refused ~label:"fee is 27 bytes" ~param:"fee"
    [ ("fee", "581b" ^ hex_of_string (String.sub ben28 0 27)); ok_deadline ];
  refused ~label:"fee is 29 bytes" ~param:"fee"
    [ ("fee", "581d" ^ hex_of_string (ben28 ^ "b")); ok_deadline ];
  refused ~label:"fee is a constructor" ~param:"fee"
    [ ("fee", "d87980"); ok_deadline ];
  refused ~label:"deadline is a byte string" ~param:"deadline"
    [ ok_fee; ("deadline", cbor_pkh ben28) ];
  refused ~label:"deadline is a constructor" ~param:"deadline"
    [ ok_fee; ("deadline", "d87980") ];
  refused ~label:"deadline is a list" ~param:"deadline"
    [ ok_fee; ("deadline", "820102") ]

(* The messages: parameter, declared type, what the value is. *)
let test_param_type_messages _ =
  let message entries =
    let out =
      compile_with ~params_sidecar:(sidecar entries) escrow_spending_src
    in
    match out.Cabol_backend.Compile.diagnostics with
    | d :: _ -> d.Diag.message
    | [] -> assert_failure "no diagnostic"
  in
  assert_equal
    "parameter 'fee' is declared PaymentKeyHash (28 bytes), but the sidecar \
     value is a byte string of 3 bytes"
    (message [ ("fee", "43" ^ hex_of_string "abc"); ("deadline", cbor_int 1) ])
    ~printer:(fun s -> s);
  assert_equal
    "parameter 'deadline' is declared Integer, but the sidecar value is a \
     byte string"
    (message [ ("fee", cbor_pkh ben28); ("deadline", cbor_pkh ben28) ])
    ~printer:(fun s -> s)

(* A Data parameter takes every kind of value. *)
let test_data_param_accepts_all_kinds _ =
  let src =
    {|program DataGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; blob: Data;
begin
  accept
end.
|}
  in
  List.iter
    (fun (kind, hex) ->
      ignore (applied ~label:("Data := " ^ kind) ~entries:[ ("blob", hex) ] src))
    [
      ("integer", cbor_int 5);
      ("byte string, 3 bytes", "43" ^ hex_of_string "abc");
      ("byte string, 28 bytes", cbor_pkh ben28);
      ("constructor", "d87980");
      ("list", "820102");
      ("map", "a10102");
    ]

(* --- (c) One located refusal per malformed parameter-line class. --- *)

let first_error src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  with
  | None -> None
  | Some d ->
      let line, col =
        match d.Diag.primary with
        | Some loc -> (loc.Diag.line_start, loc.Diag.col_start)
        | None -> (0, 0)
      in
      Some (d.Diag.code, line, col)

let header = "program Bad;\nuses PlutusV3;\nplutus v3;\n"

let check_refusal ~label ~code ~line ~col src _ =
  match first_error src with
  | None -> assert_failure (label ^ ": must be refused")
  | Some (c, l, k) ->
      assert_equal ~msg:(label ^ ": code, line:col")
        (Printf.sprintf "%s %d:%d" code line col)
        (Printf.sprintf "%s %d:%d" c l k)
        ~printer:(fun s -> s)

let refusals =
  let ctx = "params ctx: PlutusV3.ScriptContext; " in
  let tail = "\nbegin\n  accept\nend.\n" in
  [
    ("missing colon", "PASC-EP-E002", 4, 41,
     header ^ ctx ^ "fee PaymentKeyHash;" ^ tail);
    ("missing type", "PASC-EP-E002", 4, 42, header ^ ctx ^ "fee: ;" ^ tail);
    ("missing semicolon", "PASC-EP-E002", 5, 1,
     header ^ ctx ^ "fee: PaymentKeyHash" ^ tail);
    ("unknown type", "PASC-EP-E005", 4, 42,
     header ^ ctx ^ "fee: Voltage;" ^ tail);
    ("unit-qualified type", "PASC-EP-E005", 4, 42,
     header ^ ctx ^ "fee: PlutusV3.Hash;" ^ tail);
    ("duplicate name", "PASC-EP-E013", 4, 58,
     header ^ ctx ^ "fee: PaymentKeyHash; fee: Integer;" ^ tail);
    ("named like the context", "PASC-EP-E013", 4, 37,
     header ^ ctx ^ "ctx: Integer;" ^ tail);
    ("named like a const", "PASC-EP-E013", 4, 37,
     header ^ ctx ^ "limit: Integer;\nconst\n  Limit: PosixTime = 5;" ^ tail);
    ("named like a var", "PASC-EP-E007", 6, 3,
     header ^ ctx ^ "fee: Integer;\nvar\n  fee: PlutusV3.SpendingScript;" ^ tail);
    ("compiler-generated name shape", "PASC-EP-E013", 4, 37,
     header ^ ctx ^ "cmp_3: Integer;" ^ tail);
    (* BL-1 item 4 twin: the locked surface refuses duplicate in-file
       type names (one namespace across records/variants/subranges/
       arrays), mirroring the older route's PASC-E2502 refusal. *)
    ("duplicate record type name", "PASC-EP-E013", 9, 3,
     header ^ "params ctx: PlutusV3.ScriptContext;\ntype\n  D = record\n    \
      beneficiary: PaymentKeyHash;\n  end;\n  D = record\n    \
      beneficiary: PaymentKeyHash;\n  end;\nbegin\n  accept\nend.\n");
    ("duplicate type name across record and variant", "PASC-EP-E013", 9, 3,
     header ^ "params ctx: PlutusV3.ScriptContext;\ntype\n  D = record\n    \
      beneficiary: PaymentKeyHash;\n  end;\n  D = variant\n    case Yes: \
      constr 0 ();\n  end;\nbegin\n  accept\nend.\n");
    ("context parameter missing", "PASC-EP-E005", 4, 13,
     header ^ "params fee: PaymentKeyHash;" ^ tail);
    ("bare item before the context parameter", "PASC-EP-E002", 4, 13,
     header ^ "params extra; ctx: PlutusV3.ScriptContext;" ^ tail);
    (* Ruling of 2026-10-13: params may stand before plutus. The
       refusals that remain are a missing plutus line and a second one. *)
    (* No plutus line at all: the locked parser reports the missing line
       (the older-surface owner's "expected params" misdescribed it). The
       place is the token where the line should stand. *)
    ("params first, plutus line missing", "PASC-EP-E002", 4, 1,
     "program Order;\nuses PlutusV3;\nparams ctx: PlutusV3.ScriptContext; \
      fee: PaymentKeyHash;" ^ tail);
    ("params first, duplicate plutus line", "PASC-EP-E002", 5, 1,
     "program Order;\nuses PlutusV3;\nparams ctx: PlutusV3.ScriptContext; \
      fee: PaymentKeyHash;\nplutus v3;\nplutus v3;" ^ tail);
    ("plutus first, duplicate params line", "PASC-EP-E002", 5, 1,
     "program Order;\nuses PlutusV3;\nplutus v3;\nparams ctx: \
      PlutusV3.ScriptContext;\nparams ctx: PlutusV3.ScriptContext;" ^ tail);
    ("plutus between two params lines", "PASC-EP-E002", 5, 1,
     "program Order;\nuses PlutusV3;\nparams ctx: PlutusV3.ScriptContext;\n\
      plutus v3;\nparams ctx: PlutusV3.ScriptContext;" ^ tail);
    ("plutus before uses", "PASC-EP-E002", 3, 1,
     "program Order;\nplutus v3;\nuses PlutusV3;\nparams ctx: \
      PlutusV3.ScriptContext;" ^ tail);
    ("no uses clause for PlutusV3.ScriptContext", "PASC-EP-E003", 3, 13,
     "program NoUses;\nplutus v3;\nparams ctx: PlutusV3.ScriptContext; \
      fee: PaymentKeyHash;" ^ tail);
    ("selector on a parameter", "PASC-EP-E008", 6, 32,
     header ^ ctx ^ "fee: PaymentKeyHash;\nbegin\n  require(SignedBy(ctx.TxInfo, fee.x));\n  accept\nend.\n");
    ("Data parameter in a comparison", "PASC-EP-E008", 6, 6,
     header ^ ctx ^ "blob: Data;\nbegin\n  if blob > 1 then accept else reject\nend.\n");
  ]

(* The header refusals say what is wrong: the exact message text. *)
let first_error_message src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match
    List.find_opt
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  with
  | Some d -> d.Diag.message
  | None -> "<no error>"

let header_message_rows =
  let ctx = "params ctx: PlutusV3.ScriptContext;" in
  let tail = "\nbegin\n  accept\nend.\n" in
  [
    ("plutus line missing",
     "expected 'plutus vN;'",
     "program P;\nuses PlutusV3;\n" ^ ctx ^ tail);
    ("plutus line missing, script parameters",
     "expected 'plutus vN;'",
     "program P;\nuses PlutusV3;\n" ^ ctx ^ " fee: PaymentKeyHash;" ^ tail);
    ("second plutus line",
     "expected 'begin': the 'plutus' line stands once, and this is a second \
      one",
     "program P;\nuses PlutusV3;\nplutus v3;\n" ^ ctx ^ "\nplutus v3;" ^ tail);
    ("second params line",
     "expected 'begin': all parameters go on one 'params' line, and this is \
      a second one",
     "program P;\nuses PlutusV3;\nplutus v3;\n" ^ ctx ^ "\n" ^ ctx ^ tail);
    ("plutus before uses",
     "expected 'begin': 'uses' stands before 'plutus' and 'params'",
     "program P;\nplutus v3;\nuses PlutusV3;\n" ^ ctx ^ tail);
  ]

let test_header_messages _ =
  List.iter
    (fun (label, want, src) ->
      assert_equal ~msg:(label ^ ": message") want (first_error_message src)
        ~printer:(fun s -> s))
    header_message_rows

(* --- CLI: parse, check and compile on a typed-parameter program. --- *)

let test_cli_parse_check_compile _ =
  let dir = Filename.get_temp_dir_name () in
  let src = Filename.concat dir "ep_params_cli.pascard" in
  let json = Filename.concat dir "ep_params_cli.json" in
  let out_applied = Filename.concat dir "ep_params_cli_applied.uplc" in
  let out_audit = Filename.concat dir "ep_params_cli_audit.uplc" in
  let cleanup () =
    List.iter
      (fun p -> try Sys.remove p with _ -> ())
      [ src; json; out_applied; out_audit ]
  in
  Fun.protect ~finally:cleanup (fun () ->
      write_text src escrow_spending_src;
      write_text json
        (snd
           (sidecar
              [ ("fee", cbor_pkh ben28); ("deadline", cbor_int 1000) ]));
      let status, out, err = run_cli ("parse " ^ Filename.quote src) in
      assert_equal ~msg:("parse exit 0; " ^ err) 0 status;
      assert_bool "parse lists the context and both parameters"
        (let needle = "params: [ctx, fee, deadline]" in
         let n = String.length needle in
         let rec go i =
           i + n <= String.length out
           && (String.sub out i n = needle || go (i + 1))
         in
         go 0);
      let status, _, err = run_cli ("check " ^ Filename.quote src) in
      assert_equal ~msg:("check exit 0; " ^ err) 0 status;
      let status, _, err =
        run_cli
          (Printf.sprintf "compile %s -o %s --params %s" (Filename.quote src)
             (Filename.quote out_applied) (Filename.quote json))
      in
      assert_equal ~msg:("compile --params exit 0; " ^ err) 0 status;
      let status, _, err =
        run_cli
          (Printf.sprintf "compile %s -o %s" (Filename.quote src)
             (Filename.quote out_audit))
      in
      assert_equal ~msg:("compile (audit) exit 0; " ^ err) 0 status;
      assert_bool "audit compile carries BE-PARAM-AUDIT"
        (let needle = "BE-PARAM-AUDIT" in
         let n = String.length needle in
         let rec go i =
           i + n <= String.length err
           && (String.sub err i n = needle || go (i + 1))
         in
         go 0);
      assert_bool "the audit form keeps the fee binder"
        (let text = read_text out_audit in
         let needle = "(lam fee" in
         let n = String.length needle in
         let rec go i =
           i + n <= String.length text
           && (String.sub text i n = needle || go (i + 1))
         in
         go 0))

(* --- Header order (ruling of 2026-10-13): after [uses], the [plutus]
   line and the [params] line stand in either order, with the same
   meaning. --- *)

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let locked_fixture_src () =
  read_text
    (Filename.concat workspace_root
       "test/family/locked_fc01/family_vesting_claim.pascard")

(* Swap the [plutus v3;] line and the one-line [params] line. *)
let params_first src =
  let lines = String.split_on_char '\n' src in
  let rec go = function
    | "plutus v3;" :: p :: rest
      when String.length p >= 6 && String.sub p 0 6 = "params" ->
        p :: "plutus v3;" :: rest
    | l :: rest -> l :: go rest
    | [] -> []
  in
  String.concat "\n" (go lines)

let same_bytes ~label ?params_sidecar src =
  let swapped = params_first src in
  assert_bool (label ^ ": the swap must change the text") (swapped <> src);
  let a = artifact_or_fail ~label (compile_with ?params_sidecar src) in
  let b = artifact_or_fail ~label (compile_with ?params_sidecar swapped) in
  assert_equal ~msg:(label ^ ": UPLC text")
    a.Cabol_backend.Backend_artifacts.uplc_text b.Cabol_backend.Backend_artifacts.uplc_text
    ~printer:(fun s -> string_of_int (String.length s))

let test_header_order_same_bytes _ =
  same_bytes ~label:"locked fixture" (locked_fixture_src ());
  let entries =
    [ ("fee", cbor_pkh ben28); ("deadline", cbor_int 1000) ]
  in
  (* Lane 88 r13 (ADDENDUM 8(1)): the no-cast parameter program refuses
     (PASC-EP-E008) instead of compiling, so only the cast form takes
     both header orders. *)
  let out =
    compile_with ~params_sidecar:(sidecar entries) escrow_src
  in
  assert_bool "no-cast parameters: no artifact"
    (out.Cabol_backend.Compile.artifacts = None);
  same_bytes ~label:"parameters, with a cast" ~params_sidecar:(sidecar entries)
    escrow_spending_src;
  (* The audit form (no sidecar) takes both orders too. *)
  same_bytes ~label:"parameters, audit form" escrow_spending_src

let () =
  let tests =
    [
      "cast keeps its purpose check" >:: test_locked_param_keeps_purpose_check;
      "no cast is a located purpose refusal" >:: test_no_cast_is_r2_any_purpose;
      "a spending cast without a datum cast gates the purpose"
      >:: test_spending_cast_without_datum_gates_purpose;
      "parameters as values" >:: test_parameters_as_values;
      "a sidecar value that does not fit its type is refused"
      >:: test_malformed_values_refused;
      "BE-PARAM-TYPE messages" >:: test_param_type_messages;
      "a Data parameter accepts every kind" >:: test_data_param_accepts_all_kinds;
      "header refusals say what is wrong" >:: test_header_messages;
      "CLI parse, check, compile" >:: test_cli_parse_check_compile;
      "params-first header compiles to the same bytes"
      >:: test_header_order_same_bytes;
    ]
    @ List.map
        (fun (label, code, line, col, src) ->
          ("refuses: " ^ label) >:: check_refusal ~label ~code ~line ~col src)
        refusals
  in
  run_test_tt_main ("ep-locked-params" >::: tests)
