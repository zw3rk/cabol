(* Lane 61: ledger-shape payload regressions for the PasCard datum-bound
   route (the public [pascard compile] route for the FC01 vesting port).

   The port reads the vesting datum but never the spent TxOutRef; every
   case evaluates the compiled port with the real [pluc] against the
   ledger-valid vesting claim (must accept) and against single-node
   ScriptInfo payload mutations (must reject). The mutated rows are the
   fixed holes: the spent TxOutRef of the wrong kind/shape/tag/arity, the
   TxId of the wrong kind, the out-point index of the wrong kind, the
   datum Maybe with a trailing field, and the datum with the wrong tag.
   Datum contents inside Just stay readers' business and are not pinned
   here. *)

open OUnit2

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

let port_path =
  match Sys.getenv_opt "PASCARD_FC01_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let rel = "examples/family/contracts/FC01-vesting/pascard/port.pascard" in
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let compile_port () =
  let source = read_file port_path in
  let outcome = Cabol_pascard.Pascard.compile_source source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "port %s: compile failed: %s" port_path
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.Cabol_backend.Compile.diagnostics)))

let eval_arg uplc label arg =
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let vesting_claim =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_outref_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [I 0, Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_txid_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [I 0, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_index_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, B #78787878787878787878787878787878787878787878787878787878], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_maybe_extra =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000], I 0]]]))"

let vesting_datum_wrongtag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let cases =
  [
    ("valid", vesting_claim, Accept);
    ("outref-int", vesting_outref_int, Reject);
    ("txid-int", vesting_txid_int, Reject);
    ("index-bytes", vesting_index_bytes, Reject);
    ("maybe-extra", vesting_maybe_extra, Reject);
    ("datum-wrongtag", vesting_datum_wrongtag, Reject);
  ]

let suite =
  "pascard datum-bound ledger-shape payload"
  >::: List.map
         (fun (name, arg, expected) ->
           name >:: fun _ ->
           let uplc = compile_port () in
           let actual = eval_arg uplc ("pascard/" ^ name) arg in
           assert_equal ~msg:("pascard/" ^ name) ~printer:show expected
             actual)
         cases

(* B1 (lane 61r2, review r1): the datum-bound shortcut proves the
   DECLARED record width. A three-field record
   [beneficiary; deadline; memo] accepts [Constr 0 [B; I; I 7]] exactly
   as the baseline did (the width-2 pin false-rejected it); a short
   datum the baseline rejected still rejects. Default and -O1.
   Lane 88 r22: the flat spelling retires at the product route (no
   artifact, the single retirement diagnostic); the same width battery
   runs on the locked record twin. *)
let rec3_source =
  "program FamilyVesting3;\nparams Context;\ntype VestingDatum record\n\
   \  beneficiary: PaymentKeyHash;\n  deadline: Integer;\n  memo: Integer;\n\
   end;\nbegin\n\
   \  require Context.Tx.SignedBy(Datum.beneficiary);\n\
   \  require Context.Validity.StartsAtOrAfter(Datum.deadline);\n  accept\n\
   end.\n"

(* Locked twin of the rec3 width probe: the same three-field record
   decoded through the locked spending-datum projection. *)
let rec3_locked_source =
  "program FamilyVesting3Locked;\nuses PlutusV3;\nplutus v3;\n\
   params ctx: PlutusV3.ScriptContext;\ntype\n\
   \  VestingDatum = record\n\
   \    beneficiary: PaymentKeyHash;\n    deadline: Integer;\n    memo: Integer;\n\
   \  end;\nvar\n  Spend: PlutusV3.SpendingScript;\n  D: VestingDatum;\n\
   begin\n  Spend :=\n    ctx.ScriptInfo as PlutusV3.SpendingScript;\n  D :=\n\
   \    Spend.Datum as VestingDatum;\n\
   \  require(SignedBy(ctx.TxInfo, D.beneficiary));\n\
   \  require(StartsAtOrAfter(ctx.TxInfo.Validity, D.deadline));\n  accept\nend."

let compile_rec3 ?opt () =
  let outcome =
    match opt with
    | None -> Cabol_pascard.Pascard.compile_source rec3_locked_source
    | Some requested_optimization ->
        Cabol_pascard.Pascard.compile_source_with ~requested_optimization
          rec3_locked_source
  in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "rec3 locked twin: compile failed: %s"
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.Cabol_backend.Compile.diagnostics)))

(* Lane 88 r22: the flat (non-locked) width spelling refuses at the
   product route with exactly the single located retirement diagnostic
   and no artifact — at default and -O1 alike. *)
let assert_rec3_flat_retires ?opt ~label () =
  let outcome =
    match opt with
    | None -> Cabol_pascard.Pascard.compile_source rec3_source
    | Some requested_optimization ->
        Cabol_pascard.Pascard.compile_source_with ~requested_optimization
          rec3_source
  in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Cabol_backend.Diagnostic.t) ->
        d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
      outcome.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Cabol_backend.Diagnostic.code

let vesting_datum3 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000, I 7]]]]))"

let vesting_datum1 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262]]]]))"

let rec3_cases =
  [ ("rec3-datum3", vesting_datum3, Accept);
    ("rec3-datum1", vesting_datum1, Reject) ]

let rec3_suite =
  "pascard datum-bound declared record width (locked twin + retired flat spelling)"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.concat_map
             (fun (prefix, compile) ->
               List.map
                 (fun (name, arg, expected) ->
                   (opt_label ^ "/" ^ prefix ^ name) >:: fun _ ->
                   match compile with
                   | None ->
                       assert_rec3_flat_retires ?opt
                         ~label:("pascard/" ^ opt_label ^ "/" ^ prefix ^ name)
                         ()
                   | Some compile ->
                       let uplc = compile () in
                       let actual =
                         eval_arg uplc
                           ("pascard/" ^ opt_label ^ "/" ^ prefix ^ name)
                           arg
                       in
                       assert_equal
                         ~msg:("pascard/" ^ opt_label ^ "/" ^ prefix ^ name)
                         ~printer:show expected actual)
                 rec3_cases)
             [ ("locked-", Some (fun () -> compile_rec3 ?opt ()));
               ("flat-", None) ])
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

let () = run_test_tt_main ("all" >::: [ suite; rec3_suite ])
