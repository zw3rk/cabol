(* Five-output public profile alias preflight (WO pascard-public-alias-r1).

   Every unordered pair among the six filesystem roles (source + five
   outputs, fixed order: source, --out, --compact-out, --map,
   --fingerprint, --blueprint) must be refused with exit 2 before the
   source is read, parsed, or compiled. Detection covers exact path
   spelling, dot-segment/canonical parent-and-name aliases for future
   absent files, symlinks (including a destination resolving to the
   source), and existing same-inode identity (hard links).

   Every case executes the installed pascard binary resolved through
   PASCARD_INSTALLED_CLI — never an in-process helper or the in-tree
   executable. *)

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

let fc00_path =
  Filename.concat project_root
    "examples/family/contracts/FC00-always-accept/pascard/port.pascard"

let cli_path () =
  match Sys.getenv_opt "PASCARD_INSTALLED_CLI" with
  | Some path -> path
  | None ->
      failwith "PASCARD_INSTALLED_CLI is not set (installed pascard required)"

let read_text path = In_channel.with_open_bin path In_channel.input_all

let write_text path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let rec loop offset =
    offset + needle_length <= String.length haystack
    &&
    (String.sub haystack offset needle_length = needle || loop (offset + 1))
  in
  loop 0

let quote = Filename.quote

(* Lane 88 r28 N3: the public compile profile prints every warning on
   stderr on success (previously it dropped them, including PASC-W001).
   Success stderr is therefore warning-only lines; exit 0 and empty
   stdout are unchanged. *)
let assert_success_stderr_warnings_only context stderr_text =
  let lines =
    String.split_on_char '\n' stderr_text
    |> List.filter (fun line -> String.trim line <> "")
  in
  assert_bool (context ^ ": success stderr carries the N3 warnings")
    (lines <> []);
  List.iter
    (fun line ->
      assert_bool (context ^ ": stderr line is a warning: " ^ line)
        (contains ~needle:"warning:" line))
    lines

let remove_path path =
  match Unix.lstat path with
  | { Unix.st_kind = Unix.S_DIR; _ } -> Unix.rmdir path
  | _ -> Sys.remove path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_temp_dir label f =
  let path =
    Filename.temp_file ?temp_dir:(Sys.getenv_opt "PASCARD_ALIAS_TEST_TMPDIR")
      ("pascard_alias_" ^ label ^ "_") ""
  in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name -> remove_path (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path)
    (fun () -> f path)

type roles = {
  src : string;
  pretty : string;
  compact : string;
  map : string;
  fingerprint : string;
  blueprint : string;
}

let default_roles root =
  { src = Filename.concat root "source.pascard";
    pretty = Filename.concat root "out.uplc";
    compact = Filename.concat root "compact.uplc";
    map = Filename.concat root "out.uplc.map";
    fingerprint = Filename.concat root "out.fingerprint";
    blueprint = Filename.concat root "out.blueprint" }

(* The six roles in the fixed public-profile order. *)
let labeled_roles (r : roles) : (string * string) list =
  [ ("source", r.src); ("--out", r.pretty); ("--compact-out", r.compact);
    ("--map", r.map); ("--fingerprint", r.fingerprint);
    ("--blueprint", r.blueprint) ]

let output_roles (r : roles) : (string * string) list =
  List.tl (labeled_roles r)

let set_role_path (r : roles) label path : roles =
  match label with
  | "source" -> { r with src = path }
  | "--out" -> { r with pretty = path }
  | "--compact-out" -> { r with compact = path }
  | "--map" -> { r with map = path }
  | "--fingerprint" -> { r with fingerprint = path }
  | "--blueprint" -> { r with blueprint = path }
  | _ -> r

let sentinel_for label = "sentinel:" ^ label ^ "\n"

let refusal_message ~right ~left =
  Printf.sprintf
    "pascard compile: %s aliases %s; source and all five outputs must be \
     distinct"
    right left

