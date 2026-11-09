(** Shared resolution of pinned reference compilers for regression suites.

    Several tracked suites compare HEAD against a reference ("base")
    compiler built at a pinned old commit. Those exes used to live in a
    session scratch directory that the OS cleaner deletes; this module
    resolves them through a stable cache instead.

    Single source of truth: the [info_of_pin] table below lists every
    pinned commit as [(pin-name, env-override, commit)]. The
    [scripts/reference-exes.sh] builder parses exactly those table lines
    (keep the one-line [| Pin -> ("name", "ENV", "commit")] format
    stable); [make reference-exes] populates the cache.

    Resolution order for [resolve]:
    1. [$ENV], when set and non-empty: the named file is used as-is, so
       existing per-suite overrides keep working. When it names a
       missing file the suite FAILS with a message naming the variable
       and [`make reference-exes`].
    2. Otherwise the stable cache:
       [$CABOL_REF_DIR/<commit>/_build/default/src/cabol.exe],
       defaulting to [${XDG_CACHE_HOME:-$HOME/.cache}/cabol-ref].
    3. Otherwise the suite FAILS (never silently passes) with a message
       naming [`make reference-exes`]. *)

type pin = Binder_scope | Cbl45_main | Lane37_f | L38_base

let info_of_pin = function
  | Binder_scope -> ("binder-scope", "CABOL_CBL37_BASE", "0a2b269ac")
  | Cbl45_main -> ("cbl45-main", "CABOL_CBL45_MAIN", "3b46a4858")
  | Lane37_f -> ("lane37-f", "CABOL_LANE37_F", "5a5cb013e")
  | L38_base -> ("l38-base", "CABOL_L38_BASE", "88ab611f4")

let cache_root () =
  match Sys.getenv_opt "CABOL_REF_DIR" with
  | Some dir when String.trim dir <> "" -> dir
  | _ -> (
      match Sys.getenv_opt "XDG_CACHE_HOME" with
      | Some dir when String.trim dir <> "" ->
          Filename.concat dir "cabol-ref"
      | _ -> (
          match Sys.getenv_opt "HOME" with
          | Some home when String.trim home <> "" ->
              Filename.concat (Filename.concat home ".cache") "cabol-ref"
          | _ ->
              failwith
                "Ref_exe: no home directory found; set CABOL_REF_DIR to the \
                 reference-compiler cache (see `make reference-exes`)"))

let exe_of_commit commit =
  Filename.concat
    (Filename.concat
       (Filename.concat (cache_root ()) commit)
       "_build/default/src")
    "cabol.exe"

let resolve pin =
  let _name, env, commit = info_of_pin pin in
  match Sys.getenv_opt env with
  | Some path when String.trim path <> "" ->
      if Sys.file_exists path then path
      else
        failwith
          (Printf.sprintf
             "Ref_exe: $%s names %s, which does not exist. Point it at a \
              built reference exe, unset it to use the reference cache, or \
              run `make reference-exes` to build the pinned %s compiler."
             env path commit)
  | _ ->
      let cached = exe_of_commit commit in
      if Sys.file_exists cached then cached
      else
        failwith
          (Printf.sprintf
             "Ref_exe: reference compiler for pinned commit %s not found \
              (override $%s is unset and %s is missing). Run `make \
              reference-exes` to build it."
             commit env cached)
