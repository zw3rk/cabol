(* FAM-1 (lane 89): the narrowing route (the old public [adabasic
   compile] route for WITH programs) is retired — the purpose-specific
   WITH suite below pins the located ABAS-SURFACE-RETIRED diagnostic.
   Ledger-shape payload verdicts now live on the forward CONTRACT surface:
   lane 61r2 B3 regressions for the general route (the public fallback
   for every named purpose) plus the lane-67 FC04 port suite.

   Every general case compiles a purpose-specific validator whose body reads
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

(* FAM-1 (lane 89): the narrowing surface is retired. The purpose-specific
   WITH sources below are the retired spellings of the six rewritten
   test/family/ledgershape/adabasic-unused-*.abas fixtures; they must
   diagnose (never compile) on every route. *)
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

(* FAM-1 (lane 89): a retired narrowing source reports the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT surface and
   produces no artifact. The same accept/reject behaviour on the forward
   surface is pinned by [general_suite] below (same contexts, same
   mutations, same purposes) and by the rewritten .abas fixtures in the
   ledger-shape survey. *)
let test_retired_case (purpose, _, _) =
  let label = "adabasic/" ^ String.lowercase_ascii purpose in
  let source = source_of_purpose purpose in
  let out = Cabol_adabasic.Surface.parse_and_compile source in
  assert_bool (label ^ ": retired surface produces no artifact")
    (out.Cabol_backend.Compile.artifacts = None);
  (match out.Cabol_backend.Compile.diagnostics with
  | [ diagnostic ] ->
      let text = Cabol_backend.Diagnostic.to_string diagnostic in
      assert_equal ~msg:(label ^ ": retirement code") "ABAS-SURFACE-RETIRED"
        diagnostic.Cabol_backend.Diagnostic.code;
      assert_bool (label ^ ": diagnostic names the forward surface, got: " ^ text)
        (contains text "forward surface CONTRACT"
        && contains text "examples/adabasic/identity/vesting_fc01.abas");
      assert_bool (label ^ ": diagnostic is located at the PLUTUS line, got: " ^ text)
        (contains text "<input>:1:1")
  | diagnostics ->
      assert_failure
        (Printf.sprintf "%s: expected exactly one retirement diagnostic, got: %s"
           label
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string diagnostics))))

let suite =
  "adabasic narrowing retirement"
  >::: List.map
         (fun (((purpose, _, _) as case) : string * _ * _) ->
           String.lowercase_ascii purpose >:: (fun _ -> test_retired_case case))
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

(* Lane 67 (ruling 18, D2): the FC04 one-shot-mint GEN-5/GEN-10 route
   proves the TxInfo envelope and the Minting currency in the
   discharged fused guard. Every case compiles the FC04 port
   in-process and evaluates the UPLC with the real [pluc] against
   the ledger-valid mint context (must accept) and against
   envelope/currency mutations (must reject). The mutated rows are
   the fixed G2b holes. Default and -O1. *)
let fc04_port_path =
  let rel = "examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas" in
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    Filename.concat
      (Filename.dirname Sys.argv.(0))
      (Filename.concat "../../../../" rel)

let compile_fc04_port ?opt () =
  let source = read_file fc04_port_path in
  let out =
    match opt with
    | None -> Cabol_adabasic.Surface.parse_and_compile source
    | Some requested_optimization ->
        Cabol_adabasic.Surface.parse_and_compile_with ~requested_optimization
          source
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              out.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "fc04 port %s: compile failed: %s" fc04_port_path
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 out.Cabol_backend.Compile.diagnostics)))

let mint_ctx3 tx si =
  Printf.sprintf "(con data (Constr 0 [%s, I 0, %s]))" tx si
let mint_ctx_tag1 tx si =
  Printf.sprintf "(con data (Constr 1 [%s, I 0, %s]))" tx si
let mint_ctx_arity4 tx si =
  Printf.sprintf "(con data (Constr 0 [%s, I 0, %s, I 0]))" tx si
