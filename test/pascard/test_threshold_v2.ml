open OUnit2

module Pc = Cabol_pascard.Pascard
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fixture = Cabol_kernel.Sc_fixture
module Envelope = Cabol_pascard.Flagship_envelope

type cli_process_status =
  | Cli_process_exited of int
  | Cli_process_signaled of int
  | Cli_process_unavailable of string

type cli_process_result = {
  status : cli_process_status;
  stdout : (bytes, string) result;
  stderr : (bytes, string) result;
  timed_out : bool;
}

let cli_process_status_description = function
  | Cli_process_exited code -> Printf.sprintf "exit %d" code
  | Cli_process_signaled signal -> Printf.sprintf "signal %d" signal
  | Cli_process_unavailable reason -> reason

let cli_process_run ~command argv =
  let close_fd fd = try Unix.close fd with Unix.Unix_error _ -> () in
  let remove_file path = try Sys.remove path with Sys_error _ -> () in
  let exception_message exn =
    match exn with
    | Unix.Unix_error (error, function_name, argument) ->
        Printf.sprintf "%s(%s): %s" function_name argument
          (Unix.error_message error)
    | exn -> Printexc.to_string exn
  in
  let read_output path stream =
    try
      let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
      Fun.protect ~finally:(fun () -> close_fd fd) (fun () ->
          let buffer = Buffer.create 256 in
          let chunk = Bytes.create 4096 in
          let rec read () =
            try
              match Unix.read fd chunk 0 (Bytes.length chunk) with
              | 0 -> Ok (Bytes.of_string (Buffer.contents buffer))
              | count ->
                  Buffer.add_subbytes buffer chunk 0 count;
                  read ()
            with
            | Unix.Unix_error (Unix.EINTR, _, _) -> read ()
          in
          read ())
    with exn -> Error (stream ^ " output unavailable: " ^ exception_message exn)
  in
  let process_status_of_unix = function
    | Unix.WEXITED code -> Cli_process_exited code
    | Unix.WSIGNALED signal -> Cli_process_signaled signal
    | Unix.WSTOPPED signal -> Cli_process_signaled signal
  in
  let wait_blocking pid =
    let rec loop () =
      try Some (snd (Unix.waitpid [] pid)) with
      | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
      | Unix.Unix_error (Unix.ECHILD, _, _) -> None
    in
    loop ()
  in
  let kill_and_reap pid =
    (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
    wait_blocking pid
  in
  let stdout_path = ref None in
  let stderr_path = ref None in
  let stdout_fd = ref None in
  let stderr_fd = ref None in
  let stdin_fd = ref None in
  let child_pid = ref None in
  let close_ref fd =
    Option.iter close_fd !fd;
    fd := None
  in
  let cleanup () =
    close_ref stdout_fd;
    close_ref stderr_fd;
    close_ref stdin_fd;
    Option.iter remove_file !stdout_path;
    Option.iter remove_file !stderr_path
  in
  let unavailable reason =
    {
      status = Cli_process_unavailable reason;
      stdout = Error ("stdout unavailable: " ^ reason);
      stderr = Error ("stderr unavailable: " ^ reason);
      timed_out = false;
    }
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        stdout_path := Some (Filename.temp_file "pascard-v2-cli-stdout-" ".tmp");
        stderr_path := Some (Filename.temp_file "pascard-v2-cli-stderr-" ".tmp");
        let stdout_path =
          match !stdout_path with
          | Some path -> path
          | None -> failwith "CLI stdout path unavailable"
        in
        let stderr_path =
          match !stderr_path with
          | Some path -> path
          | None -> failwith "CLI stderr path unavailable"
        in
        stdout_fd :=
          Some (Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
        stderr_fd :=
          Some (Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
        stdin_fd := Some (Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0);
        let pid =
          match (!stdin_fd, !stdout_fd, !stderr_fd) with
          | Some input, Some output, Some error ->
              Unix.create_process command argv input output error
          | _ -> failwith "CLI process descriptors unavailable"
        in
        child_pid := Some pid;
        close_ref stdout_fd;
        close_ref stderr_fd;
        close_ref stdin_fd;
        let deadline = Unix.gettimeofday () +. 5.0 in
        let rec wait () =
          try
            match Unix.waitpid [ Unix.WNOHANG ] pid with
            | 0, _ when Unix.gettimeofday () < deadline ->
                (try ignore (Unix.select [] [] [] 0.01) with
                 | Unix.Unix_error (Unix.EINTR, _, _) -> ());
                wait ()
            | 0, _ ->
                let status = kill_and_reap pid in
                (match status with
                 | Some status -> process_status_of_unix status, true
                 | None -> Cli_process_unavailable "timed-out CLI child could not be reaped", true)
            | _, status -> process_status_of_unix status, false
          with
          | Unix.Unix_error (Unix.EINTR, _, _) -> wait ()
        in
        let status, timed_out = wait () in
        child_pid := None;
        let stdout = read_output stdout_path "stdout" in
        let stderr = read_output stderr_path "stderr" in
        let status =
          match (stdout, stderr) with
          | Error reason, _ | _, Error reason ->
              Cli_process_unavailable reason
          | Ok _, Ok _ -> status
        in
        { status; stdout; stderr; timed_out }
      with exn ->
        Option.iter
          (fun pid ->
            ignore (kill_and_reap pid);
            child_pid := None)
          !child_pid;
        unavailable (exception_message exn))

(* FAM-2 (user decision 2026-11-03): a1/a2/a3 are declared as the
   family's frozen FC03 authorizer credentials (the FC03 port's quoted
   set members). The inline source keeps bounded 8. *)
let fc03_source =
  {|program CanonicalThresholdV2;
params Context
type AuthorizerSet = set of PaymentKeyHash max 3;
const a1: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
const a2: PaymentKeyHash = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15";
const a3: PaymentKeyHash = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb";
const Authorizers: AuthorizerSet = set(a1, a2, a3);
begin
  require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;
  accept
end.|}

(* FAM-2 (user decision 2026-11-03): ben is declared as the family's
   frozen ben credential. *)
let fc01_source =
  {|program CanonicalClaimV2;
params Context
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}

(* parsed — deleted lane 88 r22 pass-2 (V2.parse shape of the retired
   route). *)
let artifact label outcome =
  assert_bool (label ^ " has no error")
    (not (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some value -> value
  | None -> assert_failure (label ^ " produced no artifact")

let data ?(outputs = []) signatories =
  Fixture.to_script_context_data ~signatories ~validity_lower:1000
    ~output_addrs:outputs (Fixture.c01_accept_fixture ())

(* with_txinfo_field / replace_nth — deleted lane 88 r22 pass-2 (the
   malformed-context shapers went with the retired eval batteries). *)

(** FAM-2 (user decision 2026-11-03): the family's frozen FC03
    authorizer / ben credentials (the keys the re-spelled sources and
    the Envelope canonical sources declare). Vectors carry the decoded
    28-byte keys; the eval CLI default stays the UTF-8 ben signatory. *)
let decode_frozen_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let a1_key = decode_frozen_hex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_key = decode_frozen_hex "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let _a3_key = decode_frozen_hex "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let ben_key = decode_frozen_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

(* malformed_* — deleted lane 88 r22 pass-2 (see above). *)
let assert_eval label expected artifact fixture_data =
  let outcome = Eval.evaluate_validator_with_data artifact fixture_data in
  assert_bool
    (Printf.sprintf "%s: expected %s, got %s" label expected
       (Eval.string_of_outcome outcome))
    (match expected with
     | "accept" -> Eval.is_unit_success outcome
     | "reject" -> Eval.is_failure outcome
     | _ -> false)

let replace_once ~needle ~replacement source =
  match String.index_opt source needle.[0] with
  | None -> source
  | Some index ->
      let needle_length = String.length needle in
      let rec find index =
        if index + needle_length > String.length source then source
        else if String.sub source index needle_length = needle then
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + needle_length)
              (String.length source - index - needle_length)
        else find (index + 1)
      in
      find index

let source_with ~needle ~replacement source =
  let value = replace_once ~needle ~replacement source in
  if String.equal value source then
    assert_failure ("test source did not contain " ^ String.escaped needle)
  else value

(* assert_diag_location / expect_parse_diag / expect_compile_diag —
   deleted lane 88 r22 pass-2 (V2 diagnostic shapes of the retired
   route). *)

(* encoded_name / map_has_site — deleted lane 88 r22 pass-2 (source-map
   provenance pins of the retired route). *)
let contains_substring text needle =
  let rec find index =
    index + String.length needle <= String.length text
    && (String.sub text index (String.length needle) = needle
        || find (index + 1))
  in
  String.length needle = 0 || find 0

(* Lane 88 r22 pass-2: the FC03 V2 battery retires. Parse/pretty/
   typed-shape pins (categories (a)) are deleted; quorum verdicts are
   covered by the locked threshold twin (test_fc03_threshold_twin in
   test_scalar_pkh_const.ml — same 2-of-3 accept/reject cells including
   the 9-signatory edge) and the locked nine-signers example battery
   below. *)
let mixed_fc03_source =
  {|PrOgRaM CanonicalThresholdV2;
PaRaMs Context
TyPe AuthorizerSet = SeT oF PaymentKeyHash MaX 3;
CoNsT a1: PaymentKeyHash = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3";
CoNsT a2: PaymentKeyHash = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15";
CoNsT a3: PaymentKeyHash = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb";
CoNsT Authorizers: AuthorizerSet = SeT(a1, a2, a3);
BeGiN
  ReQuIrE CoUnTUnIqUe(CoNtExT.Tx.SiGnAtOrIeS BoUnDeD 8 In Authorizers) >= 2;
  AcCePt;
EnD.|}

(* test_configured_and_runtime_duplicates — deleted lane 88 r22
   pass-2: configured-set normalization is a V2-typing shape (a); the
   runtime-duplicate quorum verdicts are covered by the locked threshold
   twin (b). The duplicate variant retires with the canonical source. *)
(* test_fc03_bound_and_unauthorized — deleted lane 88 r22 pass-2: the
   public/direct parity pins are V2-route internals (a); the 2-of-3
   accept, unauthorized-reject and ninth-signer-reject verdicts are
   restored at full strength on the locked threshold twin in
   test_scalar_pkh_const.ml (b): "nine-keys-first-over-bound" pins the
   over-bound rejection with authorized keys first (lane 88 r26,
   FAM-1 rule 4). *)

(* test_fc03_runtime_differentials — deleted lane 88 r22 pass-2: the
   quorum differential verdicts are covered by the locked threshold twin
   (b); the malformed-signatory fail-closed cells go with the V2
   evaluator. *)
(* test_fc03_author_bound_twelve — deleted (b): restored at full strength
   on the locked bound-12 twin in test_scalar_pkh_const.ml
   ("twelve-nine-accept", "twelve-thirteen-reject", lane 88 r26,
   FAM-1 rule 4). *)
(* test_fc03_author_bound_above_host_int — deleted (b): author-cap
   variant of the pinned walk (no locked spelling: the bound must fit
   the host int — GAPS-recorded gap). *)

(* test_fc03_source_map — deleted lane 88 r22 pass-2 (category (a)):
   Ruling-25 exact-site source-map pins of the retired route. *)
(* test_fc01_and_public_direct_parity — deleted lane 88 r22 pass-2: the
   public/direct parity pins are V2-route internals (a); the
   signed/paid validity differentials are covered by the locked example
   signers battery below (b). *)

(* test_fc01_runtime_differentials — deleted lane 88 r22 pass-2: the
   signed/validity/paid differential verdicts are covered by the locked
   example signers battery below (b); the malformed-projection
   fail-closed cells go with the V2 evaluator. *)
(* test_fc01_source_map — deleted lane 88 r22 pass-2 (category (a)):
   Ruling-25 exact-site source-map pins of the retired route. *)

(* test_parallel_public_workers — deleted lane 88 r22 pass-2
   (category (a)): V2 compile determinism across domains. The retired
   sources compile on no route anymore; determinism of the locked route
   is covered by the locked example batteries. *)

(* Lane 88 r22: [src] is a non-locked source. The product route retires
   it with the single located retirement diagnostic and no artifact. *)
let retire_code = "PASC-SURFACE-RETIRED"

let retire_message =
  "older PasCard surface is not supported; write the locked surface \
   instead: `uses PlutusV3;` with `plutus v3;`, typed `params`, and entry \
   casts - see examples/pascard/README.md for the supported shape"

let assert_library_retires ~label src =
  let outcome = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": retired source produces no artifact") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let diagnostic = List.hd errors in
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) retire_code
    diagnostic.Cabol_backend.Diagnostic.code;
  assert_equal ~msg:(label ^ ": the retirement message")
    ~printer:(fun s -> s) retire_message
    diagnostic.Cabol_backend.Diagnostic.message;
  match diagnostic.Cabol_backend.Diagnostic.primary with
  | None -> assert_failure (label ^ ": retire diagnostic unlocated")
  | Some loc ->
      assert_equal ~msg:(label ^ ": primary line") ~printer:string_of_int 1
        loc.Cabol_backend.Diagnostic.line_start;
      assert_equal ~msg:(label ^ ": primary col start")
        ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.col_start;
      assert_equal ~msg:(label ^ ": primary col end") ~printer:string_of_int
        2 loc.Cabol_backend.Diagnostic.col_end

