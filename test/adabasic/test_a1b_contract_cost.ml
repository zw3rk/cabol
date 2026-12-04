open OUnit2

let absolute_path path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let cli =
  match Sys.getenv_opt "ADABASIC_A1B_CLI" with
  | Some path -> absolute_path path
  | None -> assert_failure "ADABASIC_A1B_CLI is not set"

let source name =
  match Sys.getenv_opt ("ADABASIC_A1B_" ^ String.uppercase_ascii name) with
  | Some path -> absolute_path path
  | None -> assert_failure ("missing source path for " ^ name)

let vesting_source = source "vesting"
let authorize_source = source "authorize"
let recovery_source = source "recovery"
let one = String.make 56 '1'
let two = String.make 56 '2'
let three = String.make 56 '3'
let ff = String.make 56 'f'

let read path = In_channel.with_open_bin path In_channel.input_all

let run ?cwd args =
  let stdout = Filename.temp_file "adabasic-a1b-cost-" ".stdout" in
  let stderr = Filename.temp_file "adabasic-a1b-cost-" ".stderr" in
  let command =
    (match cwd with
     | None -> ""
     | Some path -> "cd " ^ Filename.quote path ^ " && ")
    ^ String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout ^ " 2>" ^ Filename.quote stderr
  in
  let status = Sys.command command in
  let result = status, read stdout, read stderr in
  Sys.remove stdout;
  Sys.remove stderr;
  result

let temp_dir prefix =
  let path = Filename.temp_file prefix "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  path

let with_temp_dir prefix f =
  let directory = temp_dir prefix in
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name ->
          try Sys.remove (Filename.concat directory name) with Sys_error _ -> ())
        (Sys.readdir directory);
      try Unix.rmdir directory with Unix.Unix_error _ -> ())
    (fun () -> f directory)

let field name text =
  let prefix = name ^ "=" in
  match List.find_opt (fun item -> String.starts_with ~prefix item)
          (String.split_on_char ' ' (String.trim text)) with
  | Some item -> String.sub item (String.length prefix) (String.length item - String.length prefix)
  | None -> assert_failure ("missing field " ^ name ^ " in " ^ text)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let required_size name text = int_of_string (field name text)

let optional_size name text =
  match field name text with
  | "unavailable" -> None
  | value when String.starts_with ~prefix:"available:" value ->
      let prefix = "available:" in
      Some
        (int_of_string
           (String.sub value (String.length prefix)
              (String.length value - String.length prefix)))
  | value -> assert_failure ("unexpected availability for " ^ name ^ ": " ^ value)

let assert_under label ceiling value =
  assert_bool (label ^ " is positive") (value > 0);
  assert_bool (Printf.sprintf "%s ceiling (%d > %d)" label value ceiling)
    (value <= ceiling)

let assert_optional_under label ceiling = function
  | None -> ()
  | Some value -> assert_under label ceiling value

