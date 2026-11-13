(* WO-PASCARD-PARSE-ROUTE-OWNERSHIP-R1 (2026-09-08) — public `pascard parse`
   must recognize the same supported current v2 syntax families that public
   `check` / `compile` select: the script-record Menhir route (FC07 shape)
   and the canonical current route. Parse stays syntax-only: a source whose
   syntax parses but whose typing/lowering fails must still parse exit 0
   while [Pascard.check_source] reports an Error. Route selection must come
   from the product owner — the malformed script-record negative must carry
   the owned located Menhir diagnostic, never the canonical fallback
   ("PASC-P5-E010 … expected params") the shipped CLI emits today. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module P = Cabol_pascard.Pascard

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(** Injected by the dune stanza — absence is a hard failure, not a skip. *)
let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest (injected \
         test stanza)"

let fc07_port =
  match Sys.getenv_opt "PASCARD_FC07_PORT" with
  | Some p when Sys.file_exists p -> p
  | _ ->
      Filename.concat (Sys.getcwd ())
        "examples/family/contracts/FC07-gift-simple/pascard/port.pascard"

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".pascard" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () -> f path)

(** Run [pascard parse FILE]; capture (status, stdout, stderr). *)
let cli_parse path =
  let out_p = Filename.temp_file "pasc_parse_r1_out" ".txt" in
  let err_p = Filename.temp_file "pasc_parse_r1_err" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s parse %s >%s 2>%s" (Filename.quote cli_path)
         (Filename.quote path) (Filename.quote out_p) (Filename.quote err_p))
  in
  let stdout = read_text out_p and stderr = read_text err_p in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
  (status, stdout, stderr)

let errors_of diags =
  List.filter (fun d -> d.Diag.severity = Diag.Error) diags

let has_code code diags =
  List.exists (fun d -> String.equal d.Diag.code code) diags

(** Script-record family (FC07 shape): `plutus v3` tokens route to the
    Menhir owner even when the body is malformed. [type Deadline = 1..;]
    is the OX-E10 malformed subrange — owned diagnostic [PASC-E2001] at
    line 4, columns 21..22. *)
let malformed_script_record_source =
  String.concat "\n"
    [ "program Malformed;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of VestingDatum";
      "redeemer _";
      "begin";
      "  accept";
      "end.";
      "" ]

(** Script-record syntax that parses, then fails typing: the datum record
    field names an undeclared type ([PASC-E2503] unknown type). *)
let semantic_invalid_script_record_source =
  String.concat "\n"
    [ "program FamilyGiftBadType;";
      "plutus v3";
      "purpose spending";
      "type GiftDatum record beneficiary:MissingType";
      "params Context: ScriptContext of GiftDatum";
      "redeemer _";
      "begin";
      "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
      "  accept";
      "end.";
      "" ]

(** Script-record positive (FC07 shape, inline: the enrolled fixture now
    carries the locked port, lane l88 b1). *)
let script_record_positive_source =
  String.concat "\n"
    [ "program FamilyGiftSimple;";
      "plutus v3";
      "purpose spending";
      "type GiftDatum record beneficiary:PubKeyHash";
      "params Context: ScriptContext of GiftDatum";
      "redeemer _";
      "begin";
      "  require Context.Tx.SignedBy(Context.Datum.beneficiary);";
      "  accept";
      "end.";
      "" ]

(** Canonical-current positive (inline: the enrolled fixture now carries
    the locked port, lane l88 b1). *)
let canonical_positive_source =
  String.concat "\n"
    [ "program SharedSigner;";
      "params Context";
      "const ben: PaymentKeyHash = \
       \"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\";";
      "begin";
      "  require Context.Tx.SignedBy(ben);";
      "  accept";
      "end.";
      "" ]

(** Canonical-current family: no script-argument tokens. Truncated before
    [end.] — owned canonical diagnostic [PASC-P5-E012] at 5:1. *)
let malformed_canonical_source =
  String.concat "\n"
    [ "program BrokenCanonical;";
      "params Context";
      "begin";
      "  accept";
      "" ]

(* —— 1. FC07 script-record positive through the public CLI —— *)

let test_cli_parse_accepts_fc07_script_record _ =
  with_temp_source ~prefix:"pasc_parse_r1_psr_" script_record_positive_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        ("parse FC07 must exit 0, got " ^ string_of_int status ^ "\n\
          stderr:\n" ^ stderr)
        (status = 0);
      assert_bool "parse FC07 prints the program name"
        (contains ~sub:"name: FamilyGiftSimple" stdout);
      assert_bool "parse FC07 prints the params"
        (contains ~sub:"params: [Context]" stdout))

