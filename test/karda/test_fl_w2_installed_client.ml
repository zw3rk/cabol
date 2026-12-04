(* Compiles the FL-W2 install client against installed cabol.karda only.
   Option A: installed .ml is not an API boundary. Gates: no public helper
   CMI, dune-package visibility private, META clean, import failure, public
   API delta, Narrowing/Script_argument legacy behavior. Compile wholly in a
   fresh temp directory so test/karda/clients stays free of .cmi/.cmx/.o. *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let install_karda_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/karda"

let install_root = Filename.concat project_root "_build/install/default/lib"

let install_meta = Filename.concat install_root "cabol/META"

let install_dune_package =
  Filename.concat install_root "cabol/dune-package"

let client_source =
  Filename.concat project_root
    "test/karda/clients/ox_fl_w2_compile_located_client.ml"

let api_compat_source =
  Filename.concat project_root
    "test/karda/clients/ox_fl_w2_api_compat_client.ml"

let clients_dir = Filename.concat project_root "test/karda/clients"

let run_capture cmd =
  let stdout_path = Filename.temp_file "fl_w2_inst_out_" ".txt" in
  let stderr_path = Filename.temp_file "fl_w2_inst_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (Filename.quote stdout_path)
             (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let data = really_input_string ic (in_channel_length ic) in
        close_in ic;
        data
      in
      (status, read stdout_path, read stderr_path))

let findlib_path () =
  let ic = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in ic);
  String.concat ":" lines

let install_ready () =
  Sys.file_exists (Filename.concat install_karda_lib "cabol_karda.cmi")

let list_dir path =
  try Array.to_list (Sys.readdir path) with Sys_error _ -> []

let rec walk_files root =
  let entries = list_dir root in
  List.concat_map
    (fun name ->
      let path = Filename.concat root name in
      if name = "." || name = ".." then []
      else if (try Sys.is_directory path with Sys_error _ -> false) then
        walk_files path
      else [ path ])
    entries

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let includes text part =
  let n = String.length part in
  let rec loop index =
    index + n <= String.length text
    && (String.sub text index n = part || loop (index + 1))
  in
  n = 0 || loop 0

let basename_has needle path =
  let base = Filename.basename path in
  let n = String.length needle in
  let len = String.length base in
  let rec loop i =
    i + n <= len && (String.sub base i n = needle || loop (i + 1))
  in
  loop 0

let ends_with suffix path =
  let n = String.length suffix in
  let len = String.length path in
  len >= n && String.sub path (len - n) n = suffix

let is_under_private path =
  let rec loop p =
    let base = Filename.basename p in
    if base = ".private" then true
    else
      let parent = Filename.dirname p in
      if parent = p then false else loop parent
  in
  loop (Filename.dirname path)

(** No public helper .cmi/.cmti. .private/ and .cmx match Typed_schema shape. *)
let test_no_public_helper_cmi _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let files = walk_files install_karda_lib in
  let bad =
    List.filter
      (fun path ->
        (basename_has "Structured_refuse" path
        || basename_has "structured_refuse" path
        || basename_has "Narrowing_impl" path
        || basename_has "narrowing_impl" path
        || basename_has "Script_argument_impl" path
        || basename_has "script_argument_impl" path
        || basename_has "Family_policy_impl" path
        || basename_has "family_policy_impl" path
        || basename_has "Array_live_impl" path
        || basename_has "array_live_impl" path
        || basename_has "Constr_case_impl" path
        || basename_has "constr_case_impl" path
        || basename_has "Constr_dispatch_impl" path
        || basename_has "constr_dispatch_impl" path
        || basename_has "Typed_schema" path)
        && (ends_with ".cmi" path || ends_with ".cmti" path)
        && not (is_under_private path))
      files
  in
  assert_equal ~msg:"public helper/typed_schema CMI"
    ~printer:(fun xs -> String.concat ", " xs)
    [] bad

let test_no_cps_spans_install_unit _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let files = walk_files install_karda_lib in
  let bad =
    List.filter
      (fun path ->
        basename_has "Cps_spans" path || basename_has "cps_spans" path)
      files
  in
  assert_equal ~msg:"OX-B05 must install no Cps_spans source or unit"
    ~printer:(fun xs -> String.concat ", " xs)
    [] bad;
  let package = read_file install_dune_package in
  assert_bool "dune-package must not contain a Cps_spans object"
    (not (includes package "cabol_karda__Cps_spans"))

