open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module Pc = Cabol_pascard.Pascard
module Opt = Cabol_common.Optimization_level
module S = Cabol_pascard.Surface_ast
module P = Cabol_pascard.Pascore
module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3
module Fixture = Cabol_kernel.Sc_fixture
module Envelope = Cabol_pascard.Flagship_envelope
module U = Cabol_uplc.Uplc_ast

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

type v2_envelope_limits = {
  pretty : int;
  compact : int;
  map : int;
  flat : int;
  double_cbor : int;
  cpu : int;
  memory : int;
}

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

let parsed ?(filename = "canonical-v2.pascard") source =
  match V2.parse ~filename source with
  | Ok value -> value
  | Error error -> assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)

let artifact label outcome =
  assert_bool (label ^ " has no error")
    (not (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics));
  match outcome.Cabol_backend.Compile.artifacts with
  | Some value -> value
  | None -> assert_failure (label ^ " produced no artifact")

let data ?(outputs = []) signatories =
  Fixture.to_script_context_data ~signatories ~validity_lower:1000
    ~output_addrs:outputs (Fixture.c01_accept_fixture ())

let replace_nth index replacement values =
  List.mapi (fun current value -> if current = index then replacement else value) values

let with_txinfo_field index replacement context =
  match context with
  | U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: rest) ->
      U.Constr
        (context_tag,
         U.Constr (txinfo_tag, replace_nth index replacement fields) :: rest)
  | _ -> assert_failure "fixture did not have ScriptContext/TxInfo shape"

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
let a3_key = decode_frozen_hex "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let ben_key = decode_frozen_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let malformed_signatory_element signatories =
  with_txinfo_field 8
    (U.DataList (U.I Z.zero
                 :: List.map (fun name -> U.B (Bytes.of_string name)) signatories))
    (data signatories)

let malformed_signatory_tail signatories =
  with_txinfo_field 8
    (U.DataList
       (List.map (fun name -> U.B (Bytes.of_string name)) signatories
        @ [ Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum ~tx_id:"s02-fixture" ~index:0 ]))
    (data signatories)

let malformed_fc01_field index replacement =
  with_txinfo_field index replacement (data ~outputs:[(ben_key, 40)] [ben_key])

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

let assert_diag_location ~label ~code ~filename (diagnostic : S.diagnostic) =
  assert_equal ~msg:(label ^ ": diagnostic code") code diagnostic.S.code;
  assert_equal ~msg:(label ^ ": diagnostic filename") filename
    diagnostic.S.primary.S.filename;
  assert_bool (label ^ ": diagnostic line is one-based")
    (diagnostic.S.primary.S.start_pos.line > 0);
  assert_bool (label ^ ": diagnostic column is one-based")
    (diagnostic.S.primary.S.start_pos.column > 0)

let expect_parse_diag ~label ~filename ~codes source =
  match V2.parse ~filename source with
  | Ok _ -> assert_failure (label ^ ": invalid source was accepted")
  | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) ->
      (match List.find_opt (fun (d : S.diagnostic) -> List.mem d.S.code codes)
         diagnostics with
       | Some diagnostic ->
           assert_diag_location ~label ~code:diagnostic.S.code ~filename diagnostic
       | None ->
           assert_failure
             (Printf.sprintf "%s: expected one of [%s], got %s" label
                (String.concat "," codes)
                (String.concat "; " (List.map S.diagnostic_to_string diagnostics))))
  | Error (Cabol_pascard.Surface_bridge.Parse_error { filename = actual; _ }) ->
      assert_failure
        (Printf.sprintf "%s: unlocated parse error for %s (expected %s)" label
           actual filename)

let expect_compile_diag ~label ~filename ~codes source =
  let outcome = V2.compile_source ~filename source in
  match List.find_opt (fun (d : Cabol_backend.Diagnostic.t) -> List.mem d.code codes)
          outcome.Cabol_backend.Compile.diagnostics with
  | None ->
      assert_failure
        (Printf.sprintf "%s: compiler did not return one of [%s]" label
           (String.concat "," codes))
  | Some diagnostic ->
      assert_bool (label ^ ": compiler diagnostic code is stable")
        (List.mem diagnostic.code codes);
      (match diagnostic.primary with
       | None -> assert_failure (label ^ ": compiler diagnostic has no primary span")
       | Some primary ->
           assert_equal ~msg:(label ^ ": compiler diagnostic filename") filename
             primary.filename;
           assert_bool (label ^ ": compiler diagnostic line")
             (primary.line_start > 0);
           assert_bool (label ^ ": compiler diagnostic column")
             (primary.col_start > 0))

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Printf.bprintf buffer "x%02x" (Char.code c)) text;
  Buffer.contents buffer

let map_has_site map ~stable_name ~filename ~line ~column =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
  | Error error -> assert_failure (Source_map.error_to_string error)
  | Ok decoded ->
      let candidates =
        List.filter
          (fun (mapping : Source_map.named_mapping) ->
          match String.split_on_char '_' mapping.name with
          | [ "a4g"; _scope; encoded_site; _role; _index ] ->
              String.equal encoded_site (encoded_name stable_name)
          | _ -> false)
          decoded.named_mappings
      in
      let exact (mapping : Source_map.named_mapping) =
        String.equal mapping.source filename
        && mapping.original_line = line - 1
        && mapping.original_column = column
      in
      List.exists exact candidates

