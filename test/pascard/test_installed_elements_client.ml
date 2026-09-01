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
  let out_exe = Filename.temp_file ("install_" ^ label ^ "_") ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_exe with _ -> ())
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlopt -package cabol.pascard -linkpkg \
           -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote out_exe) (Filename.quote source)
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

let string_contains hay ident =
  let n = String.length ident in
  let len = String.length hay in
  let rec loop i =
    i + n <= len && (String.sub hay i n = ident || loop (i + 1))
  in
  loop 0

let cmi_contains_ident cmi ident =
  let ic = open_in_bin cmi in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  string_contains data ident

let find_install_cmi ~suffix_ci =
  let entries =
    try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []
  in
  List.find_opt
    (fun name ->
      String.lowercase_ascii name = String.lowercase_ascii suffix_ci)
    entries
  |> Option.map (Filename.concat install_pascard_lib)

(* Installed Residual_sc_surface CMI CRC at controller base e86d609fb.
   A client compiled against that CMI refuses to link if this digest moves. *)
let residual_sc_surface_base_crc = "688e4fe47f50f1fe5bea5683e63eaeb4"

let residual_sc_surface_unit = "Cabol_pascard__Residual_sc_surface"

let forbidden_cmi_imports =
  [
    "Cabol_backend__Residual_sc_fragment";
    "Cabol_backend__Cps_builder";
    "Stdlib__Result";
  ]

let ocamlobjinfo_bin () =
  match Sys.getenv_opt "OCAMLOBJINFO" with
  | Some path -> path
  | None -> "ocamlobjinfo"

let ocamlobjinfo_text path =
  let cmd =
    Printf.sprintf "%s %s" (Filename.quote (ocamlobjinfo_bin ()))
      (Filename.quote path)
  in
  let status, stdout, stderr = run_capture cmd in
  if status <> 0 then
    assert_failure
      (Printf.sprintf "ocamlobjinfo %s failed (%d)\nstdout=%s\nstderr=%s" path
         status stdout stderr);
  stdout

let is_hex32 s =
  String.length s = 32
  && String.for_all
       (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false)
       s

let parse_import_line line =
  let tokens =
    line |> String.trim |> String.split_on_char '\t'
    |> List.concat_map (String.split_on_char ' ')
    |> List.filter (fun tok -> tok <> "")
  in
  match tokens with
  | crc :: name :: _ when is_hex32 crc -> Some (crc, name)
  | _ -> None

let imported_interfaces text =
  let lines = String.split_on_char '\n' text in
  let rec drop_until = function
    | [] -> []
    | line :: rest ->
        if String.trim line = "Interfaces imported:" then rest
        else drop_until rest
  in
  let rec take acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        match parse_import_line line with
        | Some row -> take (row :: acc) rest
        | None ->
            if String.trim line = "" then take acc rest else List.rev acc)
  in
  take [] (drop_until lines)

let unit_crc ~unit_name interfaces =
  match List.find_opt (fun (_, name) -> String.equal name unit_name) interfaces
  with
  | Some (crc, _) -> crc
  | None ->
      assert_failure
        (Printf.sprintf "ocamlobjinfo has no Interfaces imported row for %s"
           unit_name)

(** Installed Residual_sc_surface must keep the base inferred CMI identity
    (CRC + imports). A symbol-only check is not enough: extra Result /
    Residual_sc_fragment / Cps_builder imports still break a base-compiled
    client. Shape fail-closed belongs in Residual_sc_pred.compile_accept_all. *)