let run_profile ?umask (r : roles) root =
  let stdout_path = Filename.concat root "stdout" in
  let stderr_path = Filename.concat root "stderr" in
  let command =
    Printf.sprintf
      "%s compile --family-diagnostic --source %s --out %s --compact-out %s \
       --map %s --fingerprint %s --blueprint %s >%s 2>%s"
      (quote (cli_path ())) (quote r.src) (quote r.pretty) (quote r.compact)
      (quote r.map) (quote r.fingerprint) (quote r.blueprint)
      (quote stdout_path) (quote stderr_path)
  in
  let command = match umask with
    | None -> command
    | Some mask -> Printf.sprintf "umask %04o; TMPDIR=%s exec %s" mask (quote root) command
  in
  let status = Sys.command command in
  (status, read_text stdout_path, read_text stderr_path)

let expected_root_entries () =
  List.sort String.compare
    [ "source.pascard"; "out.uplc"; "compact.uplc"; "out.uplc.map";
      "out.fingerprint"; "out.blueprint"; "stdout"; "stderr" ]

let assert_no_residue root =
  let actual =
    Sys.readdir root |> Array.to_list |> List.sort String.compare
  in
  assert_equal ~msg:"root keeps exactly the pre-existing entries"
    ~printer:(String.concat ",") (expected_root_entries ()) actual

let write_source_and_sentinels (base : roles) source_bytes =
  write_text base.src source_bytes;
  List.iter
    (fun (label, path) -> write_text path (sentinel_for label))
    (output_roles base)

let assert_source_and_sentinels_preserved (base : roles) source_bytes ~skip =
  assert_equal ~msg:"source preserved byte-for-byte" ~printer:(fun s -> s)
    source_bytes (read_text base.src);
  List.iter
    (fun (label, path) ->
      if not (List.mem path skip) then
        assert_equal ~msg:("sentinel preserved: " ^ label)
          ~printer:(fun s -> s)
          (sentinel_for label) (read_text path))
    (output_roles base)

let assert_refusal context ~right ~left (status, stdout_text, stderr_text) =
  assert_equal ~msg:(context ^ ": exit code") ~printer:string_of_int 2 status;
  assert_equal ~msg:(context ^ ": stdout is empty") ~printer:(fun s -> s) ""
    stdout_text;
  assert_equal ~msg:(context ^ ": stderr is the stable alias refusal")
    ~printer:(fun s -> s)
    (refusal_message ~right ~ left ^ "\n")
    stderr_text

type alias_kind = Exact_path | Dot_segment | Symlink_alias | Hardlink_alias

let kind_name = function
  | Exact_path -> "exact path"
  | Dot_segment -> "dot segment"
  | Symlink_alias -> "symlink"
  | Hardlink_alias -> "hard link"

(* The 15 unordered role pairs: 5 source/output pairs plus 10 output/output
   pairs, in the fixed profile order (left is the earlier role). *)
let all_label_pairs : (string * string) list =
  let labels =
    [ "source"; "--out"; "--compact-out"; "--map"; "--fingerprint";
      "--blueprint" ]
  in
  let rec pairs = function
    | [] -> []
    | left :: rest ->
        List.map (fun right -> (left, right)) rest @ pairs rest
  in
  pairs labels

