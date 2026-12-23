(** Thirteen-language Blaster emit pilot (eight newer frontends).

    Drives the real cardaql / uplcc / spada / forthano / lamada / linada /
    adatalk / objuplc executables on vesting fixtures carrying each
    language's authentic theorem surface:

    - CardaQL: [BLASTER INVARIANT] inside the validator
    - uplC: [#pragma blaster invariant]
    - SPADA: [Post] aspect on the validator entry
    - Forthano / LamAda / LinAda / AdaTalk / Obj-uplC: [@theorem]
      annotated comment blocks

    Each [blaster] invocation must emit a complete Lean 4 + Blaster
    project (lakefile, toolchain, Spec/Prepared/Obligations/Theorems,
    Diagnostics, Optimize, manifest, README and compiled artifacts)
    through the shared symbolic-CEK generator. Emitted obligations are
    not proofs; kernel closure counts live only in
    [lode/BLASTER_STATUS.json]. *)

let root = "test/blaster_family/fixtures_thirteen"
let work_root = "/tmp/cabol-blaster-thirteen"

let fail msg =
  prerr_endline msg;
  exit 1

let env name =
  match Sys.getenv_opt name with
  | Some v when v <> "" -> v
  | _ -> fail ("missing " ^ name)

let exe = function
  | "cardaql" -> env "BLASTER_THIRTEEN_CARDAQL"
  | "uplcc" -> env "BLASTER_THIRTEEN_UPLCC"
  | "spada" -> env "BLASTER_THIRTEEN_SPADA"
  | "forthano" -> env "BLASTER_THIRTEEN_FORTHANO"
  | "lamada" -> env "BLASTER_THIRTEEN_LAMADA"
  | "linada" -> env "BLASTER_THIRTEEN_LINADA"
  | "adatalk" -> env "BLASTER_THIRTEEN_ADATALK"
  | "objuplc" -> env "BLASTER_THIRTEEN_OBJUPLC"
  | other -> fail ("unknown language " ^ other)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let rec mkdir_p path =
  if path = "" || path = "/" || Sys.file_exists path then ()
  else (
    mkdir_p (Filename.dirname path);
    (try Unix.mkdir path 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()))

let quote s =
  "'" ^ String.concat "'\\''" (String.split_on_char '\'' s) ^ "'"

let run exe_path args =
  let stdout_path = Filename.concat work_root "stdout.txt" in
  let stderr_path = Filename.concat work_root "stderr.txt" in
  let cmd =
    String.concat " "
      (List.map quote (exe_path :: args)
       @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
  in
  let rc = Sys.command cmd in
  let out = if Sys.file_exists stdout_path then read_file stdout_path else "" in
  let err = if Sys.file_exists stderr_path then read_file stderr_path else "" in
  (rc, out, err)

let contains s sub =
  let n = String.length sub in
  let rec go i =
    if i + n > String.length s then false
    else if String.sub s i n = sub then true
    else go (i + 1)
  in
  n = 0 || go 0

type lang = {
  name : string;
  fixture : string;
 (* [family] projects come from [emit_project] (shared manifest with
    [purpose]/predicate classes); [compiled] projects come from
    [emit_compiled_invariants] (validator + invariant artifacts). *)
  kind : [ `Family | `Compiled ];
}

let langs =
  [
    { name = "cardaql"; fixture = "vesting.cardaql.upql"; kind = `Compiled };
    { name = "uplcc"; fixture = "vesting.uplc.upc"; kind = `Family };
    { name = "spada"; fixture = "vesting.spada.ada"; kind = `Compiled };
    { name = "forthano"; fixture = "vesting.forthano.4th"; kind = `Family };
    { name = "lamada"; fixture = "vesting.lamada.lama"; kind = `Family };
    { name = "linada"; fixture = "vesting.linada.lina"; kind = `Family };
    { name = "adatalk"; fixture = "vesting.adatalk.atalk"; kind = `Family };
    { name = "objuplc"; fixture = "vesting.obj_uplc.m"; kind = `Family };
  ]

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

let compiled_files =
  [
    "lakefile.lean";
    "lean-toolchain";
    "CabolBlaster.lean";
    "manifest.json";
    "README.md";
    "CabolBlaster/Prepared.lean";
    "CabolBlaster/Theorems.lean";
  ]

let has_artifact dir suffix =
  let art = Filename.concat dir "artifacts" in
  if not (Sys.file_exists art) then false
  else
    Array.exists
      (fun name -> Filename.check_suffix name suffix)
      (Sys.readdir art)

let check_files what dir files =
  List.iter
    (fun rel ->
      let path = Filename.concat dir rel in
      if not (Sys.file_exists path) then fail (what ^ " missing " ^ rel);
      let size = (Unix.stat path).Unix.st_size in
      if size = 0 then fail (what ^ " empty " ^ rel))
    files;
  List.iter
    (fun suffix ->
      if not (has_artifact dir suffix) then
        fail (what ^ " missing artifacts/*" ^ suffix))
    [ ".uplc"; ".flat"; ".single-cbor.hex" ]

let must_contain what path needle =
  let text = read_file path in
  if not (contains text needle) then
    fail (Printf.sprintf "%s %s missing %S" what path needle)

let test_lang lang =
  let src = Filename.concat root lang.fixture in
  let dir = Filename.concat work_root lang.name in
  mkdir_p dir;
  let rc, out, err =
    run (exe lang.name) [ "blaster"; src; "-o"; dir ]
  in
  if rc <> 0 then
    fail
      (Printf.sprintf "%s blaster failed (exit %d)\nstdout:\n%s\nstderr:\n%s"
         lang.name rc out err);
  (match lang.kind with
   | `Family ->
       check_files (lang.name ^ " family") dir project_files;
       let manifest = Filename.concat dir "manifest.json" in
       must_contain (lang.name ^ " family") manifest "\"purpose\": \"SPENDING\"";
       let theorems = Filename.concat dir "CabolBlaster/Theorems.lean" in
       if lang.name = "uplcc" then
         must_contain (lang.name ^ " family") theorems "deadlinenonnegative"
       else (
         must_contain (lang.name ^ " family") theorems "cabolTxSignedBy";
         must_contain (lang.name ^ " family") theorems "VestingClaim")
   | `Compiled ->
       check_files (lang.name ^ " compiled") dir compiled_files;
       let manifest = Filename.concat dir "manifest.json" in
       must_contain (lang.name ^ " compiled") manifest
         "\"status\": \"emitted-not-proved\"";
       must_contain (lang.name ^ " compiled") manifest
         "accepted validator implies accepted invariant (fuel-bounded CEK)";
       let theorems = Filename.concat dir "CabolBlaster/Theorems.lean" in
       must_contain (lang.name ^ " compiled") theorems "safety_0");
  Printf.printf "%s blaster emit ok\n%!" lang.name

let () =
  mkdir_p work_root;
  List.iter test_lang langs;
  print_endline "ok (8 newer languages emit Blaster projects)"
