let max_raw_size = 1024 * 1024
let max_token_size = 4096
let max_roots = 64
let max_cases = 4096
let max_routes = 4096
let max_bindings = 16384
let max_path_depth = 64

type case_class = [ `Positive | `Negative | `Invalid ]
type slot_kind = Case_source | Root_relative_file | Whole_tokens | Private_output
type artifact_kind =
  | Uplc
  | Compact_uplc
  | Source_map
  | Fingerprint
  | Blueprint
  | Flat
  | Double_cbor

type exit_disposition = Success | Controlled_reject | Evidence_error

type root_id = Root_id of string
type case_id = Case_id of string
type route_id = Route_id of string
type slot_id = Slot_id of string

let root_id_text (Root_id value) = value
let case_id_text (Case_id value) = value
let route_id_text (Route_id value) = value
let slot_id_text (Slot_id value) = value

module type AUTHORITY = sig
  type profile_id
  type authority
  type slot
  type binding
  type invocation

  val profile_id_of_string : string -> profile_id option
  val profile_id_to_string : profile_id -> string
  val lookup : profile_id -> authority option
  val source_suffix : authority -> string
  val accepts_case_class : authority -> case_class -> bool
  val slots : authority -> slot array
  val profile_digest : authority -> string
  val slot_id : slot -> slot_id option
  val slot_kind : slot -> slot_kind option
  val slot_output_kind : slot -> artifact_kind option
  val slot_cardinality : slot -> int
  val output_leaf : slot -> string option
  val classify_exit : authority -> int -> exit_disposition
  val executable_token : authority -> string
  val case_source_binding : slot -> string -> binding option
  val root_file_binding : slot -> string -> binding option
  val whole_tokens_binding : slot -> string array -> binding option
  val private_output_binding : slot -> route_cwd:string -> argv_token:string ->
    absolute_path:string -> binding option
  val instantiate : authority -> case_class -> binding array -> invocation option
  val invocation_argv : invocation -> string array
  val invocation_cwd : invocation -> string option
end

type error = { code : string; location : string; detail : string }

let error code location detail = Error { code; location; detail }

(* M20: error formatting, protection, and result-bind plumbing are shared
   with the D2/D3 cores through Driver_common.  D1 keeps the bounded
   protection surface: unexpected exceptions propagate. *)
module Error_kit = Driver_common.Make_error_kit (struct
  type nonrec error = error

  let make code location detail = { code; location; detail }
  let location value = value.location
  let detail value = value.detail
end)

let error_code value = value.code
let error_location value = value.location
let error_message = Error_kit.message
let ( let* ) = Error_kit.let_star
let protect = Error_kit.protect

let valid_utf8_string value =
  let length = String.length value in
  let continuation index =
    index < length && Char.code value.[index] land 0xc0 = 0x80
  in
  let rec loop index =
    if index = length then true
    else
      let byte = Char.code value.[index] in
      if byte < 0x80 then loop (index + 1)
      else if byte >= 0xc2 && byte <= 0xdf && continuation (index + 1) then
        loop (index + 2)
      else if byte = 0xe0 && index + 2 < length
              && Char.code value.[index + 1] >= 0xa0
              && Char.code value.[index + 1] <= 0xbf
              && continuation (index + 2) then loop (index + 3)
      else if byte >= 0xe1 && byte <= 0xec && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then
        loop (index + 3)
      else if byte = 0xed && index + 2 < length
              && Char.code value.[index + 1] >= 0x80
              && Char.code value.[index + 1] <= 0x9f
              && continuation (index + 2) then loop (index + 3)
      else if byte >= 0xee && byte <= 0xef && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then
        loop (index + 3)
      else if byte = 0xf0 && index + 3 < length
              && Char.code value.[index + 1] >= 0x90
              && Char.code value.[index + 1] <= 0xbf
              && continuation (index + 2) && continuation (index + 3) then
        loop (index + 4)
      else if byte >= 0xf1 && byte <= 0xf3 && index + 3 < length
              && continuation (index + 1) && continuation (index + 2)
              && continuation (index + 3) then loop (index + 4)
      else if byte = 0xf4 && index + 3 < length
              && Char.code value.[index + 1] >= 0x80
              && Char.code value.[index + 1] <= 0x8f
              && continuation (index + 2) && continuation (index + 3) then
        loop (index + 4)
      else false
  in
  loop 0

let has_control value =
  let found = ref false in
  String.iter (fun character ->
      let code = Char.code character in
      if code < 0x20 || code = 0x7f then found := true) value;
  !found

let is_id value =
  let length = String.length value in
  length > 0 && length <= 128 && not (has_control value)
  && let valid character =
       match character with
       | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '.' | '_' | '-' -> true
       | _ -> false
     in
     String.for_all valid value
  && (match value.[0] with '.' | '-' -> false | _ -> true)

let is_suffix value =
  let length = String.length value in
  length >= 2 && length <= 32 && value.[0] = '.'
  && String.for_all (function
      | 'a' .. 'z' | '0' .. '9' | '_' | '-' -> true
      | _ -> false) (String.sub value 1 (length - 1))

let is_sha256_hex value =
  String.length value = 64
  && String.for_all (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false) value

let canonical_uint value =
  let length = String.length value in
  if length = 0 || (length > 1 && value.[0] = '0')
     || not (String.for_all (function '0' .. '9' -> true | _ -> false) value)
  then None
  else try Some (int_of_string value) with Failure _ -> None

let split_path value = String.split_on_char '/' value

let canonical_relative_path value =
  value <> "" && value.[0] <> '/' && value.[String.length value - 1] <> '/'
  && not (has_control value)
  && let components = split_path value in
     List.length components <= max_path_depth
     && List.for_all (fun part -> part <> "" && part <> "." && part <> "..") components

let canonical_absolute_path value =
  String.length value > 1 && value.[0] = '/'
  && value.[String.length value - 1] <> '/' && not (has_control value)
  && let components = List.tl (split_path value) in
     List.length components <= max_path_depth
     && List.for_all (fun part -> part <> "" && part <> "." && part <> "..") components

let ends_with value suffix =
  let value_length = String.length value and suffix_length = String.length suffix in
  value_length >= suffix_length
  && String.equal (String.sub value (value_length - suffix_length) suffix_length) suffix

type basis = Cwd_relative | Absolute
type root_kind = Discover of string | Input
type root = { root_id : root_id; basis : basis; logical_path : string;
              physical_path : string; root_kind : root_kind }
type manifest_case = { case_id : case_id; case_class : case_class;
                       discover_root_id : root_id; source_relative : string }
type 'profile_id route = { route_id : route_id; route_case_id : case_id;
                           profile_id : 'profile_id; profile_text : string }
type file_binding = { file_route_id : route_id; file_slot_id : slot_id;
                      input_root_id : root_id; input_relative : string }
type arg_binding = { arg_route_id : route_id; arg_slot_id : slot_id;
                     ordinal : int; token : string }

type 'profile_id manifest = {
  roots : root list;
  cases : manifest_case list;
  routes : 'profile_id route list;
  file_bindings : file_binding list;
  arg_bindings : arg_binding list;
}

let tokenize raw =
  let length = Bytes.length raw in
  if length = 0 then error "empty-manifest" "$" "manifest is empty"
  else if length > max_raw_size then error "manifest-too-large" "$" "manifest exceeds 1 MiB"
  else if Bytes.get raw (length - 1) <> '\000' then
    error "missing-terminal-nul" "$" "manifest must end in exactly one NUL"
  else if length > 1 && Bytes.get raw (length - 2) = '\000' then
    error "double-terminal-nul" "$" "manifest has an extra terminal NUL"
  else
    let rec loop start index reversed =
      if index = length then Ok (List.rev reversed)
      else if Bytes.get raw index = '\000' then
        let token = Bytes.sub_string raw start (index - start) in
        if String.length token > max_token_size then
          error "token-too-large" (Printf.sprintf "token[%d]" (List.length reversed))
            "manifest token exceeds 4 KiB"
        else if not (valid_utf8_string token) then
          error "invalid-utf8" (Printf.sprintf "token[%d]" (List.length reversed))
            "token is not valid UTF-8"
        else loop (index + 1) (index + 1) (token :: reversed)
      else loop start (index + 1) reversed
    in
    let* tokens = loop 0 0 [] in
    match tokens with
    | first :: _ when String.length first >= 3
                      && first.[0] = '\239' && first.[1] = '\187' && first.[2] = '\191' ->
        error "byte-order-mark" "token[0]" "UTF-8 BOM is not allowed"
    | _ -> Ok tokens

let basis_of_string location = function
  | "cwd-relative" -> Ok Cwd_relative
  | "absolute" -> Ok Absolute
  | _ -> error "unknown-path-basis" location "expected cwd-relative or absolute"

let class_of_string location = function
  | "positive" -> Ok `Positive
  | "negative" -> Ok `Negative
  | "invalid" -> Ok `Invalid
  | _ -> error "unknown-case-class" location "unknown case class"

let require_id wrap code location value =
  if is_id value then Ok (wrap value)
  else error code location "invalid bounded identifier"

let require_root_id = require_id (fun value -> Root_id value)
let require_case_id = require_id (fun value -> Case_id value)
let require_route_id = require_id (fun value -> Route_id value)
let require_slot_id = require_id (fun value -> Slot_id value)

let resolve_root_path ~cwd ~basis ~location value =
  match basis with
  | Cwd_relative ->
      if canonical_relative_path value then Ok (Filename.concat cwd value)
      else error "path-basis-mismatch" location "cwd-relative path is not canonical relative"
  | Absolute ->
      if canonical_absolute_path value then Ok value
      else error "path-basis-mismatch" location "absolute path is not canonical absolute"

let parse_manifest (type profile_id)
    (module A : AUTHORITY with type profile_id = profile_id) ~cwd raw =
  let* tokens = tokenize raw in
  match tokens with
  | magic :: version :: count_text :: rest ->
      if not (String.equal magic "cabol.family.driver-manifest") then
        error "invalid-magic" "token[0]" "invalid driver manifest magic"
      else if not (String.equal version "1") then
        error "unsupported-version" "token[1]" "unsupported driver manifest version"
      else
        let* record_count =
          match canonical_uint count_text with
          | Some value -> Ok value
          | None -> error "noncanonical-record-count" "token[2]" "record count is not canonical"
        in
        let max_records = max_roots + max_cases + max_routes + max_bindings in
        let* () =
          if record_count > max_records then
            error "record-count-too-large" "token[2]" "record count exceeds all record caps"
          else Ok ()
        in
        let roots = ref [] and cases = ref [] and routes = ref [] in
        let file_bindings = ref [] and arg_bindings = ref [] in
        let root_count = ref 0 and case_count = ref 0 and route_count = ref 0
        and binding_count = ref 0 in
        let bounded_increment counter maximum code location detail =
          if !counter = maximum then error code location detail
          else begin incr counter; Ok () end
        in
        let seen_roots = Hashtbl.create 16 and seen_cases = Hashtbl.create 64
        and seen_routes = Hashtbl.create 64 and seen_bindings = Hashtbl.create 128 in
        let order_key = ref None in
        let check_order location key =
          match !order_key with
          | Some old when String.compare old key >= 0 ->
              error "noncanonical-record-order" location "records are not in canonical order"
          | _ -> order_key := Some key; Ok ()
        in
        let arity = function
          | "discover-root" -> Some 4 | "input-root" -> Some 3
          | "case" -> Some 4 | "route" -> Some 3
          | "file-binding" -> Some 4 | "arg-binding" -> Some 4
          | _ -> None
        in
        let rec take count values reversed =
          if count = 0 then Some (List.rev reversed, values)
          else match values with [] -> None | head :: tail -> take (count - 1) tail (head :: reversed)
        in
        let rec records index remaining seen =
          if seen = record_count then
            if remaining = [] then Ok ()
            else error "trailing-token" (Printf.sprintf "record[%d]" seen) "tokens follow declared records"
          else
            match remaining with
            | [] -> error "record-count-mismatch" "$" "fewer records than declared"
            | tag :: tail ->
                let location = Printf.sprintf "record[%d]" seen in
                (match arity tag with
                 | None -> error "unknown-record-tag" location ("unknown record tag " ^ tag)
                 | Some field_count ->
                     match take field_count tail [] with
                     | None -> error "wrong-record-arity" location "truncated manifest record"
                     | Some (fields, rest) ->
                         let* () =
                           match tag, fields with
                           | "discover-root", [id; basis_text; path; suffix] ->
                               let* id = require_root_id "invalid-root-id" (location ^ ".root-id") id in
                               if Hashtbl.mem seen_roots id then error "duplicate-root" location (root_id_text id)
                               else if not (is_suffix suffix) then error "invalid-source-suffix" location suffix
                               else
                                 let* basis = basis_of_string (location ^ ".basis") basis_text in
                                 let* physical_path = resolve_root_path ~cwd ~basis ~location:(location ^ ".path") path in
                                 let* () = check_order location ("0\000" ^ root_id_text id) in
                                 let* () = bounded_increment root_count max_roots "too-many-roots"
                                     location "root cap exceeded" in
                                 Hashtbl.add seen_roots id (Discover suffix);
                                 roots := { root_id=id; basis; logical_path=path; physical_path;
                                            root_kind=Discover suffix } :: !roots;
                                 Ok ()
                           | "input-root", [id; basis_text; path] ->
                               let* id = require_root_id "invalid-root-id" (location ^ ".root-id") id in
                               if Hashtbl.mem seen_roots id then error "duplicate-root" location (root_id_text id)
                               else
                                 let* basis = basis_of_string (location ^ ".basis") basis_text in
                                 let* physical_path = resolve_root_path ~cwd ~basis ~location:(location ^ ".path") path in
                                 let* () = check_order location ("0\000" ^ root_id_text id) in
                                 let* () = bounded_increment root_count max_roots "too-many-roots"
                                     location "root cap exceeded" in
                                 Hashtbl.add seen_roots id Input;
                                 roots := { root_id=id; basis; logical_path=path; physical_path;
                                            root_kind=Input } :: !roots;
                                 Ok ()
                           | "case", [id; class_text; root_id; source] ->
                               let* id = require_case_id "invalid-case-id" (location ^ ".case-id") id in
                               let* root_id = require_root_id "invalid-root-id" (location ^ ".root-id") root_id in
                               if Hashtbl.mem seen_cases id then error "duplicate-case" location (case_id_text id)
                               else if not (Hashtbl.mem seen_roots root_id) then
                                 error "unknown-root" location (root_id_text root_id)
                               else if Hashtbl.find seen_roots root_id = Input then
                                 error "case-root-not-discover" location (root_id_text root_id)
                               else if not (canonical_relative_path source) then error "invalid-relative-path" location source
                               else if match Hashtbl.find seen_roots root_id with
                                   | Discover suffix -> not (ends_with source suffix)
                                   | Input -> false
                               then error "case-source-suffix-mismatch" location source
                               else
                                 let* case_class = class_of_string (location ^ ".class") class_text in
                                 let* () = check_order location ("1\000" ^ case_id_text id) in
                                 let* () = bounded_increment case_count max_cases "too-many-cases"
                                     location "case cap exceeded" in
                                 Hashtbl.add seen_cases id ();
                                 cases := { case_id=id; case_class; discover_root_id=root_id;
                                            source_relative=source } :: !cases;
                                 Ok ()
                           | "route", [id; case_id; profile_text] ->
                               let* id = require_route_id "invalid-route-id" (location ^ ".route-id") id in
                               let* case_id = require_case_id "invalid-case-id" (location ^ ".case-id") case_id in
                               if Hashtbl.mem seen_routes id then error "duplicate-route" location (route_id_text id)
                               else if not (Hashtbl.mem seen_cases case_id) then
                                 error "unknown-case" location (case_id_text case_id)
                               else
                                 let* profile_id =
                                   match A.profile_id_of_string profile_text with
                                   | Some value -> Ok value
                                   | None -> error "invalid-route-profile-id" location profile_text
                                 in
                                 let* () =
                                   if String.equal (A.profile_id_to_string profile_id) profile_text then Ok ()
                                   else error "noncanonical-route-profile-id" location profile_text
                                 in
                                 let* () = check_order location ("2\000" ^ route_id_text id) in
                                 let* () = bounded_increment route_count max_routes "too-many-routes"
                                     location "route cap exceeded" in
                                 Hashtbl.add seen_routes id ();
                                 routes := { route_id=id; route_case_id=case_id; profile_id; profile_text } :: !routes;
                                 Ok ()
                           | "file-binding", [route_id; slot_id; root_id; path] ->
                               let* route_id = require_route_id "invalid-route-id" location route_id in
                               let* slot_id = require_slot_id "invalid-slot-id" location slot_id in
                               let* root_id = require_root_id "invalid-root-id" location root_id in
                               if not (Hashtbl.mem seen_routes route_id) then
                                 error "unknown-route" location (route_id_text route_id)
                               else if not (Hashtbl.mem seen_roots root_id) then
                                 error "unknown-root" location (root_id_text root_id)
                               else if Hashtbl.find seen_roots root_id <> Input then
                                 error "file-binding-not-input-root" location (root_id_text root_id)
                               else if not (canonical_relative_path path) then error "invalid-relative-path" location path
                               else
                                 let key = route_id_text route_id ^ "\000" ^ slot_id_text slot_id
                                           ^ "\000" ^ Printf.sprintf "%020d" 0 in
                                 if Hashtbl.mem seen_bindings key then error "duplicate-binding" location key
                                 else let* () = check_order location ("3\000" ^ key) in
                                   let* () = bounded_increment binding_count max_bindings "too-many-bindings"
                                       location "binding cap exceeded" in
                                   Hashtbl.add seen_bindings key ();
                                   file_bindings := { file_route_id=route_id; file_slot_id=slot_id;
                                                      input_root_id=root_id; input_relative=path } :: !file_bindings;
                                   Ok ()
                           | "arg-binding", [route_id; slot_id; ordinal_text; token] ->
                               let* route_id = require_route_id "invalid-route-id" location route_id in
                               let* slot_id = require_slot_id "invalid-slot-id" location slot_id in
                               if not (Hashtbl.mem seen_routes route_id) then
                                 error "unknown-route" location (route_id_text route_id)
                               else
                                 let* ordinal = match canonical_uint ordinal_text with
                                   | Some value -> Ok value
                                   | None -> error "noncanonical-ordinal" location ordinal_text in
                                 let key = route_id_text route_id ^ "\000" ^ slot_id_text slot_id ^ "\000"
                                           ^ Printf.sprintf "%020d" ordinal in
                                 if Hashtbl.mem seen_bindings key then error "duplicate-binding" location key
                                 else let* () = check_order location ("3\000" ^ key) in
                                   let* () = bounded_increment binding_count max_bindings "too-many-bindings"
                                       location "binding cap exceeded" in
                                   Hashtbl.add seen_bindings key ();
                                   arg_bindings := { arg_route_id=route_id; arg_slot_id=slot_id;
                                                     ordinal; token } :: !arg_bindings;
                                   Ok ()
                           | _ -> error "wrong-record-arity" location "record arity does not match tag"
                         in
                         records (index + field_count + 1) rest (seen + 1))
        in
        let* () = records 3 rest 0 in
        if List.length !roots > max_roots then error "too-many-roots" "$" "root cap exceeded"
        else if List.length !cases > max_cases then error "too-many-cases" "$" "case cap exceeded"
        else if List.length !routes > max_routes then error "too-many-routes" "$" "route cap exceeded"
        else if List.length !file_bindings + List.length !arg_bindings > max_bindings then
          error "too-many-bindings" "$" "binding cap exceeded"
        else Ok { roots=List.rev !roots; cases=List.rev !cases; routes=List.rev !routes;
                  file_bindings=List.rev !file_bindings; arg_bindings=List.rev !arg_bindings }
  | _ -> error "truncated-prefix" "$" "manifest prefix is incomplete"

type snapshot = {
  physical : string;
  logical : string;
  dev : int;
  ino : int;
  perm : int;
  nlink : int;
  uid : int;
  gid : int;
  kind : Unix.file_kind;
  size : int;
  mtime : float;
  ctime : float;
  digest : string;
  content : bytes;
}

let same_file_stats left right =
  left.Unix.st_dev = right.Unix.st_dev && left.st_ino = right.st_ino
  && left.st_kind = right.st_kind && left.st_perm = right.st_perm
  && left.st_nlink = right.st_nlink && left.st_uid = right.st_uid
  && left.st_gid = right.st_gid
  && left.st_size = right.st_size && left.st_mtime = right.st_mtime
  && left.st_ctime = right.st_ctime

let read_snapshot ?max_size ~logical physical =
  let* before = protect "snapshot-lstat-failed" logical (fun () -> Unix.lstat physical) in
  if before.st_kind <> Unix.S_REG then error "non-regular-file" logical "expected a regular file"
  else if Option.fold ~none:false ~some:(fun maximum -> before.st_size > maximum) max_size then
    error "manifest-too-large" logical "manifest exceeds 1 MiB"
  else
    let* descriptor = protect "snapshot-open-failed" logical
        (fun () -> Unix.openfile physical [Unix.O_RDONLY; Unix.O_CLOEXEC] 0) in
    let result =
      let* opened = protect "snapshot-fstat-failed" logical (fun () -> Unix.fstat descriptor) in
      if not (same_file_stats before opened) then error "snapshot-replaced" logical "file changed while opening"
      else
        let bytes = Bytes.create opened.st_size in
        let rec read offset =
          if offset = Bytes.length bytes then Ok ()
          else
            let* count = protect "snapshot-read-failed" logical
                (fun () -> Unix.read descriptor bytes offset (Bytes.length bytes - offset)) in
            if count = 0 then error "snapshot-short-read" logical "file shrank while reading"
            else read (offset + count)
        in
        let* () = read 0 in
        let probe = Bytes.create 1 in
        let* extra = protect "snapshot-read-failed" logical (fun () -> Unix.read descriptor probe 0 1) in
        if extra <> 0 then error "snapshot-long-read" logical "file grew while reading"
        else
          let* after = protect "snapshot-fstat-failed" logical (fun () -> Unix.fstat descriptor) in
          if not (same_file_stats opened after) then error "snapshot-changed" logical "file changed while reading"
          else Ok { physical; logical; dev=after.st_dev; ino=after.st_ino;
                    perm=after.st_perm; nlink=after.st_nlink; uid=after.st_uid;
                    gid=after.st_gid; kind=after.st_kind;
                    size=after.st_size; mtime=after.st_mtime; ctime=after.st_ctime;
                    digest=Cabol_common.Sha256.hex_bytes bytes;
                    content=Bytes.copy bytes }
    in
    let close_result = protect "snapshot-close-failed" logical (fun () -> Unix.close descriptor) in
    (match result with
     | Error _ as value ->
         (match close_result with Ok () -> value | Error _ as close_error -> close_error)
     | Ok value ->
         let* () = close_result in
         Ok value)

let snapshot_equal left right =
  String.equal left.physical right.physical && String.equal left.logical right.logical
  && left.dev = right.dev && left.ino = right.ino && left.perm = right.perm
  && left.nlink = right.nlink && left.uid = right.uid && left.gid = right.gid
  && left.kind = right.kind && left.size = right.size
  && left.mtime = right.mtime && left.ctime = right.ctime
  && String.equal left.digest right.digest && Bytes.equal left.content right.content

let ensure_no_symlink_components ~location absolute =
  let components = List.tl (split_path absolute) in
  let rec loop prefix = function
    | [] -> Ok ()
    | component :: rest ->
        let path = if String.equal prefix "/" then "/" ^ component else prefix ^ "/" ^ component in
        let* stats = protect "path-lstat-failed" location (fun () -> Unix.lstat path) in
        if stats.st_kind = Unix.S_LNK then error "symlink-path" location path
        else loop path rest
  in
  loop "/" components

let validate_directory ~location path =
  let* () = ensure_no_symlink_components ~location path in
  let* stats = protect "root-lstat-failed" location (fun () -> Unix.lstat path) in
  if stats.st_kind <> Unix.S_DIR then error "root-not-directory" location path else Ok stats

let relative_of_components components = String.concat "/" components

(* M22: structurally-guaranteed lookups raise a typed internal error with
   context instead of [assert false]/[Option.get], so a bug in the
   preceding validation is diagnosable rather than an opaque abort. *)
exception Driver_internal_error of string

let discover root =
  let suffix =
    match root.root_kind with
    | Discover suffix -> suffix
    | Input -> raise (Driver_internal_error "discover on an Input root")
  in
  let rec walk relative physical =
    let root_text = root_id_text root.root_id in
    let* directory = protect "discovery-open-failed" root_text (fun () -> Unix.opendir physical) in
    let rec read reversed =
      try
        let name = Unix.readdir directory in
        if name = "." || name = ".." then read reversed
        else if not (valid_utf8_string name) then
          error "invalid-discovery-utf8" root_text "directory entry is not UTF-8"
        else read (name :: reversed)
      with
      | End_of_file -> Ok (List.sort String.compare reversed)
      | Unix.Unix_error (kind, call, path) ->
          error "discovery-read-failed" root_text
            (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind))
    in
    let names_result = read [] in
    let close_result = protect "discovery-close-failed" root_text (fun () -> Unix.closedir directory) in
    let* names = names_result in
    let* () = close_result in
    let rec entries accumulated = function
      | [] -> Ok accumulated
      | name :: rest ->
          let components = relative @ [name] in
          let relative_path = relative_of_components components in
          let path = Filename.concat physical name in
          if List.length components > max_path_depth then
            error "path-too-deep" relative_path "discovery path exceeds 64 components"
          else
          let* stats = protect "discovery-lstat-failed" relative_path (fun () -> Unix.lstat path) in
          if stats.st_kind = Unix.S_LNK then error "symlink-in-discovery" relative_path path
          else if stats.st_kind = Unix.S_DIR then
            if ends_with name suffix then error "matching-source-not-regular" relative_path path
            else let* nested = walk components path in entries (nested @ accumulated) rest
          else if stats.st_kind = Unix.S_REG then
            if ends_with name suffix then entries (relative_path :: accumulated) rest
            else entries accumulated rest
          else if ends_with name suffix then error "matching-source-not-regular" relative_path path
          else entries accumulated rest
    in
    entries [] names
  in
  let* files = walk [] root.physical_path in
  Ok (List.sort String.compare files)