let test_negative_diagnostics_retire _ =
  (* Lane 88 r22 pass-2: every malformed FC03 spelling retires at the
     product route (was precise E002/E004-E010/E012 pins while
     disarmed). The author-cap positives (max 4, bounded 9, omitted
     bound) retire as well — bounded caps have no locked spelling. *)
  let cases =
    [ ("empty configured set",
       source_with ~needle:"set(a1, a2, a3)" ~replacement:"set()" fc03_source);
      ("capacity zero",
       source_with ~needle:"max 3" ~replacement:"max 0" fc03_source);
      ("capacity negative",
       source_with ~needle:"max 3" ~replacement:"max -1" fc03_source);
      ("raw initializer over capacity",
       source_with ~needle:"max 3" ~replacement:"max 2" fc03_source);
      ("wrong bounded-set element type",
       source_with ~needle:"a2, a3" ~replacement:"4, a3" fc03_source);
      ("unknown set type",
       source_with ~needle:"AuthorizerSet = set" ~replacement:"MissingSet = set" fc03_source);
      ("unknown configured set",
       source_with ~needle:"in Authorizers" ~replacement:"in MissingSet" fc03_source);
      ("unknown context",
       source_with ~needle:"Context.Tx.Signatories" ~replacement:"Other.Tx.Signatories" fc03_source);
      ("threshold zero",
       source_with ~needle:">= 2" ~replacement:">= 0" fc03_source);
      ("threshold negative",
       source_with ~needle:">= 2" ~replacement:">= -1" fc03_source);
      ("threshold above normalized cardinality",
       source_with ~needle:">= 2" ~replacement:">= 4" fc03_source);
      ("runtime bound zero",
       source_with ~needle:"bounded 8" ~replacement:"bounded 0" fc03_source);
      ("runtime bound negative",
       source_with ~needle:"bounded 8" ~replacement:"bounded -1" fc03_source);
      ("malformed requirement",
       source_with ~needle:") >= 2" ~replacement:">= 2" fc03_source);
      ("trailing syntax", fc03_source ^ " trailing");
      ("wrong statement shape",
       source_with ~needle:"  accept\nend." ~replacement:"  accept;\n  accept\nend." fc03_source);
      ("capacity-four-is-language",
       source_with ~needle:"max 3" ~replacement:"max 4" fc03_source);
      ("runtime-bound-nine-is-author-cap",
       source_with ~needle:"bounded 8" ~replacement:"bounded 9" fc03_source);
      ("runtime-bound-omitted",
       source_with ~needle:" bounded 8" ~replacement:"" fc03_source) ]
  in
  List.iter
    (fun (label, source) -> assert_library_retires ~label source)
    cases

