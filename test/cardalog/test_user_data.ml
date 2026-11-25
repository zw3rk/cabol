(* User-chosen Data misses instead of faulting, so a later entry clause
   can accept. A count or a sum of a miss is zero. Negation of a miss
   succeeds. A malformed ledger record still rejects by the script
   error. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let constr tag fields = U.Constr (Z.of_int tag, fields)
let integer n = U.I (Z.of_int n)
let bytes text = U.B (Bytes.of_string text)
let nothing = constr 1 []

let base_ctx =
  F.to_script_context_data
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

let with_datum datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ])
    ->
      U.Constr
        (context_tag, [
           txinfo; redeemer; U.Constr (info_tag, [ out_ref; constr 0 [ datum ] ]);
         ])
  | _ -> failwith "script context shape"

let with_redeemer redeemer = function
  | U.Constr (context_tag, [ txinfo; _; info ]) ->
      U.Constr (context_tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let with_reference reference = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ _; maybe_datum ]) ])
    ->
      U.Constr
        (context_tag, [
           txinfo; redeemer; U.Constr (info_tag, [ reference; maybe_datum ]);
         ])
  | _ -> failwith "script context shape"

let with_mint mint = function
  | U.Constr (context_tag, [ U.Constr (info_tag, fields); redeemer; info ]) ->
      let fields =
        List.mapi (fun index field -> if index = 4 then mint else field) fields
      in
      U.Constr (context_tag, [ U.Constr (info_tag, fields); redeemer; info ])
  | _ -> failwith "script context shape"

let with_outputs outputs = function
  | U.Constr (context_tag, [ U.Constr (info_tag, fields); redeemer; info ]) ->
      let fields =
        List.mapi (fun index field -> if index = 2 then U.DataList outputs else field) fields
      in
      U.Constr (context_tag, [ U.Constr (info_tag, fields); redeemer; info ])
  | _ -> failwith "script context shape"

let pubkey =
  constr 0 [ constr 0 [ bytes (String.make 28 'A') ]; nothing ]

let ada =
  U.Map [ (bytes "", U.Map [ (bytes "", integer 10) ]) ]

let output datum = constr 0 [ pubkey; ada; constr 2 [ datum ]; nothing ]

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_user_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && contains_sub ~sub:"(con unit ())" output)

let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let assert_fault ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected an evaluator fault, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output)
    && not (contains_sub ~sub:"Encountered error term" output))

let write_file path text =
  let channel = open_out path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel text)

let remove_tree dir =
  Array.iter
    (fun name ->
      try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
    (Sys.readdir dir);
  try Unix.rmdir dir with Unix.Unix_error _ -> ()

let compile ?(level = None) ~label ~schemas source =
  let dir = Filename.temp_file "clog_user_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect ~finally:(fun () -> remove_tree dir) (fun () ->
      List.iter
        (fun (name, text) -> write_file (Filename.concat dir (name ^ ".clog")) text)
        schemas;
      let path = Filename.concat dir "probe.clog" in
      write_file path source;
      match
        Cabol_cardalog.Cardalog_tooling.compile_bounded_auth_with
          ~requested_optimization:level ~input_file:path
      with
      | Ok artifact -> artifact.Cabol_cardalog.Cardalog_tooling.uplc_text
      | Error message -> assert_failure (label ^ ": compile failed: " ^ message))

