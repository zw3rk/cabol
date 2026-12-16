(* Five-language Blaster pilot.

   Drives the real cabol / pascard / adabasic / cardalog / karda
   executables:

   1. [compile] of each vesting fixture is byte-identical to [compile]
      of the same contract with its theorem block removed.
   2. [blaster] with flags before FILE and flags after FILE emits a
      complete Lean 4 + Blaster project.
   3. The five defect projects (and the five accept projects) agree on
      purpose, direction, assumption, predicate classes, and the Lean
      atoms those predicates lower to. Operand spelling follows each
      language, so the check is the class, not the field name. *)

let root = "test/blaster_family/fixtures"
let work_root = "/tmp/cabol-v05-laneA2/dune-pilot"

let fail msg =
  prerr_endline msg;
  exit 1

let env name =
  match Sys.getenv_opt name with
  | Some v when v <> "" -> v
  | _ -> fail ("missing " ^ name)

let exe = function
  | "cabol" -> env "BLASTER_PILOT_CABOL"
  | "pascard" -> env "BLASTER_PILOT_PASCARD"
  | "adabasic" -> env "BLASTER_PILOT_ADABASIC"
  | "cardalog" -> env "BLASTER_PILOT_CARDALOG"
  | "karda" -> env "BLASTER_PILOT_KARDA"
  | other -> fail ("unknown language " ^ other)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc text)

let rec mkdir_p path =
  if path = "" || path = "/" || Sys.file_exists path then ()
  else (
    mkdir_p (Filename.dirname path);
    (try Unix.mkdir path 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()))

let quote s =
  "'" ^ String.concat "'\\''" (String.split_on_char '\'' s) ^ "'"

