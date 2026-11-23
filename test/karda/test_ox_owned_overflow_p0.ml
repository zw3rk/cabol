(** OX source-truth P0 retained test 5 — host-domain integer conversions.

    Every affected field is exercised at [min_int], [max_int], [min_int-1],
    [max_int+1], huge positive, and huge negative. Fitting host values convert
    without [Z.Overflow]. Non-fitting values produce exactly one located
    [KARD-E2424] (FC01/FC03) or [KARD-E2451] (FC05). Domain-specific bound
    codes win when they apply (negative maximum/minimum/threshold). Exact code
    and exact span are pinned through every applicable public library route,
    [Surface.compile_auto]/[compile_located], and CLI ([ -o ] + sibling
    [--map-output], empty stdout, no artifacts / temp residue). *)

open OUnit2
open Cabol_karda

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc03_source_threshold threshold =
  Printf.sprintf
    "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
     signed: authorized in tx`signatories\n\
     votes: int' signed\n\
     count: +/ votes\n\
     enough: count >= %s\n\
     require[\"at least two authorized signers\"] enough"
    (Z.to_string threshold)

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let malformed_fc05_action_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIMX\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let pkh name = Cabol_kernel.Types.Pub_key_hash.of_string name

let fc01_spec ~minimum ~deadline =
  { Fc01_live.beneficiary = pkh "ox-overflow-ben";
    minimum; deadline }

let fc05_spec ~minimum ~deadline =
  { Fc05_live.beneficiary = pkh "ox-overflow-ben";
    custodian = pkh "ox-overflow-cus";
    minimum; deadline }

let min_int_z = Z.of_int min_int
let max_int_z = Z.of_int max_int
let min_int_minus_1 = Z.pred min_int_z
let max_int_plus_1 = Z.succ max_int_z
let huge_pos = Z.shift_left Z.one 1000
let huge_neg = Z.neg huge_pos

(* Exact program spans from Syntax.string_of_span / compile_located primary. *)
let fc01_program_span = "line 1, column 1-line 9, column 41"
let fc03_program_span = "line 1, column 1-line 6, column 50"
let fc05_program_span = "line 1, column 1-line 16, column 48"

let threshold_span threshold =
  let line = "enough: count >= " ^ Z.to_string threshold in
  Printf.sprintf "line 5, column 9-line 5, column %d" (String.length line + 1)

let string_of_primary_span (loc : Cabol_backend.Diagnostic.loc) =
  Printf.sprintf "line %d, column %d-line %d, column %d" loc.line_start
    loc.col_start loc.line_end loc.col_end

let matrix_values =
  [ ("min_int", min_int_z); ("max_int", max_int_z);
    ("min_int-1", min_int_minus_1); ("max_int+1", max_int_plus_1);
    ("huge+", huge_pos); ("huge-", huge_neg) ]

let assert_no_z_overflow label f =
  if !Surface.retirement_enabled then (

    try f () with
    | Z.Overflow -> assert_failure (label ^ ": raised Z.Overflow")
  ) else (

    try f () with
    | Z.Overflow -> assert_failure (label ^ ": raised Z.Overflow")
  )


(** FAM-1: the canonical array route is retired. Surface.compile_auto refuses
    these sources with KARD-SURFACE-RETIRED (naming the retired canonical
    array route) before the old host-domain specialization checks run; the
    located outcome and the CLI carry the same refusal. The E2424 / E2421 /
    E2420 / E2451 / E2452 / E2450 / E2212 codes stay pinned by the Fc01_live /
    Fc03_live / Fc05_live lower_source legs in the matrices below and by
    test_fc01_live / test_fc03_live / test_fc05_live. *)
let retired_shape = "canonical array route"

let assert_error ~label ~code ~span (error : Typed.error) =
  assert_equal ~msg:(label ^ ": code") code error.Typed.code;
  assert_equal ~msg:(label ^ ": span") span
    (Syntax.string_of_span error.Typed.span)

let karda_exe =
  let path = Ox_cli_path_overflow.path in
  if not (Sys.file_exists path) then
    failwith ("ox-overflow: missing CLI build dep: " ^ path);
  path

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      let length = in_channel_length ic in
      really_input_string ic length)

let remove path = try Sys.remove path with _ -> ()

let list_dir directory =
  try Array.to_list (Sys.readdir directory) with _ -> []

let run_cli ~source ~args =
  let marker = Filename.temp_file "karda-ox-overflow" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  let map_path = Filename.concat directory "out.map.json" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; map_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path source;
      let command =
        String.concat " "
          ([ Filename.quote karda_exe; "compile"; Filename.quote source_path;
             "-o"; Filename.quote uplc_path; "--map-output";
             Filename.quote map_path ]
           @ List.map Filename.quote args
           @ [ ">"; Filename.quote stdout_path; "2>"; Filename.quote stderr_path ])
      in
      let status = Sys.command command in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      let residue =
        List.filter
          (fun name ->
            name <> "source.karda" && name <> "stdout" && name <> "stderr")
          (list_dir directory)
      in
      (status, stdout, stderr, residue))

let assert_cli_domain ~label ~code ~span ~source ~args =
  if !Surface.retirement_enabled then (

    assert_no_z_overflow label (fun () ->
        let status, stdout, stderr, residue = run_cli ~source ~args in
        assert_equal ~msg:(label ^ ": exit") 1 status;
        assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
        assert_bool (label ^ ": stderr retired")
          (includes stderr "KARD-SURFACE-RETIRED");
        assert_bool (label ^ ": stderr shape") (includes stderr retired_shape);
        assert_equal ~msg:(label ^ ": no UPLC/map residue") [] residue)
  ) else (

    assert_no_z_overflow label (fun () ->
        let status, stdout, stderr, residue = run_cli ~source ~args in
        assert_equal ~msg:(label ^ ": exit") 1 status;
        assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
        assert_bool (label ^ ": stderr code") (includes stderr code);
        assert_bool (label ^ ": stderr span") (includes stderr span);
        assert_equal ~msg:(label ^ ": no UPLC/map residue") [] residue)
  )


let assert_retired_located ~label (out : Cabol_backend.Compile.compile_outcome) =
  assert_equal ~msg:(label ^ ": located no artifacts") None out.artifacts;
  match
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.severity = Cabol_backend.Diagnostic.Error)
      out.diagnostics
  with
  | [ diag ] ->
      assert_equal ~msg:(label ^ ": located retired") "KARD-SURFACE-RETIRED"
        diag.code;
      assert_bool (label ^ ": located shape")
        (includes diag.message retired_shape)
  | _ -> assert_failure (label ^ ": located expected one Error")

let assert_surface_fc01 ~label ~code ~span specialization =
  if !Surface.retirement_enabled then (

    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore
              (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda")
                 ~fc01_specialization:specialization fc01_source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto retired")
              (includes message "KARD-SURFACE-RETIRED");
            assert_bool (label ^ ": auto shape")
              (includes message retired_shape));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        assert_retired_located ~label
          (Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda")
             ~fc01_specialization:specialization fc01_source))
  ) else (

    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore
              (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda")
                 ~fc01_specialization:specialization fc01_source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto code") (includes message code);
            assert_bool (label ^ ": auto span") (includes message span));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        let out =
          Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda")
            ~fc01_specialization:specialization fc01_source
        in
        assert_equal ~msg:(label ^ ": located no artifacts") None out.artifacts;
        match
          List.filter
            (fun (d : Cabol_backend.Diagnostic.t) ->
              d.severity = Cabol_backend.Diagnostic.Error)
            out.diagnostics
        with
        | [ diag ] ->
            assert_equal ~msg:(label ^ ": located code") code diag.code;
            (match diag.primary with
             | None -> assert_failure (label ^ ": located missing primary")
             | Some loc ->
                 assert_equal ~msg:(label ^ ": located span") span
                   (string_of_primary_span loc))
        | _ -> assert_failure (label ^ ": located expected one Error"))
  )


let assert_surface_fc05 ?(source = fc05_source) ~label ~code ~span
    specialization =
  if !Surface.retirement_enabled then (
    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore
              (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda")
                 ~fc05_specialization:specialization source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto retired")
              (includes message "KARD-SURFACE-RETIRED");
            assert_bool (label ^ ": auto shape")
              (includes message retired_shape));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        assert_retired_located ~label
          (Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda")
             ~fc05_specialization:specialization source))
  ) else (

    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore
              (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda")
                 ~fc05_specialization:specialization source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto code") (includes message code);
            assert_bool (label ^ ": auto span") (includes message span));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        let out =
          Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda")
            ~fc05_specialization:specialization source
        in
        assert_equal ~msg:(label ^ ": located no artifacts") None out.artifacts;
        match
          List.filter
            (fun (d : Cabol_backend.Diagnostic.t) ->
              d.severity = Cabol_backend.Diagnostic.Error)
            out.diagnostics
        with
        | [ diag ] ->
            assert_equal ~msg:(label ^ ": located code") code diag.code;
            (match diag.primary with
             | None -> assert_failure (label ^ ": located missing primary")
             | Some loc ->
                 assert_equal ~msg:(label ^ ": located span") span
                   (string_of_primary_span loc))
        | _ -> assert_failure (label ^ ": located expected one Error"))
  )


let assert_surface_fc03_source ~label ~code ~span source =
  if !Surface.retirement_enabled then (

    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda") source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto retired")
              (includes message "KARD-SURFACE-RETIRED");
            assert_bool (label ^ ": auto shape")
              (includes message retired_shape));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        assert_retired_located ~label
          (Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda")
             source))

  (* ---- FC01 ---- *)
  ) else (

    assert_no_z_overflow (label ^ "/auto") (fun () ->
        match
          try
            ignore (Surface.compile_auto ~path:("ox-overflow-" ^ label ^ ".karda") source);
            None
          with Invalid_argument message -> Some message
        with
        | None -> assert_failure (label ^ ": compile_auto must refuse")
        | Some message ->
            assert_bool (label ^ ": auto code") (includes message code);
            assert_bool (label ^ ": auto span") (includes message span));
    assert_no_z_overflow (label ^ "/located") (fun () ->
        let out =
          Surface.compile_located ~path:("ox-overflow-" ^ label ^ ".karda") source
        in
        assert_equal ~msg:(label ^ ": located no artifacts") None out.artifacts;
        match
          List.filter
            (fun (d : Cabol_backend.Diagnostic.t) ->
              d.severity = Cabol_backend.Diagnostic.Error)
            out.diagnostics
        with
        | [ diag ] ->
            assert_equal ~msg:(label ^ ": located code") code diag.code;
            (match diag.primary with
             | None -> assert_failure (label ^ ": located missing primary")
             | Some loc ->
                 assert_equal ~msg:(label ^ ": located span") span
                   (string_of_primary_span loc))
        | _ -> assert_failure (label ^ ": located expected one Error"))

  (* ---- FC01 ---- *)
  )


let fc01_minimum_expect = function
  | "min_int" | "min_int-1" | "huge-" -> ("KARD-E2421", fc01_program_span)
  | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2424", fc01_program_span)

let fc01_deadline_expect = function
  | "min_int" | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2424", fc01_program_span)

let fc01_maximum_expect = function
  | "min_int" | "min_int-1" | "huge-" -> ("KARD-E2420", fc01_program_span)
  | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2424", fc01_program_span)

let test_fc01_matrix _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, value) ->
        let code, span = fc01_minimum_expect label in
        let spec = fc01_spec ~minimum:value ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc01-minimum-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-min-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~specialization:spec fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-minimum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-minimum-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-minimum-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc01 ~label:("fc01-min-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc01-min-cli-" ^ label) ~code ~span
            ~source:fc01_source
            ~args:
              [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; Z.to_string value;
                "--deadline"; "10" ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc01_deadline_expect label in
        let spec = fc01_spec ~minimum:Z.zero ~deadline:value in
        assert_no_z_overflow ("fc01-deadline-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-dl-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~specialization:spec fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-deadline-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-deadline-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-deadline-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc01 ~label:("fc01-dl-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc01-dl-cli-" ^ label) ~code ~span
            ~source:fc01_source
            ~args:
              [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; "0"; "--deadline";
                Z.to_string value ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc01_maximum_expect label in
        let spec = fc01_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc01-maximum-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-max-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~maximum:value ~specialization:spec
                fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-maximum-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-maximum-" ^ label) ~code ~span error))
      matrix_values

  (* ---- FC03 ---- *)
  ) else (

    List.iter
      (fun (label, value) ->
        let code, span = fc01_minimum_expect label in
        let spec = fc01_spec ~minimum:value ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc01-minimum-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-min-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~specialization:spec fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-minimum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-minimum-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-minimum-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc01 ~label:("fc01-min-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc01-min-cli-" ^ label) ~code ~span
            ~source:fc01_source
            ~args:
              [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; Z.to_string value;
                "--deadline"; "10" ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc01_deadline_expect label in
        let spec = fc01_spec ~minimum:Z.zero ~deadline:value in
        assert_no_z_overflow ("fc01-deadline-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-dl-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~specialization:spec fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-deadline-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-deadline-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-deadline-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc01 ~label:("fc01-dl-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc01-dl-cli-" ^ label) ~code ~span
            ~source:fc01_source
            ~args:
              [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; "0"; "--deadline";
                Z.to_string value ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc01_maximum_expect label in
        let spec = fc01_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc01-maximum-" ^ label) (fun () ->
            match
              Fc01_live.lower_source ~path:("ox-fc01-max-" ^ label)
                ~guard_id:"ox-overflow-outputs" ~maximum:value ~specialization:spec
                fc01_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc01-maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc01-maximum-" ^ label ^ ": " ^ Fc01_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc01-maximum-" ^ label) ~code ~span error))
      matrix_values

  (* ---- FC03 ---- *)
  )


let fc03_maximum_expect = function
  | "min_int" | "min_int-1" | "huge-" -> ("KARD-E2420", fc03_program_span)
  | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2424", fc03_program_span)

let fc03_threshold_expect = function
  | _ ->
      (* Source thresholds use the stable cardinality/bound code (KARD-E2212),
         including values outside the host [int] width. Host-domain E2424 is
         reserved for genuine conversion sites such as signer [maximum]. *)
      fun z -> ("KARD-E2212", threshold_span z)

let test_fc03_matrix _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, value) ->
        let code, span = fc03_maximum_expect label in
        assert_no_z_overflow ("fc03-maximum-" ^ label) (fun () ->
            match
              Fc03_live.lower_source ~path:("ox-fc03-max-" ^ label)
                ~guard_id:"ox-overflow-signers" ~maximum:value fc03_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc03-maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc03-maximum-" ^ label ^ ": " ^ Fc03_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc03-maximum-" ^ label) ~code ~span error))
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc03_threshold_expect label value in
        let source = fc03_source_threshold value in
        assert_no_z_overflow ("fc03-threshold-" ^ label) (fun () ->
            match
              Fc03_live.lower_source ~path:("ox-fc03-thr-" ^ label)
                ~guard_id:"ox-overflow-signers" ~maximum:(Z.of_int 8) source
            with
            | Ok _ -> assert_failure ("fc03-threshold-" ^ label ^ ": expected " ^ code)
            | Error error ->
                assert_error ~label:("fc03-threshold-" ^ label) ~code ~span error);
        assert_surface_fc03_source ~label:("fc03-thr-surface-" ^ label) ~code ~span
          source;
        assert_cli_domain ~label:("fc03-thr-cli-" ^ label) ~code ~span ~source
          ~args:[])
      matrix_values

  (* ---- FC05 ---- *)
  ) else (

    List.iter
      (fun (label, value) ->
        let code, span = fc03_maximum_expect label in
        assert_no_z_overflow ("fc03-maximum-" ^ label) (fun () ->
            match
              Fc03_live.lower_source ~path:("ox-fc03-max-" ^ label)
                ~guard_id:"ox-overflow-signers" ~maximum:value fc03_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc03-maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc03-maximum-" ^ label ^ ": " ^ Fc03_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc03-maximum-" ^ label) ~code ~span error))
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc03_threshold_expect label value in
        let source = fc03_source_threshold value in
        assert_no_z_overflow ("fc03-threshold-" ^ label) (fun () ->
            match
              Fc03_live.lower_source ~path:("ox-fc03-thr-" ^ label)
                ~guard_id:"ox-overflow-signers" ~maximum:(Z.of_int 8) source
            with
            | Ok _ -> assert_failure ("fc03-threshold-" ^ label ^ ": expected " ^ code)
            | Error error ->
                assert_error ~label:("fc03-threshold-" ^ label) ~code ~span error);
        assert_surface_fc03_source ~label:("fc03-thr-surface-" ^ label) ~code ~span
          source;
        assert_cli_domain ~label:("fc03-thr-cli-" ^ label) ~code ~span ~source
          ~args:[])
      matrix_values

  (* ---- FC05 ---- *)
  )


let fc05_minimum_expect = function
  | "min_int" | "min_int-1" | "huge-" -> ("KARD-E2452", fc05_program_span)
  | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2451", fc05_program_span)

let fc05_deadline_expect = function
  | "min_int" | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2451", fc05_program_span)

let fc05_bound_expect = function
  | "min_int" | "min_int-1" | "huge-" -> ("KARD-E2450", fc05_program_span)
  | "max_int" -> ("OK", "")
  | _ -> ("KARD-E2451", fc05_program_span)

let test_fc05_matrix _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (label, value) ->
        let code, span = fc05_minimum_expect label in
        let spec = fc05_spec ~minimum:value ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc05-minimum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-min-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
                fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc05-minimum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-minimum-" ^ label ^ ": " ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-minimum-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc05 ~label:("fc05-min-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc05-min-cli-" ^ label) ~code ~span
            ~source:fc05_source
            ~args:
              [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
                "--custodian"; "ox-overflow-cus"; "--minimum"; Z.to_string value;
                "--deadline"; "10" ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc05_deadline_expect label in
        let spec = fc05_spec ~minimum:Z.zero ~deadline:value in
        assert_no_z_overflow ("fc05-deadline-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-dl-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
                fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc05-deadline-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-deadline-" ^ label ^ ": " ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-deadline-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc05 ~label:("fc05-dl-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc05-dl-cli-" ^ label) ~code ~span
            ~source:fc05_source
            ~args:
              [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
                "--custodian"; "ox-overflow-cus"; "--minimum"; "0"; "--deadline";
                Z.to_string value ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc05_bound_expect label in
        let spec = fc05_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc05-output_maximum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-omax-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~output_maximum:value
                ~specialization:spec fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ ->
                assert_failure
                  ("fc05-output_maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-output_maximum-" ^ label ^ ": "
                 ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-output_maximum-" ^ label) ~code ~span
                  error);
        assert_no_z_overflow ("fc05-signer_maximum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-smax-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~signer_maximum:value
                ~specialization:spec fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ ->
                assert_failure
                  ("fc05-signer_maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-signer_maximum-" ^ label ^ ": "
                 ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-signer_maximum-" ^ label) ~code ~span
                  error))
      matrix_values

  (* Structural FC05 ownership for near-miss actions — classifier must select
     the FC05 route before weaker default-schema fallthrough. *)
  ) else (

    List.iter
      (fun (label, value) ->
        let code, span = fc05_minimum_expect label in
        let spec = fc05_spec ~minimum:value ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc05-minimum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-min-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
                fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc05-minimum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-minimum-" ^ label ^ ": " ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-minimum-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc05 ~label:("fc05-min-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc05-min-cli-" ^ label) ~code ~span
            ~source:fc05_source
            ~args:
              [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
                "--custodian"; "ox-overflow-cus"; "--minimum"; Z.to_string value;
                "--deadline"; "10" ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc05_deadline_expect label in
        let spec = fc05_spec ~minimum:Z.zero ~deadline:value in
        assert_no_z_overflow ("fc05-deadline-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-dl-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
                fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ -> assert_failure ("fc05-deadline-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-deadline-" ^ label ^ ": " ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-deadline-" ^ label) ~code ~span error);
        if code <> "OK" then begin
          assert_surface_fc05 ~label:("fc05-dl-surface-" ^ label) ~code ~span
            spec;
          assert_cli_domain ~label:("fc05-dl-cli-" ^ label) ~code ~span
            ~source:fc05_source
            ~args:
              [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
                "--custodian"; "ox-overflow-cus"; "--minimum"; "0"; "--deadline";
                Z.to_string value ]
        end)
      matrix_values;
    List.iter
      (fun (label, value) ->
        let code, span = fc05_bound_expect label in
        let spec = fc05_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
        assert_no_z_overflow ("fc05-output_maximum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-omax-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~output_maximum:value
                ~specialization:spec fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ ->
                assert_failure
                  ("fc05-output_maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-output_maximum-" ^ label ^ ": "
                 ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-output_maximum-" ^ label) ~code ~span
                  error);
        assert_no_z_overflow ("fc05-signer_maximum-" ^ label) (fun () ->
            match
              Fc05_live.lower_source ~path:("ox-fc05-smax-" ^ label)
                ~output_guard_id:"ox-overflow-outputs"
                ~signer_guard_id:"ox-overflow-signers" ~signer_maximum:value
                ~specialization:spec fc05_source
            with
            | Ok _ when code = "OK" -> ()
            | Ok _ ->
                assert_failure
                  ("fc05-signer_maximum-" ^ label ^ ": expected " ^ code)
            | Error error when code = "OK" ->
                assert_failure
                  ("fc05-signer_maximum-" ^ label ^ ": "
                 ^ Fc05_live.string_of_error error)
            | Error error ->
                assert_error ~label:("fc05-signer_maximum-" ^ label) ~code ~span
                  error))
      matrix_values

  (* Structural FC05 ownership for near-miss actions — classifier must select
     the FC05 route before weaker default-schema fallthrough. *)
  )

let test_fc05_near_miss_ownership _ =
  if !Surface.retirement_enabled then (

    let spec = fc05_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
    (match Syntax.parse malformed_fc05_action_source with
     | Error parse ->
         assert_failure ("near-miss parse: " ^ parse.Syntax.message)
     | Ok program -> (
         try
           match Surface.canonical_route program with
           | `Fc05 -> ()
           | `Fc01 -> assert_failure "near-miss owned as Fc01"
           | `Fc03 -> assert_failure "near-miss owned as Fc03"
           | `Array_live -> assert_failure "near-miss owned as Array_live"
           | `Value_view -> assert_failure "near-miss owned as Value_view"
           | `Unsupported -> assert_failure "near-miss owned as Unsupported"
         with Typed.Refuse error ->
           assert_failure
             ("near-miss must not fall through to default refuse: "
            ^ Typed.string_of_error error)));
    assert_surface_fc05 ~source:malformed_fc05_action_source ~label:"fc05-claimx"
      ~code:"KARD-E2400" ~span:"line 16, column 1-line 16, column 48" spec;
    (* Force the specialization path used by CLI --flagship without relying on
       a selective preflight: Surface must keep the owned Fc05_live code. *)
    assert_no_z_overflow "fc05-claimx-live" (fun () ->
        match
          Fc05_live.lower_source ~path:"ox-fc05-claimx"
            ~output_guard_id:"ox-overflow-outputs"
            ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
            malformed_fc05_action_source
        with
        | Ok _ -> assert_failure "CLAIMX must refuse"
        | Error error ->
            assert_equal ~msg:"CLAIMX code" "KARD-E2400" error.Typed.code);
    assert_cli_domain ~label:"fc05-claimx-cli" ~code:"KARD-E2400"
      ~span:"line 16, column 1-line 16, column 48"
      ~source:malformed_fc05_action_source
      ~args:
        [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
          "--custodian"; "ox-overflow-cus"; "--minimum"; "0"; "--deadline"; "10" ]

  (* Direct-API precedence: specialization host-domain refusal before schema/check.
     A parse-valid but check-invalid source plus a non-fitting specialization must
     still surface the established E2424 specialization refusal, not a check error. *)
  ) else (

    let spec = fc05_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
    (match Syntax.parse malformed_fc05_action_source with
     | Error parse ->
         assert_failure ("near-miss parse: " ^ parse.Syntax.message)
     | Ok program -> (
         try
           match Surface.canonical_route program with
           | `Fc05 -> ()
           | `Fc01 -> assert_failure "near-miss owned as Fc01"
           | `Fc03 -> assert_failure "near-miss owned as Fc03"
           | `Array_live -> assert_failure "near-miss owned as Array_live"
           | `Value_view -> assert_failure "near-miss owned as Value_view"
           | `Unsupported -> assert_failure "near-miss owned as Unsupported"
         with Typed.Refuse error ->
           assert_failure
             ("near-miss must not fall through to default refuse: "
            ^ Typed.string_of_error error)));
    assert_surface_fc05 ~source:malformed_fc05_action_source ~label:"fc05-claimx"
      ~code:"KARD-E2400" ~span:"line 16, column 1-line 16, column 48" spec;
    (* Force the specialization path used by CLI --flagship without relying on
       a selective preflight: Surface must keep the owned Fc05_live code. *)
    assert_no_z_overflow "fc05-claimx-live" (fun () ->
        match
          Fc05_live.lower_source ~path:"ox-fc05-claimx"
            ~output_guard_id:"ox-overflow-outputs"
            ~signer_guard_id:"ox-overflow-signers" ~specialization:spec
            malformed_fc05_action_source
        with
        | Ok _ -> assert_failure "CLAIMX must refuse"
        | Error error ->
            assert_equal ~msg:"CLAIMX code" "KARD-E2400" error.Typed.code);
    assert_cli_domain ~label:"fc05-claimx-cli" ~code:"KARD-E2400"
      ~span:"line 16, column 1-line 16, column 48"
      ~source:malformed_fc05_action_source
      ~args:
        [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
          "--custodian"; "ox-overflow-cus"; "--minimum"; "0"; "--deadline"; "10" ]

  (* Direct-API precedence: specialization host-domain refusal before schema/check.
     A parse-valid but check-invalid source plus a non-fitting specialization must
     still surface the established E2424 specialization refusal, not a check error. *)
  )

let check_invalid_parse_valid_fc01_source =
  "x: 1\nrequire[\"positive\"] x >= 1"

let test_fc01_specialization_precedes_check _ =
  if !Surface.retirement_enabled then (

    let fitting = fc01_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
    (match
       Fc01_live.lower_source ~path:"ox-fc01-spec-before-check-fitting"
         ~guard_id:"ox-overflow-outputs" ~specialization:fitting
         check_invalid_parse_valid_fc01_source
     with
     | Ok _ ->
         assert_failure
           "fitting specialization + check-invalid source must refuse at check"
     | Error error ->
         assert_bool
           "fitting path must be a check/schema refuse, not E2424 specialization"
           (error.Typed.code <> "KARD-E2424"));
    let nonfitting = fc01_spec ~minimum:Z.zero ~deadline:huge_pos in
    let expected_span =
      match Syntax.parse check_invalid_parse_valid_fc01_source with
      | Error parse -> assert_failure parse.Syntax.message
      | Ok program ->
          (match program with
           | [] -> assert_failure "empty program"
           | first :: rest ->
               let span =
                 List.fold_left
                   (fun (acc : Syntax.span) (statement : Syntax.statement Syntax.located) ->
                     { Syntax.start_pos = acc.start_pos;
                       end_pos = statement.Syntax.span.end_pos })
                   first.Syntax.span rest
               in
               Syntax.string_of_span span)
    in
    assert_no_z_overflow "fc01-spec-before-check" (fun () ->
        match
          Fc01_live.lower_source ~path:"ox-fc01-spec-before-check"
            ~guard_id:"ox-overflow-outputs" ~specialization:nonfitting
            check_invalid_parse_valid_fc01_source
        with
        | Ok _ ->
            assert_failure "non-fitting specialization must refuse"
        | Error error ->
            assert_error ~label:"fc01-spec-before-check" ~code:"KARD-E2424"
              ~span:expected_span error;
            assert_bool "E2424 names specialization deadline"
              (includes error.Typed.message "specialization deadline"))
  ) else (

    let fitting = fc01_spec ~minimum:Z.zero ~deadline:(Z.of_int 10) in
    (match
       Fc01_live.lower_source ~path:"ox-fc01-spec-before-check-fitting"
         ~guard_id:"ox-overflow-outputs" ~specialization:fitting
         check_invalid_parse_valid_fc01_source
     with
     | Ok _ ->
         assert_failure
           "fitting specialization + check-invalid source must refuse at check"
     | Error error ->
         assert_bool
           "fitting path must be a check/schema refuse, not E2424 specialization"
           (error.Typed.code <> "KARD-E2424"));
    let nonfitting = fc01_spec ~minimum:Z.zero ~deadline:huge_pos in
    let expected_span =
      match Syntax.parse check_invalid_parse_valid_fc01_source with
      | Error parse -> assert_failure parse.Syntax.message
      | Ok program ->
          (match program with
           | [] -> assert_failure "empty program"
           | first :: rest ->
               let span =
                 List.fold_left
                   (fun (acc : Syntax.span) (statement : Syntax.statement Syntax.located) ->
                     { Syntax.start_pos = acc.start_pos;
                       end_pos = statement.Syntax.span.end_pos })
                   first.Syntax.span rest
               in
               Syntax.string_of_span span)
    in
    assert_no_z_overflow "fc01-spec-before-check" (fun () ->
        match
          Fc01_live.lower_source ~path:"ox-fc01-spec-before-check"
            ~guard_id:"ox-overflow-outputs" ~specialization:nonfitting
            check_invalid_parse_valid_fc01_source
        with
        | Ok _ ->
            assert_failure "non-fitting specialization must refuse"
        | Error error ->
            assert_error ~label:"fc01-spec-before-check" ~code:"KARD-E2424"
              ~span:expected_span error;
            assert_bool "E2424 names specialization deadline"
              (includes error.Typed.message "specialization deadline"))
  )


let suite =
  "ox-owned-overflow-p0"
  >::: [ "FC01 host-domain matrix" >:: test_fc01_matrix;
         "FC03 host-domain matrix" >:: test_fc03_matrix;
         "FC05 host-domain matrix" >:: test_fc05_matrix;
         "FC05 near-miss structural ownership" >:: test_fc05_near_miss_ownership;
         "FC01 specialization precedes check"
         >:: test_fc01_specialization_precedes_check ]

let () = run_test_tt_main suite