let header =
  {|:- module(user_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let spend_just body =
  header ^ "go(script_context(_, _, spending_script(_, just(D)))) :- " ^ body
  ^ ".\n"

let just body =
  "go(script_context(_, _, spending_script(_, just(D)))) :- " ^ body ^ ".\n"

let spend body =
  header ^ "go(script_context(_, _, spending_script(_, _))) :- " ^ body ^ ".\n"

let fallback = "go(script_context(_, _, spending_script(_, _))).\n"

let bytes_field = constr 0 [ bytes "ab" ]
let int_field = constr 0 [ integer 7 ]
let int_datum = integer 42
let short = constr 0 []

let test_scalar_fold _ =
  let fallback_count =
    compile ~label:"field count" ~schemas:[]
      (spend_just "count(datum_field_integer(D, 0, 7), N), N >= 1" ^ fallback)
  in
  let zero =
    compile ~label:"field zero" ~schemas:[]
      (spend_just "count(datum_field_integer(D, 0, 7), N), N <= 0")
  in
  let need =
    compile ~label:"field need" ~schemas:[]
      (spend_just "count(datum_field_integer(D, 0, 7), N), N >= 1")
  in
  let sum_zero =
    compile ~label:"field sum" ~schemas:[]
      (spend_just "sum(datum_field_integer(D, 0, V), V, N), N <= 0")
  in
  let neg =
    compile ~label:"bytes negation" ~schemas:[]
      (spend_just "not(datum_field_bytes(D, 0, \"ab\"))")
  in
  let neg_hit =
    compile ~label:"integer negation" ~schemas:[]
      (spend_just "not(datum_field_integer(D, 0, 7))")
  in
  assert_accept ~label:"count fallback" fallback_count (with_datum bytes_field base_ctx);
  assert_accept ~label:"count zero" zero (with_datum bytes_field base_ctx);
  assert_check ~label:"count miss" need (with_datum bytes_field base_ctx);
  assert_accept ~label:"count hit" need (with_datum int_field base_ctx);
  assert_accept ~label:"sum zero" sum_zero (with_datum bytes_field base_ctx);
  assert_accept ~label:"negation of a bytes miss" neg (with_datum int_field base_ctx);
  assert_check ~label:"negation of a hit" neg_hit (with_datum int_field base_ctx)

(* 28 bytes of 0x41, the same payment key as [pubkey]. *)
let party = String.concat "" (List.init 28 (fun _ -> "41"))

let test_output_datum _ =
  let count_src =
    spend
      ("count(tx_output_datum_integer(pkh('" ^ party ^ "'), 0, 0, V), N), N >= 1")
  in
  let fallback_program = compile ~label:"output count" ~schemas:[] (count_src ^ fallback) in
  let zero =
    compile ~label:"output zero" ~schemas:[]
      (spend
         ("count(tx_output_datum_integer(pkh('" ^ party
        ^ "'), 0, 0, V), N), N <= 0"))
  in
  let neg =
    compile ~label:"output negation" ~schemas:[]
      (spend ("not(tx_output_datum_integer(pkh('" ^ party ^ "'), 0, 0, 7))"))
  in
  let bad = with_outputs [ output bytes_field ] base_ctx in
  let good = with_outputs [ output int_field ] base_ctx in
  assert_accept ~label:"output count fallback" fallback_program bad;
  assert_accept ~label:"output count zero" zero bad;
  assert_accept ~label:"output negation" neg bad;
  assert_accept ~label:"output count hit" (compile ~label:"output hit" ~schemas:[] count_src)
    good

let map_schema =
  {|:- constructor(datum, 0, payload_map(map(currency_symbol, map(token_name, integer)))).
|}

let list_schema = {|:- constructor(datum, 0, payload_list(list(tx_out))).
|}

let parcel_schema = {|:- constructor(datum, 0, parcel(integer)).
|}

let map_reader =
  {|:- use_module(user_map_schema).
:- predicate(read_payload/2).
:- argument(read_payload/2, 1, datum, in).
:- argument(read_payload/2, 2, integer, out).
:- determinism(read_payload/2, nondet).
read_payload(payload_map(Coll), Q) :- currency_entry(Coll, Cs, Inner), token_entry(Inner, Tn, Q).
|}

let list_reader =
  {|:- use_module(user_list_schema).
:- predicate(read_payload/2).
:- argument(read_payload/2, 1, datum, in).
:- argument(read_payload/2, 2, tx_out, out).
:- determinism(read_payload/2, nondet).
read_payload(payload_list(Coll), Out) :- outputs_member(Coll, Out).
|}

let parcel_reader =
  {|:- use_module(parcel_schema).
:- predicate(read_parcel/2).
:- argument(read_parcel/2, 1, datum, in).
:- argument(read_parcel/2, 2, integer, out).
:- determinism(read_parcel/2, semidet).
read_parcel(parcel(V), V).
|}

let test_user_map _ =
  let schemas = [ ("user_map_schema", map_schema) ] in
  let body = "count(read_payload(D, Q), N), N >= 1" in
  let fallback_program =
    compile ~label:"map count" ~schemas (header ^ map_reader ^ just body ^ fallback)
  in
  let zero =
    compile ~label:"map zero" ~schemas
      (header ^ map_reader ^ just "count(read_payload(D, Q), N), N <= 0")
  in
  let bool_program =
    compile ~label:"map bool" ~schemas
      (header ^ map_reader ^ just "read_payload(D, Q)" ^ fallback)
  in
  let sum_program =
    compile ~label:"map sum" ~schemas
      (header ^ map_reader ^ just "sum(read_payload(D, Q), Q, N), N >= 7" ^ fallback)
  in
  let bad = with_datum (constr 0 [ integer 42 ]) base_ctx in
  let good_map =
    U.Map
      [
        ( bytes (String.make 28 'p'),
          U.Map [ (bytes "asset", integer 7) ] );
      ]
  in
  assert_accept ~label:"map count fallback" fallback_program bad;
  assert_accept ~label:"map count zero" zero bad;
  assert_accept ~label:"map bool fallback" bool_program bad;
  assert_accept ~label:"map sum fallback" sum_program bad;
  assert_accept ~label:"map count hit"
    (compile ~label:"map hit" ~schemas (header ^ map_reader ^ just body))
    (with_datum (constr 0 [ good_map ]) base_ctx)

let test_user_list _ =
  let schemas = [ ("user_list_schema", list_schema) ] in
  let body = "count(read_payload(D, Out), N), N >= 1" in
  let fallback_program =
    compile ~label:"list count" ~schemas (header ^ list_reader ^ just body ^ fallback)
  in
  let zero =
    compile ~label:"list zero" ~schemas
      (header ^ list_reader ^ just "count(read_payload(D, Out), N), N <= 0")
  in
  let bad = with_datum (constr 0 [ integer 42 ]) base_ctx in
  assert_accept ~label:"list count fallback" fallback_program bad;
  assert_accept ~label:"list count zero" zero bad;
  assert_check ~label:"list count miss"
    (compile ~label:"list miss" ~schemas (header ^ list_reader ^ just body))
    bad

let test_record _ =
  let schemas = [ ("parcel_schema", parcel_schema) ] in
  let body = "count(read_parcel(D, V), N), N >= 1" in
  let fallback_program =
    compile ~label:"record count" ~schemas
      (header ^ parcel_reader ^ just body ^ fallback)
  in
  let zero =
    compile ~label:"record zero" ~schemas
      (header ^ parcel_reader ^ just "count(read_parcel(D, V), N), N <= 0")
  in
  let need =
    compile ~label:"record need" ~schemas (header ^ parcel_reader ^ just body)
  in
  assert_accept ~label:"record integer fallback" fallback_program (with_datum int_datum base_ctx);
  assert_accept ~label:"record short fallback" fallback_program (with_datum short base_ctx);
  assert_accept ~label:"record zero" zero (with_datum int_datum base_ctx);
  assert_check ~label:"record short miss" need (with_datum short base_ctx);
  assert_accept ~label:"record hit" need (with_datum int_field base_ctx)

let test_ledger _ =
  let program =
    compile ~label:"ledger" ~schemas:[] (spend "tx_redeemer_constr(0)")
  in
  (* D2 (user decision 2026-11-05) drops the reference kind probe at the
     default O3 level: a non-Constr reference faults in the unwrapping
     builtin instead of reaching the script error term. The O1 program
     keeps the named check, so the malformed-record contract is pinned at
     O1 while the default-level D2 drop is pinned as a fault. *)
  let program_o1 =
    compile ~level:(Some Cabol_common.Optimization_level.O1) ~label:"ledger-o1"
      ~schemas:[] (spend "tx_redeemer_constr(0)")
  in
  let mint_only =
    compile ~label:"mint only" ~schemas:[] (spend "count(tx_mint(Cs, Tn, Q), N), N >= 1")
  in
  let mint_fallback =
    compile ~label:"mint fallback" ~schemas:[]
      (spend "count(tx_mint(Cs, Tn, Q), N), N >= 1" ^ fallback)
  in
  let good = with_redeemer (constr 0 []) base_ctx in
  let legal_mint =
    U.Map
      [ (bytes (String.make 28 'p'), U.Map [ (bytes "asset", integer 7) ]) ]
  in
  assert_accept ~label:"well formed redeemer" program good;
  assert_check ~label:"integer reference O1" program_o1
    (with_reference (integer 42) good);
  assert_fault ~label:"integer reference default (D2)" program
    (with_reference (integer 42) good);
  (* N9 (lane 91 r7): D2 drops the reference unwrap probe at the
     default level, so a non-Constr reference (integer) or a field-less
     one (short) faults in the unwrapping builtin there. A Constr with
     fields still unwraps: the tag probe (wrong tag) and the field-kind
     probe (wrong field) survive at default and fire the script error
     term, as at O1. *)
  assert_fault ~label:"short reference default (D2)" program
    (with_reference short good);
  assert_check ~label:"wrong reference tag default (tag probe survives D2)" program
    (with_reference (constr 1 [ bytes "tx"; integer 0 ]) good);
  assert_check ~label:"wrong reference field default (field probe survives D2)" program
    (with_reference (constr 0 [ integer 42; integer 0 ]) good);
  assert_check ~label:"short reference O1" program_o1 (with_reference short good);
  assert_check ~label:"wrong reference tag O1" program_o1
    (with_reference (constr 1 [ bytes "tx"; integer 0 ]) good);
  assert_check ~label:"wrong reference field O1" program_o1
    (with_reference (constr 0 [ integer 42; integer 0 ]) good);
  assert_accept ~label:"legal mint" mint_only (with_mint legal_mint good);
  assert_check ~label:"empty mint" mint_only (with_mint (U.Map []) good);
  assert_fault ~label:"integer mint" mint_fallback (with_mint (integer 42) good)

(* M2: reviewer parcel probes (count, sum, ground negation), byte for byte. *)

let src_parcel_count =
  ":- module(user_probe, [go/1]).
"
  ^ ":- use_module(cardano_plutus_v3).
"
  ^ ":- plutus(v3).
"
  ^ ":- export_validator(go/1).
"
  ^ ":- use_module(parcel_schema).
"
  ^ ":- predicate(read_parcel/2).
"
  ^ ":- argument(read_parcel/2, 1, datum, in).
"
  ^ ":- argument(read_parcel/2, 2, integer, out).
"
  ^ ":- determinism(read_parcel/2, semidet).
"
  ^ "read_parcel(parcel(V), V).
"
  ^ "go(script_context(_, _, spending_script(_, just(D)))) :- count(read_parcel(D, V), N), N <= 0.
"

let src_parcel_sum =
  ":- module(user_probe, [go/1]).
"
  ^ ":- use_module(cardano_plutus_v3).
"
  ^ ":- plutus(v3).
"
  ^ ":- export_validator(go/1).
"
  ^ ":- use_module(parcel_schema).
"
  ^ ":- predicate(read_parcel/2).
"
  ^ ":- argument(read_parcel/2, 1, datum, in).
"
  ^ ":- argument(read_parcel/2, 2, integer, out).
"
  ^ ":- determinism(read_parcel/2, semidet).
"
  ^ "read_parcel(parcel(V), V).
"
  ^ "go(script_context(_, _, spending_script(_, just(D)))) :- sum(read_parcel(D, V), V, N), N <= 0.
"

let src_parcel_not =
  ":- module(user_probe, [go/1]).
"
  ^ ":- use_module(cardano_plutus_v3).
"
  ^ ":- plutus(v3).
"
  ^ ":- export_validator(go/1).
"
  ^ ":- use_module(parcel_schema).
"
  ^ ":- predicate(read_parcel/2).
"
  ^ ":- argument(read_parcel/2, 1, datum, in).
"
  ^ ":- argument(read_parcel/2, 2, integer, out).
"
  ^ ":- determinism(read_parcel/2, semidet).
"
  ^ "read_parcel(parcel(V), V).
"
  ^ "go(script_context(_, _, spending_script(_, just(D)))) :- not(read_parcel(D, 7)).
"

let parcel_schema_text =
  ":- constructor(datum, 0, parcel(integer)).
"

(* M2: reviewer fold-mode contexts, shared by all three modes. *)

let arg_fold_integer_record =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [I 42]]]))"