(* —— 2. Malformed script-record negative: owned located Menhir diagnostic —
*)

let test_cli_parse_rejects_malformed_script_record _ =
  with_temp_source ~prefix:"pasc_parse_r1_msr_"
    malformed_script_record_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool "malformed script-record parse must exit nonzero"
        (status <> 0);
      assert_equal ~msg:"failure keeps stdout empty" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "owned Menhir syntax-error code"
        (contains ~sub:"PASC-E2001" stderr);
      assert_bool "owned located diagnostic points at 4:21"
        (contains ~sub:":4:21" stderr);
      assert_bool "must not fall through to the canonical route"
        (not (contains ~sub:"PASC-P5-E010" stderr)))

(* —— 3. Syntax-only guard: typing error still parses; check reports Error —
*)

let test_cli_parse_stays_syntax_only _ =
  with_temp_source ~prefix:"pasc_parse_r1_sem_"
    semantic_invalid_script_record_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        ("syntactically valid script-record must parse exit 0, got "
       ^ string_of_int status ^ "\n\
         stderr:\n" ^ stderr)
        (status = 0);
      assert_bool "semantic-invalid parse still prints the program name"
        (contains ~sub:"name: FamilyGiftBadType" stdout);
      let errors =
        errors_of (P.check_source ~filename:path
                     semantic_invalid_script_record_source)
      in
      assert_bool "check_source reports the unknown-type Error"
        (has_code "PASC-E2503" errors))

(* —— 4. Canonical-current positive through the public CLI —— *)

let test_cli_parse_accepts_canonical_current _ =
  with_temp_source ~prefix:"pasc_parse_r1_pcan_" canonical_positive_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        ("parse canonical current must exit 0, got " ^ string_of_int status
       ^ "\n\
         stderr:\n" ^ stderr)
        (status = 0);
      assert_bool "canonical parse prints the program name"
        (contains ~sub:"name: SharedSigner" stdout);
      assert_bool "canonical parse prints the params"
        (contains ~sub:"params: [Context]" stdout))

(* —— 5. Malformed canonical-current negative —— *)

let test_cli_parse_rejects_malformed_canonical_current _ =
  with_temp_source ~prefix:"pasc_parse_r1_mcan_" malformed_canonical_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool "malformed canonical parse must exit nonzero" (status <> 0);
      assert_equal ~msg:"failure keeps stdout empty" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "owned canonical diagnostic code"
        (contains ~sub:"PASC-P5-E012" stderr);
      assert_bool "owned canonical diagnostic points at 5:1"
        (contains ~sub:":5:1" stderr))

(* —— 6. Controller family-census contract (acceptance guard): check_source
   accepts FC07, rejects both malformed current shapes with their owned
   diagnostics. —— *)

let test_check_source_family_census _ =
  let fc07 = read_text fc07_port in
  assert_bool "check_source accepts FC07 with no Error"
    (errors_of (P.check_source ~filename:fc07_port fc07) = []);
  with_temp_source ~prefix:"pasc_parse_r1_cmsr_"
    malformed_script_record_source
    (fun path ->
      assert_bool "check_source rejects malformed script-record (E2001)"
        (has_code "PASC-E2001"
           (errors_of
              (P.check_source ~filename:path malformed_script_record_source))));
  with_temp_source ~prefix:"pasc_parse_r1_cmcan_" malformed_canonical_source
    (fun path ->
      assert_bool "check_source rejects malformed canonical (P5-E012)"
        (has_code "PASC-P5-E012"
           (errors_of
              (P.check_source ~filename:path malformed_canonical_source))))

let () =
  run_test_tt_main
    ("parse-route-ownership-r1"
    >::: [ "cli_parse_accepts_fc07_script_record"
           >:: test_cli_parse_accepts_fc07_script_record;
           "cli_parse_rejects_malformed_script_record"
           >:: test_cli_parse_rejects_malformed_script_record;
           "cli_parse_stays_syntax_only" >:: test_cli_parse_stays_syntax_only;
           "cli_parse_accepts_canonical_current"
           >:: test_cli_parse_accepts_canonical_current;
           "cli_parse_rejects_malformed_canonical_current"
           >:: test_cli_parse_rejects_malformed_canonical_current;
           "check_source_family_census" >:: test_check_source_family_census ])
