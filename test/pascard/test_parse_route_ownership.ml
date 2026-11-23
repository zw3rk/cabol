(* WO-PASCARD-PARSE-ROUTE-OWNERSHIP-R1 (2026-09-08; retirement
   disarmed lane 88 r10) — public `pascard parse` admits the older v2
   syntax families: the script-record Menhir route (FC07 shape) and the
   canonical current route both parse at the product route (exit 0,
   summary on stdout). Route selection still comes from the product
   owner, and the locked surface keeps parsing and checking (the
   enrolled FC07 port carries the locked port, so [Pascard.check_source]
   still accepts it with no Error). *)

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

(** Retirement disarmed (lane 88 r10): [pascard parse] admits an
    older-route source — exit 0, summary on stdout, never the retired
    diagnostic on stderr. *)
let assert_cli_parse_admits ~label source =
  with_temp_source ~prefix:"pasc_parse_r1_adm_" source (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_equal ~msg:(label ^ ": admitted parse exits 0")
        ~printer:string_of_int 0 status;
      assert_bool (label ^ ": admitted parse prints a summary")
        (String.trim stdout <> "");
      assert_bool (label ^ ": admitted parse never retires, got: " ^ stderr)
        (not (contains ~sub:"PASC-SURFACE-RETIRED" stderr)))

(** r10 item 4: [pascard parse] refuses a source that parses on no route
    with the precise located owned diagnostic (code + line + col) — never
    the retired diagnostic. Stdout stays empty. *)
let assert_cli_parse_precise ~label ~code ~line ~col source =
  with_temp_source ~prefix:"pasc_parse_r1_prec_" source (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        (label ^ ": precise parse must exit nonzero, got "
        ^ string_of_int status)
        (status <> 0);
      assert_equal ~msg:(label ^ ": precise parse keeps stdout empty")
        ~printer:(fun s -> s) "" (String.trim stdout);
      assert_bool (label ^ ": precise code, got: " ^ stderr)
        (contains ~sub:("[" ^ code ^ "]") stderr);
      assert_bool
        (label ^ ": located at " ^ string_of_int line ^ ":"
        ^ string_of_int col ^ ", got: " ^ stderr)
        (contains ~sub:(Printf.sprintf ":%d:%d:" line col) stderr))

(** r10 item 4: [Pascard.check_source] refuses a source that parses on no
    route with exactly the precise owned Error (code + line + col). *)
let assert_check_source_precise ~label ~code ~line ~col source =
  let diags = P.check_source source in
  assert_bool (label ^ ": check_source reports an Error") (Diag.has_error diags);
  let errors = errors_of diags in
  let matching =
    List.filter (fun (d : Diag.t) -> String.equal d.Diag.code code) errors
  in
  assert_bool
    (label ^ ": check_source carries " ^ code ^ ", got: "
    ^ String.concat ", " (List.map (fun d -> d.Diag.code) errors))
    (matching <> []);
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure (label ^ ": diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": line") line loc.Diag.line_start;
          assert_equal ~msg:(label ^ ": column") col loc.Diag.col_start)
    matching

(** Script-record family (FC07 shape): `plutus v3` tokens route to the
    menhir owner. Retired — the product route names the menhir surface. *)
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

(** Script-record syntax that parses, then fails typing ([PASC-E2503]
    unknown type). The retired route retired it before typing; disarmed,
    parse admits and check reports the owned error. *)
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
    subrange. Retired — the product route names the menhir surface at 1:1
    instead of the old owned [PASC-E2001] at 4:21. *)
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
    the locked port, lane l88 b1). Retired — the product route names the
    canonical v2 surface. *)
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

(** Canonical-current family: no script-argument tokens. Retired — the
    product route names the canonical v2 surface at 1:1 instead of the old
    owned [PASC-P5-E012] at 5:1. *)
let malformed_canonical_source =
  String.concat "\n"
    [ "program BrokenCanonical;";
      "params Context";
      "begin";
      "  accept";
      "" ]

(* —— 1. FC07 script-record positive through the public CLI: admits —— *)

let test_cli_parse_admits_fc07_script_record _ =
  assert_cli_parse_admits ~label:"parse FC07 script-record"
    script_record_positive_source

(* —— 2. Malformed script-record negative: precise, Menhir-owned —— *)

let test_cli_parse_precise_malformed_script_record _ =
  (* r10 item 4: the malformed subrange parses nowhere, so [pascard parse]
     reports the owned [PASC-E2001] at 4:21 (was retired in r9). *)
  assert_cli_parse_precise ~label:"parse malformed script-record"
    ~code:"PASC-E2001" ~line:4 ~col:21
    malformed_script_record_source

(* —— 3. Parses before typing: parse admits, check reports the owned type error —— *)

let test_cli_parse_admits_semantic_script_record _ =
  (* Syntax parses on the menhir route, so [pascard parse] admits it;
     typing still fails with the owned unknown-type error. *)
  assert_cli_parse_admits ~label:"parse semantic-invalid script-record"
    semantic_invalid_script_record_source;
  assert_check_source_precise ~label:"check semantic-invalid script-record"
    ~code:"PASC-E2503" ~line:4 ~col:35
    semantic_invalid_script_record_source

(* —— 4. Canonical-current positive through the public CLI: admits —— *)

let test_cli_parse_admits_canonical_current _ =
  assert_cli_parse_admits ~label:"parse canonical current"
    canonical_positive_source

(* —— 5. Malformed canonical-current negative: precise (item 4) —— *)

let test_cli_parse_precise_malformed_canonical_current _ =
  (* r10 item 4: the truncated source parses nowhere, so [pascard parse]
     reports the owned [PASC-P5-E012] at 5:1 (was retired in r9). *)
  assert_cli_parse_precise ~label:"parse malformed canonical"
    ~code:"PASC-P5-E012" ~line:5 ~col:1
    malformed_canonical_source

(* —— 6. Controller family-census contract (acceptance guard): check_source
   accepts the locked FC07 port, and reports precise owned errors (never
   retirement) on both malformed older-route shapes. —— *)

let test_check_source_family_census _ =
  let fc07 = read_text fc07_port in
  assert_bool "check_source accepts locked FC07 with no Error"
    (errors_of (P.check_source ~filename:fc07_port fc07) = []);
  (* r10 item 4: both malformed shapes parse nowhere — precise owned
     errors, not retirement (were retired in r9). *)
  assert_check_source_precise ~label:"check malformed script-record"
    ~code:"PASC-E2001" ~line:4 ~col:21
    malformed_script_record_source;
  assert_check_source_precise ~label:"check malformed canonical"
    ~code:"PASC-P5-E012" ~line:5 ~col:1
    malformed_canonical_source

let () =
  run_test_tt_main
    ("parse-route-ownership-r1"
    >::: [ "cli_parse_admits_fc07_script_record"
           >:: test_cli_parse_admits_fc07_script_record;
           "cli_parse_precise_malformed_script_record"
           >:: test_cli_parse_precise_malformed_script_record;
           "cli_parse_admits_semantic_script_record"
           >:: test_cli_parse_admits_semantic_script_record;
           "cli_parse_admits_canonical_current"
           >:: test_cli_parse_admits_canonical_current;
           "cli_parse_precise_malformed_canonical_current"
           >:: test_cli_parse_precise_malformed_canonical_current;
           "check_source_family_census" >:: test_check_source_family_census ])