let is_prefix_path left right =
  String.equal left right
  || let prefix = left ^ "/" in
     String.length right > String.length prefix
     && String.equal (String.sub right 0 (String.length prefix)) prefix

type root_identity = {
  path : string;
  dev : int;
  ino : int;
  uid : int;
  gid : int;
  perm : int;
}

let root_identity path stats =
  { path; dev=stats.Unix.st_dev; ino=stats.st_ino; uid=stats.st_uid;
    gid=stats.st_gid; perm=stats.st_perm }

let same_root identity stats =
  stats.Unix.st_kind = Unix.S_DIR && identity.dev = stats.st_dev
  && identity.ino = stats.st_ino && identity.uid = stats.st_uid
  && identity.gid = stats.st_gid
  && identity.perm = stats.st_perm && stats.st_perm land 0o777 = 0o700

let same_created_directory identity stats =
  stats.Unix.st_kind = Unix.S_DIR && identity.dev = stats.st_dev
  && identity.ino = stats.st_ino && identity.uid = stats.st_uid
  && identity.gid = stats.st_gid

let directory_empty code identity =
  protect code identity.path (fun () ->
      let directory = Unix.opendir identity.path in
      Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
          let rec read () =
            try
              let name = Unix.readdir directory in
              if name = "." || name = ".." then read () else false
            with End_of_file -> true
          in
          read ()))