let assert_accepting_sizes validator stdout =
  let pretty_ceiling, compact_ceiling, map_ceiling, flat_ceiling,
      double_ceiling =
    match validator with
    (* EQ re-pin: the spending boundary checks the spent output reference
       (Basic_spent_ref); pretty 45,184 -> 62,956, flat 658 -> 879.
       Strict Bool closure: pretty 62,956 -> 68,258. The ceiling is the
       new measured value. *)
    | "Vesting" -> 68_258, 40_000, 100_000, 1_100, 1_100
    (* Enrolled S=8 remaining-counter: measured pretty 61,291. *)
    (* EQ re-pin: pretty 61,291 -> 80,727. *)
    | "Authorize" -> 80_727, 40_000, 100_000, 1_100, 1_100
    (* S1 ABI migration: the FC05 Claim route carries the real-shape paid
       walk (Address/credential layers, Map Value decode, byte-identical
       dedup); measured 200,140/86,890/35,731/1,783/1,789, ceilings ~+10%. *)
    (* Enrolled S=8 remaining-counter: measured pretty 231,929 / compact 100,653. *)
    (* EQ re-pin: pretty 233,447 -> 275,996, flat 1,968 -> 2,189, double
       1,974 -> 2,195.
       Strict Bool closure: pretty 275,996 -> 287,493, flat 2,189 -> 2,258,
       double 2,195 -> 2,264. The ceiling is the new measured value. *)
    | "Claim" -> 287_493, 110_000, 100_000, 2_258, 2_264
    (* S-02 re-pin (2026-08-17): the Spending ScriptInfo gate takes the Cancel
       route's pretty size from under 25,000 to 25,275. *)
    (* S-02 gate re-pin, corrected 2026-08-17 after independent review.
       The earlier note here cited 388 -> 600 flat and 394 -> 606 double as a
       before/after for this route. That was wrong twice over: those are the
       CURRENT values of two DIFFERENT routes (a4g Cancel and a4g Claim), not a
       transition, and this ceiling governs the a1b CLI Cancel route. Measured
       cost on this route is ~76 flat bytes, not the ~212 claimed. The ceiling
       is set just above the measured value rather than left at 700, which was
       loose enough to hide a real regression. *)
    (* Enrolled S=8 remaining-counter: measured pretty 29,472. *)
    (* EQ re-pin: pretty 29,472 -> 43,148, compact 19,566 -> 22,366, flat
       440 -> 660, double 446 -> 666. *)
    | "Cancel" -> 43_148, 22_366, 30_000, 660, 666
    | _ -> assert_failure ("unknown size ceilings for " ^ validator)
  in
  assert_under "pretty" pretty_ceiling (int_of_string (field "pretty" stdout));
  assert_under "compact" compact_ceiling (required_size "compact" stdout);
  assert_under "map" map_ceiling (required_size "map" stdout);
  assert_optional_under "flat" flat_ceiling (optional_size "flat" stdout);
  assert_optional_under "double" double_ceiling (optional_size "double" stdout)

let assert_accepting_cost validator stdout =
  match field "cost_status" stdout with
  | "Measured" ->
      let cpu = int_of_string (field "cost_cpu" stdout) in
      let memory = int_of_string (field "cost_memory" stdout) in
      assert_bool "positive measured cpu" (cpu > 0);
      assert_bool "positive measured memory" (memory > 0);
      (match validator with
       | "Vesting" ->
           (* EQ re-pin: CPU 19,203,043 -> 26,009,307, memory 73,701 ->
              100,315.
              Strict Bool closure: CPU 26,009,307 -> 27,813,877, memory
              100,315 -> 107,716. The ceiling is the new measured value. *)
           assert_bool "Vesting CPU ceiling" (cpu <= 27_813_877);
           assert_bool "Vesting memory ceiling" (memory <= 107_716)
       | "Authorize" ->
           assert_bool "Authorize CPU ceiling" (cpu <= 40_000_000);
           assert_bool "Authorize memory ceiling" (memory <= 200_000)
       | "Claim" | "Cancel" -> ()
       | _ -> assert_failure ("unknown cost ceilings for " ^ validator))
  | "Uncosted" ->
      assert_equal "unavailable" (field "cost_cpu" stdout);
      assert_equal "unavailable" (field "cost_memory" stdout);
      assert_bool "uncosted has an encoded reason"
        (String.length (field "cost_reason_hex" stdout) > 0)
  | value -> assert_failure ("unexpected cost status " ^ value)

let check_args path validator policy =
  ["contract"; "check"; path; "--validator"; validator] @ policy

let cost_args path validator policy live =
  ["contract"; "cost"; path; "--validator"; validator] @ policy @ live

let policy validator =
  match validator with
  | "Vesting" -> ["--beneficiary-hex"; one; "--deadline"; "100"]
  | "Authorize" -> ["--signer-a-hex"; one; "--signer-b-hex"; two;
                    "--signer-c-hex"; three]
  | "Claim" -> ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
  | "Cancel" -> ["--custodian-hex"; ff]
  | _ -> assert_failure "unknown test validator"

let accepting_live validator =
  match validator with
  | "Vesting" -> ["--tx-signer-hex"; one; "--tx-validity-lower"; "100"]
  | "Authorize" -> ["--tx-signer-hex"; one; "--tx-signer-hex"; two]
  | "Claim" -> ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
                "--tx-output"; one ^ ":10"]
  | "Cancel" -> ["--tx-signer-hex"; ff]
  | _ -> assert_failure "unknown test validator"

