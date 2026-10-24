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

(** Get file modification time, or [None] when the file cannot be
    statted. A failed stat is not a time (CORRECTNESS-2): the old 0.0
    sentinel compared equal to itself, so bytes read while [stat] was
    failing were stored under 0.0 and served from the cache on the next
    failed stat — and a real on-disk 0.0 mtime collided with the same
    sentinel. *)
let get_mtime path =
  try Some (Unix.stat path).Unix.st_mtime
  with Unix.Unix_error _ -> None

(** Read a whole file; the caller owns caching decisions. The channel
    closes on every path (RESOURCE-2: the old straight-line sequence
    skipped [close_in] when [really_input_string] raised — e.g. a file
    truncated after sizing — leaking the descriptor and poisoning the
    next retry with the same failure). *)
let read_whole path =
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

(** Read file with caching *)
let read_file_cached cache path =
  match get_mtime path with
  | None ->
      (* Unstattable: read through without caching. Storing anything
         under a sentinel here would let the next failed stat hit it. *)
      read_whole path
  | Some current_mtime -> (
      match StringMap.find_opt path cache.copybook_cache with
      | Some entry when entry.mtime = current_mtime ->
          (* Cache hit with valid mtime *)
          entry.content
      | _ ->
          (* Cache miss or stale entry *)
          let content = read_whole path in

          (* Update cache *)
          cache.copybook_cache <- StringMap.add path
            { content; mtime = current_mtime }
            cache.copybook_cache;

          content)

(** Clear all caches *)
let clear cache =
  cache.copybook_cache <- StringMap.empty

(** Get cache statistics *)
let stats cache =
  let copybook_count = StringMap.cardinal cache.copybook_cache in
  Printf.sprintf "Copybook cache: %d entries" copybook_count
