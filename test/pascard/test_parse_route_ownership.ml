(* FAM-1 (Phase-8, 2026-11-13) conversion of
   WO-PASCARD-PARSE-ROUTE-OWNERSHIP-R1: public `pascard parse` accepts the
   one forward surface (locked) and retires every older shape with its
   named diagnostic. The retired canonical-v2 and Menhir script-record
   routes no longer parse or compile: they report [PASC-SURFACE-RETIRED]
   (located 1:1, forward form named) and produce no artifact. The legacy
   line-oriented shape keeps [PASC-CLI-LEGACY-RETIRE] (message retargeted
   to the locked form). Parse stays syntax-only: a locked source whose
   syntax parses but whose typing fails still parses exit 0 while
   [Pascard.check_source] reports an Error. *)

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

let locked_fixture =
  match Sys.getenv_opt "PASCARD_LOCKED_FIXTURE" with
  | Some p when Sys.file_exists p -> p
  | _ ->
      Filename.concat (Sys.getcwd ())
        "test/family/locked_fc01/family_vesting_claim.pascard"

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
  let out_p = Filename.temp_file "pasc_parse_fam1_out" ".txt" in
  let err_p = Filename.temp_file "pasc_parse_fam1_err" ".txt" in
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

(** Retired canonical-v2 shape: [params Context], no script-argument
    tokens. Retires before any parse diagnostic fires. *)
let retired_canonical_source =
  String.concat "\n"
    [ "program BrokenCanonical;";
      "params Context";
      "begin";
      "  accept";
      "" ]

(** Retired Menhir script-record shape: [plutus]/[purpose] tokens route
    here even when the body is malformed. *)
let retired_script_record_source =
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

(** Retired legacy line-oriented shape: no [';'] after the program name. *)
let retired_legacy_source =
  String.concat "\n" [ "program AcceptFixture"; "params ctx"; "accept"; "" ]

(** Locked shape that parses but fails typing: the var section names an
    undeclared unit type ([PASC-EP-E005] at 8:15). *)
let locked_bad_type_source =
  let fixture = read_text locked_fixture in
  let needle = "ClaimDatum: VestingDatumV1.VestingDatum;" in
  let replacement = "ClaimDatum: VestingDatumV1.Nope;" in
  let n = String.length needle in
  let m = String.length fixture in
  let rec find i =
    if i + n > m then failwith "locked fixture changed shape"
    else if String.sub fixture i n = needle then i
    else find (i + 1)
  in
  let i = find 0 in
  String.sub fixture 0 i ^ replacement
  ^ String.sub fixture (i + n) (m - i - n)

(* —— 1. Locked positive through the public CLI —— *)

let test_cli_parse_accepts_locked _ =
  let status, stdout, stderr = cli_parse locked_fixture in
  assert_bool
    ("parse locked must exit 0, got " ^ string_of_int status ^ "\n\
      stderr:\n" ^ stderr)
    (status = 0);
  assert_bool "parse locked prints the program name"
    (contains ~sub:"name: FamilyVestingClaim" stdout);
  assert_bool "parse locked prints the params"
    (contains ~sub:"params: [ctx]" stdout);
  assert_bool "parse locked prints the body kinds"
    (contains ~sub:"body: [require-cardano; require-cardano; accept]" stdout)

(* —— 2. Retired canonical-v2 negative: named retirement, not PASC-P5-E012 —— *)

let test_cli_parse_rejects_retired_canonical _ =
  with_temp_source ~prefix:"pasc_parse_fam1_can_" retired_canonical_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool "retired canonical parse must exit nonzero" (status <> 0);
      assert_equal ~msg:"failure keeps stdout empty" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "owned retirement code"
        (contains ~sub:"PASC-SURFACE-RETIRED" stderr);
      assert_bool "owned located retirement points at 1:1"
        (contains ~sub:":1:1" stderr);
      assert_bool "forward form is named"
        (contains ~sub:"locked surface" stderr);
      assert_bool "must not fall through to the canonical route"
        (not (contains ~sub:"PASC-P5-E012" stderr)))