let alias_refusal_case (left_label, right_label) kind : test =
  let name =
    Printf.sprintf "%s aliases %s via %s" right_label left_label
      (kind_name kind)
  in
  name
  >:: fun _ ->
  with_temp_dir "case" (fun root ->
      let base = default_roles root in
      let source_bytes = read_text fc00_path in
      write_source_and_sentinels base source_bytes;
      let path_of label = List.assoc label (labeled_roles base) in
      let left_path = path_of left_label in
      let right_path = path_of right_label in
      let roles =
        match kind with
        | Exact_path ->
            (* Identical spelling in both roles. *)
            set_role_path base right_label left_path
        | Dot_segment -> (
            (* Canonical parent-and-name alias; for output pairs both
               spellings name a file that does not exist yet. *)
            let dotted path =
              Filename.concat
                (Filename.concat (Filename.dirname path) ".")
                (Filename.basename path)
            in
            match left_label with
            | "source" -> set_role_path base right_label (dotted left_path)
            | _ ->
                let fresh = Filename.concat root "future-artifact" in
                set_role_path
                  (set_role_path base left_label fresh)
                  right_label (dotted fresh))
        | Symlink_alias ->
            (* Destination is a symlink resolving to the earlier role. *)
            remove_path right_path;
            Unix.symlink left_path right_path;
            base
        | Hardlink_alias ->
            (* Both paths exist with the same inode. *)
            remove_path right_path;
            Unix.link left_path right_path;
            base
      in
      let outcome = run_profile roles root in
      let context = name in
      assert_refusal context ~right:right_label ~left:left_label outcome;
      (match kind with
      | Symlink_alias ->
          assert_bool "alias symlink survives byte-for-byte"
            ((Unix.lstat right_path).Unix.st_kind = Unix.S_LNK);
          assert_equal ~msg:"alias symlink target is unchanged"
            ~printer:(fun s -> s) left_path (Unix.readlink right_path)
      | Hardlink_alias ->
          let left_stat = Unix.stat left_path in
          let right_stat = Unix.stat right_path in
          assert_bool "hard-link identity survives"
            (left_stat.Unix.st_ino = right_stat.Unix.st_ino
            && left_stat.Unix.st_dev = right_stat.Unix.st_dev);
          assert_equal ~msg:"hard-linked copy keeps the earlier bytes"
            ~printer:(fun s -> s)
            (if left_label = "source" then source_bytes
             else sentinel_for left_label)
            (read_text right_path)
      | Dot_segment when left_label <> "source" ->
          assert_bool "dotted destination is not created"
            (not
               (Sys.file_exists (Filename.concat root "future-artifact")))
      | _ -> ());
      let skip = if kind = Symlink_alias || kind = Hardlink_alias then [ right_path ] else [] in
      assert_source_and_sentinels_preserved base source_bytes ~skip;
      assert_no_residue root)

let test_distinct_paths_positive _ =
  with_temp_dir "positive" (fun root ->
      let base = default_roles root in
      let source_bytes = read_text fc00_path in
      write_text base.src source_bytes;
      let status, stdout_text, stderr_text = run_profile base root in
      assert_equal ~msg:"distinct paths succeed" ~printer:string_of_int 0
        status;
      assert_equal ~msg:"positive stdout is empty" ~printer:(fun s -> s) ""
        stdout_text;
      assert_success_stderr_warnings_only "positive" stderr_text;
      List.iter
        (fun (label, path) ->
          assert_bool (label ^ " exists") (Sys.file_exists path);
          assert_bool (label ^ " is nonempty")
            ((Unix.stat path).Unix.st_size > 0))
        (output_roles base);
      assert_equal ~msg:"positive source preserved byte-for-byte"
        ~printer:(fun s -> s)
        source_bytes (read_text base.src);
      assert_no_residue root)

let test_alias_refusal_precedes_compilation _ =
  with_temp_dir "precedence" (fun root ->
      let base = default_roles root in
      let malformed = read_text fc00_path ^ "\n@@@\n" in
      write_source_and_sentinels base malformed;
      (* --out spelled exactly as the (malformed) source. *)
      let roles = { base with pretty = base.src } in
      let outcome = run_profile roles root in
      assert_refusal "malformed source with alias" ~right:"--out"
        ~left:"source" outcome;
      assert_bool "no compile diagnostics leak before the refusal"
        (not
           (contains ~needle:"PASC-"
              (match outcome with _, _, stderr_text -> stderr_text)));
      assert_equal ~msg:"malformed source preserved byte-for-byte"
        ~printer:(fun s -> s)
        malformed (read_text base.src);
      assert_source_and_sentinels_preserved base malformed ~skip:[];
      assert_no_residue root)