let contains_substring text needle =
  let rec find index =
    index + String.length needle <= String.length text
    && (String.sub text index (String.length needle) = needle
        || find (index + 1))
  in
  String.length needle = 0 || find 0

let test_roundtrip_and_typed_shape _ =
  let value = parsed ~filename:"fc03-v2.pascard" fc03_source in
  let formatted = V2.pretty value.surface in
  let reparsed = parsed formatted in
  assert_bool "typed v2 semantic identity"
    (P.equal_v2_semantic value.typed reparsed.typed);
  match value.typed.P.body with
  | [ P.V2_require (P.V2_unique_count_at_least p, _); P.V2_accept _ ] ->
      assert_equal 3 (List.length p.set_value.P.elements);
      assert_equal (Some (Z.of_int 8)) p.runtime_bound;
      assert_equal (Z.of_int 2) p.threshold
  | _ -> assert_failure "unexpected FC03 typed shape"

let test_roundtrip_fc03_mixed_keyword_case _ =
  (* FAM-2: the scalar consts are declared (normal case — the test pins
     the Pascal set syntax needles, which are unchanged). *)
  let mixed =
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
  in
  let value = parsed ~filename:"mixed-fc03-v2.pascard" mixed in
  let formatted = V2.pretty value.surface in
  let reparsed = parsed ~filename:"mixed-fc03-v2.pascard" formatted in
  assert_bool "FC03 mixed-case formatted semantic identity"
    (P.equal_v2_semantic value.typed reparsed.typed);
  assert_bool "FC03 mixed-case source retains Pascal set syntax"
    (contains_substring mixed "TyPe AuthorizerSet = SeT oF PaymentKeyHash MaX 3"
     && contains_substring mixed "CoNsT Authorizers: AuthorizerSet = SeT(a1, a2, a3)"
     && contains_substring mixed
          "CoUnTUnIqUe(CoNtExT.Tx.SiGnAtOrIeS BoUnDeD 8 In Authorizers)")

let test_v2_parser_is_structural_and_located _ =
  let left = parsed ~filename:"unrelated-source-name.pascard" fc03_source in
  let right = parsed ~filename:"canonical-threshold-alias.pascard" fc03_source in
  assert_bool "filename does not select a hidden flagship oracle"
    (P.equal_v2_semantic left.typed right.typed);
  assert_equal "unrelated-source-name.pascard" left.surface.S.span.S.filename;
  assert_equal "canonical-threshold-alias.pascard" right.surface.S.span.S.filename

let test_configured_and_runtime_duplicates _ =
  let duplicate =
    replace_once ~needle:"a2, a3" ~replacement:"a1, a2" fc03_source
  in
  let value = parsed duplicate in
  (match value.typed.P.constants with
   | [ set ] ->
       (* FAM-2: the set carries the declared frozen keys (duplicates
          normalized away, as before). *)
       assert_equal [ a1_key; a2_key ]
         (List.map (fun (m : P.set_member) -> m.P.value) set.P.elements)
   | _ -> assert_failure "missing normalized configured set");
  let arts = artifact "duplicate-config FC03"
      (V2.compile_source ~filename:"duplicate-v2.pascard" duplicate) in
  assert_bool "runtime duplicate does not inflate count"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (data [ a1_key; a1_key; a2_key ])));
  assert_bool "one configured member rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (data [ a1_key; a1_key ])))

let test_fc03_bound_and_unauthorized _ =
  let value = parsed ~filename:"fc03-v2.pascard" fc03_source in
  let public = artifact "FC03" (V2.compile_source
      ~filename:"fc03-v2.pascard" ~output_file:"fc03-v2.uplc" fc03_source) in
  let direct = artifact "FC03 direct"
      (V2.compile_typed ~filename:"fc03-v2.pascard" ~output_file:"fc03-v2.uplc"
         ~source:fc03_source value.typed) in
  assert_equal public.Arts.uplc_program direct.Arts.uplc_program;
  assert_equal public.uplc_text direct.uplc_text;
  assert_equal public.uplc_compact_text direct.uplc_compact_text;
  assert_equal ~printer:(fun value ->
      match value with None -> "<none>" | Some text ->
        Printf.sprintf "len=%d hash=%s" (String.length text)
          (Digest.to_hex (Digest.string text)))
    public.source_map_v3 direct.source_map_v3;
  assert_equal public.structural_report direct.structural_report;
  assert_equal public.build_fingerprint direct.build_fingerprint;
  assert_equal public.residual_mode direct.residual_mode;
  let arts = public in
  assert_bool "two unique authorized accept"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (data [ a1_key; a1_key; a3_key ])));
  assert_bool "unauthorized members do not count"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (data [ a1_key; "other" ])));
  assert_bool "ninth signer rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (data [ a1_key; a2_key; a3_key; "x4"; "x5"; "x6"; "x7"; "x8"; "x9" ])))