let test_residual_sc_surface_cmi_matches_base _ =
  skip_if
    (not
       (Sys.file_exists
          (Filename.concat install_pascard_lib "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let cmi =
    match
      find_install_cmi ~suffix_ci:"cabol_pascard__Residual_sc_surface.cmi"
    with
    | Some path -> path
    | None ->
        assert_failure
          "installed Residual_sc_surface.cmi is absent from lib/cabol/pascard"
  in
  assert_bool
    "installed Residual_sc_surface.cmi must not export compile_always_accept"
    (not (cmi_contains_ident cmi "compile_always_accept"));
  let info = ocamlobjinfo_text cmi in
  let interfaces = imported_interfaces info in
  let crc = unit_crc ~unit_name:residual_sc_surface_unit interfaces in
  assert_equal
    ~msg:
      (Printf.sprintf
         "Residual_sc_surface CMI CRC must match base e86d609fb\n%s" info)
    residual_sc_surface_base_crc crc;
  List.iter
    (fun forbidden ->
      let hits =
        List.filter (fun (_, name) -> String.equal name forbidden) interfaces
      in
      assert_equal
        ~msg:
          (Printf.sprintf
             "Residual_sc_surface CMI must not import %s (base-client link)\nhits=%s\n%s"
             forbidden
             (String.concat "; "
                (List.map (fun (c, n) -> c ^ " " ^ n) hits))
             info)
        [] hits)
    forbidden_cmi_imports;
  let src = Filename.temp_file "rss_cmi_" ".ml" in
  let dir = Filename.dirname src in
  let base = Filename.chop_extension (Filename.basename src) in
  let cmo = Filename.concat dir (base ^ ".cmo") in
  let cmi_client = Filename.concat dir (base ^ ".cmi") in
  let exe = Filename.concat dir (base ^ ".exe") in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ src; cmo; cmi_client; exe ])
    (fun () ->
      let oc = open_out_bin src in
      output_string oc
        "let () =\n\
        \  let _ =\n\
        \    Cabol_pascard.Residual_sc_surface.compile_legs\n\
        \      [ Cabol_pascard.Residual_sc_surface.Always_accept ]\n\
        \  in\n\
        \  print_endline \"residual_sc_surface.compile_legs client ok\"\n";
      close_out oc;
      let compile_cmo =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.pascard -c -o %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote cmo) (Filename.quote src)
      in
      let status, stdout, stderr = run_capture compile_cmo in
      assert_equal
        ~msg:
          (Printf.sprintf
             "base-CRC compile_legs client must compile against install\nstdout=%s\nstderr=%s"
             stdout stderr)
        0 status;
      let client_info = ocamlobjinfo_text cmo in
      let client_ifaces = imported_interfaces client_info in
      let client_crc =
        unit_crc ~unit_name:residual_sc_surface_unit client_ifaces
      in
      assert_equal
        ~msg:
          (Printf.sprintf
             "base-compiled client records Residual_sc_surface CRC\n%s"
             client_info)
        residual_sc_surface_base_crc client_crc;
      let link =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.pascard -linkpkg -o \
           %s %s"
          (Filename.quote install_root)
          (Filename.quote (findlib_path ()))
          (Filename.quote exe) (Filename.quote cmo)
      in
      let link_status, link_out, link_err = run_capture link in
      assert_equal
        ~msg:
          (Printf.sprintf
             "base-CRC compile_legs client must link against install\nstdout=%s\nstderr=%s"
             link_out link_err)
        0 link_status;
      let run_status, run_out, run_err = run_capture (Filename.quote exe) in
      assert_equal
        ~msg:
          (Printf.sprintf "linked client run\nstdout=%s\nstderr=%s" run_out
             run_err)
        0 run_status;
      assert_bool "linked client stdout"
        (string_contains run_out "residual_sc_surface.compile_legs client ok");
      let bad = Filename.temp_file "no_always_accept_" ".ml" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove bad with _ -> ())
        (fun () ->
          let oc = open_out_bin bad in
          output_string oc
            "let () = ignore \
             Cabol_pascard.Residual_sc_surface.compile_always_accept\n";
          close_out oc;
          let cmd =
            Printf.sprintf
              "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.pascard -c %s"
              (Filename.quote install_root)
              (Filename.quote (findlib_path ()))
              (Filename.quote bad)
          in
          let status, stdout, stderr = run_capture cmd in
          assert_bool
            (Printf.sprintf
               "client using compile_always_accept must not compile\nstdout=%s\nstderr=%s"
               stdout stderr)
            (status <> 0);
          let blob = stdout ^ stderr in
          assert_bool "unbound compile_always_accept"
            (string_contains blob "Unbound"
            && string_contains blob "compile_always_accept")))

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

let suite =
  "pascard-installed-elements-client"
  >::: [
         "compile/link elements against _build/install/.../pascard"
         >:: test_elements_client_links_against_install;
         "compile/link Set_members against _build/install/.../pascard"
         >:: test_set_members_client_links_against_install;
         "compile/link Validity_datum compile_legs against install"
         >:: test_validity_datum_client_links_against_install;
         "private cores absent from install tree and cabol.install"
         >:: test_private_cores_absent_from_install;
         "installed Residual_sc_surface CMI CRC matches base e86d609fb"
         >:: test_residual_sc_surface_cmi_matches_base;
       ]

let () = run_test_tt_main suite
