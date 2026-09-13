(* Compiles the elements-API client against the *installed* cabol.pascard
   library only ([_build/install/default/lib/cabol/pascard]), not the
   workspace build tree. *)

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

let install_pascard_lib =
  Filename.concat project_root "_build/install/default/lib/cabol/pascard"

let install_root = Filename.concat project_root "_build/install/default/lib"

let client_source =
  Filename.concat project_root "examples/pascard/v2_const_elements_client.ml"

let set_members_client_source =
  Filename.concat project_root "examples/pascard/v2_set_members_client.ml"

let validity_datum_client_source =
  Filename.concat project_root
    "examples/pascard/v2_teaching_validity_datum_client.ml"

let surface_bridge_client_source =
  Filename.concat project_root
    "test/pascard/surface_bridge_public_client.ml"

let run_capture cmd =
  let stdout_path = Filename.temp_file "install_client_out_" ".txt" in
  let stderr_path = Filename.temp_file "install_client_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd
             (Filename.quote stdout_path) (Filename.quote stderr_path))
      in
      let read path =
        let ic = open_in_bin path in
        let len = in_channel_length ic in
        let data = really_input_string ic len in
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

let compile_and_run_install_client ~label ~source ~expect_stdout =
  skip_if
    (not (Sys.file_exists (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  assert_bool (label ^ ": client source present") (Sys.file_exists source);
  (* L30 (2026-09-12 defect campaign): compile a temp-dir COPY of the
     client source. ocamlopt writes .cmi/.cmx/.o next to the compiled file,
     which used to pollute the tracked examples/pascard/ source tree in
     place. *)
  let work_dir = Filename.temp_dir ("install_" ^ label ^ "_") "" in
  let source_copy =
    Filename.concat work_dir (Filename.basename source)
  in
  let ic = open_in_bin source in
  let oc = open_out_bin source_copy in
  (try really_input_string ic (in_channel_length ic) |> output_string oc
   with End_of_file -> ());
  close_in ic;
  close_out oc;
  let out_exe = Filename.temp_file ("install_" ^ label ^ "_") ".exe" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove out_exe with _ -> ());
      if Sys.file_exists work_dir then
        ignore (Sys.command (Printf.sprintf "rm -rf %s" (Filename.quote work_dir))))
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg \
           -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote source_copy)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_equal
        ~msg:
          (Printf.sprintf "%s compile exit\nstdout=%s\nstderr=%s" label stdout
             stderr)
        0 status;
      let run_status, run_out, run_err =
        run_capture (Filename.quote out_exe)
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s run exit\nstdout=%s\nstderr=%s" label run_out
             run_err)
        0 run_status;
      assert_bool (label ^ ": expected stdout")
        (let n = String.length expect_stdout in
         let rec loop i =
           i + n <= String.length run_out
           && (String.sub run_out i n = expect_stdout || loop (i + 1))
         in
         loop 0))

let test_elements_client_links_against_install _ =
  compile_and_run_install_client ~label:"elements" ~source:client_source
    ~expect_stdout:"v2_const_decl.elements ok"

let test_set_members_client_links_against_install _ =
  compile_and_run_install_client ~label:"set_members"
    ~source:set_members_client_source
    ~expect_stdout:"v2_const_init.Set_members ok"

let test_validity_datum_client_links_against_install _ =
  compile_and_run_install_client ~label:"validity_datum"
    ~source:validity_datum_client_source
    ~expect_stdout:"v2_teaching.Validity_datum compile_legs ok"

let test_surface_bridge_public_client_links_against_install _ =
  compile_and_run_install_client ~label:"surface_bridge_public"
    ~source:surface_bridge_client_source
    ~expect_stdout:"surface_bridge public of_v2_string ok"

(** Case-insensitive, symlink-following scan of the install tree and
    [_build/default/cabol.install] for sealed/non-public units that must not
    ship with [cabol.pascard]. *)
let path_contains_ci hay needle =
  let hay_l = String.lowercase_ascii hay in
  let needle_l = String.lowercase_ascii needle in
  let n = String.length needle_l in
  let len = String.length hay_l in
  let rec loop i =
    if i + n > len then false
    else if String.sub hay_l i n = needle_l then true
    else loop (i + 1)
  in
  loop 0