let remove_empty_identity identity =
  let* stats = protect "artifact-cleanup-lstat-failed" identity.path
      (fun () -> Unix.lstat identity.path) in
  if not (same_root identity stats) then
    error "artifact-cleanup-residue" identity.path "created directory identity changed"
  else
    let* empty = directory_empty "artifact-cleanup-read-failed" identity in
    if not empty then
      error "artifact-cleanup-residue" identity.path "created directory is not empty"
    else protect "artifact-cleanup-remove-failed" identity.path
        (fun () -> Unix.rmdir identity.path)

let remove_empty_created_directory identity =
  let* stats = protect "artifact-cleanup-lstat-failed" identity.path
      (fun () -> Unix.lstat identity.path) in
  if not (same_created_directory identity stats) then
    error "artifact-cleanup-residue" identity.path "created directory identity changed"
  else
    let* empty = directory_empty "artifact-cleanup-read-failed" identity in
    if not empty then
      error "artifact-cleanup-residue" identity.path "created directory is not empty"
    else protect "artifact-cleanup-remove-failed" identity.path
        (fun () -> Unix.rmdir identity.path)

let cleanup_private_layout root_identity route_identities =
  let rec routes = function
    | [] -> remove_empty_identity root_identity
    | identity :: rest ->
        let* () = remove_empty_identity identity in
        routes rest
  in
  routes (List.rev route_identities)