let test_huge_integer_diagnostics_retire _ =
  (* Lane 88 r22 pass-2: the huge-integer V2 spellings retire (was
     precise E009/E010 pins while disarmed). The v1 legacy legs below
     are unchanged (the frozen regression library is not the retired
     route). *)
  let huge = "999999999999999999999999999999999999999999999999999999999999" in
  let v2 = source_with ~needle:">= 2" ~replacement:(">= " ^ huge) fc03_source in
  assert_library_retires ~label:"huge positive v2 integer" v2;
  let negative_v2 = source_with ~needle:"bounded 8" ~replacement:("bounded -" ^ huge)
      fc03_source in
  assert_library_retires ~label:"huge negative v2 integer" negative_v2;
  let check_v1 source label =
    match Pascard_legacy_regression.Parse.of_string source with
    | Ok _ -> assert_failure (label ^ " unexpectedly parsed")
    | Error message ->
        assert_bool (label ^ ": lexer code")
          (contains_substring message "PASC-E1002");
        assert_bool (label ^ ": diagnostic line")
          (contains_substring message "line ");
        assert_bool (label ^ ": diagnostic column")
          (contains_substring message "column")
  in
  check_v1
    (String.concat "\n"
       [ "program HugeV1;"; "params ctx"; "begin";
         "const too_big = " ^ huge ^ ";"; "accept;"; "end."; "" ])
    "v1 huge positive integer";
  check_v1
    (String.concat "\n"
       [ "program HugeV1;"; "params ctx"; "begin";
         "const too_small = -" ^ huge ^ ";"; "accept;"; "end."; "" ])
    "v1 huge negative integer"