type resolution_failure = Leaf_loop | Parent_loop | Non_directory

let resolution_failure_case label kind =
  let kind_name =
    match kind with
    | Leaf_loop -> "symlink loop"
    | Parent_loop -> "symlink loop in parent"
    | Non_directory -> "non-directory parent"
  in
  (label ^ " refuses " ^ kind_name)
  >:: fun _ ->
  with_temp_dir "resolution" (fun root ->
      let base = default_roles root in
      let malformed = read_text fc00_path ^ "\n@@@\n" in
      write_source_and_sentinels base malformed;
      let obstacle = Filename.concat root "obstacle" in
      let invalid_path, error =
        match kind with
        | Leaf_loop | Parent_loop ->
            Unix.symlink obstacle obstacle;
            ( (if kind = Leaf_loop then obstacle
               else Filename.concat obstacle "output"),
              Unix.ELOOP )
        | Non_directory ->
            write_text obstacle "obstacle sentinel\n";
            (Filename.concat obstacle "output", Unix.ENOTDIR)
      in
      let roles = set_role_path base label invalid_path in
      let status, stdout_text, stderr_text = run_profile roles root in
      assert_equal ~msg:"resolution error exits 2" ~printer:string_of_int 2 status;
      assert_equal ~msg:"resolution error has empty stdout" ~printer:(fun s -> s)
        "" stdout_text;
      let right_label = if label = "source" then "--out" else label in
      assert_equal ~msg:"resolution error precedes malformed source diagnostics"
        ~printer:(fun s -> s)
        (Printf.sprintf
           "pascard compile: cannot validate source and %s (realpath(%s): %s)\n"
           right_label invalid_path (Unix.error_message error))
        stderr_text;
      assert_source_and_sentinels_preserved base malformed ~skip:[];
      (match kind with
      | Leaf_loop | Parent_loop ->
          assert_equal ~msg:"loop symlink preserved" ~printer:(fun s -> s)
            obstacle (Unix.readlink obstacle)
      | Non_directory ->
          assert_equal ~msg:"non-directory sentinel preserved" ~printer:(fun s -> s)
            "obstacle sentinel\n" (read_text obstacle));
      remove_path obstacle;
      assert_no_residue root)

let test_distinct_symlink_parent_positive _ =
  with_temp_dir "symlink_parent" (fun root ->
      let base = default_roles root in
      let source_bytes = read_text fc00_path in
      write_text base.src source_bytes;
      let parent_link = Filename.concat root "parent-link" in
      Unix.symlink root parent_link;
      let roles =
        List.fold_left
          (fun roles (label, path) ->
            set_role_path roles label
              (Filename.concat parent_link (Filename.basename path)))
          base (output_roles base)
      in
      let status, stdout_text, stderr_text = run_profile roles root in
      assert_equal ~msg:"distinct symlink-parent outputs succeed"
        ~printer:string_of_int 0 status;
      assert_equal ~msg:"success stdout is empty" ~printer:(fun s -> s) ""
        stdout_text;
      assert_success_stderr_warnings_only "success" stderr_text;
      List.iter
        (fun (label, path) ->
          assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0))
        (output_roles base);
      assert_equal ~msg:"source preserved" ~printer:(fun s -> s) source_bytes
        (read_text base.src);
      assert_equal ~msg:"parent symlink preserved" ~printer:(fun s -> s) root
        (Unix.readlink parent_link);
      remove_path parent_link;
      assert_no_residue root)