let forbidden_install_needles =
  [
    "datum_bound_core";
    "v2_teaching_core";
    "cli_atomic_publish";
    "pascard_cli_support";
    "cabol_pascard__parse.";
    "cabol_pascard__parse_rd.";
    "cabol_pascard__parse_rd_core.";
    "cabol_pascard__parse_rd_diag.";
    "cabol_pascard__residual_sc_surface.";
    "cabol_pascard__smoke.";
    "cabol_pascard__vesting_portfolio.";
    "pascard/parse.";
    "pascard/parse_rd.";
    "pascard/parse_rd_core.";
    "pascard/parse_rd_diag.";
    "pascard/residual_sc_surface.";
    "pascard/smoke.";
    "pascard/vesting_portfolio.";
  ]

let collect_install_paths root =
  let acc = ref [] in
  let rec walk path =
    let real =
      try Unix.realpath path with _ -> path
    in
    acc := real :: !acc;
    match Unix.stat real with
    | { st_kind = S_DIR; _ } -> (
        try
          let entries = Sys.readdir real in
          Array.iter
            (fun name ->
              if name <> "." && name <> ".." then
                walk (Filename.concat real name))
            entries
        with _ -> ())
    | _ -> ()
  in
  if Sys.file_exists root then walk root;
  !acc

let find_install_cmi ~suffix_ci =
  let entries =
    try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []
  in
  List.find_opt
    (fun name ->
      String.lowercase_ascii name = String.lowercase_ascii suffix_ci)
    entries
  |> Option.map (Filename.concat install_pascard_lib)

(** Retired residual/v1 units must not appear as installed compilation units. *)
let test_residual_sc_surface_cmi_matches_base _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  assert_bool "Residual_sc_surface.cmi is not a public install unit"
    (Option.is_none
       (find_install_cmi ~suffix_ci:"cabol_pascard__Residual_sc_surface.cmi"));
  assert_bool "Parse_rd.cmi is not a public install unit"
    (Option.is_none
       (find_install_cmi ~suffix_ci:"cabol_pascard__Parse_rd.cmi"));
  assert_bool "Smoke.cmi is not a public install unit"
    (Option.is_none (find_install_cmi ~suffix_ci:"cabol_pascard__Smoke.cmi"))

let test_private_cores_absent_from_install _ =
  skip_if
    (not (Sys.file_exists (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let install_default =
    Filename.concat project_root "_build/install/default"
  in
  let manifest = Filename.concat project_root "_build/default/cabol.install" in
  assert_bool "cabol.install present after @install" (Sys.file_exists manifest);
  let paths = collect_install_paths install_default in
  let manifest_text =
    let ic = open_in_bin manifest in
    let len = in_channel_length ic in
    let data = really_input_string ic len in
    close_in ic;
    data
  in
  List.iter
    (fun needle ->
      let path_hits =
        List.filter (fun p -> path_contains_ci p needle) paths
      in
      assert_equal
        ~msg:
          (Printf.sprintf
             "install tree must not contain %S; hits=%s" needle
             (String.concat "; " path_hits))
        [] path_hits;
      assert_bool
        (Printf.sprintf "cabol.install must not mention %S" needle)
        (not (path_contains_ci manifest_text needle)))
    forbidden_install_needles

(* L30 regression: compiling the tracked example clients must leave no
   build artifacts in the tracked examples/pascard/ source tree. *)
let test_reg_L30_examples_tree_stays_clean_after_build _ =
  let examples_dir = Filename.concat project_root "examples/pascard" in
  let suffix s =
    let n = String.length s in
    fun f ->
      String.length f >= n
      && String.sub f (String.length f - n) n = s
  in
  let artifacts =
    if Sys.file_exists examples_dir then
      Array.fold_left
        (fun acc f ->
          if suffix ".cmi" f || suffix ".cmx" f || suffix ".o" f then f :: acc
          else acc)
        [] (Sys.readdir examples_dir)
    else []
  in
  assert_equal ~msg:"examples/pascard stays clean of ocamlopt artifacts"
    ~printer:(String.concat "\n") [] (List.sort compare artifacts)

let suite =
  "pascard-installed-elements-client"
  >::: [
         "compile/link elements against _build/install/.../pascard"
         >:: test_elements_client_links_against_install;
         "compile/link Set_members against _build/install/.../pascard"
         >:: test_set_members_client_links_against_install;
         "compile/link Validity_datum compile_legs against install"
         >:: test_validity_datum_client_links_against_install;
         "compile/link public Surface_bridge of_v2_string against install"
         >:: test_surface_bridge_public_client_links_against_install;
         "private cores absent from install tree and cabol.install"
         >:: test_private_cores_absent_from_install;
         "reg_L30_examples_tree_stays_clean_after_build"
         >:: test_reg_L30_examples_tree_stays_clean_after_build;
         "retired residual/Parse_rd/Smoke units are not public"
         >:: test_residual_sc_surface_cmi_matches_base;
       ]

let () = run_test_tt_main suite
