(* Lane 61: ledger-shape payload regressions for the CardaLog FC05
   dispatch route (the public [cardalog compile] route for the
   vault-claim-cancel dispatch).

   The claim arm reads datum fields but never the spent TxOutRef; every
   case evaluates the compiled dispatch with the real [pluc] against the
   ledger-valid vault claim (must accept) and against single-node
   ScriptInfo payload mutations (must reject). The mutated rows are the
   fixed holes: the spent TxOutRef of the wrong kind, of the wrong tag,
   the TxId of the wrong kind, and the out-point index of the wrong
   kind. Datum contents inside Just stay readers' business and are not
   pinned here.
   Env: CARDALOG_FC05_DISPATCH. *)

open OUnit2
open Cabol_cardalog
open Cabol_backend

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for ledger-shape value tests"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ledgershape-pluc" ".stdout" in
  let err_path = Filename.temp_file "ledgershape-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg";
           arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label
           blob)
  else if
    contains blob "Encountered error term" || contains blob "Type mismatch:"
    || contains blob "Evaluation error:"
  then Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let show = function Accept -> "accept" | Reject -> "reject"

(* Lane 67r2 N5: at -O1 every gap reject must come from a named check
   (the script error term), not an evaluator fault. Mirrors the FC06
   [assert_check]: the error term fires and no [Type mismatch] does. *)
let assert_named_check label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  assert_bool
    (Printf.sprintf "%s: expected the named script-error check, output %s"
       label
       (String.escaped blob))
    (code <> 0
    && contains blob "Encountered error term"
    && not (contains blob "Type mismatch"))

let dispatch_path =
  match Sys.getenv_opt "CARDALOG_FC05_DISPATCH" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let rel =
        "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog"
      in
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let compile_dispatch () =
  let source = read_file dispatch_path in
  let out = Surface.compile ~name:"ledgershape-fc05" source in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.diagnostics) ->
      arts.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "dispatch %s: compile failed: %s" dispatch_path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let eval_arg_raw uplc arg =
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> run_pluc uplc_path arg)

let eval_arg uplc label arg = classify label (eval_arg_raw uplc arg)

