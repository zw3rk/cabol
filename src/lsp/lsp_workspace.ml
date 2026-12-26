(** Workspace-wide helpers for the LSP — symbol search across all
    .cabol files under the workspace root.

    Workspace-wide RENAME is intentionally NOT implemented:
    contracts in this project are file-scoped (no module system
    that shares identifiers across files), so a cross-file rename
    would silently rewrite unrelated names that happen to share
    the same spelling. Once COPY-directive symbol tracking lands,
    that's the right moment to revisit. *)

open Lsp.Types

(* ── File enumeration ────────────────────────────────────────────── *)

(** Recursively enumerate every source file of the thirteen LSP
    languages under [root]. Skips common build / vendor
    directories so we don't drown in node_modules / _build / .git. *)
let find_source_files root =
  let extensions =
    List.map Frontend_kind.extension Frontend_kind.all
  in
  let skip_dir = function
    | "_build" | "node_modules" | ".git" -> true
    | d when String.length d > 0 && d.[0] = '.' -> true
    | _ -> false
  in
  let out = ref [] in
  let rec walk dir =
    try
      let entries = Sys.readdir dir in
      Array.iter (fun e ->
        try
          let p = Filename.concat dir e in
          if Sys.is_directory p then begin
            if not (skip_dir e) then walk p
          end else if
            List.exists (fun ext -> Filename.check_suffix e ext) extensions
          then out := p :: !out
        with Sys_error _ -> ()
      ) entries
    with Sys_error _ -> ()
  in
  walk root;
  !out

(** Backwards-compatible name: every [.cabol] file under [root]
    (the thirteen-language enumeration above includes them). *)
let find_cabol_files root =
  List.filter
    (fun p -> Filename.check_suffix p ".cabol")
    (find_source_files root)

(* ── Symbol extraction (mtime-cached) ────────────────────────────────

   workspaceSymbols is invoked on every keystroke in the VSCode
   "Go to Symbol in Workspace" command, but the source files
   themselves change far less often. Cache parsed-symbol results
   per file, keyed by [path -> (mtime, symbols)]. On lookup we stat
   the file and invalidate when mtime moves; missing entries are
   reparsed lazily.

   Process-global cache: the LSP server is one OCaml process for
   the workspace lifetime, so a top-level Hashtbl is the natural
   home. Not thread-safe — linol drives the server on a single
   Lwt thread, so concurrent mutation isn't a concern today. *)

type cache_entry = {
  mtime : float;
  symbols : SymbolInformation.t list;
}

let symbols_cache : (string, cache_entry) Hashtbl.t = Hashtbl.create 64

(** Parse [path], extract symbols. On parse failure returns an
    empty list — a single broken file shouldn't taint the whole
    workspace search. Dispatch by extension: CABOL keeps its
    [parse_file] route; sibling frontends extract through
    [Frontend_adapter]. *)
let rec parse_symbols path =
  match Frontend_kind.of_filename path with
  | Frontend_kind.Cabol -> parse_cabol_symbols path
  | (Frontend_kind.Pascard | Frontend_kind.Adabasic | Frontend_kind.Cardalog
    | Frontend_kind.Karda | Frontend_kind.Cardaql
    | Frontend_kind.Uplc_c | Frontend_kind.Spada | Frontend_kind.Forthano
    | Frontend_kind.Lamada | Frontend_kind.Linada | Frontend_kind.Adatalk
    | Frontend_kind.Obj_uplc) as f -> (
      try
        let content =
          In_channel.with_open_text path In_channel.input_all
        in
        Frontend_adapter.workspace_symbols_of_source f ~filename:path content
      with _ -> [])

and parse_cabol_symbols path =
  (* C1 interaction: parse_file preprocesses COPY directives and now
     FAILS CLOSED (typed CopyFileNotFound/CircularCopy) when a copybook
     is not resolvable from the file's directory — e.g. test fixtures
     whose copybooks live beside them, not on the preprocess path. A
     workspace indexer must skip such files (their diagnostics surface
     when opened in the editor), not taint the whole search. *)
  match Cabol_parser.Parse.parse_file path with
  | Error _ -> []
  (* DEF-C-06: COPY resolution / REPLACING failures now arrive as typed
     CABOL-COPY-* [Error] diagnostics instead of an escaping [Failure],
     so the [Error _] arm above covers them; a workspace indexer skips
     those files (see the comment above). The old [exception Failure _]
     arm is gone — parse_file no longer raises. *)
  | Ok prog ->
    (* DEF-F-14: the raw `"file://" ^ path` concat emitted unencoded
       URIs (a space or non-ASCII byte in a path is invalid in a
       document URI); [of_path] percent-encodes like the rest of the
       server. *)
    let uri = DocumentUri.of_path path in
    (* R2: convert symbol ranges against the file content so columns
       are UTF-16 code units (astral characters count 2), not parser
       byte offsets — [extract_symbols] (byte-passthrough) emitted
       ranges clients misplace after any multi-byte character. *)
    let content =
      try In_channel.with_open_text path In_channel.input_all
      with _ -> ""
    in
    Lsp_utils.extract_symbols_in_content content prog
    |> List.map (fun (s : Lsp_types.symbol_info) ->
      SymbolInformation.create
        ~name:s.name
        ~kind:s.kind
        ~location:(Location.create ~uri ~range:s.definition_loc.range)
        ())

(** Cached entry point. Stats [path]; if the cache holds an entry
    with a matching mtime, returns its symbols directly. Otherwise
    reparses and refreshes the cache. *)
let symbols_of_file path =
  match Unix.stat path with
  | exception Unix.Unix_error _ ->
    (* File vanished between enumeration and stat — drop any stale
       cache entry and return no symbols. *)
    Hashtbl.remove symbols_cache path;
    []
  | st ->
    let mtime = st.Unix.st_mtime in
    (match Hashtbl.find_opt symbols_cache path with
     | Some entry when entry.mtime = mtime -> entry.symbols
     | _ ->
       let symbols = parse_symbols path in
       Hashtbl.replace symbols_cache path { mtime; symbols };
       symbols)

(** Test/debug helper: drop the cache. Not called by the live LSP
    path but lets regression tests assert "cache miss reparses." *)
let clear_cache () = Hashtbl.clear symbols_cache

(* ── Query matching ──────────────────────────────────────────────── *)

(** Case-insensitive contains. Matches VSCode's typical
    workspace-symbol query semantics: empty query returns
    everything, otherwise filters to symbols whose name contains
    the query string. *)
let matches query name =
  if query = "" then true
  else
    let q = String.lowercase_ascii query in
    let n = String.lowercase_ascii name in
    let qn = String.length q in
    let nn = String.length n in
    if qn > nn then false
    else
      let rec scan i =
        if i + qn > nn then false
        else if String.sub n i qn = q then true
        else scan (i + 1)
      in
      scan 0

(* ── Public entry ────────────────────────────────────────────────── *)

(** Find every symbol matching [query] across the workspace.
    Returns [[]] when no workspace root is known. Capped at 256
    results to keep the JSON-RPC payload bounded. *)
let workspace_symbols ?(limit = 256) ~root query =
  match root with
  | None -> []
  | Some root_dir ->
    let files = find_source_files root_dir in
    let all =
      List.concat_map symbols_of_file files
      |> List.filter (fun (s : SymbolInformation.t) -> matches query s.name)
    in
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | x :: rest -> x :: take (n - 1) rest
    in
    take limit all
