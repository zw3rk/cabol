(** CLI parity smoke tests for the four newest frontends.

    Drives the real [forthano] / [lamada] / [linada] / [adatalk]
    executables (paths injected by the dune action via environment
    variables, mirroring [test/blaster_family]):

    1. [<lang> test FILE] runs the inline [@test] cases in FILE and
       exits 0 with a PASS line.
    2. [<lang> blaster FILE -o DIR] consumes the [@theorem] annotation
       (comment lines in each language's own idiom) and writes a
       complete Lean 4 + Blaster project. *)

open OUnit2

let ben =
  "0x82828282828282828282828282828282828282828282828282828282"

let exe_of var =
  match Sys.getenv_opt var with
  | Some v when v <> "" -> v
  | _ -> assert_failure ("missing environment variable " ^ var)

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1) in
  go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let rec mkdir_p path =
  if path = "" || path = "/" || Sys.file_exists path then ()
  else begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755
    with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let quote s =
  "'" ^ String.concat "'\\''" (String.split_on_char '\'' s) ^ "'"

let tmp_root =
  Filename.concat (match Sys.getenv_opt "TMPDIR" with Some d when d <> "" -> d | _ -> "/tmp")
    ("cabol-cli-parity-" ^ string_of_int (Unix.getpid ()))

let run exe args =
  let tag = string_of_int (Random.int 1_000_000_000) in
  let out_path = Filename.concat tmp_root ("stdout-" ^ tag ^ ".txt") in
  let err_path = Filename.concat tmp_root ("stderr-" ^ tag ^ ".txt") in
  let cmd =
    String.concat " "
      (List.map quote (exe :: args)
       @ [">"; quote out_path; "2>"; quote err_path]) in
  let rc = Sys.command cmd in
  let out = if Sys.file_exists out_path then read_file out_path else "" in
  let err = if Sys.file_exists err_path then read_file err_path else "" in
  (rc, out, err)

let assert_pluc () =
  assert_bool "pluc is required for <lang> blaster (run under nix develop)"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0)

type fixture = {
  lang : string;
  var : string;
  ext : string;
  prefix : string;
  suffix : string;
  contract : string;
}

let theorem_block prefix suffix =
  String.concat ""
    [ prefix ^ "@theorem 'VestingClaim'" ^ suffix ^ "\n";
      prefix ^ "@for spending" ^ suffix ^ "\n";
      prefix ^ "@assume valid context" ^ suffix ^ "\n";
      prefix ^ "@when signed by beneficiary of datum" ^ suffix ^ "\n";
      prefix ^ "@and validity start after deadline of datum" ^ suffix ^ "\n";
      prefix ^ "@accepts" ^ suffix ^ "\n";
      prefix ^ "@end" ^ suffix ^ "\n" ]

let test_block prefix suffix =
  let line s = prefix ^ s ^ suffix ^ "\n" in
  String.concat ""
    [ line "@test 'after deadline accepts'";
      line ("@set beneficiary = " ^ ben);
      line ("@set signatory = " ^ ben);
      line "@set deadline = 1000";
      line "@set validity-lower = 2000";
      line "@expect accept";
      line "@end" ]

let fixtures = [
  { lang = "forthano"; var = "CLI_PARITY_FORTHANO_EXE"; ext = "4th";
    prefix = "\\ "; suffix = "";
    contract =
      "RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END\n"
      ^ ": VALIDATE ( vesting-datum data -- bool )\n"
      ^ "  DROP\n  DUP >BENEFICIARY SIGNED-BY?\n"
      ^ "  SWAP >DEADLINE STARTS-AFTER?\n  AND ;\n"
      ^ "ENTRY SPENDING VALIDATE\n" };
  { lang = "lamada"; var = "CLI_PARITY_LAMADA_EXE"; ext = "lama";
    prefix = "; "; suffix = "";
    contract =
      "(module vesting\n"
      ^ "  (define-record vesting-datum 0\n"
      ^ "    (beneficiary pkh) (deadline posix-time))\n"
      ^ "  (define-validator vesting spending\n"
      ^ "    ((datum vesting-datum) (redeemer data))\n"
      ^ "    (require! (signed-by? (vesting-datum-beneficiary datum)) \"signatory missing\")\n"
      ^ "    (starts-after? (vesting-datum-deadline datum))))\n" };
  { lang = "linada"; var = "CLI_PARITY_LINADA_EXE"; ext = "lina";
    prefix = "// "; suffix = "";
    contract =
      "validator Vesting {\n"
      ^ "  datum record VestingDatum @0 {\n"
      ^ "    beneficiary: Pkh,\n    deadline: PosixTime\n  }\n"
      ^ "  redeemer opaque OpaqueRedeemer;\n"
      ^ "  spending validate(own: OwnInput, datum: VestingDatum, redeemer: OpaqueRedeemer) -> Bool {\n"
      ^ "    if tx.starts_strictly_after(datum.deadline) {\n"
      ^ "      authorize_spend(own, datum.beneficiary);\n"
      ^ "      return true;\n"
      ^ "    } else {\n"
      ^ "      reject(own, \"vesting conditions not met\");\n"
      ^ "    }\n  }\n}\n" };
  { lang = "adatalk"; var = "CLI_PARITY_ADATALK_EXE"; ext = "atalk";
    prefix = "\" "; suffix = " \"";
    contract =
      "\"Vesting: beneficiary signed and validity starts strictly after deadline.\"\n"
      ^ "Validator subclass: Vesting [\n"
      ^ "    datum VestingDatum tag: 0 [\n"
      ^ "        beneficiary : Pkh.\n"
      ^ "        deadline : PosixTime.\n"
      ^ "    ]\n\n"
      ^ "    redeemer VestingRedeemer opaque.\n\n"
      ^ "    validate: datum redeeming: redeemer [\n"
      ^ "        | tx |\n"
      ^ "        tx := self txInfo.\n"
      ^ "        ^ (tx signatories includes: datum beneficiary)\n"
      ^ "            and: [ tx validityRange startsStrictlyAfter: datum deadline ]\n"
      ^ "    ]\n]\n" };
  { lang = "objuplc"; var = "CLI_PARITY_OBJUPLC_EXE"; ext = "m";
    prefix = "// "; suffix = "";
    contract =
      "@record VestingDatum { Pkh beneficiary; PosixTime deadline; }\n"
      ^ "@opaque OpaqueRedeemer;\n"
      ^ "@validator(spending) Vesting\n"
      ^ "@implementation Vesting\n"
      ^ "- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {\n"
      ^ "  TxInfo tx = [self txInfo];\n"
      ^ "  if ([tx validityStartsAfter:datum.deadline]) {\n"
      ^ "    require([tx isSignedBy:datum.beneficiary]);\n"
      ^ "    return true;\n"
      ^ "  }\n  return false;\n}\n@end\n" };

]