let vault_claim =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_outref_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [I 0, Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_outref_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 2 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_txid_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [I 0, I 0], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let vault_index_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [Constr 0 [Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Constr 1 []], Map [(B #, Map [(B #, I 40)])], Constr 0 [], Constr 1 []]], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 1000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [], Constr 1 [Constr 0 [B #6330317478, B #79797979797979797979797979797979797979797979797979797979], Constr 0 [Constr 0 [B #82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b, B #08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4, I 1000, I 40]]]]))"

let cases =
  [
    ("valid", vault_claim, Accept);
    ("outref-int", vault_outref_int, Reject);
    ("outref-tag", vault_outref_tag, Reject);
    ("txid-int", vault_txid_int, Reject);
    ("index-bytes", vault_index_bytes, Reject);
  ]

(* Lane 67 (ruling 18, D2): the locked unused routes prove the TxInfo
   envelope (Constr 0 with exactly 16 Conway fields, each of the right
   Data kind) by default, even though no clause reads the transaction.
   Every case compiles the locked route in-process and evaluates the
   UPLC with the real [pluc] against the ledger-valid context for its
   purpose (must accept) and against single-node TxInfo mutations
   (must reject). The mutated rows are the fixed G1 holes. Default
   and -O1. *)
let unused_path purpose =
  let rel = "test/family/ledgershape/cardalog-unused-" ^ purpose ^ ".clog" in
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    Filename.concat
      (Filename.dirname Sys.argv.(0))
      (Filename.concat "../../../../" rel)

let compile_unused ?opt purpose =
  let filename = unused_path purpose in
  let source = read_file filename in
  let out =
    match opt with
    | None -> Cabol_cardalog.Locked_lower.compile ~filename source
    | Some requested_optimization ->
        Cabol_cardalog.Locked_lower.compile_with ~requested_optimization
          ~filename source
  in
  (match out with
  | Ok compiled -> (
      match
        compiled.Cabol_cardalog.Locked_lower.outcome
          .Cabol_backend.Compile.artifacts
      with
      | Some arts
        when not
               (Cabol_backend.Diagnostic.has_error
                  compiled.Cabol_cardalog.Locked_lower.outcome
                    .Cabol_backend.Compile.diagnostics) ->
          arts.Cabol_backend.Backend_artifacts.uplc_text
      | _ ->
          assert_failure
            (Printf.sprintf "unused %s: compile failed" purpose))
  | Error error ->
      assert_failure
        (Printf.sprintf "unused %s: %s: %s" purpose
           error.Cabol_cardalog.Locked_lower.code
           error.Cabol_cardalog.Locked_lower.message))

let ctx3 tx si =
  Printf.sprintf "(con data (Constr 0 [%s, I 0, %s]))" tx si
let unused_tx_valid = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let unused_tx_kind_int = "I 0"
let unused_tx_kind_bytes = "B #"
let unused_tx_kind_list = "List []"
let unused_tx_kind_map = "Map []"
let unused_tx_tag1 = "Constr 1 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let unused_tx_f15 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []]"
let unused_tx_f17 = "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0]"
let unused_tx_f0 = "Constr 0 []"
let unused_si_spending = "Constr 1 [Constr 0 [B #7474747474747474747474747474747474747474747474747474747474747474, I 0], Constr 1 []]"
let unused_si_minting = "Constr 0 [B #70707070707070707070707070707070707070707070707070707070]"
let unused_si_rewarding = "Constr 2 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]]"
let unused_si_certifying = "Constr 3 [I 0, Constr 0 [Constr 0 [B #63636363636363636363636363636363636363636363636363636363], Constr 1 []]]"
let unused_si_voting = "Constr 4 [Constr 0 [Constr 0 [B #76767676767676767676767676767676767676767676767676767676]]]"
let unused_si_proposing = "Constr 5 [I 0, Constr 0 [I 0, Constr 0 [B #67676767676767676767676767676767676767676767676767676767], Constr 6 []]]"

let unused_cells si =
  [ ("valid", ctx3 unused_tx_valid si, Accept);
    ("txinfo-int", ctx3 unused_tx_kind_int si, Reject);
    ("txinfo-bytes", ctx3 unused_tx_kind_bytes si, Reject);
    ("txinfo-list", ctx3 unused_tx_kind_list si, Reject);
    ("txinfo-map", ctx3 unused_tx_kind_map si, Reject);
    ("txinfo-tag1", ctx3 unused_tx_tag1 si, Reject);
    ("txinfo-15", ctx3 unused_tx_f15 si, Reject);
    ("txinfo-17", ctx3 unused_tx_f17 si, Reject);
    ("txinfo-0", ctx3 unused_tx_f0 si, Reject) ]

let unused_purposes = [ "spending"; "minting"; "rewarding"; "certifying"; "voting"; "proposing" ]

let unused_cache : (string, string) Hashtbl.t = Hashtbl.create 16
let uplc_for opt_label opt purpose =
  let key = opt_label ^ "/" ^ purpose in
  match Hashtbl.find_opt unused_cache key with
  | Some uplc -> uplc
  | None ->
      let uplc = compile_unused ?opt purpose in
      Hashtbl.add unused_cache key uplc;
      uplc

let si_of_purpose = function
  | "spending" -> unused_si_spending
  | "minting" -> unused_si_minting
  | "rewarding" -> unused_si_rewarding
  | "certifying" -> unused_si_certifying
  | "voting" -> unused_si_voting
  | "proposing" -> unused_si_proposing
  | purpose -> assert_failure ("unknown purpose " ^ purpose)

let unused_suite =
  "cardalog locked-unused TxInfo envelope"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun purpose ->
               (opt_label ^ "/" ^ purpose) >:: (fun _ ->
                 let uplc = uplc_for opt_label opt purpose in
                 let si = si_of_purpose purpose in
                 List.iter
                   (fun (name, arg, expected) ->
                     let label =
                       "cardalog-unused/" ^ opt_label ^ "/" ^ purpose ^ "/"
                       ^ name
                     in
                     let raw = eval_arg_raw uplc arg in
                     let actual = classify label raw in
                     assert_equal ~msg:label ~printer:show expected actual;
                     (* Lane 67r2 N5: -O1 gap rejects pin the named check. *)
                     (match (opt_label, expected) with
                     | ("o1", Reject) -> assert_named_check label raw
                     | _ -> ()))
                   (unused_cells si)))
             unused_purposes)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]
let suite =
  "cardalog fc05-dispatch ledger-shape payload"
  >::: List.map
         (fun (name, arg, expected) ->
           name >:: fun _ ->
           let uplc = compile_dispatch () in
           let actual = eval_arg uplc ("cardalog/" ^ name) arg in
           assert_equal ~msg:("cardalog/" ^ name) ~printer:show
             expected actual)
         cases

let () = run_test_tt_main ("all" >::: [ suite; unused_suite ])