let assert_dune_package_private obj_name =
  let ic = open_in_bin install_dune_package in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let needle = "(obj_name " ^ obj_name ^ ")" in
  let n = String.length needle in
  let rec find i =
    if i + n > String.length data then None
    else if String.sub data i n = needle then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> assert_failure (obj_name ^ " missing from dune-package")
  | Some i ->
      let window =
        let stop = min (String.length data) (i + 200) in
        String.sub data i (stop - i)
      in
      assert_bool
        (Printf.sprintf "%s must be visibility private:\n%s" obj_name window)
        (let sub = "(visibility private)" in
         let sn = String.length sub in
         let rec loop j =
           j + sn <= String.length window
           && (String.sub window j sn = sub || loop (j + 1))
         in
         loop 0)

let test_dune_package_helpers_private _ =
  skip_if
    (not (Sys.file_exists install_dune_package))
    "dune-package missing";
  List.iter assert_dune_package_private
    [
      "cabol_karda__Typed_schema";
      "cabol_karda__Narrowing_impl";
      "cabol_karda__Script_argument_impl";
      "cabol_karda__Family_policy_impl";
      "cabol_karda__Array_live_impl";
      "cabol_karda__Constr_case_impl";
    ]
    (* FAM-1 RETIREMENT (ADDENDUM 12, lane 90 r26): Constr_dispatch_impl is
       deleted with the constr-case route, so it is gone from dune-package. *)

let test_meta_no_helper_package _ =
  skip_if (not (Sys.file_exists install_meta)) "META missing";
  let ic = open_in_bin install_meta in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  List.iter
    (fun bad ->
      let n = String.length bad in
      let rec loop i =
        if i + n > String.length data then ()
        else if String.sub data i n = bad then
          assert_failure ("META must not mention " ^ bad)
        else loop (i + 1)
      in
      loop 0)
    [
      "structured_refuse";
      "Structured_refuse";
      "narrowing_impl";
      "script_argument_impl";
      "family_policy_impl";
      "array_live_impl";
      "constr_case_impl";
      "constr_dispatch_impl";
      "karda.private";
      "karda-private";
    ]

let rm_rf path =
  let rec loop p =
    if Sys.file_exists p then
      if Sys.is_directory p then (
        List.iter (fun name -> loop (Filename.concat p name)) (list_dir p);
        try Unix.rmdir p with _ -> ())
      else try Sys.remove p with _ -> ()
  in
  loop path

(** Compile+link a client source inside a fresh temp directory. *)
let compile_and_run_client ?(fatal_warning_8 = false) ~label source_path
    expected_stdout =
  assert_bool (label ^ " source present") (Sys.file_exists source_path);
  let tmp = Filename.temp_file "fl_w2_client_" "" in
  Sys.remove tmp;
  Unix.mkdir tmp 0o700;
  Fun.protect
    ~finally:(fun () -> rm_rf tmp)
    (fun () ->
      List.iter
        (fun name ->
          if
            ends_with ".cmi" name || ends_with ".cmx" name || ends_with ".o" name
            || ends_with ".cmo" name || ends_with ".exe" name
          then
            try Sys.remove (Filename.concat clients_dir name) with _ -> ())
        (list_dir clients_dir);
      let src = Filename.concat tmp (Filename.basename source_path) in
      let exe = Filename.concat tmp (Filename.chop_extension (Filename.basename source_path) ^ ".exe") in
      let ic = open_in_bin source_path in
      let data = really_input_string ic (in_channel_length ic) in
      close_in ic;
      let oc = open_out_bin src in
      output_string oc data;
      close_out oc;
      let warn_flags = if fatal_warning_8 then "-w +8 -warn-error +8 " else "" in
      let cmd =
        Printf.sprintf
          "cd %s && OCAMLPATH=%s:%s ocamlfind ocamlopt %s-package cabol.karda \
           -linkpkg -o %s %s"
          (Filename.quote tmp)
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          warn_flags
          (Filename.quote (Filename.basename exe))
          (Filename.quote (Filename.basename src))
      in
      let status, stdout, stderr = run_capture cmd in
      assert_equal
        ~msg:
          (Printf.sprintf "%s compile\nstdout=%s\nstderr=%s" label stdout stderr)
        0 status;
      let run_status, run_out, run_err = run_capture (Filename.quote exe) in
      assert_equal
        ~msg:
          (Printf.sprintf "%s run\nstdout=%s\nstderr=%s" label run_out run_err)
        0 run_status;
      assert_bool (label ^ " stdout")
        (let n = String.length expected_stdout in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = expected_stdout || loop (i + 1))
         in
         loop 0);
      let junk =
        List.filter
          (fun name ->
            ends_with ".cmi" name || ends_with ".cmx" name
            || ends_with ".o" name || ends_with ".cmo" name
            || ends_with ".exe" name)
          (list_dir clients_dir)
      in
      assert_equal ~msg:"no client build artifacts"
        ~printer:(fun xs -> String.concat ", " xs)
        [] junk)

