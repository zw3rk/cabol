(* WO-PASCARD-PARSE-ROUTE-OWNERSHIP-R1 (2026-09-08; lane 88 r22
   single-retirement) — public `pascard parse` retires every non-locked
   source: the script-record Menhir shape, the canonical current shape,
   legacy shapes and parse-nowhere shapes all fail at the product route
   with located 1:1 [PASC-SURFACE-RETIRED] naming the locked forward
   form, and produce no artifact (nonzero exit, empty stdout). No older
   owned code (PASC-E2001, PASC-E2503, PASC-P5-E010, PASC-P5-E012) may
   appear. The locked surface keeps parsing and checking (the enrolled
   FC07 port carries the locked port, so [Pascard.check_source] still
   accepts it with no Error). *)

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

(** Lane 88 r22: [pascard parse] refuses a non-locked source with located
    1:1 [PASC-SURFACE-RETIRED] naming the locked forward form. Stdout
    stays empty; no older owned code may appear. *)
let assert_cli_parse_retired ~label source =
  with_temp_source ~prefix:"pasc_parse_r1_ret_" source (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        (label ^ ": retired parse must exit nonzero, got "
        ^ string_of_int status)
        (status <> 0);
      assert_equal ~msg:(label ^ ": retired parse keeps stdout empty")
        ~printer:(fun s -> s) "" (String.trim stdout);
      assert_bool (label ^ ": retired code, got: " ^ stderr)
        (contains ~sub:"PASC-SURFACE-RETIRED" stderr);
      assert_bool (label ^ ": retired names the locked form, got: " ^ stderr)
        (contains ~sub:"locked surface" stderr);
      assert_bool (label ^ ": retired located at 1:1, got: " ^ stderr)
        (contains ~sub:":1:1:" stderr);
      List.iter
        (fun old ->
          assert_bool
            (label ^ ": retired route never reports the old " ^ old
           ^ ", got: " ^ stderr)
            (not (contains ~sub:old stderr)))
        [ "PASC-E2001"; "PASC-P5-E010"; "PASC-P5-E012"; "PASC-E2503" ])

(** Lane 88 r22: [Pascard.check_source] refuses a non-locked source with
    exactly the single located retirement diagnostic. *)
let assert_check_source_retired ~label source =
  let diags = P.check_source source in
  assert_bool (label ^ ": check_source reports an Error")
    (Diag.has_error diags);
  let errors = errors_of diags in
  assert_equal ~msg:(label ^ ": check_source: exactly one Error")
    ~printer:string_of_int 1 (List.length errors);
  let diagnostic = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED" diagnostic.Diag.code;
  (match diagnostic.Diag.primary with
  | None -> assert_failure (label ^ ": retire diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") 1 loc.Diag.line_start)

(** Script-record family (FC07 shape): `plutus v3` tokens routed to the
    menhir owner while it compiled. Retired — the product route reports
    the single retirement diagnostic. *)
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

(** Script-record syntax that parsed, then failed typing ([PASC-E2503]
    unknown type). Retired — the product route reports the single
    retirement diagnostic instead of parsing. *)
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

(** Malformed script-record: [type Deadline = 1..;] is the OX-E10 malformed
    subrange. Retired — the product route reports the single retirement
    diagnostic instead of the old owned [PASC-E2001] at 4:21. *)
let malformed_script_record_source =
  String.concat "\n"
    [ "program Malformed;";
      "plutus v3";
      "purpose spending";
      "type Deadline = 1..;";
      "type VestingDatum record deadline:Deadline";
      "params Context: ScriptContext of GiftDatum";
      "redeemer _";
      "begin";
      "  accept";
      "end.";
      "" ]

(** Canonical-current positive (inline: the enrolled fixture now carries
    the locked port, lane l88 b1). Retired — the product route reports
    the single retirement diagnostic. *)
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

(** Malformed canonical-current: truncated before [end.]. Retired — the
    product route reports the single retirement diagnostic instead of the
    old owned [PASC-P5-E012] at 5:1. *)
let malformed_canonical_source =
  String.concat "\n"
    [ "program BrokenCanonical;";
      "params Context";
      "begin";
      "  accept";
      "" ]

(* —— 1. FC07 script-record shape through the public CLI: retires —— *)

let test_cli_parse_retires_fc07_script_record _ =
  assert_cli_parse_retired ~label:"parse FC07 script-record"
    script_record_positive_source

(* —— 2. Malformed script-record negative: retires (was precise PASC-E2001) —— *)

let test_cli_parse_retires_malformed_script_record _ =
  assert_cli_parse_retired ~label:"parse malformed script-record"
    malformed_script_record_source

(* —— 3. Semantic-invalid script-record: retires at parse AND check —— *)

let test_cli_parse_retires_semantic_script_record _ =
  assert_cli_parse_retired ~label:"parse semantic-invalid script-record"
    semantic_invalid_script_record_source;
  assert_check_source_retired ~label:"check semantic-invalid script-record"
    semantic_invalid_script_record_source

(* —— 4. Canonical-current positive through the public CLI: retires —— *)

let test_cli_parse_retires_canonical_current _ =
  assert_cli_parse_retired ~label:"parse canonical current"
    canonical_positive_source

(* —— 5. Malformed canonical-current negative: retires (was PASC-P5-E012) —— *)

let test_cli_parse_retires_malformed_canonical_current _ =
  assert_cli_parse_retired ~label:"parse malformed canonical"
    malformed_canonical_source

(* —— 6. Controller family-census contract (acceptance guard): check_source
   accepts the locked FC07 with no Error, and reports the single
   retirement diagnostic (never a precise owned error) on both malformed
   older-route shapes. —— *)

let test_check_source_family_census _ =
  let fc07 = read_text fc07_port in
  assert_bool "check_source accepts locked FC07 with no Error"
    (errors_of (P.check_source ~filename:fc07_port fc07) = []);
  assert_check_source_retired ~label:"check malformed script-record"
    malformed_script_record_source;
  assert_check_source_retired ~label:"check malformed canonical"
    malformed_canonical_source

let () =
  run_test_tt_main
    ("parse-route-ownership-r1"
    >::: [ "cli_parse_retires_fc07_script_record"
           >:: test_cli_parse_retires_fc07_script_record;
           "cli_parse_retires_malformed_script_record"
           >:: test_cli_parse_retires_malformed_script_record;
           "cli_parse_retires_semantic_script_record"
           >:: test_cli_parse_retires_semantic_script_record;
           "cli_parse_retires_canonical_current"
           >:: test_cli_parse_retires_canonical_current;
           "cli_parse_retires_malformed_canonical_current"
           >:: test_cli_parse_retires_malformed_canonical_current;
           "check_source_family_census" >:: test_check_source_family_census ])
