(** VLQ (Variable Length Quantity) decoder for source maps *)

(* Base64 character set for VLQ *)
let base64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

(* Convert Base64 character to value *)
let base64_decode c =
  match String.index_opt base64_chars c with
  | Some idx -> idx
  | None -> failwith (Printf.sprintf "Invalid base64 character: %c" c)

(* VLQ continuation bit mask *)
let vlq_continuation_bit = 0b100000  (* bit 5 *)
let vlq_value_mask = 0b011111        (* bits 0-4 *)

(* Decode a single VLQ value from a string starting at position *)
let decode_vlq str pos =
  let rec decode_loop value shift pos =
    if pos >= String.length str then
      failwith "Unexpected end of VLQ sequence"
    else
      let digit = base64_decode str.[pos] in
      let has_continuation = (digit land vlq_continuation_bit) <> 0 in
      let digit_value = digit land vlq_value_mask in
      let new_value = value + (digit_value lsl shift) in
      if has_continuation then
        decode_loop new_value (shift + 5) (pos + 1)
      else
        (new_value, pos + 1)
  in
  let (raw_value, new_pos) = decode_loop 0 0 pos in
  (* Decode zigzag encoding *)
  let is_negative = (raw_value land 1) = 1 in
  let value = raw_value lsr 1 in
  let final_value = if is_negative then -value else value in
  (final_value, new_pos)

(* Decode a segment (comma-separated VLQ values) *)
let decode_segment segment =
  let rec decode_values pos acc =
    if pos >= String.length segment then
      List.rev acc
    else
      let (value, new_pos) = decode_vlq segment pos in
      decode_values new_pos (value :: acc)
  in
  decode_values 0 []

(* State for delta decoding *)
type decode_state = {
  mutable generated_col: int;
  mutable source_file_idx: int;
  mutable source_line: int;
  mutable source_col: int;
  mutable name_idx: int;
}

(* Create initial decode state *)
let create_decode_state () = {
  generated_col = 0;
  source_file_idx = 0;
  source_line = 0;
  source_col = 0;
  name_idx = 0;
}

(* Decode a mapping segment with delta values. Arity is validated BEFORE
   any cursor moves (DRY-4): the Source Map v3 reader accepts only 1, 4,
   or 5 fields, and a rejected segment must not shift the cursor that
   [decode_mappings] keeps for the next segment on the line. The old
   shape added [generated_col_delta] first, so arity 2/3 corrupted the
   rest of the line, and the open [:: rest] tail accepted arity 6+. *)
let decode_mapping_segment state values =
  match values with
  | [ generated_col_delta ] ->
      (* 1-field segment: only generated column *)
      state.generated_col <- state.generated_col + generated_col_delta;
      Some (Printf.sprintf "generated_col = %d" state.generated_col)
  | [ generated_col_delta; source_file_delta; source_line_delta;
      source_col_delta ] ->
      (* 4-field segment *)
      state.generated_col <- state.generated_col + generated_col_delta;
      state.source_file_idx <- state.source_file_idx + source_file_delta;
      state.source_line <- state.source_line + source_line_delta;
      state.source_col <- state.source_col + source_col_delta;
      Some (Printf.sprintf
        "generated_col = %d, source_file = %d, source_line = %d, source_col = %d"
        state.generated_col state.source_file_idx state.source_line state.source_col)
  | [ generated_col_delta; source_file_delta; source_line_delta;
      source_col_delta; name_delta ] ->
      (* 5-field segment *)
      state.generated_col <- state.generated_col + generated_col_delta;
      state.source_file_idx <- state.source_file_idx + source_file_delta;
      state.source_line <- state.source_line + source_line_delta;
      state.source_col <- state.source_col + source_col_delta;
      state.name_idx <- state.name_idx + name_delta;
      Some (Printf.sprintf
        "generated_col = %d, source_file = %d, source_line = %d, source_col = %d, name_idx = %d"
        state.generated_col state.source_file_idx state.source_line state.source_col state.name_idx)
  | _ ->
      (* Invalid arity (0, 2, 3, or 6+ fields): reject with the cursor
         untouched, matching the reader's 1/4/5 rule. *)
      None

(* Decode all mappings *)
let decode_mappings mappings_str =
  let lines = String.split_on_char ';' mappings_str in
  let state = create_decode_state () in
  List.mapi (fun line_idx line ->
    (* Reset generated column at start of each line *)
    state.generated_col <- 0;
    if line = "" then
      (line_idx, [])
    else
      let segments = String.split_on_char ',' line in
      let decoded_segments = List.filter_map (fun segment ->
        try
          let values = decode_segment segment in
          match decode_mapping_segment state values with
          | Some decoded -> Some (segment, values, decoded)
          | None -> None
        with e ->
          Some (segment, [], Printf.sprintf "Error: %s" (Printexc.to_string e))
      ) segments in
      (line_idx, decoded_segments)
  ) lines