let test_fl_w2_install_client _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  compile_and_run_client ~label:"install-client" client_source
    "ox_fl_w2_karda install client ok"

let test_fl_w2_api_compat_client _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  compile_and_run_client ~fatal_warning_8:true ~label:"api-compat"
    api_compat_source "ox_fl_w2_karda api compat client ok"

let test_ox_b05_fc05_cps_api_client _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let source =
    Filename.concat project_root
      "test/karda/clients/ox_b05_fc05_cps_api_client.ml"
  in
  compile_and_run_client ~label:"OX-B05 Fc05_cps API" source
    "ox_b05 Fc05_cps API compatible"

let test_private_helper_import_fails _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let probes =
    [
      {|
let (_ : Cabol_karda.Typed_schema.Structured_refuse.t) =
  assert false
|};
      {|
exception E = Cabol_karda.Typed_schema.Structured_refuse.Controlled
|};
      {|
open Cabol_karda.Typed_schema
let _ = Structured_refuse.span_of_line ~line:1 ~text:"x"
|};
      {|
let (_ : Cabol_karda.Narrowing_impl.split) = assert false
|};
      {|
let (_ : Cabol_karda.Script_argument_impl.split) = assert false
|};
      {|
let (_ : Cabol_karda.Family_policy_impl.recognition) = assert false
|};
      {|
let _ = Cabol_karda.Family_policy_impl.recognise_located
|};
      {|
let (_ : Cabol_karda.Array_live_impl.plan) = assert false
|};
      {|
let _ = Cabol_karda.Array_live_impl.lower_source_staged
|};
      {|
let _ = Cabol_karda.Constr_case_impl.compile_for_output
|};
      {|
let _ = Cabol_karda.Constr_dispatch_impl.compile_plan_for_output
|};
      {|
let _ = Cabol_karda.Cps_spans.apply
|};
      (* Wrapped raw unit names (dune private obj_name) — must not resolve. *)
      {|
module M = Cabol_karda__Typed_schema
|};
      {|
module M = Cabol_karda__Narrowing_impl
|};
      {|
module M = Cabol_karda__Script_argument_impl
|};
      {|
module M = Cabol_karda__Family_policy_impl
|};
      {|
module M = Cabol_karda__Array_live_impl
|};
      {|
module M = Cabol_karda__Constr_case_impl
|};
      {|
module M = Cabol_karda__Constr_dispatch_impl
|};
      {|
module M = Cabol_karda__Cps_spans
|};
      {|
module Alias = Cabol_karda
module M = Alias.Array_live_impl
let (_ : M.plan) = assert false
|};
      {|
module Alias = Cabol_karda
module M = Alias.Narrowing_impl
let (_ : M.split) = assert false
|};
      {|
module Alias = Cabol_karda
module M = Alias.Script_argument_impl
let (_ : M.split) = assert false
|};
      {|
module Alias = Cabol_karda
module M = Alias.Family_policy_impl
let _ = M.recognise_located
|};
      {|
module Alias = Cabol_karda
module M = Alias.Constr_case_impl
let _ = M.compile_for_output
|};
      {|
module Alias = Cabol_karda
module M = Alias.Constr_dispatch_impl
let _ = M.compile_plan_for_output
|};
      {|
module Alias = Cabol_karda
module M = Alias.Typed_schema
let _ = M.Structured_refuse.eof_span
|};
    ]
  in
  List.iter
    (fun body ->
      let tmp = Filename.temp_file "fl_w2_priv_" "" in
      Sys.remove tmp;
      Unix.mkdir tmp 0o700;
      Fun.protect
        ~finally:(fun () -> rm_rf tmp)
        (fun () ->
          let bad_src = Filename.concat tmp "probe.ml" in
          let out_exe = Filename.concat tmp "probe.exe" in
          let oc = open_out bad_src in
          output_string oc body;
          close_out oc;
          let cmd =
            Printf.sprintf
              "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.karda \
               -linkpkg -o %s %s"
              (Filename.quote install_root)
              (Filename.quote (findlib_path ()))
              (Filename.quote out_exe) (Filename.quote bad_src)
          in
          let status, _stdout, stderr = run_capture cmd in
          assert_bool
            (Printf.sprintf "private import must fail\nbody=%S\nstderr=%s" body
               stderr)
            (status <> 0)))
    probes

