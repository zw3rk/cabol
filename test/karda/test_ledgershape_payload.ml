(* Lane 61: ledger-shape payload regressions for the Karda datum-vesting
   route (the public [karda compile] route for the FC01 vesting port).

   The port reads the vesting datum but never the spent TxOutRef; every
   case evaluates the compiled port with the real [pluc] against the
   ledger-valid vesting claim (must accept) and against single-node
   ScriptInfo payload mutations (must reject). The mutated rows are the
   fixed holes: the spent TxOutRef of the wrong kind, the TxId of the
   wrong kind, the out-point index of the wrong kind, the datum Maybe
   with a trailing field, and the datum with the wrong tag. Datum
   contents inside Just stay readers' business and are not pinned here.
   Env: KARDA_FC01_PORT. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface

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

let port_path =
  match Sys.getenv_opt "KARDA_FC01_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let rel = "examples/family/contracts/FC01-vesting/karda/port.karda" in
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let compile_port () =
  let source = read_file port_path in
  let out = M.compile_located ~path:port_path source in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.diagnostics) ->
      arts.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "port %s: compile failed: %s" port_path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let eval_arg_raw uplc arg =
  let uplc_path = Filename.temp_file "ledgershape-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> run_pluc uplc_path arg)

let eval_arg uplc label arg = classify label (eval_arg_raw uplc arg)

let vesting_claim =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_outref_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [I 0, Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_txid_int =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [I 0, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_index_list =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, Constr 0 []], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let vesting_maybe_extra =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000], I 0]]]))"

let vesting_datum_wrongtag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let cases =
  [
    ("valid", vesting_claim, Accept);
    ("outref-int", vesting_outref_int, Reject);
    ("txid-int", vesting_txid_int, Reject);
    ("index-list", vesting_index_list, Reject);
    ("maybe-extra", vesting_maybe_extra, Reject);
    ("datum-wrongtag", vesting_datum_wrongtag, Reject);
  ]

let suite =
  "karda datum-vesting ledger-shape payload"
  >::: List.map
         (fun (name, arg, expected) ->
           name >:: fun _ ->
           let uplc = compile_port () in
           let actual = eval_arg uplc ("karda/" ^ name) arg in
           assert_equal ~msg:("karda/" ^ name) ~printer:show expected
             actual)
         cases

(* B1 (lane 61r2, review r1): the array route declares no datum type,
   so no tag/width pin applies -- the baseline unchecked walk stands.
   A beneficiary-only program accepts width-1, width-2 and width-3
   datums exactly as the baseline did (the width-2 pin false-rejected
   the width-1 and width-3 ones); the spent-TxOutRef gate still rejects
   a wrong-kind outref. Default and -O1. *)
let ben_only_source =
  "imports:`PlutusV3;\n\
   benLogic:{[ctx]\n\
     s: Spending $ ctx`scriptInfo;\n\
     rawDatum: s`datum;\n\
     require[\"datum must be present\"; 0 = constrTag[rawDatum]];\n\
     maybeFields: constrFields[rawDatum];\n\
     require[\"datum must be present\"; 1 = count[maybeFields]];\n\
     datum: first[maybeFields];\n\
     fields: constrFields[datum];\n\
     beneficiary: first[fields];\n\
     signed: beneficiary in ctx`tx`signatories;\n\
     require[\"vesting port failed\"; signed];\n\
     1b\n\
    };\n\
   compiledValidator:PlutusV3.anyValidator[benLogic];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let compile_ben_only ?opt () =
  let out =
    match opt with
    | None -> M.compile_located ~path:"ben_only.karda" ben_only_source
    | Some requested_optimization ->
        M.compile_located_with ~requested_optimization ~path:"ben_only.karda"
          ben_only_source
  in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.diagnostics) ->
      arts.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "ben_only: compile failed: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let ben_only_datum1 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262]]]]))"

let ben_only_datum3 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000, I 7]]]]))"

let ben_only_datum_tag1 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 1 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let ben_only_cases =
  [ ("ben-only-datum1", ben_only_datum1, Accept);
    ("ben-only-datum2", vesting_claim, Accept);
    ("ben-only-datum3", ben_only_datum3, Accept);
    ("ben-only-datum-tag1", ben_only_datum_tag1, Accept);
    ("ben-only-outref-int", vesting_outref_int, Reject) ]

let ben_only_suite =
  "karda datum-vesting subset reads"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun (name, arg, expected) ->
               (opt_label ^ "/" ^ name) >:: fun _ ->
               let uplc = compile_ben_only ?opt () in
               let actual =
                 eval_arg uplc ("karda/" ^ opt_label ^ "/" ^ name) arg
               in
               assert_equal
                 ~msg:("karda/" ^ opt_label ^ "/" ^ name)
                 ~printer:show expected actual)
             ben_only_cases)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* Lane 67 (ruling 18, D2): the FC04 one-shot-mint route proves the
   TxInfo envelope and the Minting currency in the discharged fused
   guard. Every case compiles the FC04 port in-process and evaluates
   the UPLC with the real [pluc] against the ledger-valid mint
   context (must accept) and against envelope/currency mutations
   (must reject). The mutated rows are the fixed G2b holes: the
   context tag/arity, the TxInfo kind/tag/15/17/0 forms and the
   wrong-kind currency. Default and -O1. *)
let fc04_port_path =
  match Sys.getenv_opt "KARDA_FC04_PORT" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let rel = "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda" in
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
    | None -> M.compile_located ~path:fc04_port_path source
    | Some requested_optimization ->
        M.compile_located_with ~requested_optimization ~path:fc04_port_path
          source
  in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.Compile.diagnostics) ->
      arts.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (Printf.sprintf "fc04 port %s: compile failed: %s" fc04_port_path
           (String.concat "; "
              (List.map Diagnostic.to_string out.Compile.diagnostics)))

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

let fc04_suite =
  "karda fc04-mint TxInfo envelope and currency"
  >::: List.concat_map
         (fun (opt_label, opt) ->
           List.map
             (fun (name, arg, expected) ->
               (opt_label ^ "/" ^ name) >:: (fun _ ->
                 let label = "karda-fc04/" ^ opt_label ^ "/" ^ name in
                 let uplc = uplc_for opt_label opt in
                 let raw = eval_arg_raw uplc arg in
                 let actual = classify label raw in
                 assert_equal ~msg:label ~printer:show expected actual;
                 (* Lane 67r2 N5: -O1 gap rejects pin the named check. *)
                 (match (opt_label, expected) with
                 | ("o1", Reject) -> assert_named_check label raw
                 | _ -> ())))
             fc04_cells)
         [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]
let () = run_test_tt_main ("all" >::: [ suite; ben_only_suite; fc04_suite ])