let random_hex () =
  protect "artifact-random-failed" "artifact-parent" (fun () ->
      let bytes = Bytes.create 16 in
      let descriptor = Unix.openfile "/dev/urandom" [Unix.O_RDONLY; Unix.O_CLOEXEC] 0 in
      let rec read offset =
        if offset < Bytes.length bytes then
          let count = Unix.read descriptor bytes offset (Bytes.length bytes - offset) in
          if count = 0 then raise (Sys_error "short read from /dev/urandom")
          else read (offset + count)
      in
      Fun.protect ~finally:(fun () -> Unix.close descriptor) (fun () -> read 0);
      let hex = "0123456789abcdef" and buffer = Buffer.create 32 in
      Bytes.iter (fun byte ->
          let code = Char.code byte in
          Buffer.add_char buffer hex.[code lsr 4];
          Buffer.add_char buffer hex.[code land 15]) bytes;
      Buffer.contents buffer)

let reserve_root ?(nonce=(fun _ -> None))
    ?(after_root_create=(fun _ -> ()))
    ?(before_route_create=(fun _ _ -> ())) parent route_ids =
  let* _parent_stats = validate_directory ~location:"artifact-parent" parent in
    let rec create attempt attempts =
      if attempts = 0 then error "artifact-root-collision" "artifact-parent" "unique reservation attempts exhausted"
      else
        let* nonce_value = match nonce attempt with
          | None -> random_hex ()
          | Some value when String.length value = 32
                            && String.for_all (function
                                 | '0' .. '9' | 'a' .. 'f' -> true | _ -> false) value -> Ok value
          | Some _ -> error "artifact-random-failed" "artifact-parent"
                        "injected reservation nonce is invalid" in
        let candidate = Filename.concat parent ("cabol-family-" ^ nonce_value) in
        try Unix.mkdir candidate 0o700; Ok candidate with
        | Unix.Unix_error (Unix.EEXIST, _, _) -> create (attempt + 1) (attempts - 1)
        | Unix.Unix_error ((Unix.EACCES | Unix.EPERM | Unix.EROFS), _, _) ->
            error "artifact-parent-unwritable" "artifact-parent" parent
        | Unix.Unix_error (kind, call, path) ->
            error "artifact-root-create-failed" "artifact-parent"
              (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind))
    in
    let* root = create 0 64 in
    match protect "artifact-root-lstat-failed" "artifact-root" (fun () -> Unix.lstat root) with
    | Error primary ->
        error "artifact-cleanup-residue" root
          ("could not verify created root after " ^ error_message primary)
    | Ok stats ->
        let identity = root_identity root stats in
        let cleanup_root primary =
          match remove_empty_created_directory identity with
          | Ok () -> Error primary
          | Error cleanup_error ->
              error "artifact-cleanup-residue" root
                (error_message primary ^ "; " ^ error_message cleanup_error)
        in
        (match protect "artifact-root-create-hook-failed" "artifact-root"
                 (fun () -> after_root_create root) with
         | Error primary -> cleanup_root primary
         | Ok () ->
          match protect "artifact-root-lstat-failed" "artifact-root"
                  (fun () -> Unix.lstat root) with
          | Error primary ->
              error "artifact-cleanup-residue" root
                ("could not verify created root after " ^ error_message primary)
          | Ok checked when not (same_root identity checked) ->
              cleanup_root
                { code="artifact-root-identity"; location="artifact-root";
                  detail=root }
          | Ok _ ->
        let created = ref [] in
        let rec make_routes identities = function
          | [] -> Ok (List.rev identities)
          | route_id :: rest ->
              let path = Filename.concat root route_id in
              let* () = protect "artifact-route-create-hook-failed" route_id
                  (fun () -> before_route_create root route_id) in
              let* () = protect "artifact-route-create-failed" route_id (fun () -> Unix.mkdir path 0o700) in
              let* route_stats = protect "artifact-route-lstat-failed" route_id (fun () -> Unix.lstat path) in
              let route_identity = root_identity path route_stats in
              if not (same_root route_identity route_stats) then
                error "artifact-route-identity" route_id path
              else begin
                created := route_identity :: !created;
                make_routes (route_identity :: identities) rest
              end
        in
        (match make_routes [] route_ids with
         | Ok route_identities -> Ok (root, identity, route_identities)
         | Error primary ->
             match cleanup_private_layout identity !created with
             | Ok () -> Error primary
             | Error cleanup_error ->
                 error "artifact-cleanup-residue" root
                   (error_message primary ^ "; " ^ error_message cleanup_error)))