let arg_fold_bytes_record =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [B #6162]]]))"

let arg_fold_short_record =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 []]]]))"

let arg_fold_wrong_scalar =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [B #6162]]]]))"

let arg_fold_valid =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [Constr 0 [I 7]]]]))"

module CP = Cabol_common.Check_policy
module Lower = Cabol_cardalog.Locked_lower
module OL = Cabol_common.Optimization_level

let read_bin path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr_m2 fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc_m2 uplc_path arg =
  assert_bool "pluc is required for parcel fold regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "clog-m2-pluc" ".stdout" in
  let err_path = Filename.temp_file "clog-m2-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr_m2 out_fd;
      close_noerr_m2 err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr_m2 out_fd;
      close_noerr_m2 err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_bin out_path, read_bin err_path))

type verdict_m2 = Accept | Reject of string

let contains_m2 hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let classify_m2 label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains_m2 stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains_m2 blob "Encountered error term" then Reject "check"
  else if contains_m2 blob "Type mismatch:" || contains_m2 blob "Evaluation error:"
  then Reject "evaluator"
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let policy_off_m2 name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let policy_all_m2 =
  let add cli name =
    match CP.add_unchecked cli name with
    | Error msg -> assert_failure msg
    | Ok cli -> cli
  in
  CP.merge
    ~cli:(List.fold_left add CP.empty_cli [ "ledger-context"; "fault-guards"; "purpose" ])
    ~source:[]