let test_fc03_runtime_differentials _ =
  let arts = artifact "FC03 differential" (V2.compile_source
      ~filename:"fc03-differential-v2.pascard" fc03_source) in
  let cases =
    [ ("empty signers", [], "reject");
      ("one authorized signer", [a1_key], "reject");
      ("two distinct authorized signers", [a1_key; a2_key], "accept");
      ("runtime duplicate", [a1_key; a1_key; a2_key], "accept");
      ("unauthorized signer", [a1_key; "other"], "reject");
      ("eight signers at bound", [a1_key; a2_key; "x1"; "x2"; "x3"; "x4"; "x5"; "x6"], "accept");
      ("ninth signer over bound", [a1_key; a2_key; "x1"; "x2"; "x3"; "x4"; "x5"; "x6"; "x7"], "reject") ]
  in
  List.iter
    (fun (label, signers, expected) -> assert_eval label expected arts (data signers))
    cases;
  assert_eval "malformed signatory element" "reject" arts
    (malformed_signatory_element ["a1"; "a2"]);
  assert_eval "malformed signatory-list tail" "reject" arts
    (malformed_signatory_tail ["a1"; "a2"]);
  let duplicate_config =
    source_with ~needle:"a2, a3" ~replacement:"a1, a2" fc03_source
  in
  let duplicate_arts = artifact "FC03 normalized duplicate differential"
      (V2.compile_source ~filename:"fc03-duplicate-v2.pascard" duplicate_config) in
  assert_eval "configured duplicates do not inflate cardinality" "reject" duplicate_arts
    (data [a1_key]);
  assert_eval "configured duplicates retain two members" "accept" duplicate_arts
    (data [a1_key; a2_key])

let test_fc03_author_bound_twelve _ =
  (* Limit removal, 2026-10-14: bounded N is the author's cap. N = 12
     accepts 9 signers and rejects 13. One authorized signer still rejects. *)
  let source =
    source_with ~needle:"bounded 8" ~replacement:"bounded 12" fc03_source
  in
  let arts = artifact "FC03 bounded 12"
      (V2.compile_source ~filename:"fc03-bound-12.pascard" source) in
  let signers n = a1_key :: a2_key :: List.init (n - 2) (fun i -> "x" ^ string_of_int i) in
  assert_eval "bounded 12 accepts 9 signers" "accept" arts (data (signers 9));
  assert_eval "bounded 12 rejects 13 signers" "reject" arts (data (signers 13));
  assert_eval "bounded 12 one authorized rejects" "reject" arts (data [a1_key])

let test_fc03_author_bound_above_host_int _ =
  (* 2^62 does not fit a host int. It is still an author cap: the source
     compiles, and a short accepting context accepts. *)
  let huge = "4611686018427387904" in
  let source =
    source_with ~needle:"bounded 8" ~replacement:("bounded " ^ huge) fc03_source
  in
  let arts = artifact "FC03 bounded above host int"
      (V2.compile_source ~filename:"fc03-bound-huge.pascard" source) in
  assert_eval "huge cap accepts two authorized signers" "accept" arts
    (data [a1_key; a2_key]);
  assert_eval "huge cap one authorized rejects" "reject" arts (data [a1_key])

let test_fc03_source_map _ =
  (* Ruling 25: exact-site fidelity pins the O1 lowering. *)
  let arts = artifact "FC03 map" (V2.compile_source_with
      ~requested_optimization:Opt.O1
      ~filename:"maps/canonical_threshold_v2.pascard"
      ~output_file:"maps/canonical_threshold_v2.uplc" fc03_source) in
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "v2 source map missing"
  | Some map ->
      (match Envelope.validate_source_map_v3 map with
       | Error message -> assert_failure ("invalid v2 source map: " ^ message)
       | Ok metrics -> assert_bool "nonempty mapped segments" (metrics.decoded_vlq_segments > 0));
      let value = parsed ~filename:"maps/canonical_threshold_v2.pascard" fc03_source in
      let set_expr_span =
        match value.typed.P.constants with
        | [ set_value ] -> set_value.P.span
        | _ -> assert_failure "FC03 source map: missing typed set constant"
      in
      let clause_span, threshold_span, runtime_span =
        match value.surface.S.body with
        | [ S.V2_require { requirement = S.V2_unique_count_at_least p; span };
            S.V2_accept _ ] -> (
            match p.runtime_bound_span with
            | Some runtime_span -> span, p.threshold_span, runtime_span
            | None -> assert_failure "FC03 source map: missing author cap span")
        | _ -> assert_failure "FC03 source map: wrong surface shape"
      in
      let check stable span =
        assert_bool ("missing exact mapped FC03 site " ^ stable)
          (map_has_site map ~stable_name:stable
             ~filename:span.S.filename ~line:span.S.start_pos.line
             ~column:span.S.start_pos.column)
      in
      check "pascard.v2.fc03.context" clause_span;
      check "pascard.v2.fc03.signatories" clause_span;
      (* Membership is one aggregate authorized-axis walk: map the exact
         [set(...)] expression span, not the first member token alone and not
         the whole const declaration. *)
      check "pascard.v2.fc03.membership" set_expr_span;
      check "pascard.v2.fc03.sum" clause_span;
      check "pascard.v2.fc03.threshold" threshold_span;
      check "pascard.v2.fc03.overflow" runtime_span

