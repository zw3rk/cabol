(* Lane 61: ledger-shape payload regressions for the AdaBasic narrowing
   route (the public [adabasic compile] route for WITH programs), plus
   lane 61r2 B3 regressions for the general route (the public fallback
   for every named purpose).

   Every case compiles a purpose-specific validator whose body reads
   nothing from the ScriptInfo payload, then evaluates it with the real
   [pluc] against a ledger-valid context (must accept) and against
   single-node payload mutations (must reject). The mutated rows are the
   fixed holes: the spending datum Maybe envelope, the minting currency
   kind, the rewarding credential envelope, the certifying index kind and
   TxCert envelope, the voting Voter envelope, and the proposing
   index/procedure shapes. Valid alternative tags (Rewarding Credential
   0|1, Voter 0..2, TxCert 0..10) still accept per the shared envelope
   law and are not pinned here. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast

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

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) ->
      Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
      ("(i", "(I"); ("(b", "(B") ]

let i n = U.I (Z.of_int n)
let b s = U.B (Bytes.of_string s)
let constr tag fields = U.Constr (Z.of_int tag, fields)
let pkh c = String.make 28 c

let compile_source label src =
  match Cabol_adabasic.Surface.parse_and_compile src with
  | out -> (
      match out.Cabol_backend.Compile.artifacts with
      | Some arts
        when not
               (Cabol_backend.Diagnostic.has_error
                  out.Cabol_backend.Compile.diagnostics) ->
          arts.Cabol_backend.Backend_artifacts.uplc_text
      | _ ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Cabol_backend.Diagnostic.to_string
                     out.Cabol_backend.Compile.diagnostics))))

let eval_source label src arg =
  let uplc = compile_source label src in
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  assert_equal ~msg:label ~printer:show expected actual

let with_script_info si = function
  | U.Constr (tag, [ tx; rd; _ ]) -> U.Constr (tag, [ tx; rd; si ])
  | _ -> assert_failure "expected ScriptContext Constr"

let with_script_info_field index value = function
  | U.Constr (tag, [ tx; rd; U.Constr (si_tag, fields) ]) ->
      let fields =
        List.mapi (fun i f -> if i = index then value else f) fields
      in
      U.Constr (tag, [ tx; rd; U.Constr (si_tag, fields) ])
  | _ -> assert_failure "expected ScriptContext with Constr ScriptInfo"

let spending_base ~datum =
  let tx_id = "spending-tx" in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~validity_lower:1000
    (Cabol_kernel.Sc_fixture.Spending
       {
         tx_id;
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 1;
         lovelace_need = 1;
         datum_beneficiary = "bene";
       })
  |> fun ctx ->
  match datum with
  | `Keep -> ctx
  | `Nothing ->
      with_script_info_field 1 (constr 1 []) ctx
  | `Int ->
      with_script_info_field 1 (constr 0 [ i 0 ]) ctx

let spending_keep = spending_base ~datum:`Keep

let minting_base =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~validity_lower:1000
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 1;
         lovelace_need = 1 })

let credential = constr 0 [ b (pkh 'c') ]

let rewarding_info = constr 2 [ credential ]
let certifying_info = constr 3 [ i 0; constr 0 [ credential; i 0 ] ]
let voting_info = constr 4 [ constr 0 [ credential ] ]
let proposing_info =
  constr 5 [ i 0; constr 0 [ i 1000; credential; constr 6 [] ] ]

let source_of_purpose purpose =
  Printf.sprintf
    "PLUTUS V3\nCONTEXT CTX AS SCRIPTCONTEXT\nWITH CTX.SCRIPT AS %s\n  ACCEPT\nEND WITH\n"
    purpose