let compile_policy_uplc ~label source policy level =
  let dir = Filename.temp_file "clog_m2_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect ~finally:(fun () -> remove_tree dir) (fun () ->
      write_file (Filename.concat dir "parcel_schema.clog") parcel_schema_text;
      let path = Filename.concat dir "probe.clog" in
      write_file path source;
      let compiled =
        Lower.with_policy policy (fun () ->
            Lower.compile_with ~requested_optimization:level ~filename:path source)
      in
      match compiled with
      | Error error ->
          assert_failure (label ^ ": compile: " ^ error.code ^ ": " ^ error.message)
      | Ok compiled -> (
          match compiled.outcome.Cabol_backend.Compile.artifacts with
          | None -> assert_failure (label ^ ": no artifacts")
          | Some _
            when Cabol_backend.Diagnostic.has_error
                   compiled.outcome.Cabol_backend.Compile.diagnostics ->
              assert_failure (label ^ ": backend errors")
          | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text))

(* M2: the safe user-data Fold/Count constructor path keeps the mode's
   ordinary miss under every class. Wrong-kind and short records count
   and sum to zero and negate to success; a valid parcel counts and
   sums to one and grounds the negation, so the single entry rejects
   with the script error. Every verdict is pluc on compiled UPLC bytes,
   at -O 0 to -O 3, with each check class off alone and all three off. *)
