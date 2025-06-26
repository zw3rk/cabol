(* Test word extraction at various positions *)

open Lsp.Types

let test_line = "    IF REQUEST-TIME >= MIN-TIME OF TIME-LIMITS OF CONFIG-DATA"

let test_positions = [
  (* Position, expected word *)
  (7, Some "REQUEST-TIME");    (* On REQUEST-TIME *)
  (23, Some "MIN-TIME");        (* On MIN-TIME *)
  (35, Some "TIME-LIMITS");     (* On TIME-LIMITS *)
  (51, Some "CONFIG-DATA");     (* On CONFIG-DATA *)
  (55, Some "CONFIG-DATA");     (* In middle of CONFIG-DATA *)
  (32, Some "OF");              (* Actually on O in OF *)
  (34, None);                   (* On F in OF *)
]

(* Recreate the word extraction logic *)
let get_word_at_position line col =
  if col >= 0 && col < String.length line then
    let is_word_char c = 
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || 
      (c >= '0' && c <= '9') || c = '-' || c = '_' 
    in
    let start = ref col in
    let end_ = ref col in
    (* Check if we're on a word character *)
    if col < String.length line && is_word_char line.[col] then begin
      while !start > 0 && is_word_char line.[!start - 1] do
        decr start
      done;
      while !end_ < String.length line && is_word_char line.[!end_] do
        incr end_
      done;
      if !start < !end_ then
        Some (String.sub line !start (!end_ - !start))
      else None
    end else None
  else None

let () =
  Printf.printf "Testing word extraction on line:\n%s\n\n" test_line;
  
  List.iter (fun (col, expected) ->
    let result = get_word_at_position test_line col in
    let status = if result = expected then "✓" else "✗" in
    Printf.printf "Column %2d: %s Expected: %-20s Got: %-20s\n" 
      col status
      (match expected with None -> "None" | Some w -> Printf.sprintf "Some \"%s\"" w)
      (match result with None -> "None" | Some w -> Printf.sprintf "Some \"%s\"" w)
  ) test_positions;
  
  (* Also print the line with column numbers *)
  Printf.printf "\nLine with column positions:\n";
  Printf.printf "%s\n" test_line;
  for i = 0 to String.length test_line - 1 do
    Printf.printf "%d" (i mod 10)
  done;
  Printf.printf "\n";
  for i = 0 to String.length test_line - 1 do
    if i mod 10 = 0 then Printf.printf "%d" (i / 10) else Printf.printf " "
  done;
  Printf.printf "\n"