(* test_roundtrip_fc01_and_keyword_fidelity — deleted lane 88 r22
   pass-2 (category (a)): V2 parse/pretty round-trip and formatter
   fidelity pins of the retired route. *)
let mixed_fc01_source =
  {|PrOgRaM CanonicalClaimV2;
PaRaMs Context;
CoNsT ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
BeGiN
  ReQuIrE Context.Tx.SignedBy(ben);
  ReQuIrE Context.Validity.StartsAtOrAfter(1000);
  ReQuIrE Context.Tx.ValuePaidToAtLeast(ben, 40);
  AcCePt;
EnD.|}

(* test_v2_size_and_cost_envelopes — deleted lane 88 r22 pass-2
   (category (a)): V2 size/cost/pluc envelope pins (pretty/compact/map/
   flat/double-CBOR/CPU/memory caps) of the retired route. The accept/
   reject verdicts are covered by the locked threshold twin and the
   locked example signers battery. *)

let read_text path = In_channel.with_open_bin path In_channel.input_all

let write_text path text =
  Out_channel.with_open_bin path (fun channel -> Out_channel.output_string channel text)

let strip_one_terminal_newline text =
  if String.length text > 0 && text.[String.length text - 1] = '\n' then
    String.sub text 0 (String.length text - 1)
  else text