(* —— 3. Retired script-record negative: retirement, not PASC-E2001 —— *)

let test_cli_parse_rejects_retired_script_record _ =
  with_temp_source ~prefix:"pasc_parse_fam1_msr_"
    retired_script_record_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool "retired script-record parse must exit nonzero"
        (status <> 0);
      assert_equal ~msg:"failure keeps stdout empty" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "owned retirement code"
        (contains ~sub:"PASC-SURFACE-RETIRED" stderr);
      assert_bool "owned located retirement points at 1:1"
        (contains ~sub:":1:1" stderr);
      assert_bool "must not fall through to the Menhir route"
        (not (contains ~sub:"PASC-E2001" stderr)))

(* —— 4. Retired legacy negative keeps its own code, names the locked form —— *)

let test_cli_parse_rejects_legacy _ =
  with_temp_source ~prefix:"pasc_parse_fam1_leg_" retired_legacy_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool "retired legacy parse must exit nonzero" (status <> 0);
      assert_equal ~msg:"failure keeps stdout empty" ~printer:(fun s -> s) ""
        (String.trim stdout);
      assert_bool "legacy retirement code"
        (contains ~sub:"PASC-CLI-LEGACY-RETIRE" stderr);
      assert_bool "legacy names the locked forward form"
        (contains ~sub:"locked surface" stderr))

(* —— 5. Syntax-only guard: typing error still parses; check reports Error —— *)

let test_cli_parse_stays_syntax_only _ =
  with_temp_source ~prefix:"pasc_parse_fam1_sem_" locked_bad_type_source
    (fun path ->
      let status, stdout, stderr = cli_parse path in
      assert_bool
        ("locked bad-type must still parse exit 0, got "
       ^ string_of_int status ^ "\n\
         stderr:\n" ^ stderr)
        (status = 0);
      assert_bool "parse still prints the program name"
        (contains ~sub:"name: FamilyVestingClaim" stdout);
      let errors =
        errors_of (P.check_source ~filename:path locked_bad_type_source)
      in
      assert_bool "check_source reports the unknown-type Error"
        (has_code "PASC-EP-E005" errors))

(* —— 6. check_source census: accepts locked, retires all three old shapes —— *)

let test_check_source_family_census _ =
  let locked = read_text locked_fixture in
  assert_bool "check_source accepts locked with no Error"
    (errors_of (P.check_source ~filename:locked_fixture locked) = []);
  assert_bool "check_source retires canonical (PASC-SURFACE-RETIRED)"
    (has_code "PASC-SURFACE-RETIRED"
       (errors_of
          (P.check_source ~filename:"canon.pascard" retired_canonical_source)));
  assert_bool "check_source retires script-record (PASC-SURFACE-RETIRED)"
    (has_code "PASC-SURFACE-RETIRED"
       (errors_of
          (P.check_source ~filename:"msr.pascard"
             retired_script_record_source)));
  assert_bool "check_source retires legacy (PASC-CLI-LEGACY-RETIRE)"
    (has_code "PASC-CLI-LEGACY-RETIRE"
       (errors_of
          (P.check_source ~filename:"leg.pascard" retired_legacy_source)))

let () =
  run_test_tt_main
    ("parse-route-ownership-fam1"
    >::: [ "cli_parse_accepts_locked" >:: test_cli_parse_accepts_locked;
           "cli_parse_rejects_retired_canonical"
           >:: test_cli_parse_rejects_retired_canonical;
           "cli_parse_rejects_retired_script_record"
           >:: test_cli_parse_rejects_retired_script_record;
           "cli_parse_rejects_legacy" >:: test_cli_parse_rejects_legacy;
           "cli_parse_stays_syntax_only" >:: test_cli_parse_stays_syntax_only;
           "check_source_family_census" >:: test_check_source_family_census ])