let test_fc01_and_public_direct_parity _ =
  let value = parsed ~filename:"fc01-v2.pascard" fc01_source in
  let public = artifact "FC01 public"
      (V2.compile_source ~filename:"fc01-v2.pascard" ~output_file:"fc01-v2.uplc" fc01_source) in
  let direct = artifact "FC01 direct"
      (V2.compile_typed ~filename:"fc01-v2.pascard" ~output_file:"fc01-v2.uplc"
         ~source:fc01_source value.typed) in
  assert_equal public.Arts.uplc_program direct.Arts.uplc_program;
  assert_equal public.uplc_text direct.uplc_text;
  assert_equal public.uplc_compact_text direct.uplc_compact_text;
  assert_equal ~printer:(fun value ->
      match value with None -> "<none>" | Some text ->
        Printf.sprintf "len=%d hash=%s" (String.length text)
          (Digest.to_hex (Digest.string text)))
    public.source_map_v3 direct.source_map_v3;
  assert_equal public.structural_report direct.structural_report;
  assert_equal public.build_fingerprint direct.build_fingerprint;
  assert_equal public.residual_mode direct.residual_mode;
  assert_bool "FC01 positive differential"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data public (data ~outputs:[(ben_key, 40)] [ben_key])));
  assert_bool "FC01 low paid differential"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data public (data ~outputs:[(ben_key, 39)] [ben_key])));
  assert_bool "FC01 wrong signer differential"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data public (data ~outputs:[(ben_key, 40)] ["other"])))

let test_fc01_runtime_differentials _ =
  let arts = artifact "FC01 differential" (V2.compile_source
      ~filename:"fc01-differential-v2.pascard" fc01_source) in
  assert_eval "FC01 success" "accept" arts
    (data ~outputs:[(ben_key, 40)] [ben_key]);
  assert_eval "FC01 wrong signer" "reject" arts
    (data ~outputs:[(ben_key, 40)] ["other"]);
  assert_eval "FC01 validity too early" "reject" arts
    (Fixture.to_script_context_data ~signatories:[ben_key] ~validity_lower:999
       ~output_addrs:[(ben_key, 40)] (Fixture.c01_accept_fixture ()));
  assert_eval "FC01 payment below threshold" "reject" arts
    (data ~outputs:[(ben_key, 39)] [ben_key]);
  assert_eval "FC01 malformed context projection" "reject" arts (U.I Z.zero);
  (* Lane 97: every output counts — including byte-identical ones. *)
  let eight_outputs = List.init 8 (fun i -> (ben_key, i + 5)) in
  assert_eval "FC01 eight outputs at traversal boundary" "accept" arts
    (data ~outputs:eight_outputs [ben_key]);
  assert_eval "FC01 eight identical outputs sum" "accept" arts
    (data ~outputs:(List.init 8 (fun _ -> (ben_key, 5))) [ben_key]);
  (* Limit removal, 2026-10-14: the paid walk reads the whole output list. *)
  assert_eval "canonical FC01 ninth output accepts" "accept" arts
    (data ~outputs:(eight_outputs @ [(ben_key, 5)]) [ben_key]);
  let early_payment = (ben_key, 40) :: List.init 7 (fun i -> ("other", i + 1)) in
  assert_eval "canonical FC01 early payment with eight outputs" "accept" arts
    (data ~outputs:early_payment [ben_key]);
  assert_eval "canonical FC01 early payment with an unrelated ninth output"
    "accept" arts (data ~outputs:(early_payment @ [("other", 8)]) [ben_key]);
  let malformed_signatories = malformed_fc01_field 8 (U.DataList [U.I Z.zero]) in
  assert_eval "FC01 malformed signatory projection" "reject" arts malformed_signatories;
  let malformed_validity = malformed_fc01_field 7 (U.B (Bytes.of_string "bad-range")) in
  assert_eval "FC01 malformed validity projection" "reject" arts malformed_validity;
  let malformed_outputs = malformed_fc01_field 2 (U.I Z.zero) in
  assert_eval "FC01 malformed output-list projection" "reject" arts malformed_outputs;
  let malformed_output_tail =
    malformed_fc01_field 2
      (U.DataList [U.Constr (Z.zero, [U.B (Bytes.of_string "ben")])])
  in
  assert_eval "FC01 malformed output projection" "reject" arts malformed_output_tail;
  let malformed_output_value =
    malformed_fc01_field 2
      (U.DataList
         [ U.Constr (Z.zero, [U.B (Bytes.of_string "ben"); U.I Z.zero]) ])
  in
  assert_eval "FC01 malformed value projection" "reject" arts malformed_output_value