let rejecting_live validator =
  match validator with
  | "Vesting" -> ["--tx-signer-hex"; one; "--tx-validity-lower"; "0"]
  | "Authorize" -> ["--tx-signer-hex"; one]
  | "Claim" -> ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
                "--tx-output"; one ^ ":0"]
  | "Cancel" -> ["--tx-signer-hex"; one]
  | _ -> assert_failure "unknown test validator"

let content_digest text = Digest.to_hex (Digest.string text)

let expect_success path validator =
  let status, stdout, stderr =
    run (cost_args path validator (policy validator) (accepting_live validator))
  in
  (* FC05 compilation retains the backend's existing deterministic
     "CPS optimizations" diagnostic on stderr.  The public cost record is the
     single stdout line; operational failures below still require empty stdout. *)
  assert_equal ~msg:stderr 0 status;
  assert_equal 1 (List.length (String.split_on_char '\n' (String.trim stdout)));
  assert_equal "Accept" (field "runtime" stdout);
  assert_equal "Residual" (field "residual_mode" stdout);
  assert_accepting_sizes validator stdout;
  let flat = field "flat" stdout and double = field "double" stdout in
  assert_bool "flat/double availability is paired"
    ((String.starts_with ~prefix:"available:" flat
      && String.starts_with ~prefix:"available:" double)
     || (flat = "unavailable" && double = "unavailable"));
  let check_status, check_stdout, check_stderr =
    run (check_args path validator (policy validator))
  in
  assert_equal ~msg:check_stderr 0 check_status;
  List.iter (fun name -> assert_equal (field name check_stdout) (field name stdout))
    ["validator"; "build_fingerprint"; "policy_identity"; "source_filename_hex"; "map"];
  assert_equal (field "source_content" check_stdout) (field "source_content" stdout);
  assert_equal (string_of_int (String.length (read path)))
    (field "source_content_bytes" stdout);
  assert_equal (content_digest (read path)) (field "source_content_digest" stdout);
  assert_accepting_cost validator stdout

let test_accepting_identity_and_sizes _ =
  List.iter (fun (name, path) -> expect_success path name)
    [("Vesting", vesting_source); ("Authorize", authorize_source);
     ("Claim", recovery_source); ("Cancel", recovery_source)]

let test_rejecting_is_uncosted _ =
  List.iter (fun (name, path) ->
    let status, stdout, stderr =
      run (cost_args path name (policy name) (rejecting_live name))
    in
    assert_equal ~msg:stderr 0 status;
    assert_equal "Reject" (field "runtime" stdout);
    assert_equal "Uncosted" (field "cost_status" stdout);
    assert_equal "unavailable" (field "cost_cpu" stdout);
    assert_equal "unavailable" (field "cost_memory" stdout);
    assert_bool "reject reason is encoded"
      (String.length (field "cost_reason_hex" stdout) > 0);
    assert_bool "reject detail is encoded"
      (String.length (field "runtime_detail_hex" stdout) > 0))
     [("Vesting", vesting_source); ("Authorize", authorize_source);
     ("Claim", recovery_source); ("Cancel", recovery_source)]

let test_repeat_and_parallel_are_identical _ =
  with_temp_dir "adabasic-a1b-cost-parallel " (fun directory ->
      let sentinel = Filename.concat directory "sentinel" in
      Out_channel.with_open_bin sentinel (fun c -> output_string c "keep");
      let args = cost_args recovery_source "Claim" (policy "Claim")
          (accepting_live "Claim") in
      let first = run ~cwd:directory args in
      let repeat = run ~cwd:directory args in
      assert_equal first repeat;
      let jobs = List.init 4 (fun _ -> Domain.spawn (fun () -> run ~cwd:directory args)) in
      let parallel = List.map Domain.join jobs in
      List.iter (fun result -> assert_equal first result) parallel;
      assert_equal ["sentinel"] (Array.to_list (Sys.readdir directory)))

