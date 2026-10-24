(* DEBT-RC-KARDA-RAW-INTERNAL: locked-surface forms that passed the
   checker and died in code generation with a raw internal message
   ("locked_surface: ..." with no code or span). Each refusal below pins
   the located diagnostic (code + file line/column + construct wording)
   that the checker now raises instead, plus the CLI exit status; the two
   acceptance controls pin that the refusal is narrow (the same helper
   applied to a direct vector still compiles, and a byte view over a
   literal still compiles).

   Pre-fix behavior (base 1d2a7b4ca, karda check/compile exit 1):
   - bytes[`len(first constrFields ctx`redeemer)] ->
     "locked_surface: emit_as_rawbytes on a non-bytes operand"
   - allHold:{[mask] &/mask}; allHold[signed] ->
     "locked_surface: unbound name mask"
   - +/first constrFields ctx`redeemer ->
     "locked_surface: reduce over a non-vector operand"
   - first constrFields ctx`redeemer >= 0 / 1 + first ... ->
     "locked_surface: emit_as_int on a non-integer operand"
   - tx[`validity;`from] >= tx[`validity;`to] ->
     "locked_surface: two validity fence operands" *)

open OUnit2
open Cabol_backend
open Cabol_karda

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let contains_sub ~sub text =
  let n = String.length sub in
  if n = 0 then true
  else
    let rec find idx =
      idx + n <= String.length text
      && (String.sub text idx n = sub || find (idx + 1))
    in
    find 0

(** A refusal must carry the code, the located span (line AND column),
    and the construct wording. *)