let test_fc01_source_map _ =
  let filename = "maps/canonical_claim_v2.pascard" in
  (* Ruling 25: exact-site fidelity pins the O1 lowering. *)
  let arts = artifact "FC01 map" (V2.compile_source_with
      ~requested_optimization:Opt.O1 ~filename
      ~output_file:"maps/canonical_claim_v2.uplc" fc01_source) in
  match arts.Arts.source_map_v3 with
  | None -> assert_failure "FC01 source map missing"
  | Some map ->
      (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
       | Error error -> assert_failure (Source_map.error_to_string error)
       | Ok decoded -> assert_bool "FC01 mapped segments are nonempty"
           (decoded.stats.segment_count > 0));
      let value = parsed ~filename fc01_source in
      let spans =
        match value.surface.S.body with
        | [ S.V2_require { requirement = S.V2_signed_by p; _ };
            S.V2_require { requirement = S.V2_validity_starts_at_or_after v; _ };
            S.V2_require { requirement = S.V2_value_paid_to_at_least paid; _ };
            S.V2_accept _ ] ->
            (* Signer site uses the exact PKH reference/use span (ben token),
               not the enclosing SignedBy predicate span. paid.filter must use
               the beneficiary token; other paid.* sites remain the clause. *)
            [ ("pascard.v2.fc01.context", p.span);
              ("pascard.v2.fc01.signer", S.span_of_expr p.signer);
              ("pascard.v2.fc01.validity", v.span);
              ("pascard.v2.fc01.paid.loop", paid.span);
              ("pascard.v2.fc01.paid.projection", paid.span);
              ("pascard.v2.fc01.paid.filter", S.span_of_expr paid.beneficiary);
              ("pascard.v2.fc01.paid.sum", paid.span);
              ("pascard.v2.fc01.paid.threshold", paid.span) ]
        | _ -> assert_failure "FC01 source map: wrong surface shape"
      in
      List.iter
        (fun (stable, span) ->
          assert_bool ("missing exact mapped FC01 site " ^ stable)
            (map_has_site map ~stable_name:stable
               ~filename:span.S.filename ~line:span.S.start_pos.line
               ~column:span.S.start_pos.column))
        spans

let assert_same_artifacts label left right =
  assert_equal ~msg:(label ^ ": UPLC AST") left.Arts.uplc_program right.Arts.uplc_program;
  assert_equal ~msg:(label ^ ": pretty text") left.uplc_text right.uplc_text;
  assert_equal ~msg:(label ^ ": compact text") left.uplc_compact_text right.uplc_compact_text;
  assert_equal ~msg:(label ^ ": source map") left.source_map_v3 right.source_map_v3;
  (match left.source_map_v3, right.source_map_v3 with
   | Some left_map, Some right_map ->
       (match Source_map.decode ~empty_policy:Source_map.Require_nonempty left_map,
              Source_map.decode ~empty_policy:Source_map.Require_nonempty right_map with
        | Ok left_decoded, Ok right_decoded ->
            assert_equal ~msg:(label ^ ": decoded source map") left_decoded right_decoded
        | Error error, _ | _, Error error ->
            assert_failure (Source_map.error_to_string error))
   | None, None -> ()
   | _ -> assert_failure (label ^ ": source map presence mismatch"));
  assert_equal ~msg:(label ^ ": structural report") left.structural_report right.structural_report;
  assert_equal ~msg:(label ^ ": fingerprint") left.build_fingerprint right.build_fingerprint;
  assert_equal ~msg:(label ^ ": residual mode") left.residual_mode right.residual_mode

let test_parallel_public_workers _ =
  List.iter
    (fun (label, source, filename, output) ->
      let jobs =
        Array.init 8 (fun _ ->
            Domain.spawn (fun () ->
                try Ok (V2.compile_source ~filename ~output_file:output source)
                with exn -> Error (Printexc.to_string exn)))
      in
      let results =
        Array.to_list jobs
        |> List.map (fun job ->
             try Domain.join job with exn -> Error (Printexc.to_string exn))
      in
      let baseline =
        match results with
        | Ok outcome :: _ -> artifact (label ^ " worker baseline") outcome
        | Error message :: _ -> assert_failure (label ^ " worker: " ^ message)
        | [] -> assert_failure (label ^ " produced no workers")
      in
      List.iteri
        (fun index -> function
          | Error message -> assert_failure (Printf.sprintf "%s worker %d: %s" label index message)
          | Ok outcome -> assert_same_artifacts
              (Printf.sprintf "%s worker %d" label index) baseline
              (artifact (Printf.sprintf "%s worker %d" label index) outcome))
        results)
    [ ("FC03", fc03_source, "parallel-fc03-v2.pascard", "parallel-fc03-v2.uplc");
      ("FC01", fc01_source, "parallel-fc01-v2.pascard", "parallel-fc01-v2.uplc") ]