let test_negatives_are_empty_and_no_write _ =
  with_temp_dir "adabasic-a1b-cost-negative " (fun directory ->
      let sentinel = Filename.concat directory "sentinel" in
      let output = Filename.concat directory "would-write.uplc" in
      let snapshot () = Array.to_list (Sys.readdir directory) |> List.sort String.compare in
      let write path text = Out_channel.with_open_bin path (fun c -> output_string c text) in
      write sentinel "keep";
      let before = snapshot () in
      let expect args needle =
        let status, stdout, stderr = run ~cwd:directory args in
        assert_bool "negative status" (status <> 0);
        assert_equal "" stdout;
        assert_bool ("diagnostic: " ^ stderr) (contains stderr needle);
        assert_equal before (snapshot ())
      in
      expect ["contract"; "cost"; vesting_source] "ABAS-CLI-CONTRACT-VALIDATOR";
      expect ["contract"; "cost"; "--validator"; "Vesting"] "ABAS-CLI-CONTRACT-SOURCE";
      expect ["contract"; "cost"; vesting_source; vesting_source; "--validator"; "Vesting"]
        "ABAS-CLI-CONTRACT-POSITIONAL";
      expect (cost_args vesting_source "Vesting" (policy "Vesting")
                (accepting_live "Vesting") @ ["-o"; output])
        "ABAS-CLI-CONTRACT-OUTPUT";
      expect (cost_args vesting_source "Vesting" (policy "Vesting")
                (accepting_live "Vesting") @ ["--emit-flat"])
        "ABAS-CLI-CONTRACT-FLAG";
      expect ["contract"; "cost"; vesting_source; "--validator"; "Vesting";
              "--validator"; "Vesting"] "ABAS-CLI-CONTRACT-DUPLICATE";
      expect (cost_args vesting_source "Vesting" (policy "Vesting")
                ["--tx-signer-hex"; one; "--tx-validity-lower"; "not-a-number"])
        "ABAS-CLI-CONTRACT-INTEGER";
      expect (cost_args recovery_source "Cancel"
                ["--custodian-hex"; ff; "--beneficiary-hex"; one]
                ["--tx-signer-hex"; ff])
        "ABAS-CLI-CONTRACT-CROSS-VALIDATOR")

let test_legacy_route_unchanged _ =
  let status, _stdout, stderr = run ["cost"; vesting_source] in
  assert_bool "canonical ordinary cost accepts CONTRACT"
    (status = 0 || (status <> 0 && not (contains stderr "ABAS-CLI-CONTRACT-ROUTE")))

(* The canonical residual surface is intentionally exact FC01/FC03/FC05;
   nearby well-typed CONTRACTs must retain the stable envelope rejection. *)
let test_non_flagship_envelope_stays_rejected _ =
  let path = Filename.temp_file "adabasic-a1b-nearby-" ".abas" in
  let source =
    "CONTRACT Nearby\nTARGET Cardano.PlutusV3\nVALIDATOR Cancel SPENDING\n" ^
    "PARAMETER Custodian AS PaymentKeyHash\nPARAMETER Extra AS Lovelace\n" ^
    "REQUIRE TRANSACTION_SIGNED_BY(Custodian)\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  Fun.protect ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      Out_channel.with_open_bin path (fun c -> output_string c source);
      let status, stdout, stderr =
        run (cost_args path "Cancel" ["--custodian-hex"; ff] ["--tx-signer-hex"; ff])
      in
      assert_bool "nearby envelope rejected" (status <> 0);
      assert_equal "" stdout;
      assert_bool "stable envelope diagnostic"
        (contains stderr "ABAS-A4G-FC05-ENVELOPE"))

let suite = "a1b-contract-cost" >::: [
  "accepting-identity-and-sizes" >:: test_accepting_identity_and_sizes;
  "rejecting-is-uncosted" >:: test_rejecting_is_uncosted;
  "repeat-and-parallel-are-identical" >:: test_repeat_and_parallel_are_identical;
  "negatives-are-empty-and-no-write" >:: test_negatives_are_empty_and_no_write;
  "legacy-route-unchanged" >:: test_legacy_route_unchanged;
  "non-flagship-envelope-stays-rejected" >:: test_non_flagship_envelope_stays_rejected;
]

let () = run_test_tt_main suite