let run exe args =
  let stdout_path = Filename.concat work_root "stdout.txt" in
  let stderr_path = Filename.concat work_root "stderr.txt" in
  let cmd =
    String.concat " "
      (List.map quote (exe :: args)
      @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
  in
  let rc = Sys.command cmd in
  let out = if Sys.file_exists stdout_path then read_file stdout_path else "" in
  let err = if Sys.file_exists stderr_path then read_file stderr_path else "" in
  (rc, out, err)

let run_ok what exe args =
  let rc, out, err = run exe args in
  if rc <> 0 then
    fail
      (Printf.sprintf "%s failed (exit %d)\nstdout:\n%s\nstderr:\n%s" what rc out
         err);
  (out, err)

let contains s sub =
  let n = String.length sub in
  let rec go i =
    if i + n > String.length s then false
    else if String.sub s i n = sub then true
    else go (i + 1)
  in
  n = 0 || go 0

let index_opt s sub =
  let n = String.length sub in
  let rec go i =
    if i + n > String.length s then None
    else if String.sub s i n = sub then Some i
    else go (i + 1)
  in
  if n = 0 then Some 0 else go 0

let drop_from src mark =
  match index_opt src mark with
  | Some i -> String.sub src i (String.length src - i)
  | None -> fail ("fixture is missing the program marker " ^ mark)

let drop_cabol_theorem src =
  let start_mark = "VERIFICATION DIVISION." in
  let end_mark = "END-THEOREM." in
  match index_opt src start_mark with
  | None -> fail "CABOL fixture is missing VERIFICATION DIVISION"
  | Some s -> (
      match index_opt (String.sub src s (String.length src - s)) end_mark with
      | None -> fail "CABOL fixture is missing END-THEOREM"
      | Some rel ->
          let e = s + rel + String.length end_mark in
          let e =
            if e < String.length src && src.[e] = '\r' then e + 1 else e
          in
          let e =
            if e < String.length src && src.[e] = '\n' then e + 1 else e
          in
          String.sub src 0 s ^ String.sub src e (String.length src - e))

type lang = {
  name : string;
  ext : string;
  bare : string -> string;
}

let langs =
  [
    { name = "cabol"; ext = ".cabol"; bare = drop_cabol_theorem };
    { name = "pascard"; ext = ".pascard"; bare = (fun s -> drop_from s "program ") };
    { name = "adabasic"; ext = ".abas"; bare = (fun s -> drop_from s "CONTRACT ") };
    { name = "cardalog"; ext = ".clog"; bare = (fun s -> drop_from s ":- module(") };
    { name = "karda"; ext = ".karda"; bare = (fun s -> drop_from s "imports:") };
  ]

let compile lang src_path out_path =
  let _, _ =
    run_ok
      (Printf.sprintf "%s compile %s" lang.name src_path)
      (exe lang.name)
      [ "compile"; "-o"; out_path; src_path ]
  in
  if not (Sys.file_exists out_path) then
    fail (lang.name ^ " compile wrote no UPLC: " ^ out_path);
  read_file out_path

let identity lang case =
  let src_path = Filename.concat root (case ^ lang.ext) in
  let src = read_file src_path in
  let dir = Filename.concat work_root (lang.name ^ "-" ^ case ^ "-id") in
  mkdir_p dir;
  let with_path = Filename.concat dir ("with" ^ lang.ext) in
  let bare_path = Filename.concat dir ("bare" ^ lang.ext) in
  write_file with_path src;
  write_file bare_path (lang.bare src);
  let with_uplc = compile lang with_path (Filename.concat dir "with.uplc") in
  let bare_uplc = compile lang bare_path (Filename.concat dir "bare.uplc") in
  if with_uplc <> bare_uplc then
    fail
      (Printf.sprintf
         "%s %s UPLC differs with the theorem block (%d vs %d bytes)" lang.name
         case (String.length with_uplc) (String.length bare_uplc));
  Printf.printf "identity %s %s (%d bytes)\n%!" lang.name case
    (String.length with_uplc)

let project_files =
  [
    "lakefile.lean";
    "lean-toolchain";
    "CabolBlaster.lean";
    "manifest.json";
    "README.md";
    "CabolBlaster/Spec.lean";
    "CabolBlaster/Prepared.lean";
    "CabolBlaster/Obligations.lean";
    "CabolBlaster/Theorems.lean";
    "CabolBlaster/Diagnostics.lean";
    "CabolBlaster/Optimize.lean";
  ]

let artifact_kinds = [ ".uplc"; ".flat"; ".single-cbor.hex" ]

let has_artifact dir suffix =
  let art = Filename.concat dir "artifacts" in
  if not (Sys.file_exists art) then false
  else
    Array.exists
      (fun name -> Filename.check_suffix name suffix)
      (Sys.readdir art)

let check_project what dir =
  List.iter
    (fun rel ->
      let path = Filename.concat dir rel in
      if not (Sys.file_exists path) then fail (what ^ " missing " ^ rel);
      let size = (Unix.stat path).Unix.st_size in
      if size = 0 then fail (what ^ " empty " ^ rel))
    project_files;
  List.iter
    (fun suffix ->
      if not (has_artifact dir suffix) then
        fail (what ^ " missing artifacts/*" ^ suffix))
    artifact_kinds

let emit lang case label args =
  let dir =
    Filename.concat work_root (lang.name ^ "-" ^ case ^ "-" ^ label)
  in
  mkdir_p dir;
  let _, _ =
    run_ok
      (Printf.sprintf "%s blaster %s (%s)" lang.name case label)
      (exe lang.name) ("blaster" :: args)
  in
  check_project (lang.name ^ " " ^ case ^ " " ^ label) dir;
  dir

let emit_both lang case =
  let src = Filename.concat root (case ^ lang.ext) in
  let before =
    emit lang case "before"
      [ "-o"; Filename.concat work_root (lang.name ^ "-" ^ case ^ "-before");
        "--blaster-solver-timeout"; "10"; src ]
  in
  let after =
    emit lang case "after"
      [ src; "-o";
        Filename.concat work_root (lang.name ^ "-" ^ case ^ "-after");
        "--blaster-prep-fuel"; "10000" ]
  in
  (before, after)

let must_contain what path needles =
  let text = read_file path in
  List.iter
    (fun needle ->
      if not (contains text needle) then
        fail (Printf.sprintf "%s %s missing %S" what path needle))
    needles;
  text

let predicate_classes manifest =
  let key = "\"predicates\": [" in
  match index_opt manifest key with
  | None -> fail "manifest has no predicates array"
  | Some i -> (
      let rest = String.sub manifest (i + String.length key) (String.length manifest - i - String.length key) in
      match index_opt rest "]" with
      | None -> fail "manifest predicates array is unclosed"
      | Some j ->
          let body = String.sub rest 0 j in
          let heads =
            [
              "TRANSACTION SIGNED BY";
              "VALIDITY-RANGE START IS BEFORE";
              "VALIDITY-RANGE START IS AFTER";
              "VALIDITY-RANGE END IS BEFORE";
              "VALIDITY-RANGE END IS AFTER";
            ]
          in
          List.filter (fun h -> contains body h) heads |> List.sort String.compare)

let classes_of dir = predicate_classes (read_file (Filename.concat dir "manifest.json"))

let assert_same_classes what dirs =
  match dirs with
  | [] -> fail "no projects to compare"
  | (name, dir) :: rest ->
      let expected = classes_of dir in
      if expected = [] then fail (name ^ " emitted no recognised predicates");
      List.iter
        (fun (other, odir) ->
          let got = classes_of odir in
          if got <> expected then
            fail
              (Printf.sprintf "%s predicate classes differ: %s [%s] vs %s [%s]"
                 what name (String.concat ", " expected) other
                 (String.concat ", " got)))
        rest;
      Printf.printf "%s classes: %s\n%!" what (String.concat ", " expected)

let defect_needles =
  [
    "\"forPurpose\": \"SPENDING\"";
    "\"direction\": \"predicates-imply-accepts\"";
    "\"assumeValidLedgerContext\": true";
    "TRANSACTION SIGNED BY";
    "VALIDITY-RANGE START IS BEFORE";
    "VALIDITY-RANGE END IS AFTER";
  ]

let accept_needles =
  [
    "\"forPurpose\": \"SPENDING\"";
    "\"direction\": \"predicates-imply-accepts\"";
    "\"assumeValidLedgerContext\": true";
    "TRANSACTION SIGNED BY";
    "VALIDITY-RANGE START IS AFTER";
  ]

let defect_atoms =
  [
    "cabolTxSignedByBounded 10";
    "cabolValidityRangeStartBefore";
    "cabolValidityRangeEndAfter";
    "cabolDatumBytesPathField";
    "cabolDatumIntegerPathField";
  ]

let accept_atoms =
  [
    "cabolTxSignedBy";
    "cabolValidityRangeStartAfter";
    "cabolDatumBytesPathField";
    "cabolDatumIntegerPathField";
  ]

let check_surface what dir manifest_needles theorem_needles forbid =
  ignore (must_contain what (Filename.concat dir "manifest.json") manifest_needles);
  let theorems = Filename.concat dir "CabolBlaster/Theorems.lean" in
  ignore (must_contain what theorems theorem_needles);
  let text = read_file theorems in
  List.iter
    (fun needle ->
      if contains text needle then
        fail (Printf.sprintf "%s %s unexpectedly contains %S" what theorems needle))
    forbid

let () =
  mkdir_p work_root;
  List.iter
    (fun lang ->
      identity lang "vesting_defect";
      identity lang "vesting_accept")
    langs;
  let defect =
    List.map
      (fun lang ->
        let before, _after = emit_both lang "vesting_defect" in
        check_surface (lang.name ^ " defect") before defect_needles defect_atoms
          [];
        (lang.name, before))
      langs
  in
  let accept =
    List.map
      (fun lang ->
        let before, _after = emit_both lang "vesting_accept" in
        check_surface (lang.name ^ " accept") before accept_needles accept_atoms
          [ "cabolTxSignedByBounded"; "cabolValidityRangeEndAfter" ];
        (lang.name, before))
      langs
  in
  assert_same_classes "defect" defect;
  assert_same_classes "accept" accept;
  print_endline "ok"