let source_for f =
  theorem_block f.prefix f.suffix ^ f.contract
  ^ test_block f.prefix f.suffix

let file_for f =
  let dir = Filename.concat tmp_root f.lang in
  mkdir_p dir;
  let path = Filename.concat dir ("vesting." ^ f.ext) in
  write_file path (source_for f);
  path

let cli_test_tests =
  List.map
    (fun f ->
      (f.lang ^ " test verb" >:: fun _ ->
         let exe = exe_of f.var in
         let file = file_for f in
         let rc, out, err = run exe ["test"; file] in
         assert_equal ~msg:(f.lang ^ " test failed: " ^ err) 0 rc;
         assert_bool (f.lang ^ " test prints PASS")
           (contains out "PASS")))
    fixtures

let cli_blaster_tests =
  List.map
    (fun f ->
      (f.lang ^ " blaster verb" >:: fun _ ->
         assert_pluc ();
         let exe = exe_of f.var in
         let file = file_for f in
         let out_dir = Filename.concat tmp_root (f.lang ^ "-blaster") in
         let rc, _out, err = run exe ["blaster"; file; "-o"; out_dir] in
         assert_equal ~msg:(f.lang ^ " blaster failed: " ^ err) 0 rc;
         assert_bool (f.lang ^ " blaster writes Theorems.lean")
           (Sys.file_exists
              (Filename.concat out_dir "CabolBlaster/Theorems.lean"))))
    fixtures

let cli_unchecked_tests =
  List.map
    (fun f ->
      (f.lang ^ " compile --unchecked parity" >:: fun _ ->
         let exe = exe_of f.var in
         let file = file_for f in
         let dir = Filename.concat tmp_root f.lang in
         let checked_path = Filename.concat dir "vesting.checked.uplc" in
         let unchecked_path = Filename.concat dir "vesting.unchecked.uplc" in
         let (rc1, _o1, e1) =
           run exe ["compile"; file; "-O3"; "-o"; checked_path] in
         assert_equal ~msg:(f.lang ^ " checked compile failed: " ^ e1) 0 rc1;
         let (rc2, _o2, e2) =
           run exe ["compile"; file; "--unchecked"; "-O3"; "-o"; unchecked_path] in
         assert_equal ~msg:(f.lang ^ " --unchecked compile failed: " ^ e2) 0 rc2;
         let checked_size = String.length (read_file checked_path) in
         let unchecked_size = String.length (read_file unchecked_path) in
         assert_bool
           (Printf.sprintf
              "%s --unchecked (%d) must be strictly smaller than checked (%d)"
              f.lang unchecked_size checked_size)
           (unchecked_size < checked_size);
         let (rc3, out3, e3) = run exe ["test"; "--unchecked"; file] in
         assert_equal ~msg:(f.lang ^ " --unchecked test failed: " ^ e3) 0 rc3;
         assert_bool (f.lang ^ " --unchecked test prints PASS")
           (contains out3 "PASS")))
    fixtures

let tests = cli_test_tests @ cli_blaster_tests @ cli_unchecked_tests

let () =
  mkdir_p tmp_root;
  Random.init 42;
  run_test_tt_main ("cli_parity" >::: tests)