let test_parcel_modes _ =
  let modes =
    [ ("count", src_parcel_count); ("sum", src_parcel_sum);
      ("negation", src_parcel_not) ]
  in
  let levels = [ ("O0", OL.O0); ("O1", OL.O1); ("O2", OL.O2); ("O3", OL.O3) ] in
  let policies =
    [ ("checked", CP.all_on);
      ("ledger", policy_off_m2 "ledger-context");
      ("fault", policy_off_m2 "fault-guards");
      ("purpose", policy_off_m2 "purpose"); ("all", policy_all_m2) ]
  in
  let miss_contexts =
    [ ("integer-record", arg_fold_integer_record);
      ("bytes-record", arg_fold_bytes_record);
      ("short-record", arg_fold_short_record);
      ("wrong-scalar", arg_fold_wrong_scalar) ]
  in
  List.iter
    (fun (mode_name, src) ->
      List.iter
        (fun (level_name, level) ->
          List.iter
            (fun (profile, policy) ->
              let label =
                "m2-parcel-" ^ mode_name ^ "/" ^ level_name ^ "/" ^ profile
              in
              let uplc = compile_policy_uplc ~label src policy level in
              let uplc_path = Filename.temp_file "clog-m2-uplc" ".uplc" in
              write_file uplc_path uplc;
              Fun.protect
                ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
                (fun () ->
                  List.iter
                    (fun (name, arg) ->
                      match classify_m2 (label ^ "/" ^ name) (run_pluc_m2 uplc_path arg) with
                      | Accept -> ()
                      | Reject kind ->
                          assert_failure
                            (label ^ "/" ^ name ^ ": reject/" ^ kind ^ ", expected accept"))
                    miss_contexts;
                  (match classify_m2 (label ^ "/valid") (run_pluc_m2 uplc_path arg_fold_valid) with
                  | Accept ->
                      assert_failure (label ^ "/valid: accepted, expected reject/check")
                  | Reject "check" -> ()
                  | Reject kind ->
                      assert_failure
                        (label ^ "/valid: reject/" ^ kind ^ ", expected reject/check"))))
            policies)
        levels)
    modes

(** R31 (review r30 B4): `datum_as_bytes/2` unwraps a raw-bytes
    datum with unBData, mirroring `redeemer_as_bytes/2` (G1). A Constr
    or integer datum faults (no script error term), the same failure a
    typed validator framework raises decoding a non-bytes datum. *)
let test_datum_as_bytes _ =
  let src = spend_just "datum_as_bytes(D, \"ab\")" in
  let program = compile ~label:"datum as bytes" ~schemas:[] src in
  let program_o1 =
    compile ~label:"datum as bytes o1" ~schemas:[]
      ~level:(Some Cabol_common.Optimization_level.O1)
      src
  in
  assert_accept ~label:"bytes datum" program (with_datum (bytes "ab") base_ctx);
  assert_accept ~label:"bytes datum o1" program_o1 (with_datum (bytes "ab") base_ctx);
  assert_fault ~label:"constr datum" program (with_datum bytes_field base_ctx);
  assert_fault ~label:"int datum" program (with_datum int_datum base_ctx)

let suite =
  "user data"
  >::: [
         "scalar fold" >:: test_scalar_fold;
         "output datum" >:: test_output_datum;
         "user map" >:: test_user_map;
         "user list" >:: test_user_list;
         "record" >:: test_record;
         "ledger" >:: test_ledger;
         "parcel modes" >:: test_parcel_modes;
         "datum as bytes" >:: test_datum_as_bytes;
       ]

let () = run_test_tt_main suite