let fresh_case_pair ?(names = ("fresh.uplc", "FRESH.UPLC")) (left, right) malformed =
  let lower_name, upper_name = names in
  Printf.sprintf "fresh name variants %s/%s %s/%s with %s source" left right
    lower_name upper_name
    (if malformed then "malformed" else "valid")
  >:: fun _ ->
  with_temp_dir "case_variants" (fun root ->
      let base = default_roles root in
      let source = read_text fc00_path ^ (if malformed then "\n@@@\n" else "") in
      write_source_and_sentinels base source;
      (* Measure the fixture filesystem independently; case-sensitive volumes
         must keep the two fresh output names distinct. *)
      let probe = Filename.concat root lower_name in
      write_text probe "probe";
      let insensitive = Sys.file_exists (Filename.concat root upper_name) in
      remove_path probe;
      let lower = Filename.concat root lower_name in
      let upper = Filename.concat root upper_name in
      let roles = set_role_path (set_role_path base left lower) right upper in
      let ((status, stdout_text, stderr_text) as outcome) = run_profile roles root in
      if insensitive then assert_refusal "fresh case aliases" ~left ~right outcome
      else if malformed then (
        assert_equal ~msg:"malformed distinct source exits 2" ~printer:string_of_int
          2 status;
        assert_bool "source diagnostic owns distinct-path refusal"
          (contains ~needle:"cabol.family.diagnostic/v1" stderr_text))
      else (
        assert_equal ~msg:"case-distinct outputs succeed on sensitive filesystem"
          ~printer:string_of_int 0 status;
        assert_equal ~msg:"case-distinct success stderr" "" stderr_text;
        assert_bool "case-distinct outputs have separate inodes"
          ((Unix.stat lower).Unix.st_ino <> (Unix.stat upper).Unix.st_ino));
      assert_equal ~msg:"case variant stdout stays empty" "" stdout_text;
      assert_equal ~msg:"source is preserved" source (read_text base.src);
      if insensitive || malformed then (
        assert_source_and_sentinels_preserved base source ~skip:[];
        assert_bool "lower output was not created" (not (Sys.file_exists lower));
        assert_bool "upper output was not created" (not (Sys.file_exists upper));
        assert_no_residue root))

let readonly_parent_case existing =
  (if existing then "existing distinct names need no write probe"
   else "failed absent-name probe is controlled and leaves no residue")
  >:: fun _ ->
  with_temp_dir "readonly_parent" (fun root ->
      let base = default_roles root in
      let source = read_text fc00_path ^ "\n@@@\n" in
      write_source_and_sentinels base source;
      let parent = Filename.concat root "readonly" in
      Unix.mkdir parent 0o700;
      let left = Filename.concat parent "one" and right = Filename.concat parent "two" in
      if existing then (write_text left "left"; write_text right "right");
      Unix.chmod parent 0o500;
      Fun.protect
        ~finally:(fun () ->
          Unix.chmod parent 0o700;
          Array.iter (fun name -> remove_path (Filename.concat parent name))
            (Sys.readdir parent);
          Unix.rmdir parent)
        (fun () ->
          let status, stdout_text, stderr_text =
            run_profile { base with pretty = left; map = right } root
          in
          assert_equal ~msg:"readonly parent exits 2" ~printer:string_of_int 2 status;
          assert_equal ~msg:"readonly parent stdout is empty" "" stdout_text;
          if existing then (
            assert_bool "existing distinct names retain source diagnostic precedence"
              (contains ~needle:"cabol.family.diagnostic/v1" stderr_text);
            assert_equal "left" (read_text left);
            assert_equal "right" (read_text right))
          else (
            assert_bool "probe error names the two roles"
              (contains ~needle:"pascard compile: cannot validate --out and --map"
                 stderr_text);
            assert_bool "probe permission error is controlled"
              (contains ~needle:(Unix.error_message Unix.EACCES) stderr_text));
          assert_equal ~msg:"probe has no residue" ~printer:(String.concat ",")
            (if existing then [ "one"; "two" ] else [])
            (Array.to_list (Sys.readdir parent) |> List.sort String.compare));
      assert_source_and_sentinels_preserved base source ~skip:[];
      assert_no_residue root)

