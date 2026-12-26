(* LSP Protocol helpers and type conversions.

   M18: this module once carried ~300 lines of capability factories,
   symbol-kind mappings and response builders that no code consumed (the
   server builds capabilities and responses inline via the Linol/LSP
   libraries). Only the location-range conversion is live.

   Columns: LSP positions count UTF-16 code units; the parser counts
   UTF-8 bytes. The content-aware conversions below translate between
   the two on a single source line (astral codepoints count 2 UTF-16
   units, BMP 1). [ast_loc_to_range]/[range_of_loc] keep the legacy
   byte-passthrough for content-less synthetic locations; callers with
   document content must use [range_of_loc_in_content]. *)

open Lsp.Types

(* Decode one UTF-8 codepoint at byte offset [i] in [line]: returns
   (codepoint, byte_length). Invalid lead/continuation bytes decode as
   the byte value itself with length 1 (fail-soft, byte-preserving). *)
let decode_utf8_at line i =
  let n = String.length line in
  let b0 = Char.code line.[i] in
  if b0 < 0x80 then (b0, 1)
  else if b0 >= 0xC2 && b0 <= 0xDF && i + 1 < n then
    let b1 = Char.code line.[i + 1] in
    if b1 >= 0x80 && b1 <= 0xBF then (((b0 land 0x1F) lsl 6) lor (b1 land 0x3F), 2)
    else (b0, 1)
  else if b0 >= 0xE0 && b0 <= 0xEF && i + 2 < n then
    let b1 = Char.code line.[i + 1] in
    let b2 = Char.code line.[i + 2] in
    if b1 >= 0x80 && b1 <= 0xBF && b2 >= 0x80 && b2 <= 0xBF then
      (((b0 land 0x0F) lsl 12) lor ((b1 land 0x3F) lsl 6) lor (b2 land 0x3F), 3)
    else (b0, 1)
  else if b0 >= 0xF0 && b0 <= 0xF4 && i + 3 < n then
    let b1 = Char.code line.[i + 1] in
    let b2 = Char.code line.[i + 2] in
    let b3 = Char.code line.[i + 3] in
    if
      b1 >= 0x80 && b1 <= 0xBF && b2 >= 0x80 && b2 <= 0xBF && b3 >= 0x80
      && b3 <= 0xBF
    then
      ( ((b0 land 0x07) lsl 18)
        lor ((b1 land 0x3F) lsl 12)
        lor ((b2 land 0x3F) lsl 6)
        lor (b3 land 0x3F),
        4 )
    else (b0, 1)
  else (b0, 1)

let utf16_units_of_codepoint cp = if cp > 0xFFFF then 2 else 1

(** UTF-8 byte column -> UTF-16 code-unit column within one line.
    [byte_col] is clamped to the line; a column inside a multi-byte
    codepoint counts only whole codepoints before it. *)
let utf16_col_of_utf8_byte_col line byte_col =
  let n = String.length line in
  let target = max 0 (min byte_col n) in
  let rec loop i units =
    if i >= target then units
    else
      let cp, len = decode_utf8_at line i in
      if i + len > target then units
      else loop (i + len) (units + utf16_units_of_codepoint cp)
  in
  loop 0 0

(** UTF-16 code-unit column -> UTF-8 byte column within one line.
    A column in the middle of a surrogate pair clamps to the start of
    that codepoint. *)
let utf8_byte_col_of_utf16_col line utf16_col =
  let n = String.length line in
  let rec loop i units =
    if i >= n || units >= utf16_col then i
    else
      let cp, len = decode_utf8_at line i in
      let u = utf16_units_of_codepoint cp in
      if units + u > utf16_col then i else loop (i + len) (units + u)
  in
  if utf16_col <= 0 then 0 else loop 0 0

(** UTF-16 code-unit length of a whole UTF-8 string (e.g. one line
    with no trailing newline). Astral codepoints count 2. *)
let utf16_len_of_utf8 s = utf16_col_of_utf8_byte_col s (String.length s)

(** Byte length of the UTF-8 codepoint starting at [byte_col] in
    [line] (1 for a clamped/out-of-range column). *)
let utf8_codepoint_len_at line byte_col =
  let n = String.length line in
  if byte_col < 0 || byte_col >= n then 1
  else snd (decode_utf8_at line byte_col)

(* Split [content] into lines without terminators. All three LSP /
   text line endings are honored: CRLF ([\\r\\n]), lone LF ([\\n]),
   and lone CR ([\\r], classic-Mac style). A trailing terminator
   yields a final empty line, matching [String.split_on_char '\\n']
   on LF text. *)
let split_lines content =
  let n = String.length content in
  let lines = ref [] in
  let start = ref 0 in
  let i = ref 0 in
  while !i < n do
    let c = content.[!i] in
    if c = '\n' || c = '\r' then begin
      lines := String.sub content !start (!i - !start) :: !lines;
      if c = '\r' && !i + 1 < n && content.[!i + 1] = '\n' then incr i;
      incr i;
      start := !i
    end else incr i
  done;
  List.rev (String.sub content !start (n - !start) :: !lines)

let line_at content line_index =
  if line_index < 0 then ""
  else
    match List.nth_opt (split_lines content) line_index with
    | Some line -> line
    | None -> ""

(* Convert CABOL AST location to LSP range *)
let range_of_loc (loc : Cabol_common.Ast.loc) : Range.t =
  (* Family-canonical [loc]: 1-based lines, 0-based columns. LSP
     positions are 0-based in both; clamp so a synthetic
     [line_start = 0] can never become LSP line -1 (Wave P0).
     NOTE: columns pass through as bytes here (legacy, content-less);
     prefer [range_of_loc_in_content] when the source text is known. *)
  let start_pos =
    Position.create ~line:(max 0 (loc.line_start - 1))
      ~character:(max 0 loc.col_start)
  in
  let end_pos =
    Position.create ~line:(max 0 (loc.line_end - 1))
      ~character:(max 0 loc.col_end)
  in
  Range.create ~start:start_pos ~end_:end_pos

(** Content-aware [range_of_loc]: byte columns from the parser are
    converted to UTF-16 code-unit columns against [content]. *)
let range_of_loc_in_content content (loc : Cabol_common.Ast.loc) : Range.t =
  let start_line = max 0 (loc.line_start - 1) in
  let end_line = max 0 (loc.line_end - 1) in
  let start_pos =
    Position.create ~line:start_line
      ~character:
        (utf16_col_of_utf8_byte_col
           (line_at content start_line)
           (max 0 loc.col_start))
  in
  let end_pos =
    Position.create ~line:end_line
      ~character:
        (utf16_col_of_utf8_byte_col
           (line_at content end_line)
           (max 0 loc.col_end))
  in
  Range.create ~start:start_pos ~end_:end_pos

(* Alias for interface compatibility *)
let ast_loc_to_range = range_of_loc