let assert_refusal_at ~label ~code ~line ~col ~contains src =
  match compile_auto ~path:(label ^ ".karda") src with
  | Ok _ -> assert_failure (label ^ ": expected refusal, compiled cleanly")
  | Error message ->
      assert_bool
        (label ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      let expect_line = Printf.sprintf "line %d," line in
      assert_bool
        (label ^ ": expected located span at " ^ expect_line ^ " in: "
       ^ message)
        (contains_sub ~sub:expect_line message);
      let expect_col = Printf.sprintf "column %d" col in
      assert_bool
        (label ^ ": expected column " ^ expect_col ^ " in: " ^ message)
        (contains_sub ~sub:expect_col message);
      assert_bool
        (label ^ ": expected " ^ contains ^ " in: " ^ message)
        (contains_sub ~sub:contains message)

(* ------------------------------------------------------------------ *)
(* R2 (anyValidator) programs: the raw context reads ctx`redeemer.     *)
(* ------------------------------------------------------------------ *)

let r2 body =
  String.concat "\n"
    [ "imports:`PlutusV3`StakeDatumV1;";
      "claimLogic:{[ctx]";
      body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.anyValidator[";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

(* ------------------------------------------------------------------ *)
(* Rule 1 — byte views read byte values, never a `first` head.        *)
(* ------------------------------------------------------------------ *)

let test_bytes_len_over_first _ =
  assert_refusal_at ~label:"raw-len-first" ~code:"KARD-E2833" ~line:3
    ~col:10 ~contains:"not a byte value"
    (r2 "  n:bytes[`len(first constrFields ctx`redeemer)];")

let test_bytes_at_over_first _ =
  assert_refusal_at ~label:"raw-at-first" ~code:"KARD-E2833" ~line:3 ~col:10
    ~contains:"not a byte value"
    (r2 "  n:bytes[`at(first constrFields ctx`redeemer; 0)];")

(* ------------------------------------------------------------------ *)
(* Rule 2 — integer positions read integers, never a `first` head.    *)
(* ------------------------------------------------------------------ *)

let test_cmp_over_first _ =
  assert_refusal_at ~label:"raw-cmp-first" ~code:"KARD-E2823" ~line:3
    ~col:48 ~contains:"not an integer"
    (r2 "  require[\"x\"; first constrFields ctx`redeemer >= 0];")

let test_add_over_first _ =
  assert_refusal_at ~label:"raw-add-first" ~code:"KARD-E2823" ~line:3 ~col:7
    ~contains:"not an integer"
    (r2 "  n:1 + first constrFields ctx`redeemer;")

let test_byte_index_over_first _ =
  assert_refusal_at ~label:"raw-idx-first" ~code:"KARD-E2833" ~line:3
    ~col:10 ~contains:"not an integer"
    (r2 "  n:bytes[`at(\"ab\"; first constrFields ctx`redeemer)];")

(* ------------------------------------------------------------------ *)
(* Rules 3+4 — reductions reduce fused vectors (or unknown lists).    *)
(* ------------------------------------------------------------------ *)

let test_reduce_over_first _ =
  assert_refusal_at ~label:"raw-reduce-first" ~code:"KARD-E2828" ~line:3
    ~col:5 ~contains:"reads a data-list head"
    (r2 "  n:+/first constrFields ctx`redeemer;")

let multisig body =
  String.concat "\n"
    [ "imports:`PlutusV3`MultisigDatumV1;";
      "allHold:{[mask] &/mask};";
      "claimLogic:{[tx;datum]";
      body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  MultisigDatumV1.MultisigDatum;";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_reduce_unfused_vector _ =
  assert_refusal_at ~label:"raw-unfused-vector" ~code:"KARD-E2828" ~line:2
    ~col:17 ~contains:"where it is built"
    (multisig
       "  signed:(datum`signers) in tx`signatories;\n\
       \  require[\"all signed\"; allHold[signed]];")

(* ------------------------------------------------------------------ *)
(* Rule 5 — a validity fence compares one endpoint against a bound.   *)
(* ------------------------------------------------------------------ *)

let spending body =
  String.concat "\n"
    [ "imports:`PlutusV3`StakeDatumV1;";
      "claimLogic:{[tx;datum]";
      body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  StakeDatumV1.StakeDatum;";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let test_double_fence _ =
  assert_refusal_at ~label:"raw-double-fence" ~code:"KARD-E2823" ~line:3
    ~col:40 ~contains:"two endpoints"
    (spending
       "  require[\"fence\"; tx[`validity;`from] >= tx[`validity;`to]];")

(* ------------------------------------------------------------------ *)
(* Acceptance controls: the refusals are narrow.                       *)
(* ------------------------------------------------------------------ *)

(** A byte view over a quoted-string operand still compiles. *)
let test_bytes_len_over_literal _ =
  ignore
    (artifacts_of ~label:"raw-len-literal"
       (compile_auto ~path:"raw-len-literal.karda"
          (r2 "  n:bytes[`len(\"ab\")];\n  require[\"n\"; n = 2];")))

(** The same helper applied to the membership test directly still
    compiles: only the through-a-name form refuses. *)
let test_helper_over_direct_vector _ =
  ignore
    (artifacts_of ~label:"raw-direct-vector"
       (compile_auto ~path:"raw-direct-vector.karda"
          (multisig
             "  require[\"all signed\"; \
              \ allHold[(datum`signers) in tx`signatories]];")))

(* ------------------------------------------------------------------ *)
(* CLI: karda check exits non-zero with the located diagnostic.       *)
(* ------------------------------------------------------------------ *)

let project_root =
  let rec loop dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then Sys.getcwd () else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let karda_exe =
  Filename.concat project_root "_build/default/src/karda/karda_main.exe"

let cli_sources =
  [ ("raw-len-first", r2 "  n:bytes[`len(first constrFields ctx`redeemer)];");
    ("raw-reduce-first", r2 "  n:+/first constrFields ctx`redeemer;");
    ( "raw-unfused-vector",
      multisig
        "  signed:(datum`signers) in tx`signatories;\n\
        \  require[\"all signed\"; allHold[signed]];" );
    ( "raw-double-fence",
      spending
        "  require[\"fence\"; tx[`validity;`from] >= tx[`validity;`to]];" );
    ("raw-cmp-first", r2 "  require[\"x\"; first constrFields ctx`redeemer >= 0];")
  ]

let test_cli_check_refuses _ =
  if not (Sys.file_exists karda_exe) then
    skip_if true "karda_main.exe not built"
  else
    List.iter
      (fun (label, src) ->
        let path = Filename.temp_file label ".karda" in
        let err_path = Filename.temp_file (label ^ "-stderr") ".txt" in
        Fun.protect
          ~finally:(fun () ->
            (try Sys.remove path with Sys_error _ -> ());
            (try Sys.remove err_path with Sys_error _ -> ()))
          (fun () ->
            let oc = open_out_bin path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc src);
            let err_fd =
              Unix.openfile err_path
                [ Unix.O_WRONLY; Unix.O_TRUNC; Unix.O_CREAT ]
                0o600
            in
            Fun.protect
              ~finally:(fun () ->
                (try Unix.close err_fd with Unix.Unix_error _ -> ()))
              (fun () ->
                let pid =
                  Unix.create_process karda_exe
                    [| karda_exe; "check"; path |]
                    Unix.stdin Unix.stdout err_fd
                in
                let _, status = Unix.waitpid [] pid in
                (match status with
                | Unix.WEXITED 0 ->
                    assert_failure
                      (label ^ ": karda check exited 0, expected non-zero")
                | Unix.WEXITED _ -> ()
                | Unix.WSIGNALED s | Unix.WSTOPPED s ->
                    assert_failure
                      (label ^ ": karda check signaled " ^ string_of_int s));
                let err = In_channel.with_open_bin err_path In_channel.input_all in
                assert_bool
                  (label ^ ": stderr carries a KARD-E code: " ^ err)
                  (contains_sub ~sub:"KARD-E" err))))
      cli_sources

let () =
  run_test_tt_main
    (TestList
       [ "bytes-len-over-first" >:: test_bytes_len_over_first;
         "bytes-at-over-first" >:: test_bytes_at_over_first;
         "cmp-over-first" >:: test_cmp_over_first;
         "add-over-first" >:: test_add_over_first;
         "byte-index-over-first" >:: test_byte_index_over_first;
         "reduce-over-first" >:: test_reduce_over_first;
         "reduce-unfused-vector" >:: test_reduce_unfused_vector;
         "double-fence" >:: test_double_fence;
         "accept-len-over-literal" >:: test_bytes_len_over_literal;
         "accept-helper-over-direct-vector" >:: test_helper_over_direct_vector;
         "cli-check-refuses" >:: test_cli_check_refuses ])
