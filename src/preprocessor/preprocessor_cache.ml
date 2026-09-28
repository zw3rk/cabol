(** Caching module for the CABOL preprocessor

    This module provides caching functionality to avoid re-reading
    copybook files multiple times.

    DEF-C-13: the former processed-text cache (keyed by
    (content, seen) — later content+seen+copy_dirs) is gone. Its key
    could never be complete: the expansion also depends on which
    copybooks resolve from the cwd/copy_dirs and on their on-disk
    contents, so a stale hit silently returned expansions computed
    before a copybook edit or under different --copy-dirs. The
    mtime-validated copybook read cache below keeps the repeated-I/O
    savings; the pure string transformations are recomputed on demand. *)

module StringMap = Map.Make(String)

type cache_entry = {
  content : string;
  mtime : float;
}

type t = {
  mutable copybook_cache : cache_entry StringMap.t;
}

let create () = {
  copybook_cache = StringMap.empty;
}

(** Get file modification time *)
let get_mtime path =
  try
    let stats = Unix.stat path in
    stats.Unix.st_mtime
  with Unix.Unix_error _ -> 0.0

(** Read file with caching *)
let read_file_cached cache path =
  let current_mtime = get_mtime path in

  match StringMap.find_opt path cache.copybook_cache with
  | Some entry when entry.mtime = current_mtime ->
      (* Cache hit with valid mtime *)
      entry.content
  | _ ->
      (* Cache miss or stale entry *)
      let ic = open_in path in
      let len = in_channel_length ic in
      let content = really_input_string ic len in
      close_in ic;

      (* Update cache *)
      cache.copybook_cache <- StringMap.add path
        { content; mtime = current_mtime }
        cache.copybook_cache;

      content

(** Clear all caches *)
let clear cache =
  cache.copybook_cache <- StringMap.empty

(** Get cache statistics *)
let stats cache =
  let copybook_count = StringMap.cardinal cache.copybook_cache in
  Printf.sprintf "Copybook cache: %d entries" copybook_count