let umask_case mask variants malformed =
  Printf.sprintf "child umask %04o fresh %s names with %s source" mask
    (if variants then "case-variant" else "distinct")
    (if malformed then "malformed" else "valid")
  >:: fun _ ->
  with_temp_dir "umask" (fun root ->
      let base = default_roles root in
      let source = read_text fc00_path ^ (if malformed then "\n@@@\n" else "") in
      write_source_and_sentinels base source;
      let left = Filename.concat root "fresh.uplc" in
      let right = Filename.concat root (if variants then "FRESH.UPLC" else "different.map") in
      write_text left "filesystem control";
      let aliases = Sys.file_exists right in
      remove_path left;
      let roles = { base with pretty = left; map = right } in
      let ((status, stdout_text, stderr_text) as result) = run_profile ~umask:mask roles root in
      assert_equal ~msg:"stdout remains empty" "" stdout_text;
      if aliases then assert_refusal "umask preserves alias precedence" ~left:"--out" ~right:"--map" result
      else if malformed then (
        assert_equal ~msg:"malformed distinct source exits 2" ~printer:string_of_int 2 status;
        assert_bool "controlled source diagnostic"
          (contains ~needle:"cabol.family.diagnostic/v1" stderr_text);
        assert_bool "no uncaught exception" (not (contains ~needle:"Fatal error:" stderr_text)))
      else (
        assert_equal ~msg:("distinct outputs publish under inherited umask: " ^ stderr_text) ~printer:string_of_int 0 status;
        assert_success_stderr_warnings_only "umask success" stderr_text;
        assert_bool "fresh output inodes are distinct" ((Unix.stat left).Unix.st_ino <> (Unix.stat right).Unix.st_ino);
        List.iter (fun (_, path) -> assert_bool "artifact is nonempty" ((Unix.stat path).Unix.st_size > 0)) (output_roles roles));
      let success = not aliases && not malformed in
      assert_source_and_sentinels_preserved base source
        ~skip:(if success then [base.compact; base.fingerprint; base.blueprint] else []);
      if success then (remove_path left; remove_path right);
      assert_no_residue root)

let suite =
  "pascard-public-profile-alias"
  >::: [
         "distinct paths publish five artifacts and preserve the source"
         >:: test_distinct_paths_positive;
         "alias refusal precedes compilation of a malformed source"
         >:: test_alias_refusal_precedes_compilation;
         "distinct outputs through a symlink parent succeed"
         >:: test_distinct_symlink_parent_positive;
       ]
     @ List.concat
         (List.map
            (fun pair ->
               List.map (fun kind -> alias_refusal_case pair kind)
                 [ Exact_path; Dot_segment; Symlink_alias; Hardlink_alias ])
            all_label_pairs)
     @ List.concat_map
         (fun label ->
           List.map (resolution_failure_case label)
             [ Leaf_loop; Parent_loop; Non_directory ])
         [ "source"; "--out"; "--compact-out"; "--map";
           "--fingerprint"; "--blueprint" ]
     @ List.concat_map
         (fun pair -> List.map (fresh_case_pair pair) [ false; true ])
         (List.filter (fun (left, _) -> left <> "source") all_label_pairs)
     @ List.concat_map
         (fun names ->
           List.map (fresh_case_pair ~names ("--out", "--map")) [ false; true ])
         [ ("caf\195\169.uplc", "caf\195\137.uplc");
           ("caf\195\169.uplc", "cafe\204\129.uplc") ]
     @ List.map readonly_parent_case [ false; true ]
     @ List.concat_map (fun mask ->
         List.concat_map (fun variants -> List.map (umask_case mask variants) [false; true])
           [false; true]) [0o022; 0o077; 0o100; 0o300]

let () = run_test_tt_main suite