type hooks = {
  after_snapshot : unit -> unit;
  reservation_nonce : int -> string option;
  after_root_create : string -> unit;
  before_route_create : string -> string -> unit;
  after_reserve : string -> unit;
  after_executable_resolve : string -> unit;
  before_revalidate : unit -> unit;
}

let no_hooks = {
  after_snapshot=(fun () -> ());
  reservation_nonce=(fun _ -> None);
  after_root_create=(fun _ -> ());
  before_route_create=(fun _ _ -> ());
  after_reserve=(fun _ -> ());
  after_executable_resolve=(fun _ -> ());
  before_revalidate=(fun () -> ());
}

module Make (A : AUTHORITY) = struct
  type nonrec error = error
  type nonrec artifact_kind = artifact_kind
  let error_code = error_code
  let error_location = error_location
  let error_message = error_message

  type entry = {
    entry_route_id : route_id;
    entry_case_id : case_id;
    entry_case_class : case_class;
    entry_profile_id : A.profile_id;
    entry_accepted_authority : A.authority;
    entry_profile_digest : string;
    entry_bare_argv : string array;
    entry_resolved_executable : string;
    entry_argv : string array;
    entry_cwd : string;
    entry_logical_source : string;
    entry_source_path : string;
    entry_artifact_directory : string;
    entry_outputs : (artifact_kind * string) array;
  }

  type plan = {
    plan_entries : entry list;
    artifact_root : string;
    root_identity : root_identity;
    route_identities : root_identity list;
    manifest_snapshot : snapshot;
    file_snapshots : snapshot list;
    discover_roots : root list;
    expected_inventory : (root_id * string list) list;
    invocation_directory : string;
    hooks : hooks;
    mutable released : bool;
  }

  let find_root manifest id = List.find_opt (fun root -> root.root_id = id) manifest.roots
  let find_case manifest id = List.find_opt (fun item -> item.case_id = id) manifest.cases

  let check_roots manifest =
    let rec loop identities = function
      | [] -> Ok (List.rev identities)
      | root :: rest ->
          let* stats = validate_directory ~location:(root_id_text root.root_id) root.physical_path in
          loop ((root, stats) :: identities) rest
    in
    let* identities = loop [] manifest.roots in
    let rec overlap = function
      | [] -> Ok ()
      | (left, left_stats) :: rest ->
          (match List.find_opt (fun (right, right_stats) ->
              is_prefix_path left.physical_path right.physical_path
              || is_prefix_path right.physical_path left.physical_path
              || (left_stats.Unix.st_dev = right_stats.Unix.st_dev
                  && left_stats.Unix.st_ino = right_stats.Unix.st_ino)) rest with
           | None -> overlap rest
           | Some (right, _) ->
               let both_discover = match left.root_kind, right.root_kind with
                 | Discover _, Discover _ -> true | _ -> false in
               error (if both_discover then "overlapping-discover-roots" else "overlapping-roots")
                 (root_id_text left.root_id) left.physical_path)
    in
    let* () = overlap identities in
    Ok identities

  let expected_inventory manifest root =
    manifest.cases
    |> List.filter (fun item -> item.discover_root_id = root.root_id)
    |> List.map (fun item -> item.source_relative)
    |> List.sort String.compare

  let inventory manifest =
    let discover_roots = List.filter (fun root -> match root.root_kind with Discover _ -> true | Input -> false) manifest.roots in
    let rec loop accumulated = function
      | [] -> Ok (List.rev accumulated)
      | root :: rest ->
          let expected = expected_inventory manifest root in
          let rec duplicate = function
            | left :: (right :: _ as rest) ->
                if String.equal left right then Some left else duplicate rest
            | _ -> None in
          (match duplicate expected with
           | Some path -> error "duplicate-case-source" (root_id_text root.root_id) path
           | None ->
          let* actual = discover root in
          if actual <> expected then
            let missing = List.filter (fun path -> not (List.mem path actual)) expected in
            let extra = List.filter (fun path -> not (List.mem path expected)) actual in
            if missing <> [] then error "missing-listed-source" (root_id_text root.root_id) (List.hd missing)
            else error "unlisted-matching-source" (root_id_text root.root_id) (List.hd extra)
          else loop ((root.root_id, actual) :: accumulated) rest)
    in
    loop [] discover_roots

  let snapshot_bound_files manifest =
    let rec case_files accumulated = function
      | [] -> Ok accumulated
      | item :: rest ->
          (match find_root manifest item.discover_root_id with
           | None ->
               raise (Driver_internal_error
                       (Printf.sprintf "case references unknown root %s"
                          (root_id_text item.discover_root_id)))
           | Some root ->
               let physical = Filename.concat root.physical_path item.source_relative in
               let logical = root_id_text root.root_id ^ ":" ^ item.source_relative in
               let* () = ensure_no_symlink_components ~location:logical physical in
               let* snapshot = read_snapshot ~logical physical in
               case_files (snapshot :: accumulated) rest)
    in
    let* snapshots = case_files [] manifest.cases in
    let rec input_files accumulated = function
      | [] -> Ok accumulated
      | binding :: rest ->
          (match find_root manifest binding.input_root_id with
           | Some { root_kind=Input; physical_path; _ } ->
               let physical = Filename.concat physical_path binding.input_relative in
               let logical = root_id_text binding.input_root_id ^ ":" ^ binding.input_relative in
               let* () = ensure_no_symlink_components ~location:logical physical in
               let* snapshot = read_snapshot ~logical physical in
               input_files (snapshot :: accumulated) rest
           | Some _ -> error "file-binding-not-input-root"
                         (route_id_text binding.file_route_id) (root_id_text binding.input_root_id)
           | None ->
               raise (Driver_internal_error
                       (Printf.sprintf "binding references unknown root %s"
                          (root_id_text binding.input_root_id))))
    in
    let* snapshots = input_files snapshots manifest.file_bindings in
    let snapshots = List.sort (fun left right -> String.compare left.logical right.logical) snapshots in
    let rec normalize accepted = function
      | [] -> Ok (List.rev accepted)
      | current :: rest ->
          (match accepted with
           | previous :: _ when String.equal previous.logical current.logical ->
               if snapshot_equal previous current then normalize accepted rest
               else error "bound-file-changed" current.logical
                      "one logical file changed between bindings"
           | _ ->
               if List.exists (fun (previous : snapshot) ->
                   previous.dev = current.dev && previous.ino = current.ino) accepted
               then error "bound-file-alias" current.logical
                      "distinct logical paths identify one physical file"
               else normalize (current :: accepted) rest)
    in
    normalize [] snapshots

  let resolve_executable ~cwd ~path_value token =
    let executable path =
      try
        let stats = Unix.stat path in
        stats.st_kind = Unix.S_REG && (Unix.access path [Unix.X_OK]; true)
      with Unix.Unix_error _ | Sys_error _ -> false
    in
    if String.contains token '/' then
      let candidate = if token.[0] = '/' then token else Filename.concat cwd token in
      if not (canonical_absolute_path candidate) then
        error "invalid-executable-path" "PATH" token
      else if executable candidate then Ok candidate
      else error "executable-not-found" "PATH" token
    else
      let entries = String.split_on_char ':' path_value in
      if List.exists (String.equal "") entries then error "empty-path-entry" "PATH" "empty PATH entry is forbidden"
      else
        let rec find = function
          | [] -> error "executable-not-found" "PATH" token
          | directory :: rest ->
              let valid = if directory.[0] = '/' then canonical_absolute_path directory
                else canonical_relative_path directory in
              if not valid then error "invalid-path-entry" "PATH" directory
              else
                let base = if directory.[0] = '/' then directory else Filename.concat cwd directory in
                let candidate = Filename.concat base token in
                if executable candidate then Ok candidate else find rest
        in
        find entries

  let validate_inputs plan =
    let* manifest_now =
      match read_snapshot ~max_size:max_raw_size
              ~logical:plan.manifest_snapshot.logical plan.manifest_snapshot.physical with
      | Ok value -> Ok value
      | Error value -> error "manifest-changed" "manifest" (error_message value)
    in
    if not (snapshot_equal plan.manifest_snapshot manifest_now) then
      error "manifest-changed" "manifest" "manifest snapshot changed"
    else
      let rec files = function
        | [] -> Ok ()
        | old :: rest ->
            let* fresh = match read_snapshot ~logical:old.logical old.physical with
              | Ok value -> Ok value
              | Error value -> error "bound-file-changed" old.logical (error_message value) in
            if snapshot_equal old fresh then files rest
            else error "bound-file-changed" old.logical "bound file snapshot changed"
      in
      let* () = files plan.file_snapshots in
      let rec inventories = function
        | [] -> Ok ()
        | root :: rest ->
            let expected = List.assoc root.root_id plan.expected_inventory in
            let* actual = discover root in
            if actual = expected then inventories rest
            else error "source-inventory-changed" (root_id_text root.root_id)
                   "source inventory changed"
      in
      inventories plan.discover_roots

  let validate_artifact_layout plan =
    let* root_stats = protect "artifact-root-lstat-failed" "artifact-root"
        (fun () -> Unix.lstat plan.artifact_root) in
    if not (same_root plan.root_identity root_stats) then
      error "artifact-root-replaced" "artifact-root" plan.artifact_root
    else
      let expected_names =
        List.map (fun item -> Filename.basename item.path) plan.route_identities
        |> List.sort String.compare in
      let* names = protect "artifact-root-read-failed" "artifact-root" (fun () ->
          let directory = Unix.opendir plan.artifact_root in
          Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
              let rec read accumulated =
                try
                  let name = Unix.readdir directory in
                  if name = "." || name = ".." then read accumulated
                  else read (name :: accumulated)
                with End_of_file -> List.sort String.compare accumulated
              in
              read [])) in
      if names <> expected_names then
        error "artifact-root-unexpected-content" "artifact-root" plan.artifact_root
      else
        let rec routes = function
          | [] -> Ok ()
          | identity :: rest ->
              let* stats = protect "artifact-route-lstat-failed" identity.path
                  (fun () -> Unix.lstat identity.path) in
              if not (same_root identity stats) then
                error "artifact-route-replaced" identity.path identity.path
              else
                let* empty = protect "artifact-route-read-failed" identity.path (fun () ->
                    let directory = Unix.opendir identity.path in
                    Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
                        let rec read () =
                          try
                            let name = Unix.readdir directory in
                            if name = "." || name = ".." then read () else false
                          with End_of_file -> true
                        in
                        read ())) in
                if not empty then
                  error "artifact-route-unexpected-content" identity.path identity.path
                else routes rest
        in
        routes plan.route_identities

  let validate_plan plan =
    let* () = validate_inputs plan in
    validate_artifact_layout plan

  let prepare_internal ?(hooks=no_hooks) ~cwd ~path_value ~manifest_path ~artifact_parent () =
    let* cwd = protect "invocation-cwd-failed" "cwd" (fun () -> Unix.realpath cwd) in
    let* () = if String.equal manifest_path "" then
        error "invalid-manifest-path" "manifest" "manifest path is empty" else Ok () in
    let* () = if String.equal artifact_parent "" then
        error "invalid-artifact-parent" "artifact-parent" "artifact parent is empty" else Ok () in
    let resolve_entry path = if path <> "" && path.[0] = '/' then path else Filename.concat cwd path in
    let manifest_path = resolve_entry manifest_path in
    let artifact_parent = resolve_entry artifact_parent in
    let* () = if canonical_absolute_path manifest_path then Ok () else error "invalid-manifest-path" "manifest" manifest_path in
    let* () = if canonical_absolute_path artifact_parent then Ok () else error "invalid-artifact-parent" "artifact-parent" artifact_parent in
    let* () = ensure_no_symlink_components ~location:"manifest" manifest_path in
    let* manifest_snapshot = read_snapshot ~max_size:max_raw_size ~logical:"manifest" manifest_path in
    let* manifest = parse_manifest (module A) ~cwd manifest_snapshot.content in
    let* root_stats = check_roots manifest in
    let* inventories = inventory manifest in
    let* file_snapshots = snapshot_bound_files manifest in
    let* () =
      let parent_overlaps_root (root, stats) =
        is_prefix_path root.physical_path artifact_parent
        || is_prefix_path artifact_parent root.physical_path
        || try
             let parent_stats = Unix.lstat artifact_parent in
             parent_stats.st_dev = stats.Unix.st_dev && parent_stats.st_ino = stats.st_ino
           with Unix.Unix_error _ -> false
      in
      if List.exists parent_overlaps_root root_stats then
        error "artifact-parent-overlap" "artifact-parent"
          "artifact parent overlaps a discover or input root"
      else Ok ()
    in
      let authorities = Hashtbl.create 32 in
      let rec authorize = function
        | [] -> Ok ()
        | route :: rest ->
            (match A.lookup route.profile_id with
             | None -> error "unknown-accepted-profile" (route_id_text route.route_id) route.profile_text
             | Some authority ->
                 let case =
                   match find_case manifest route.route_case_id with
                   | Some case -> case
                   | None ->
                       raise (Driver_internal_error
                               (Printf.sprintf "route references unknown case %s"
                                  (case_id_text route.route_case_id)))
                 in
                 let root =
                   match find_root manifest case.discover_root_id with
                   | Some root -> root
                   | None ->
                       raise (Driver_internal_error
                               (Printf.sprintf "case references unknown root %s"
                                  (root_id_text case.discover_root_id)))
                 in
                 let suffix =
                   match root.root_kind with
                   | Discover suffix -> suffix
                   | Input ->
                       raise (Driver_internal_error "accepted profile on an Input root")
                 in
                 if not (is_sha256_hex (A.profile_digest authority)) then
                   error "invalid-profile-digest" (route_id_text route.route_id)
                     "accepted profile has a noncanonical SHA-256"
                 else if not (String.equal suffix (A.source_suffix authority)) then
                   error "source-suffix-mismatch" (route_id_text route.route_id) suffix
                 else if not (ends_with case.source_relative suffix) then
                   error "source-suffix-mismatch" (case_id_text case.case_id) case.source_relative
                 else if not (A.accepts_case_class authority case.case_class) then
                   error "case-class-not-capable" (route_id_text route.route_id) (case_id_text case.case_id)
                 else begin
                   Hashtbl.add authorities route.route_id authority;
                   authorize rest
                 end)
      in
      let* () = authorize manifest.routes in
      hooks.after_snapshot ();
      let route_ids = List.map (fun route -> route_id_text route.route_id) manifest.routes in
      let* artifact_root, root_identity, route_identities =
        reserve_root ~nonce:hooks.reservation_nonce
          ~after_root_create:hooks.after_root_create
          ~before_route_create:hooks.before_route_create artifact_parent route_ids in
      hooks.after_reserve artifact_root;
      let cleanup primary =
        match cleanup_private_layout root_identity route_identities with
        | Ok () -> Error primary
        | Error cleanup_error ->
            error "artifact-cleanup-residue" artifact_root
              (error_message primary ^ "; " ^ error_message cleanup_error)
      in
      let executable_cache = Hashtbl.create 8 in
      let resolve_authority_executable authority =
        let token = A.executable_token authority in
        match Hashtbl.find_opt executable_cache token with
        | Some executable -> Ok executable
        | None ->
            let* executable = resolve_executable ~cwd ~path_value token in
            let* () = protect "executable-resolve-hook-failed" "PATH"
                (fun () -> hooks.after_executable_resolve token) in
            Hashtbl.add executable_cache token executable;
            Ok executable
      in
      let build_entries () =
        let rec build accumulated = function
          | [] -> Ok (List.rev accumulated)
          | route :: rest ->
              let authority = Hashtbl.find authorities route.route_id in
              let case = Option.get (find_case manifest route.route_case_id) in
              let source_root = Option.get (find_root manifest case.discover_root_id) in
              let source_path = Filename.concat source_root.physical_path case.source_relative in
              let route_text = route_id_text route.route_id in
              let route_dir = Filename.concat artifact_root route_text in
              let slots = A.slots authority in
              let* () = if Array.length slots > 32 then
                  error "too-many-profile-slots" route_text "accepted profile exceeds 32 slots"
                else Ok () in
              let known_slots = Hashtbl.create (Array.length slots) in
              let output_destinations = Hashtbl.create (Array.length slots) in
              let rec validate_slots index =
                if index = Array.length slots then Ok ()
                else
                  let slot = slots.(index) in
                  let* slot_id = match A.slot_id slot with
                    | Some value -> Ok value
                    | None -> error "invalid-profile-slot-id" route_text
                                "accepted profile has an invalid slot ID" in
                  if Hashtbl.mem known_slots slot_id then
                    error "duplicate-profile-slot" route_text (slot_id_text slot_id)
                  else
                    let* kind = match A.slot_kind slot with
                      | Some value -> Ok value
                      | None -> error "invalid-profile-slot-contract" route_text
                                  (slot_id_text slot_id) in
                    let cardinality = A.slot_cardinality slot in
                    if cardinality < 1 || cardinality > 64 then
                      error "invalid-profile-cardinality" route_text (slot_id_text slot_id)
                    else if kind <> Whole_tokens && cardinality <> 1 then
                      error "invalid-profile-cardinality" route_text (slot_id_text slot_id)
                    else
                      let* () = match kind, A.slot_output_kind slot with
                        | Private_output, Some _ -> Ok ()
                        | Private_output, None ->
                            error "invalid-profile-slot-contract" route_text
                              "output slot has no artifact kind"
                        | (Case_source | Root_relative_file | Whole_tokens), None -> Ok ()
                        | (Case_source | Root_relative_file | Whole_tokens), Some _ ->
                            error "invalid-profile-slot-contract" route_text
                              "input slot has an output artifact kind"
                      in
                      let* () = match kind with
                        | Private_output ->
                            (match A.output_leaf slot with
                             | Some leaf when canonical_relative_path leaf
                                              && not (String.contains leaf '/') ->
                                 if Hashtbl.mem output_destinations leaf then
                                   error "duplicate-output-destination" route_text leaf
                                 else begin Hashtbl.add output_destinations leaf (); Ok () end
                             | Some leaf -> error "invalid-output-leaf" route_text leaf
                             | None -> error "missing-output-leaf" route_text (slot_id_text slot_id))
                        | _ ->
                            if A.output_leaf slot = None then Ok ()
                            else error "unexpected-output-leaf" route_text (slot_id_text slot_id)
                      in
                      Hashtbl.add known_slots slot_id slot;
                      validate_slots (index + 1)
              in
              let* () = validate_slots 0 in
              let route_files = List.filter (fun item -> item.file_route_id = route.route_id) manifest.file_bindings in
              let route_args = List.filter (fun item -> item.arg_route_id = route.route_id) manifest.arg_bindings in
              let* (bindings, outputs) =
                let rec slot_bindings index reversed_bindings reversed_outputs =
                  if index = Array.length slots then
                    Ok (Array.of_list (List.rev reversed_bindings),
                        Array.of_list (List.rev reversed_outputs))
                  else
                    let slot = slots.(index) in
                    let* slot_id = match A.slot_id slot with
                      | Some value -> Ok value
                      | None -> error "invalid-profile-slot-id" route_text "accepted profile has an invalid slot ID" in
                    let slot_text = slot_id_text slot_id in
                    let fail code detail = error code (route_text ^ "." ^ slot_text) detail in
                    let* (binding, output) =
                      match A.slot_kind slot with
                      | None -> fail "invalid-profile-slot-contract" "unsupported direction/path-policy pair"
                      | Some Case_source ->
                          if List.exists (fun item -> item.file_slot_id = slot_id) route_files
                             || List.exists (fun item -> item.arg_slot_id = slot_id) route_args
                          then fail "unexpected-binding" "case source is derived from the case"
                          else (match A.case_source_binding slot source_path with Some value -> Ok (value, None) | None -> fail "binding-rejected" source_path)
                      | Some Root_relative_file ->
                          let matches = List.filter (fun item -> item.file_slot_id = slot_id) route_files in
                          if List.length matches <> A.slot_cardinality slot then fail "binding-cardinality" "wrong file binding cardinality"
                          else if List.exists (fun item -> item.arg_slot_id = slot_id) route_args then fail "unexpected-binding" "argument supplied for file slot"
                          else (match matches with
                              | [item] ->
                                  let root = Option.get (find_root manifest item.input_root_id) in
                                  let path = Filename.concat root.physical_path item.input_relative in
                                  (match A.root_file_binding slot path with Some value -> Ok (value, None) | None -> fail "binding-rejected" path)
                              | _ -> fail "unsupported-file-cardinality" "file slot cardinality must be one")
                      | Some Whole_tokens ->
                          if List.exists (fun item -> item.file_slot_id = slot_id) route_files then fail "unexpected-binding" "file supplied for token slot"
                          else
                            let matches = route_args |> List.filter (fun item -> item.arg_slot_id = slot_id)
                                          |> List.sort (fun left right -> Int.compare left.ordinal right.ordinal) in
                            let expected = A.slot_cardinality slot in
                            if List.length matches <> expected
                               || not (List.for_all2 (fun item ordinal -> item.ordinal = ordinal)
                                         matches (List.init expected Fun.id))
                            then fail "binding-cardinality" "wrong argument ordinals"
                            else let tokens = Array.of_list (List.map (fun item -> item.token) matches) in
                              (match A.whole_tokens_binding slot tokens with Some value -> Ok (value, None) | None -> fail "binding-rejected" "whole tokens rejected")
                      | Some Private_output ->
                          if List.exists (fun item -> item.file_slot_id = slot_id) route_files
                             || List.exists (fun item -> item.arg_slot_id = slot_id) route_args
                          then fail "unexpected-binding" "output path cannot come from manifest"
                          else (match A.output_leaf slot with
                              | None -> fail "missing-output-leaf" "profile output has no leaf"
                              | Some leaf when not (canonical_relative_path leaf) || String.contains leaf '/' -> fail "invalid-output-leaf" leaf
                              | Some leaf ->
                                  let path = Filename.concat route_dir leaf in
                                  (match A.private_output_binding slot ~route_cwd:route_dir ~argv_token:leaf ~absolute_path:path, A.slot_output_kind slot with
                                   | Some value, Some kind -> Ok (value, Some (kind, path))
                                   | Some _, None -> fail "invalid-profile-slot-contract" "output slot has no artifact kind"
                                   | None, _ -> fail "binding-rejected" path))
                    in
                    slot_bindings (index + 1) (binding :: reversed_bindings)
                      (match output with None -> reversed_outputs | Some output -> output :: reversed_outputs)
                in
                slot_bindings 0 [] []
              in
              let consumed_file item = Hashtbl.mem known_slots item.file_slot_id in
              let consumed_arg item = Hashtbl.mem known_slots item.arg_slot_id in
              if not (List.for_all consumed_file route_files && List.for_all consumed_arg route_args) then
                error "unknown-slot" route_text "binding references an unknown slot"
              else
                let* invocation = match A.instantiate authority case.case_class bindings with
                  | Some value -> Ok value | None -> error "profile-instantiate-rejected" route_text "R1 rejected complete bindings" in
                let accepted_cwd = A.invocation_cwd invocation in
                let* entry_cwd =
                  match accepted_cwd, Array.length outputs with
                  | None, 0 -> Ok cwd
                  | Some directory, count when count > 0 && String.equal directory route_dir -> Ok directory
                  | _ -> error "profile-cwd-mismatch" route_text "R1 cwd does not match reserved outputs"
                in
                let argv = A.invocation_argv invocation in
                if Array.length argv = 0 then error "empty-argv" route_text "R1 returned empty argv"
                else if Array.exists (fun token -> String.contains token '\000') argv then
                  error "nul-argv-token" route_text "R1 returned a NUL-containing argv token"
                else
                  let* executable = resolve_authority_executable authority in
                  if not (String.equal argv.(0) (A.executable_token authority)) then
                    error "executable-token-mismatch" route_text argv.(0)
                  else
                    let bare_argv = Array.copy argv in
                    let argv = Array.copy argv in argv.(0) <- executable;
                    let entry = { entry_route_id=route.route_id; entry_case_id=case.case_id;
                                  entry_case_class=case.case_class; entry_profile_id=route.profile_id;
                                  entry_accepted_authority=authority;
                                  entry_profile_digest=A.profile_digest authority;
                                  entry_bare_argv=bare_argv;
                                  entry_resolved_executable=executable;
                                  entry_argv=argv; entry_cwd;
                                  entry_logical_source=root_id_text case.discover_root_id ^ ":" ^ case.source_relative;
                                  entry_source_path=source_path;
                                  entry_artifact_directory=route_dir;
                                  entry_outputs=outputs } in
                    build (entry :: accumulated) rest
        in
        build [] manifest.routes
      in
      match build_entries () with
      | Error primary -> cleanup primary
      | Ok entries ->
          let plan = { plan_entries=entries; artifact_root; root_identity; route_identities;
                       manifest_snapshot; file_snapshots;
                       discover_roots=List.filter (fun root -> match root.root_kind with Discover _ -> true | Input -> false) manifest.roots;
                       expected_inventory=inventories; invocation_directory=cwd;
                       hooks; released=false } in
          (match validate_plan plan with
           | Ok () -> Ok plan
           | Error primary -> cleanup primary)

  let prepare_with_hooks ?(hooks=no_hooks) ~manifest_path ~artifact_parent () =
    let cwd = Unix.getcwd () and path_value = Option.value ~default:"" (Sys.getenv_opt "PATH") in
    prepare_internal ~hooks ~cwd ~path_value ~manifest_path ~artifact_parent ()

  let prepare ~manifest_path ~artifact_parent = prepare_with_hooks ~manifest_path ~artifact_parent ()

  let entries plan = List.map (fun entry ->
      { entry with entry_argv=Array.copy entry.entry_argv;
                   entry_bare_argv=Array.copy entry.entry_bare_argv }) plan.plan_entries
  let artifact_root plan = plan.artifact_root
  let entry_route_id entry = route_id_text entry.entry_route_id
  let entry_case_id entry = case_id_text entry.entry_case_id
  let entry_case_class entry = entry.entry_case_class
  let entry_profile_id entry = entry.entry_profile_id
  let entry_profile_digest entry = entry.entry_profile_digest
  let entry_argv entry = Array.copy entry.entry_argv
  let entry_cwd entry = entry.entry_cwd
  let entry_logical_source entry = entry.entry_logical_source
  let entry_source_path entry = entry.entry_source_path
  let entry_artifact_directory entry = entry.entry_artifact_directory
  let entry_outputs entry = Array.copy entry.entry_outputs
  let entry_classify_exit entry status = A.classify_exit entry.entry_accepted_authority status
  let invocation_directory plan = plan.invocation_directory

  let revalidate plan =
    if plan.released then error "plan-released" "artifact-root" "plan was released"
    else
      let () = plan.hooks.before_revalidate () in
      validate_plan plan

  let release_unstarted plan =
    if plan.released then error "plan-released" "artifact-root" "plan was already released"
    else
      let* () = validate_artifact_layout plan in
      let* () = cleanup_private_layout plan.root_identity plan.route_identities in
      plan.released <- true; Ok ()
end