let val_names mli =
  let re = Str.regexp "^val[ \t]+\\([a-zA-Z0-9_']+\\)" in
  let rec loop i acc =
    try
      let i = Str.search_forward re mli i in
      let name = Str.matched_group 1 mli in
      loop (i + 1) (name :: acc)
    with Not_found -> List.rev acc
  in
  loop 0 []

let type_names mli =
  let re = Str.regexp "^type[ \t]+\\([a-zA-Z0-9_']+\\)" in
  let rec loop i acc =
    try
      let i = Str.search_forward re mli i in
      let name = Str.matched_group 1 mli in
      loop (i + 1) (name :: acc)
    with Not_found -> List.rev acc
  in
  loop 0 []

(** Detect API drift against checked-in installed_api_baseline.json.

    No git. Manifest digests are OCaml Digest.to_hex of .mli bytes at baseline
    commit; Surface is compared structurally with only allowed additive vals. *)
let string_list_field obj key =
  match List.assoc key obj with
  | `List items ->
      List.map
        (function
          | `String s -> s
          | _ -> failwith ("expected string in " ^ key))
        items
  | _ -> failwith ("expected list field " ^ key)

let string_assoc_field obj key =
  match List.assoc key obj with
  | `Assoc pairs ->
      List.map
        (function
          | name, `String value -> (name, value)
          | name, _ -> failwith ("expected string digest for " ^ name))
        pairs
  | _ -> failwith ("expected object field " ^ key)

let test_public_api_delta _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let manifest_path =
    Filename.concat project_root "test/karda/installed_api_baseline.json"
  in
  let manifest =
    match Yojson.Safe.from_file manifest_path with
    | `Assoc fields -> fields
    | _ -> failwith "installed_api_baseline.json must be an object"
  in
  let expected_filenames = string_list_field manifest "installed_filenames" in
  let digests = string_assoc_field manifest "digests" in
  let digest_of name =
    match List.assoc_opt name digests with
    | Some d -> d
    | None -> failwith ("missing digest for " ^ name)
  in
  let surface_obj =
    match List.assoc "surface" manifest with
    | `Assoc fields -> fields
    | _ -> failwith "surface must be an object"
  in
  let baseline_vals = string_list_field surface_obj "baseline_vals" in
  let baseline_types = string_list_field surface_obj "baseline_types" in
  let allow_val_extra =
    string_list_field surface_obj "allowed_additive_vals"
  in
  let source_mli_dir = Filename.concat project_root "src/karda" in
  let mli_names dir =
    list_dir dir
    |> List.filter (fun name -> ends_with ".mli" name)
    |> List.sort String.compare
  in
  let source_mlis = mli_names source_mli_dir in
  let installed_mlis = mli_names install_karda_lib in
  assert_equal ~msg:"installed Karda .mli set matches src/karda"
    ~printer:(fun xs -> String.concat ", " xs)
    source_mlis installed_mlis;
  assert_equal ~msg:"src/karda .mli set matches manifest installed_filenames"
    ~printer:(fun xs -> String.concat ", " xs)
    expected_filenames source_mlis;
  assert_equal ~msg:"installed .mli set matches manifest installed_filenames"
    ~printer:(fun xs -> String.concat ", " xs)
    expected_filenames installed_mlis;
  assert_bool "public_compile_publish.mli must not be installed"
    (not (List.mem "public_compile_publish.mli" installed_mlis));
  assert_bool "public_compile_publish.mli must not be in src/karda"
    (not (List.mem "public_compile_publish.mli" source_mlis));
  let compare_surface ~cur =
    let cur_vals = val_names cur in
    let cur_types = type_names cur in
    let added_vals =
      List.filter (fun v -> not (List.mem v baseline_vals)) cur_vals
    in
    let removed_vals =
      List.filter (fun v -> not (List.mem v cur_vals)) baseline_vals
    in
    let added_types =
      List.filter (fun v -> not (List.mem v baseline_types)) cur_types
    in
    let removed_types =
      List.filter (fun v -> not (List.mem v cur_types)) baseline_types
    in
    let unexpected_vals =
      List.filter (fun v -> not (List.mem v allow_val_extra)) added_vals
    in
    assert_equal ~msg:"Surface unexpected added vals"
      ~printer:(fun xs -> String.concat ", " xs)
      [] unexpected_vals;
    assert_equal ~msg:"Surface removed vals"
      ~printer:(fun xs -> String.concat ", " xs)
      [] removed_vals;
    assert_equal ~msg:"Surface added types"
      ~printer:(fun xs -> String.concat ", " xs)
      [] added_types;
    assert_equal ~msg:"Surface removed types"
      ~printer:(fun xs -> String.concat ", " xs)
      [] removed_types
  in
  List.iter
    (fun name ->
      let source_path = Filename.concat source_mli_dir name in
      let installed_path = Filename.concat install_karda_lib name in
      let source_text = read_file source_path in
      let installed_text = read_file installed_path in
      assert_equal ~msg:(name ^ " installed .mli matches source")
        ~printer:(fun s -> s) source_text installed_text;
      if String.equal name "surface.mli" then compare_surface ~cur:source_text
      else (
        let got = Digest.to_hex (Digest.string source_text) in
        assert_equal ~msg:(name ^ " digest matches manifest")
          ~printer:(fun s -> s) (digest_of name) got);
      let vals = val_names source_text in
      assert_bool (name ^ " must not export compile_for_output")
        (not (List.mem "compile_for_output" vals));
      assert_bool (name ^ " must not export compile_plan_for_output")
        (not (List.mem "compile_plan_for_output" vals)))
    source_mlis;
  let surface_vals =
    val_names (read_file (Filename.concat source_mli_dir "surface.mli"))
  in
  assert_bool "compile_located present"
    (List.mem "compile_located" surface_vals);
  assert_bool "compile_located_for_output present"
    (List.mem "compile_located_for_output" surface_vals)

