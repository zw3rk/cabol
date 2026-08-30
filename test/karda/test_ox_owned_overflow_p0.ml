(** OX source-truth P0 retained test 5 — host-domain integer conversions.

    Every affected public route refuses [min_int-1], [max_int+1], and huge
    positive/negative values with exactly one located [KARD-E2424] (FC01/FC03)
    or [KARD-E2451] (FC05). Fitting [min_int]/[max_int] convert without
    [Z.Overflow]. No success stdout and no artifacts on refusal. *)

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

let assert_no_z_overflow label f =
  try f () with
  | Z.Overflow -> assert_failure (label ^ ": raised Z.Overflow")

let assert_fc01_domain ~label ~code specialization =
  assert_no_z_overflow label (fun () ->
      match
        Fc01_live.lower_source ~path:("ox-overflow-fc01-" ^ label)
          ~guard_id:"ox-overflow-outputs" ~specialization fc01_source
      with
      | Ok _ -> assert_failure (label ^ ": expected domain refusal")
      | Error error ->
          assert_equal ~msg:(label ^ ": code") code error.Typed.code;
          assert_bool (label ^ ": located")
            (error.Typed.span.start_pos.line >= 1))

let assert_fc01_fits ~label specialization =
  assert_no_z_overflow label (fun () ->
      match
        Fc01_live.lower_source ~path:("ox-overflow-fc01-ok-" ^ label)
          ~guard_id:"ox-overflow-outputs" ~specialization fc01_source
      with
      | Error error ->
          assert_failure (label ^ ": " ^ Fc01_live.string_of_error error)
      | Ok _ -> ())

let assert_fc03_domain ~label ~code maximum =
  assert_no_z_overflow label (fun () ->
      match
        Fc03_live.lower_source ~path:("ox-overflow-fc03-" ^ label)
          ~guard_id:"ox-overflow-signers" ~maximum fc03_source
      with
      | Ok _ -> assert_failure (label ^ ": expected domain refusal")
      | Error error ->
          assert_equal ~msg:(label ^ ": code") code error.Typed.code)

let assert_fc05_domain ~label ~code specialization =
  assert_no_z_overflow label (fun () ->
      match
        Fc05_live.lower_source ~path:("ox-overflow-fc05-" ^ label)
          ~output_guard_id:"ox-overflow-outputs"
          ~signer_guard_id:"ox-overflow-signers" ~specialization fc05_source
      with
      | Ok _ -> assert_failure (label ^ ": expected domain refusal")
      | Error error ->
          assert_equal ~msg:(label ^ ": code") code error.Typed.code;
          assert_bool (label ^ ": located")
            (error.Typed.span.start_pos.line >= 1))

let assert_fc05_fits ~label specialization =
  assert_no_z_overflow label (fun () ->
      match
        Fc05_live.lower_source ~path:("ox-overflow-fc05-ok-" ^ label)
          ~output_guard_id:"ox-overflow-outputs"
          ~signer_guard_id:"ox-overflow-signers" ~specialization fc05_source
      with
      | Error error ->
          assert_failure (label ^ ": " ^ Fc05_live.string_of_error error)
      | Ok _ -> ())

let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith "ox-overflow: could not find src/karda/karda_main.exe"
      else find parent
  in
  find (Filename.dirname executable)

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

let run_cli ~source ~args =
  let marker = Filename.temp_file "karda-ox-overflow" ".dir" in
  let directory = marker ^ ".private" in
  Unix.mkdir directory 0o700;
  let source_path = Filename.concat directory "source.karda" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  let uplc_path = Filename.concat directory "out.uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ source_path; stdout_path; stderr_path; uplc_path; marker ];
      (try Unix.rmdir directory with _ -> ()))
    (fun () ->
      write_file source_path source;
      let command =
        String.concat " "
          ([ Filename.quote karda_exe; "compile"; Filename.quote source_path;
             "-o"; Filename.quote uplc_path ]
           @ List.map Filename.quote args
           @ [ ">"; Filename.quote stdout_path; "2>"; Filename.quote stderr_path ])
      in
      let status = Sys.command command in
      let stdout = read_file stdout_path in
      let stderr = read_file stderr_path in
      let artifact = if Sys.file_exists uplc_path then Some (read_file uplc_path) else None in
      (status, stdout, stderr, artifact))

let assert_cli_domain ~label ~code ~source ~args =
  let status, stdout, stderr, artifact = run_cli ~source ~args in
  assert_equal ~msg:(label ^ ": exit") 1 status;
  assert_equal ~msg:(label ^ ": empty success stdout") "" stdout;
  assert_bool (label ^ ": stderr carries " ^ code) (includes stderr code);
  assert_bool (label ^ ": located") (includes stderr "line ");
  assert_equal ~msg:(label ^ ": no artifact") None artifact

let test_fc01_fitting_bounds _ =
  assert_fc01_fits ~label:"deadline-min_int"
    (fc01_spec ~minimum:(Z.of_int 0) ~deadline:min_int_z);
  assert_fc01_fits ~label:"deadline-max_int"
    (fc01_spec ~minimum:(Z.of_int 0) ~deadline:max_int_z);
  assert_fc01_fits ~label:"minimum-max_int"
    (fc01_spec ~minimum:max_int_z ~deadline:(Z.of_int 10));
  assert_fc01_fits ~label:"minimum-zero"
    (fc01_spec ~minimum:Z.zero ~deadline:(Z.of_int 10))

