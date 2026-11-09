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

let eval_arg uplc label arg =
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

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

let () = run_test_tt_main suite