let test_negative_diagnostics _ =
  let filename = "located-negative-v2.pascard" in
  let cases =
    [ ("empty configured set", ["PASC-P5-E006"],
       source_with ~needle:"set(a1, a2, a3)" ~replacement:"set()" fc03_source);
      ("capacity zero", ["PASC-P5-E007"],
       source_with ~needle:"max 3" ~replacement:"max 0" fc03_source);
      ("capacity negative", ["PASC-P5-E007"],
       source_with ~needle:"max 3" ~replacement:"max -1" fc03_source);
      (* Author-declared set capacity 4 is language; 0 / negative still error. *)
      ("raw initializer over capacity", ["PASC-P5-E008"],
       source_with ~needle:"max 3" ~replacement:"max 2" fc03_source);
      ("wrong bounded-set element type", ["PASC-P5-E005"],
       source_with ~needle:"a2, a3" ~replacement:"4, a3" fc03_source);
      ("unknown set type", ["PASC-P5-E004"],
       source_with ~needle:"AuthorizerSet = set" ~replacement:"MissingSet = set" fc03_source);
      ("unknown configured set", ["PASC-P5-E004"],
       source_with ~needle:"in Authorizers" ~replacement:"in MissingSet" fc03_source);
      ("unknown context", ["PASC-P5-E002"],
       source_with ~needle:"Context.Tx.Signatories" ~replacement:"Other.Tx.Signatories" fc03_source);
      ("threshold zero", ["PASC-P5-E009"],
       source_with ~needle:">= 2" ~replacement:">= 0" fc03_source);
      ("threshold negative", ["PASC-P5-E009"],
       source_with ~needle:">= 2" ~replacement:">= -1" fc03_source);
      ("threshold above normalized cardinality", ["PASC-P5-E009"],
       source_with ~needle:">= 2" ~replacement:">= 4" fc03_source);
      ("runtime bound zero", ["PASC-P5-E010"],
       source_with ~needle:"bounded 8" ~replacement:"bounded 0" fc03_source);
      ("runtime bound negative", ["PASC-P5-E010"],
       source_with ~needle:"bounded 8" ~replacement:"bounded -1" fc03_source);
      (* Positive authored bounds parse. N >= 1 is an author cap, not a profile. *)
      ("malformed requirement", ["PASC-P5-E010"],
       source_with ~needle:") >= 2" ~replacement:">= 2" fc03_source);
      ("trailing syntax", ["PASC-P5-E010"], fc03_source ^ " trailing");
      ("wrong statement shape", ["PASC-P5-E012"],
       source_with ~needle:"  accept\nend." ~replacement:"  accept;\n  accept\nend." fc03_source) ]
  in
  List.iter
    (fun (label, codes, source) ->
      expect_parse_diag ~label ~filename ~codes source;
      expect_compile_diag ~label ~filename ~codes source)
    cases;
  let author_bound_ok ~label ~needle ~replacement =
    let source = source_with ~needle ~replacement fc03_source in
    ignore (parsed ~filename:(label ^ ".pascard") source);
    ignore
      (artifact label
         (V2.compile_source ~filename:(label ^ ".pascard") source))
  in
  author_bound_ok ~label:"capacity-four-is-language" ~needle:"max 3"
    ~replacement:"max 4";
  ignore (parsed ~filename:"canonical-runtime-bound-eight.pascard" fc03_source);
  ignore (artifact "canonical-runtime-bound-eight"
    (V2.compile_source ~filename:"canonical-runtime-bound-eight.pascard" fc03_source));
  (* bounded 9 is an author cap. It compiles. List length is not a profile. *)
  author_bound_ok ~label:"runtime-bound-nine-is-author-cap" ~needle:"bounded 8"
    ~replacement:"bounded 9";
  let unbound =
    source_with ~needle:" bounded 8" ~replacement:"" fc03_source
  in
  ignore (parsed ~filename:"runtime-bound-omitted.pascard" unbound);
  ignore
    (artifact "runtime-bound-omitted"
       (V2.compile_source ~filename:"runtime-bound-omitted.pascard" unbound))

let test_huge_integer_diagnostics _ =
  let huge = "999999999999999999999999999999999999999999999999999999999999" in
  let v2 = source_with ~needle:">= 2" ~replacement:(">= " ^ huge) fc03_source in
  expect_parse_diag ~label:"huge positive v2 integer" ~filename:"huge-v2.pascard"
    ~codes:["PASC-P5-E009"] v2;
  expect_compile_diag ~label:"huge positive v2 integer" ~filename:"huge-v2.pascard"
    ~codes:["PASC-P5-E009"] v2;
  let negative_v2 = source_with ~needle:"bounded 8" ~replacement:("bounded -" ^ huge)
      fc03_source in
  expect_parse_diag ~label:"huge negative v2 integer" ~filename:"huge-negative-v2.pascard"
    ~codes:["PASC-P5-E010"] negative_v2;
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

let test_roundtrip_fc01_and_keyword_fidelity _ =
  (* FAM-2: ben is declared (mixed-case keyword, normal-case name). *)
  let mixed =
    {|PrOgRaM CanonicalClaimV2;
PaRaMs Context;
CoNsT ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
BeGiN
  ReQuIrE Context.Tx.SignedBy(ben);
  ReQuIrE Context.Validity.StartsAtOrAfter(1000);
  ReQuIrE Context.Tx.ValuePaidToAtLeast(ben, 40);
  AcCePt;
EnD.|}
  in
  let value = parsed ~filename:"mixed-v2.pascard" mixed in
  let formatted = V2.pretty value.surface in
  let reparsed = parsed ~filename:"mixed-v2.pascard" formatted in
  assert_bool "FC01 mixed-case formatted semantic identity"
    (P.equal_v2_semantic value.typed reparsed.typed);
  assert_bool "formatter emits terminal Pascal punctuation"
    (String.length formatted > 0 && formatted.[String.length formatted - 1] = '.');
  assert_bool "formatter emits required requirement semicolons"
    (let needle = ";\n  require" in
     let n = String.length needle in
     let rec find index =
       index + n <= String.length formatted
       && (String.sub formatted index n = needle || find (index + 1))
     in
     find 0)