let mint_tx_valid = "Constr 0 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #61616161616161616161616161616161616161616161616161616161], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #6e6674, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let mint_tx_kind_int = "I 0"
let mint_tx_kind_bytes = "B #"
let mint_tx_kind_list = "List []"
let mint_tx_kind_map = "Map []"
let mint_tx_tag1 = "Constr 1 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #61616161616161616161616161616161616161616161616161616161], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #6e6674, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []]"
let mint_tx_f15 = "Constr 0 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #61616161616161616161616161616161616161616161616161616161], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #6e6674, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 []]"
let mint_tx_f17 = "Constr 0 [List [Constr 0 [Constr 0 [B #1111111111111111111111111111111111111111111111111111111111111111, I 0], Constr 0 [Constr 0 [Constr 0 [B #61616161616161616161616161616161616161616161616161616161], Constr 1 []], Map [(B #, Map [(B #, I 1)])], Constr 0 [], Constr 1 []]]], List [], List [], I 0, Map [(B #70707070707070707070707070707070707070707070707070707070, Map [(B #6e6674, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 [], I 0]"
let mint_tx_f0 = "Constr 0 []"
let mint_si_curint = "Constr 0 [I 0]"
let mint_si_curlist = "Constr 0 [List []]"
let mint_si_curmap = "Constr 0 [Map []]"
let mint_si_curconstr = "Constr 0 [Constr 0 []]"
let mint_si_valid = "Constr 0 [B #70707070707070707070707070707070707070707070707070707070]"

let fc04_cells =
  [ ("valid", mint_ctx3 mint_tx_valid mint_si_valid, Accept);
    ("ctx-tag1",
     mint_ctx_tag1 mint_tx_valid mint_si_valid, Reject);
    ("ctx-arity4",
     mint_ctx_arity4 mint_tx_valid mint_si_valid, Reject);
    ("txinfo-int", mint_ctx3 mint_tx_kind_int mint_si_valid, Reject);
    ("txinfo-bytes", mint_ctx3 mint_tx_kind_bytes mint_si_valid, Reject);
    ("txinfo-list", mint_ctx3 mint_tx_kind_list mint_si_valid, Reject);
    ("txinfo-map", mint_ctx3 mint_tx_kind_map mint_si_valid, Reject);
    ("txinfo-tag1", mint_ctx3 mint_tx_tag1 mint_si_valid, Reject);
    ("txinfo-15", mint_ctx3 mint_tx_f15 mint_si_valid, Reject);
    ("txinfo-17", mint_ctx3 mint_tx_f17 mint_si_valid, Reject);
    ("txinfo-0", mint_ctx3 mint_tx_f0 mint_si_valid, Reject);
    ("currency-int", mint_ctx3 mint_tx_valid mint_si_curint, Reject);
    ("currency-list", mint_ctx3 mint_tx_valid mint_si_curlist, Reject);
    ("currency-map", mint_ctx3 mint_tx_valid mint_si_curmap, Reject);
    ("currency-constr", mint_ctx3 mint_tx_valid mint_si_curconstr, Reject)
  ]

let fc04_cache : (string, string) Hashtbl.t = Hashtbl.create 4
let uplc_for opt_label opt =
  match Hashtbl.find_opt fc04_cache opt_label with
  | Some uplc -> uplc
  | None ->
      let uplc = compile_fc04_port ?opt () in
      Hashtbl.add fc04_cache opt_label uplc;
      uplc

let eval_fc04_raw opt_label opt arg =
  let uplc = uplc_for opt_label opt in
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> run_pluc uplc_path arg)

let fc04_suite =
  "adabasic fc04-mint TxInfo envelope and currency"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun (name, arg, expected) ->
               (opt_label ^ "/" ^ name) >:: (fun _ ->
                 let label = "adabasic-fc04/" ^ opt_label ^ "/" ^ name in
                 let raw = eval_fc04_raw opt_label opt arg in
                 let actual = classify label raw in
                 assert_verdict label expected actual;
                 (* Lane 67r2 N5: -O1 gap rejects pin the named check. *)
                 (match (opt_label, expected) with
                 | ("o1", Reject) -> assert_named_check label raw
                 | _ -> ())))
             fc04_cells)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]
let () = run_test_tt_main ("all" >::: [ suite; general_suite; fc04_suite ])