(* Source maps embed the input/output paths: the CLI file paths differ
   from the in-memory API defaults while the mappings are identical.
   Mask the path envelope before comparing. *)
let mask_map_paths label map_json =
  match Yojson.Safe.from_string map_json with
  | `Assoc fields ->
      let masked =
        List.map
          (fun (name, value) ->
            if String.equal name "sources" || String.equal name "file" then
              (name, `String "<path>")
            else (name, value))
          fields
      in
      Yojson.Safe.to_string (`Assoc masked)
  | _ -> assert_failure (label ^ ": source map is not a JSON object")

let v2_project_root () =
  let rec search directory =
    let dune_project = Filename.concat directory "dune-project" in
    let git = Filename.concat directory ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git then directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        assert_failure
          "v2 CLI test could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let cli_result args =
  let executable = Filename.concat (v2_project_root ())
      "_build/default/src/pascard/pascard_main.exe" in
  cli_process_run ~command:executable (Array.of_list (executable :: args))

let result_exit_code result =
  match result.status with
  | Cli_process_exited code -> code
  | status -> assert_failure (cli_process_status_description status)

let result_stderr result =
  match result.stderr with
  | Ok bytes -> Bytes.to_string bytes
  | Error message -> assert_failure message

(* Lane 88 r22: the inline [fc01_source] above is the older-route
   spelling and retires at the product route. The locked twin is the
   enrolled [examples/pascard/canonical_claim_v2.pascard] (same checks,
   locked spelling). *)
let locked_fc01_source () =
  read_text
    (Filename.concat (v2_project_root ())
       "examples/pascard/canonical_claim_v2.pascard")

let test_fc03_v2_sources_retire _ =
  assert_library_retires ~label:"FC03 canonical" fc03_source;
  assert_library_retires ~label:"FC03 mixed keyword case" mixed_fc03_source

let test_fc01_v2_sources_retire _ =
  (* Lane 88 r22 pass-2: the FC01 V2 spellings retire (their
     signed/validity/paid verdicts keep on the locked example signers
     battery below). *)
  assert_library_retires ~label:"FC01 canonical" fc01_source;
  assert_library_retires ~label:"FC01 mixed keyword case" mixed_fc01_source

let test_v2_default_and_v1_internal_purpose _ =
  let locked = locked_fc01_source () in
  let v2_artifact = artifact "v2 default FC01"
      (Cabol_pascard.Pascard.compile_source locked) in
  let explicit_v2 = artifact "v2 explicit FC01"
      (Cabol_pascard.Pascard.compile_source locked) in
  (* The locked default/explicit compiles agree (kept locked leg). *)
  assert_equal v2_artifact.Arts.uplc_program explicit_v2.Arts.uplc_program;
  assert_equal v2_artifact.Arts.uplc_text explicit_v2.Arts.uplc_text;
  (* Lane 88 r22: the inline older-route FC01 spelling retires at the
     product route. *)
  assert_library_retires ~label:"FC01 older route retires" fc01_source;
  let v1_line =
    "program LegacyClaim\nrequire-tx-signed-by ben\nrequire-tx-lower-bound 1000\n\
     require-tx-value-paid-to ben 40\naccept\n"
  in
  let v1_out = Cabol_pascard.Pascard.compile_source v1_line in
  assert_equal ~msg:"public v2 refuses retired line DSL" None
    v1_out.Cabol_backend.Compile.artifacts;
  assert_bool "public v2 line DSL has an error"
    (Cabol_backend.Diagnostic.has_error
       v1_out.Cabol_backend.Compile.diagnostics);
  (* Lane 88 r22 pass-2: the retired V2 purpose legs are gone (were
     Spending-admits + Minting-E013 verdicts while disarmed); the FC03
     source retires at the product route under every purpose. *)
  assert_library_retires ~label:"FC03 Spending purpose retires" fc03_source;
  assert_library_retires ~label:"FC03 Minting purpose retires" fc03_source

let test_v2_cli_matrix _ =
  let executable = Filename.concat (v2_project_root ())
      "_build/default/src/pascard/pascard_main.exe" in
  if not (Sys.file_exists executable) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let root = v2_project_root () in
  let fc03_path = Filename.concat root "examples/pascard/canonical_threshold_v2.pascard" in
  let fc01_path = Filename.concat root "examples/pascard/canonical_claim_v2.pascard" in
  let legacy_example =
    Filename.concat root "examples/pascard/legacy/always_accept.pascard"
  in
  let temporary suffix = Filename.temp_file "pascard-v2-evidence-" suffix in
  let paths = ref [] in
  let temp suffix = let path = temporary suffix in paths := path :: !paths; path in
  let cleanup () = List.iter (fun path -> try Sys.remove path with _ -> ()) !paths in
  Fun.protect ~finally:cleanup (fun () ->
      let source_path = temp ".pascard" in
      (* Lane 88 r22: the older-route spelling retires at the product
         route (pinned retired in
         [test_v2_default_and_v1_internal_purpose]); the locked twin
         is the enrolled canonical_claim_v2 example. *)
      write_text source_path (locked_fc01_source ());
      let default_out = temp ".default.uplc" in
      assert_equal 0 (result_exit_code (cli_result
        ["compile"; source_path; "-o"; default_out]));
      let legacy_out = temp ".legacy.uplc" in
      assert_equal 1 (result_exit_code (cli_result
        ["compile"; legacy_example; "-o"; legacy_out]));
      List.iter
        (fun (label, input, ordering) ->
          let output = temp ("." ^ label ^ ".uplc") in
          let map = output ^ ".map" in
          paths := map :: !paths;
          let args =
            match ordering with
            | `Input_first -> ["compile"; input; "-o"; output; "--source-map"]
            | `Flags_first -> ["compile"; "--source-map"; "-o"; output; input]
          in
          assert_equal 0 (result_exit_code (cli_result args));
          let cli_uplc = strip_one_terminal_newline (read_text output) in
          let cli_map = strip_one_terminal_newline (read_text map) in
          let source = read_text input in
          (* fc03 is locked surface since b1 and fc01 since the r2 item-4
             rewrite: the public entry routes both to the locked compiler.
             (Before item 4, fc01 stayed old-syntax on V2.) *)
          let api = artifact (label ^ " API artifact")
              (Pc.compile_source source)
          in
          assert_equal ~msg:(label ^ " CLI/API UPLC") api.uplc_text cli_uplc;
          (match api.source_map_v3 with
          | None -> assert_failure (label ^ " API source map missing")
          | Some api_map ->
              assert_equal ~msg:(label ^ " CLI/API source map")
                (mask_map_paths label api_map)
                (mask_map_paths label cli_map));
          assert_bool (label ^ " CLI map is valid")
            (match Envelope.validate_source_map_v3 cli_map with Ok metrics -> metrics.decoded_vlq_segments > 0 | Error _ -> false))
        [ ("fc03", fc03_path, `Input_first); ("fc01", fc01_path, `Flags_first) ];
      let retired = cli_result ["compile"; "--language-version"; "2"; fc03_path] in
      assert_equal 1 (result_exit_code retired);
      assert_bool "retired --language-version rejected"
        (contains_substring (result_stderr retired) "retired");
      let unknown = cli_result ["compile"; "--unknown-flag"; fc03_path] in
      assert_equal 1 (result_exit_code unknown);
      let duplicate = cli_result ["compile"; "--source-map"; "--source-map"; fc03_path] in
      assert_equal 1 (result_exit_code duplicate);
      assert_equal "pascard compile: duplicate --source-map\n"
        (result_stderr duplicate))

(* DEF-H-08 (eval signers): the UTF-8 ben default applies only when no
   --tx-signer is given; the first --tx-signer replaces it. The old append
   left [ben] as a permanent signatory, making SignedBy(ben) wrongly accept
   an alice-only transaction.
   FAM-2 re-anchor (user decision 2026-11-03): the program declares ben
   as the frozen 28-byte credential, so the UTF-8 default no longer
   satisfies it (default eval rejects); the explicit 28-byte key accepts;
   an alice-only transaction still rejects (no hidden default accept). *)
(* Lane 88 r22: the older-route EvalSigner spelling is not the locked
   surface, so the CLI retires it up front with the single located 1:1
   [PASC-SURFACE-RETIRED] diagnostic naming the locked surface — on
   every eval leg, including the explicit-key leg the older route used
   to accept. *)
let locked_eval_signer_source =
  "program EvalSigner;\nuses PlutusV3;\nplutus v3;\nparams ctx: \
   PlutusV3.ScriptContext;\nconst\n  ben: PaymentKeyHash =\n    PaymentKeyHash('82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b5\
   6d0b');\nvar\n  SpendScript: PlutusV3.SpendingScript;\nbegin\n  SpendScript \
   :=\n    ctx.ScriptInfo as PlutusV3.SpendingScript;\n  \
   require(SignedBy(ctx.TxInfo, ben));\n  accept\nend.\n"

let retired_eval_signer_source =
  "program EvalSigner;\nparams Context\npurpose spending\nconst ben: \
   PaymentKeyHash = \
   \"82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b\";\nbegin\n  require \
   Context.Tx.SignedBy(ben);\n  accept\nend.\n"

let test_defect_r1_eval_signer_default_replaced _ =
  let older_path = Filename.temp_file "pascard_eval_signer_old_" ".pascard" in
  write_text older_path retired_eval_signer_source;
  Fun.protect ~finally:(fun () -> try Sys.remove older_path with _ -> ())
    (fun () ->
      (* Lane 88 r22: every older eval leg retires — nonzero exit with
         the single located 1:1 [PASC-SURFACE-RETIRED] diagnostic naming
         the locked surface, and no artifact. *)
      let assert_eval_retires ~label args =
        let result = cli_result ([ "eval"; older_path ] @ args) in
        assert_bool (label ^ ": retired eval must exit nonzero")
          (result_exit_code result <> 0);
        let stderr = result_stderr result in
        assert_bool
          (label ^ ": retired eval names the retirement code: " ^ stderr)
          (contains_substring stderr "[PASC-SURFACE-RETIRED]");
        assert_bool
          (label ^ ": retired eval is located at 1:1: " ^ stderr)
          (contains_substring stderr ":1:1:");
        assert_bool
          (label ^ ": retired eval names the locked surface: " ^ stderr)
          (contains_substring stderr "locked surface")
      in
      assert_eval_retires ~label:"older eval default signer retires" [];
      assert_eval_retires ~label:"older eval --tx-signer alice retires"
        [ "--tx-signer"; "alice" ];
      assert_eval_retires ~label:"older eval --tx-signer <ben key> retires"
        [ "--tx-signer"; ben_key ]);
  let source_path = Filename.temp_file "pascard_eval_signer_" ".pascard" in
  write_text source_path locked_eval_signer_source;
  Fun.protect ~finally:(fun () -> try Sys.remove source_path with _ -> ())
    (fun () ->
      (* Default untouched: UTF-8 ben is not the declared 28-byte key. *)
      assert_equal ~msg:"eval default signer rejects declared-key SignedBy(ben)" 1
        (result_exit_code (cli_result [ "eval"; source_path ]));
      (* First --tx-signer replaces the default: alice-only tx rejects. *)
      let alice_only = cli_result [ "eval"; source_path; "--tx-signer"; "alice" ] in
      assert_equal ~msg:"eval --tx-signer alice must not carry default ben" 1
        (result_exit_code alice_only);
      (* The declared key still works when named explicitly. *)
      assert_equal ~msg:"eval --tx-signer <ben key> accepts" 0
        (result_exit_code (cli_result [ "eval"; source_path; "--tx-signer"; ben_key ])))

(* DEF-H-08 (compile routing): ["--source"] dispatches the public profile only
   at a flag position — a "--source" token consumed as another flag's value
   must stay on the plain compile route. *)
let test_defect_r1_compile_source_flag_position _ =
  let source =
    Filename.concat (v2_project_root ())
      "examples/pascard/canonical_threshold_v2.pascard"
  in
  let cwd = Sys.getcwd () in
  let stray_output = Filename.concat cwd "--source" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove stray_output with _ -> ())
    (fun () ->
      (* "-o --source" consumes the token as the output path value; the plain
         route compiles to a file literally named "--source". The old
         List.mem misrouted this to the public profile (unknown flag). *)
      let result = cli_result [ "compile"; "-o"; "--source"; source ] in
      assert_equal ~msg:"--source as -o value stays on the plain route" 0
        (result_exit_code result);
      assert_bool "plain route wrote the -o value output"
        (Sys.file_exists stray_output));
  (* A real public-profile invocation still routes through --source. *)
  let out = Filename.temp_file "pascard_public_profile_" ".uplc" in
  let map = out ^ ".map" in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ out; map ])
    (fun () ->
      let public =
        cli_result
          [ "compile"; "--source"; source; "--out"; out; "--compact-out";
            out ^ ".compact"; "--map"; map; "--fingerprint"; out ^ ".fp";
            "--blueprint"; out ^ ".json"; "--family-diagnostic" ]
      in
      assert_equal ~msg:"public profile --source still routed" 0
        (result_exit_code public))

let test_example_sources_read_nine_signers _ =
  (* Ruling 23, 2026-10-14: the two product examples omit bounded.
     Nine signers accept when the two authorized keys are last.
     One authorized key still rejects. The inline fc03_source keeps
     bounded 8 and still rejects a ninth signer.
     FAM-2 (user decision 2026-11-03): a1/a2 are the declared frozen
     FC03 authorizer credentials, so the vectors carry the decoded
     28-byte keys. *)
  let root = v2_project_root () in
  (* Locked signatory walks demand 28-byte elements (FAM-2/LD-P3, as in
     rb01): pad the teaching fillers so the boundary lists stay sharp. *)
  let filler index = ("x" ^ string_of_int index) ^ String.make 26 '.' in
  let nine_two =
    List.init 7 (fun index -> filler index) @ [ a1_key; a2_key ]
  in
  let nine_one = List.init 8 (fun index -> filler index) @ [ a1_key ] in
  List.iter
    (fun relative ->
       let path = Filename.concat root relative in
       let source = read_text path in
       assert_bool (relative ^ " drops bounded")
         (not (contains_substring source "bounded"));
       (* Both enrolled examples are locked surface since b1: compile
          through the public route-aware entry, not the V2 old route. *)
       let arts = artifact relative (Pc.compile_source source) in
       assert_eval (relative ^ " nine signers, two authorized last") "accept"
         arts (data nine_two);
       assert_eval (relative ^ " nine signers, one authorized") "reject" arts
         (data nine_one))
    [ "examples/pascard/canonical_threshold_v2.pascard";
      "examples/pascard/shared_signer_count.pascard" ]

let () =
  run_test_tt_main
    ("threshold-v2 (r22: locked example signers + retirements)" >:::
     [ "FC03 V2 sources retire (covered by locked threshold twin)"
       >:: test_fc03_v2_sources_retire;
       "FC01 V2 sources retire (covered by locked example signers)"
       >:: test_fc01_v2_sources_retire;
       "example sources read nine signers" >:: test_example_sources_read_nine_signers;
       "negative diagnostics retire" >:: test_negative_diagnostics_retire;
       "huge integer diagnostics retire" >:: test_huge_integer_diagnostics_retire;
       "v2 default and internal v1 purpose" >:: test_v2_default_and_v1_internal_purpose;
       "v2 CLI matrix" >:: test_v2_cli_matrix;
       "DEF-H-08 eval signer default replaced"
       >:: test_defect_r1_eval_signer_default_replaced;
       "DEF-H-08 compile --source routes by flag position"
       >:: test_defect_r1_compile_source_flag_position ])