let data_for_pluc fixture_data =
  let printed =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data fixture_data
  in
  let replacements =
    [ ("(constr ", "(Constr "); ("(map ", "(Map ");
      ("(list ", "(List "); ("(i ", "(I "); ("(b ", "(B ") ]
  in
  List.fold_left
    (fun text (lower, upper) ->
      let buffer = Buffer.create (String.length text) in
      let rec copy index =
        if index >= String.length text then ()
        else if index + String.length lower <= String.length text
                && String.sub text index (String.length lower) = lower then (
          Buffer.add_string buffer upper;
          copy (index + String.length lower))
        else (Buffer.add_char buffer text.[index]; copy (index + 1))
      in
      copy 0;
      Buffer.contents buffer)
    printed replacements

let test_v2_size_and_cost_envelopes _ =
  let check flagship source filename limits ~accept_data ~reject_data =
    let flagship_label = Envelope.flagship_name flagship in
    let label = flagship_label ^ " " ^ filename in
    let arts = artifact (label ^ " envelope")
        (V2.compile_source ~filename source) in
    let pretty = String.length arts.Arts.uplc_text in
    let compact =
      match arts.uplc_compact_text with Some text -> String.length text | None -> -1
    in
    let source_map =
      match arts.source_map_v3 with
      | Some map -> String.length map
      | None -> assert_failure (filename ^ ": source map unavailable")
    in
    let flat, double_cbor =
      match Envelope.flat_encode ~timeout_seconds:1.0 arts.uplc_text with
      | Error reason ->
          Printf.printf "%s flat=unavailable(%s) double_cbor=unavailable(%s)\n%!"
            label reason reason;
          (-1, -1)
      | Ok bytes ->
          let wrapped = Cabol_common.Cip57.double_cbor_wrap_hex bytes in
          let double_cbor =
            if String.length wrapped mod 2 = 0 then String.length wrapped / 2
            else assert_failure (filename ^ ": odd double-CBOR hex")
          in
          (Bytes.length bytes, double_cbor)
    in
    Printf.printf "%s pretty=%d compact=%d map=%d flat=%s double_cbor=%s\n%!"
      label pretty compact source_map
      (if flat < 0 then "unavailable" else string_of_int flat)
      (if double_cbor < 0 then "unavailable" else string_of_int double_cbor);
    assert_bool (label ^ ": pretty finite envelope")
      (pretty > 0 && pretty < limits.pretty);
    assert_bool (label ^ ": compact finite envelope")
      (compact > 0 && compact < limits.compact);
    assert_bool (label ^ ": source-map finite envelope")
      (source_map > 0 && source_map < limits.map);
    if flat >= 0 then (
      assert_bool (label ^ ": flat finite envelope") (flat < limits.flat);
      assert_bool (label ^ ": double-CBOR finite envelope")
        (double_cbor < limits.double_cbor));
    assert_eval (label ^ " accepting outcome") "accept" arts accept_data;
    assert_eval (label ^ " rejecting outcome") "reject" arts reject_data;
    let report_cost scenario fixture_data =
      match Envelope.cost_with_data ~timeout_seconds:1.0
          ~data:(data_for_pluc fixture_data) arts.uplc_text with
      | Envelope.Measured_cost { cpu; memory } ->
          Printf.printf "%s %s pluc_cpu=%d pluc_memory=%d\n%!"
            label scenario cpu memory;
          assert_bool (label ^ " " ^ scenario ^ ": finite CPU envelope")
            (cpu >= 0 && cpu < limits.cpu);
          assert_bool (label ^ " " ^ scenario ^ ": finite memory envelope")
            (memory >= 0 && memory < limits.memory)
      | Envelope.Uncosted reason ->
          Printf.printf "%s %s pluc_cost=Uncosted(%s)\n%!"
            label scenario reason;
          assert_bool (label ^ " " ^ scenario ^ ": actionable Uncosted")
            (String.length reason > 0)
    in
    report_cost "accept" accept_data;
    report_cost "reject" reject_data
  in
  (* S-02 (2026-08-18): this route decodes a ScriptContext through
     with_decoded_context, which now records a purpose gate, so the program
     grew by one gate. Measured before -> after on this exact route:
     pretty 51,436 -> 57,518, flat 561 -> 635, double-CBOR 567 -> 641,
     pluc CPU 25,702,708 -> 28,338,429, memory 109,846 -> 119,401.
     Envelopes are the measured values plus ~5%. The CPU and memory caps
     already had that much headroom and are left where they were. *)
  check Envelope.Fc03 fc03_source "FC03-v2"
    { pretty = 60_400; compact = 39_000; map = 21_000; flat = 667;
      double_cbor = 673; cpu = 29_000_000; memory = 122_000 }
    ~accept_data:(data [ a1_key; a2_key ])
    ~reject_data:(data [ a1_key ]);
  (* Same S-02 gate, same route shape. Measured before -> after:
     pretty 50,093 -> 56,091, flat 584 -> 658, double-CBOR 590 -> 664,
     pluc CPU 17,652,642 -> 20,288,363, memory 70,552 -> 80,107. The gate
     costs ~2.6M CPU units and ~9.5k memory units on both routes, which is
     what pushed this one past its old caps. *)
  (* S1 ABI migration: the real-shape paid walk (Address/credential
     layers, Map Value decode, byte-identical-output dedup) rebased the
     measured envelope to pretty 197,526 / compact 91,710 / map 36,427 /
     flat 1,601 / double 1,607; caps = measurement + ~7%.
     S1 validation re-pin (2026-08-22): the paid walk's byte-identical
     dedup + fail-closed wrong-tag checks (TxOut/Address Constr 0,
     Credential tag 0/1) moved pretty to 211,378 (compact 97,838, map
     38,476, flat 1,707, double 1,713 — all still inside their caps);
     new pretty cap = measurement + ~7%. *)
  (* Canonical bounds/provenance measurements: pretty243781, compact112505,
     map42012, Flat candidate1888, double-CBOR candidate1894. Each changed
     strict (<) limit is measured + 1, with no rounding or unmeasured growth
     allowance. Existing CPU/memory limits still fit and remain unchanged.
     T1 name-sensitive FC05 datum fields grew the printed map to 42024; bump
     only the map cap just above that measurement.
     Limit removal, 2026-10-14: the paid walk reads the whole output list.
     Measured pretty 226,981, compact 103,323, map 39,372, flat 1,782,
     double-CBOR 1,788, accept CPU 32,839,661, memory 130,075. Strict
     size bounds are the measured value plus one. CPU and memory caps
     still fit and stay. *)
  check Envelope.Fc01 fc01_source "FC01-v2"
    { pretty = 226_982; compact = 103_324; map = 39_373; flat = 1_783;
      double_cbor = 1_789; cpu = 34_000_000; memory = 135_000 }
    ~accept_data:(data ~outputs:[(ben_key, 40)] [ben_key])
    ~reject_data:(Fixture.to_script_context_data ~signatories:[ben_key]
      ~validity_lower:999 ~output_addrs:[(ben_key, 40)]
      (Fixture.c01_accept_fixture ()))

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