let test_fc01_nonfitting_bounds _ =
  List.iter
    (fun (label, specialization) ->
      assert_fc01_domain ~label ~code:"KARD-E2424" specialization)
    [ ("deadline-min_int-1",
       fc01_spec ~minimum:Z.zero ~deadline:min_int_minus_1);
      ("deadline-max_int+1",
       fc01_spec ~minimum:Z.zero ~deadline:max_int_plus_1);
      ("deadline-huge+", fc01_spec ~minimum:Z.zero ~deadline:huge_pos);
      ("deadline-huge-", fc01_spec ~minimum:Z.zero ~deadline:huge_neg);
      ("minimum-max_int+1",
       fc01_spec ~minimum:max_int_plus_1 ~deadline:(Z.of_int 10));
      ("minimum-huge+",
       fc01_spec ~minimum:huge_pos ~deadline:(Z.of_int 10)) ]

let test_fc03_nonfitting_maximum _ =
  List.iter
    (fun (label, maximum) ->
      assert_fc03_domain ~label ~code:"KARD-E2424" maximum)
    [ ("max_int+1", max_int_plus_1); ("huge+", huge_pos) ];
  (* Negative maximum is a bound refuse (KARD-E2420), not a host-domain
     overflow — still fail-closed without Z.Overflow. *)
  List.iter
    (fun (label, maximum) ->
      assert_no_z_overflow label (fun () ->
          match
            Fc03_live.lower_source ~path:("ox-overflow-fc03-" ^ label)
              ~guard_id:"ox-overflow-signers" ~maximum fc03_source
          with
          | Ok _ -> assert_failure (label ^ ": expected refusal")
          | Error error ->
              assert_equal ~msg:(label ^ ": code") "KARD-E2420" error.Typed.code))
    [ ("huge-", huge_neg); ("min_int-1", min_int_minus_1);
      ("min_int", min_int_z) ];
  assert_no_z_overflow "fc03-max_int-ok" (fun () ->
      match
        Fc03_live.lower_source ~path:"ox-overflow-fc03-ok"
          ~guard_id:"ox-overflow-signers" ~maximum:max_int_z fc03_source
      with
      | Error error ->
          assert_failure ("fc03 max_int: " ^ Fc03_live.string_of_error error)
      | Ok _ -> ())

let test_fc05_fitting_bounds _ =
  assert_fc05_fits ~label:"deadline-min_int"
    (fc05_spec ~minimum:Z.zero ~deadline:min_int_z);
  assert_fc05_fits ~label:"deadline-max_int"
    (fc05_spec ~minimum:Z.zero ~deadline:max_int_z);
  assert_fc05_fits ~label:"minimum-max_int"
    (fc05_spec ~minimum:max_int_z ~deadline:(Z.of_int 10))

let test_fc05_nonfitting_bounds _ =
  List.iter
    (fun (label, specialization) ->
      assert_fc05_domain ~label ~code:"KARD-E2451" specialization)
    [ ("deadline-min_int-1",
       fc05_spec ~minimum:Z.zero ~deadline:min_int_minus_1);
      ("deadline-max_int+1",
       fc05_spec ~minimum:Z.zero ~deadline:max_int_plus_1);
      ("deadline-huge+", fc05_spec ~minimum:Z.zero ~deadline:huge_pos);
      ("deadline-huge-", fc05_spec ~minimum:Z.zero ~deadline:huge_neg);
      ("minimum-max_int+1",
       fc05_spec ~minimum:max_int_plus_1 ~deadline:(Z.of_int 10));
      ("minimum-huge+",
       fc05_spec ~minimum:huge_pos ~deadline:(Z.of_int 10)) ]

let test_cli_nonfitting_empty_stdout _ =
  assert_cli_domain ~label:"cli-fc01-huge-deadline" ~code:"KARD-E2424"
    ~source:fc01_source
    ~args:
      [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; "0"; "--deadline";
        Z.to_string huge_pos ];
  assert_cli_domain ~label:"cli-fc05-huge-minimum" ~code:"KARD-E2451"
    ~source:fc05_source
    ~args:
      [ "--flagship"; "fc05"; "--beneficiary"; "ox-overflow-ben";
        "--custodian"; "ox-overflow-cus"; "--minimum"; Z.to_string huge_pos;
        "--deadline"; "10" ];
  assert_cli_domain ~label:"cli-fc01-max_int+1" ~code:"KARD-E2424"
    ~source:fc01_source
    ~args:
      [ "--beneficiary"; "ox-overflow-ben"; "--minimum"; "0"; "--deadline";
        Z.to_string max_int_plus_1 ]

let suite =
  "ox-owned-overflow-p0"
  >::: [ "FC01 fitting min_int/max_int" >:: test_fc01_fitting_bounds;
         "FC01 non-fitting domain KARD-E2424" >:: test_fc01_nonfitting_bounds;
         "FC03 non-fitting maximum KARD-E2424" >:: test_fc03_nonfitting_maximum;
         "FC05 fitting min_int/max_int" >:: test_fc05_fitting_bounds;
         "FC05 non-fitting domain KARD-E2451" >:: test_fc05_nonfitting_bounds;
         "CLI non-fitting empty stdout / no artifact"
         >:: test_cli_nonfitting_empty_stdout ]

let () = run_test_tt_main suite
