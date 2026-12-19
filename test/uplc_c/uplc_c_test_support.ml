(* Test inputs come from comparison/v3-bench/vectors.py at build time.
   Both evaluators receive the same emitted artifact and original Data. *)
open OUnit2
let () = Filename.set_temp_dir_name (Sys.getcwd ()); Unix.putenv "TMPDIR" (Sys.getcwd ())
module C = Cabol_uplc_c.Uplc_c
module B = Cabol_backend
module U = Cabol_uplc.Uplc_ast
module D = B.Diagnostic
module P = B.Pluc_process
module E = B.Eval_reference
module O = Cabol_common.Optimization_level
module CP = Cabol_common.Check_policy

let read path = In_channel.with_open_bin path In_channel.input_all
let diagnostics ds = String.concat "\n" (List.map D.to_string ds)
let contains text part =
  let rec go i =
    i + String.length part <= String.length text &&
    (String.sub text i (String.length part) = part || go (i+1))
  in go 0

let bytes_of_hex s =
  Bytes.init (String.length s / 2) (fun i -> Char.chr (int_of_string ("0x" ^ String.sub s (i*2) 2)))
let rec data_of_json : Yojson.Safe.t -> U.data = function
  | `List [`String "constr"; `String tag; `List fields] -> U.Constr (Z.of_string tag, List.map data_of_json fields)
  | `List [`String "int"; `String n] -> U.I (Z.of_string n)
  | `List [`String "bytes"; `String bytes] -> U.B (bytes_of_hex bytes)
  | `List [`String "list"; `List items] -> U.DataList (List.map data_of_json items)
  | `List [`String "map"; `List entries] -> U.Map (List.map (function
      | `List [k;v] -> data_of_json k, data_of_json v
      | _ -> failwith "malformed vector map entry") entries)
  | _ -> failwith "malformed vector Data"

let vectors () = Yojson.Safe.from_file "shootout_vectors.json"
let purpose_context name =
  Yojson.Safe.Util.(vectors () |> member "purposes" |> member name) |> data_of_json
let with_redeemer (ctx:U.data) (r:U.data) : U.data = match ctx with
  | U.Constr (tag, [tx; _; si]) -> U.Constr (tag, [tx; r; si])
  | _ -> failwith "invalid test context"
let with_datum (ctx:U.data) (d:U.data) : U.data = match ctx with
  | U.Constr (tag, [tx; r; U.Constr (si, [ref_; _])]) when Z.equal si Z.one ->
      U.Constr (tag, [tx; r; U.Constr (si, [ref_; U.Constr (Z.zero, [d])])])
  | _ -> failwith "not spending context"
let unchecked =
  CP.merge ~cli:{ CP.empty_cli with unchecked = CP.all } ~source:[]

let compile ?cabol_checks ?(level=O.O3) ?(filename="test.upc") source =
  let out = C.compile_source_with ~requested_optimization:level ?cabol_checks ~filename source in
  match out.B.Compile.artifacts with
  | Some a -> a
  | None -> assert_failure ("compilation failed:\n" ^ diagnostics out.diagnostics)

let run_pluc ~label arts ctx =
  let result = P.with_temp_files ~prefix:"uplc_c_test_" (fun input _ ->
    match P.try_write_text input arts.B.Backend_artifacts.uplc_text with
    | Error e -> Error e
    | Ok () ->
        let argv = [|"pluc"; "--arg"; P.data_constant ctx; input|] in
        match P.run_contained ~program:"pluc" ~argv
          ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
          ~stdin:P.Dev_null_stdin ~wall_seconds:30.0
          ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
          ~output_bytes:P.max_output_bytes with
        | Error e -> Error (P.contained_failure_message e)
        | Ok r -> Ok r) in
  match result with
  | Error e -> assert_failure (label ^ ": pluc setup failed: " ^ e)
  | Ok r ->
      let output = Bytes.to_string r.P.stdout ^ Bytes.to_string r.P.stderr in
      if r.P.status = P.Exited 0 && contains output "(con unit ())" then true
      else if r.P.status <> P.Exited 0 &&
        (contains output "Encountered error term" || contains output "empty list"
         || contains output "Case out of bounds"
         || (contains output "Type mismatch:" && List.exists (contains output)
             ["unIData("; "unBData("; "unListData("; "unMapData("; "unConstrData("]))
      then false
      else assert_failure (label ^ ": unexpected pluc outcome: " ^ output)

let check_both ~label ~accept arts ctx =
  let reference = E.evaluate_validator_with_data arts ctx in
  let ref_accept = match reference with
    | E.Success (E.VConst U.Unit) -> true
    | E.Failure _ -> false
    | other -> assert_failure (label ^ ": unexpected Eval_reference result " ^ E.string_of_outcome other)
  in
  assert_equal ~msg:(label ^ ": " ^ E.string_of_outcome reference) ~printer:string_of_bool accept ref_accept;
  let pluc_accept = run_pluc ~label arts ctx in
  assert_equal ~msg:(label ^ ": pluc") ~printer:string_of_bool accept pluc_accept;
  assert_equal ~msg:(label ^ ": evaluator parity") ref_accept pluc_accept

let require_error ~code source =
  let out = C.compile_source_with ~filename:"negative.upc" source in
  assert_bool "negative source must produce no artifact" (out.B.Compile.artifacts = None);
  let ds = List.filter (fun d -> d.D.severity = D.Error) out.diagnostics in
  assert_bool ("expected " ^ code ^ ": " ^ diagnostics ds)
    (List.exists (fun d -> d.D.code = code && d.primary <> None) ds)