let cases =
  [
    ( "spending",
      spending_keep,
      [ ("maybe-int", with_script_info_field 1 (i 0));
        ("outref-int", with_script_info_field 0 (i 0)) ] );
    ( "minting",
      minting_base,
      [ ("currency-int", with_script_info_field 0 (i 0)) ] );
    ( "rewarding",
      with_script_info rewarding_info spending_keep,
      [ ( "credential-int",
          fun ctx ->
            with_script_info (constr 2 [ i 0 ]) ctx ) ] );
    ( "certifying",
      with_script_info certifying_info spending_keep,
      [ ("index-bytes", with_script_info_field 0 (b (pkh 'x')));
        ( "txcert-int",
          fun ctx -> with_script_info (constr 3 [ i 0; i 0 ]) ctx ) ] );
    ( "voting",
      with_script_info voting_info spending_keep,
      [ ( "voter-int",
          fun ctx -> with_script_info (constr 4 [ i 0 ]) ctx ) ] );
    ( "proposing",
      with_script_info proposing_info spending_keep,
      [ ("index-bytes", with_script_info_field 0 (b (pkh 'x')));
        ( "procedure-int",
          fun ctx -> with_script_info (constr 5 [ i 0; i 0 ]) ctx );
        ( "deposit-bytes",
          fun ctx ->
            with_script_info (constr 5 [ i 0; constr 0 [ b (pkh 'd');
              credential; constr 6 [] ] ]) ctx );
        ( "credential-int",
          fun ctx ->
            with_script_info (constr 5 [ i 0; constr 0 [ i 1000; i 0;
              constr 6 [] ] ]) ctx );
        ( "govaction-int",
          fun ctx ->
            with_script_info (constr 5 [ i 0; constr 0 [ i 1000;
              credential; i 0 ] ]) ctx );
        ( "govaction-tag7",
          fun ctx ->
            with_script_info (constr 5 [ i 0; constr 0 [ i 1000;
              credential; constr 7 [] ] ]) ctx ) ] );
  ]

let test_case (purpose, base, mutated) =
  let label = "adabasic/" ^ String.lowercase_ascii purpose in
  let source = source_of_purpose purpose in
  assert_verdict (label ^ "/valid") Accept
    (eval_source (label ^ "/valid") source (data_text base));
  List.iter
    (fun (name, mutate) ->
      assert_verdict (label ^ "/" ^ name) Reject
        (eval_source (label ^ "/" ^ name) source (data_text (mutate base))))
    mutated

let suite =
  "adabasic ledger-shape payload"
  >::: List.map
         (fun ((purpose, _, _) as case) ->
           String.lowercase_ascii purpose >:: (fun _ -> test_case case))
         cases

(* B3 (lane 61r2, review r1; user decision 2026-11-09): the general
   lowering is the public fallback for every named purpose, so it must
   prove the payload shape too -- an unread wrong-kind payload rejects
   by default. Each case compiles a purpose validator whose body reads
   nothing (a constant IF), then evaluates it against the valid context
   (must accept) and the same single-node payload mutations as the WITH
   route above (must reject). Default and -O1. This corrects the round-1
   report statement that the fallback "already validates". *)
let general_source_of_purpose purpose =
  Printf.sprintf
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  %s CONTEXT Ctx\n\
     IF 1 < 2 THEN\n    ACCEPT\n  ELSE\n    REJECT \"no\"\n  END IF\n\
     END VALIDATOR\nEND CONTRACT\n"
    purpose

let compile_general_source ?opt label src =
  let out =
    match opt with
    | None -> Cabol_adabasic.Surface.parse_and_compile src
    | Some requested_optimization ->
        Cabol_adabasic.Surface.parse_and_compile_with ~requested_optimization
          src
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "%s: compile failed: %s" label
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 out.Cabol_backend.Compile.diagnostics)))

let eval_general_source ?opt label src arg =
  let uplc = compile_general_source ?opt label src in
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let test_general_case opt_label opt (purpose, base, mutated) =
  let label =
    "adabasic-general/" ^ opt_label ^ "/" ^ String.lowercase_ascii purpose
  in
  let source =
    general_source_of_purpose (String.uppercase_ascii purpose)
  in
  assert_verdict (label ^ "/valid") Accept
    (eval_general_source ?opt (label ^ "/valid") source (data_text base));
  List.iter
    (fun (name, mutate) ->
      assert_verdict (label ^ "/" ^ name) Reject
        (eval_general_source ?opt (label ^ "/" ^ name) source
           (data_text (mutate base))))
    mutated

let general_suite =
  "adabasic general-route ledger-shape payload"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun (((purpose, _, _) as case) : string * _ * _) ->
               (opt_label ^ "/" ^ String.lowercase_ascii purpose)
               >:: (fun _ -> test_general_case opt_label opt case))
             cases)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

let () = run_test_tt_main ("all" >::: [ suite; general_suite ])