(** Supplemental FL-W2 diag-w2 snapshots beside the R4 JSON authority.

    [installed_api_baseline.json] remains the public API delta source of truth.
    These checked-in 334beefb2 .mli bytes prove clean-archive readable baselines
    for the legacy byte-identical modules without [git show]. *)
let test_fl_w2_diag_baseline_snapshots _ =
  skip_if (not (install_ready ())) "dune build @install missing cabol.karda";
  let baseline_dir =
    Filename.concat project_root "test/karda/fl_w2_api_baseline"
  in
  let baseline name =
    let path = Filename.concat baseline_dir name in
    if not (Sys.file_exists path) then
      failwith
        (Printf.sprintf
           "fl_w2_api_baseline missing %s (no git; diag-w2 snapshot)" name)
    else read_file path
  in
  let current name =
    read_file (Filename.concat project_root (Filename.concat "src/karda" name))
  in
  List.iter
    (fun name ->
      assert_equal
        ~msg:(name ^ " fl_w2_api_baseline byte-identical to src/karda")
        ~printer:(fun s -> s) (baseline name) (current name))
    [
      "narrowing.mli";
      "script_argument.mli";
      "family_policy.mli";
      "array_live.mli";
    ];
  (* Pre-R4 surface snapshot must remain readable; R4 additive vals live only
     in the current/installed surface and the JSON manifest. *)
  let snap = baseline "surface.mli" in
  assert_bool "diag surface snapshot has compile_located"
    (List.mem "compile_located" (val_names snap));
  assert_bool "diag surface snapshot must not require compile_located_for_output"
    (not (List.mem "compile_located_for_output" (val_names snap)))

let suite =
  "fl-w2-installed-client"
  >::: [
         "install client" >:: test_fl_w2_install_client;
         "api compat client" >:: test_fl_w2_api_compat_client;
         "OX-B05 Fc05_cps API client" >:: test_ox_b05_fc05_cps_api_client;
         "no public helper CMI" >:: test_no_public_helper_cmi;
         "no Cps_spans installed unit" >:: test_no_cps_spans_install_unit;
         "dune-package helpers private" >:: test_dune_package_helpers_private;
         "META no helper package" >:: test_meta_no_helper_package;
         "private helper import fails" >:: test_private_helper_import_fails;
         "public API delta" >:: test_public_api_delta;
         "fl_w2 diag baseline snapshots" >:: test_fl_w2_diag_baseline_snapshots;
       ]

let () = run_test_tt_main suite