let test_v2_default_and_v1_internal_purpose _ =
  let locked = locked_fc01_source () in
  let v2_artifact = artifact "v2 default FC01"
      (Cabol_pascard.Pascard.compile_source locked) in
  let explicit_v2 = artifact "v2 explicit FC01"
      (Cabol_pascard.Pascard.compile_source locked) in
  assert_same_artifacts "v2 default/explicit" v2_artifact explicit_v2;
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
  let spending = artifact "v2 explicit Spending"
      (V2.compile_source ~purpose:(Some Cabol_kernel.Script_context.Spending)
         ~filename:"purpose-v2.pascard" fc03_source) in
  assert_bool "v2 explicit Spending artifact is usable"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data spending
       (data [ a1_key; a2_key ])));
  let outcome = V2.compile_source
      ~purpose:(Some Cabol_kernel.Script_context.Minting)
      ~filename:"purpose-v2.pascard" fc03_source
  in
  assert_bool "v2 non-Spending purpose has an error"
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics);
  match outcome.Cabol_backend.Compile.diagnostics with
  | diagnostic :: _ -> assert_equal "PASC-P5-E013" diagnostic.code
  | [] -> assert_failure "v2 non-Spending purpose has no diagnostic"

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
    ("threshold-v2" >:::
     [ "roundtrip and typed shape" >:: test_roundtrip_and_typed_shape;
       "FC03 mixed keyword-case roundtrip" >:: test_roundtrip_fc03_mixed_keyword_case;
       "structural located v2 parser" >:: test_v2_parser_is_structural_and_located;
       "configured and runtime duplicates" >:: test_configured_and_runtime_duplicates;
       "FC03 bound and unauthorized" >:: test_fc03_bound_and_unauthorized;
       "FC03 author bound 12" >:: test_fc03_author_bound_twelve;
       "FC03 author bound above host int" >:: test_fc03_author_bound_above_host_int;
       "example sources read nine signers" >:: test_example_sources_read_nine_signers;
       "FC03 runtime differentials" >:: test_fc03_runtime_differentials;
       "FC03 source map" >:: test_fc03_source_map;
       "FC01 public/direct parity" >:: test_fc01_and_public_direct_parity;
       "FC01 runtime differentials" >:: test_fc01_runtime_differentials;
       "FC01 source map" >:: test_fc01_source_map;
       "parallel public workers" >:: test_parallel_public_workers;
       "negative diagnostics" >:: test_negative_diagnostics;
       "huge integer diagnostics" >:: test_huge_integer_diagnostics;
       "FC01 roundtrip and keyword fidelity" >:: test_roundtrip_fc01_and_keyword_fidelity;
       "v2 default and internal v1 purpose" >:: test_v2_default_and_v1_internal_purpose;
       "v2 size and cost envelopes" >:: test_v2_size_and_cost_envelopes;
       "v2 CLI matrix" >:: test_v2_cli_matrix;
       "DEF-H-08 eval signer default replaced"
       >:: test_defect_r1_eval_signer_default_replaced;
       "DEF-H-08 compile --source routes by flag position"
       >:: test_defect_r1_compile_source_flag_position ])
