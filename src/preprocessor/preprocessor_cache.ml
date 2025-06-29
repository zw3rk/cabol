(** Caching module for the CABOL preprocessor
    
    This module provides caching functionality to avoid re-reading and
    re-processing copybook files multiple times. *)

module StringMap = Map.Make(String)

type cache_entry = {
  content : string;
  mtime : float;
}

type t = {
  mutable copybook_cache : cache_entry StringMap.t;
  mutable processed_cache : (string * string list, string) Hashtbl.t;
}

let create () = {
  copybook_cache = StringMap.empty;
  processed_cache = Hashtbl.create 32;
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

(** Cache key for processed content *)
let make_cache_key content seen =
  (content, seen)

(** Get cached processed content *)
let get_processed cache content seen =
  let key = make_cache_key content seen in
  Hashtbl.find_opt cache.processed_cache key

(** Store processed content in cache *)
let store_processed cache content seen result =
  let key = make_cache_key content seen in
  Hashtbl.add cache.processed_cache key result

(** Clear all caches *)
let clear cache =
  cache.copybook_cache <- StringMap.empty;
  Hashtbl.clear cache.processed_cache

(** Get cache statistics *)
let stats cache =
  let copybook_count = StringMap.cardinal cache.copybook_cache in
  let processed_count = Hashtbl.length cache.processed_cache in
  Printf.sprintf "Copybook cache: %d entries, Processed cache: %d entries"
    copybook_count processed_count