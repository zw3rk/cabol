(** Smoke test: after the pretty-print change, source-map segments
    still land on real source positions. Decodes the V3 mappings
    and shows the first 8 anchors for fortuna. *)

let base64 =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let b64_index c =
  let n = Char.code c in
  String.index base64 (Char.chr n)

let decode_vlq s =
  let out = ref [] in
  let value = ref 0 in
  let shift = ref 0 in
  String.iter (fun c ->
    let d = b64_index c in
    let cont = d land 0x20 in
    let digit = d land 0x1f in
    value := !value lor (digit lsl !shift);
    if cont <> 0 then shift := !shift + 5
    else begin
      let sign = !value land 1 in
      let n = !value lsr 1 in
      out := (if sign <> 0 then -n else n) :: !out;
      value := 0; shift := 0
    end
  ) s;
  List.rev !out

type seg = { gen_line : int; gen_col : int; src_line : int; src_col : int }

let decode_mappings mappings =
  let out = ref [] in
  let gen_line = ref 0 in
  let _src_idx = ref 0 in
  let src_line = ref 0 in
  let src_col = ref 0 in
  List.iter (fun line_map ->
    let gen_col = ref 0 in
    String.split_on_char ',' line_map
    |> List.iter (fun seg ->
      if seg <> "" then begin
        let fields = decode_vlq seg in
        match fields with
        | dgen :: rest ->
          gen_col := !gen_col + dgen;
          (match rest with
           | dsrc :: dsl :: dsc :: _ ->
             _src_idx := !_src_idx + dsrc;
             src_line := !src_line + dsl;
             src_col := !src_col + dsc;
             out := {
               gen_line = !gen_line;
               gen_col = !gen_col;
               src_line = !src_line;
               src_col = !src_col;
             } :: !out
           | _ -> ())
        | [] -> ()
      end
    );
    incr gen_line
  ) (String.split_on_char ';' mappings);
  List.rev !out

(* Pull the "mappings" string value out of the sourcemap JSON.
   Compile_helper returns it pretty-printed, so we scan for the
   first occurrence of the literal sentinel and copy chars up to
   the next unescaped quote. *)
let extract_mappings json =
  let key = "\"mappings\": \"" in
  match String.index_opt json '\"' with
  | None -> ""
  | Some _ ->
    let rec find i =
      if i + String.length key > String.length json then None
      else if String.sub json i (String.length key) = key then Some (i + String.length key)
      else find (i + 1)
    in
    (match find 0 with
     | None -> ""
     | Some start ->
       let rec find_end i =
         if i >= String.length json then String.length json
         else if json.[i] = '"' then i
         else find_end (i + 1)
       in
       let end_ = find_end start in
       String.sub json start (end_ - start))

let () =
  let path = "examples/aiken/fortuna.cabol" in
  let content = In_channel.with_open_text path In_channel.input_all in
  let src_lines =
    String.split_on_char '\n' content
    |> Array.of_list
  in
  match Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content with
  | Error _ -> failwith "compile failed"
  | Ok { uplc; sourcemap } ->
    let lines = String.split_on_char '\n' uplc |> List.length in
    Printf.printf "UPLC: %d bytes, %d lines\n" (String.length uplc) lines;
    let mappings = extract_mappings sourcemap in
    let segs = decode_mappings mappings in
    Printf.printf "Decoded %d segments. First 8 anchors:\n" (List.length segs);
    List.filteri (fun i _ -> i < 8) segs
    |> List.iter (fun s ->
      let snip =
        if s.src_line < Array.length src_lines then
          let line = src_lines.(s.src_line) in
          let len = min 35 (max 0 (String.length line - s.src_col)) in
          if s.src_col >= 0 && s.src_col + len <= String.length line then
            String.sub line s.src_col len
          else "<col-OOB>"
        else "<line-OOB>"
      in
      Printf.printf "  uplc %2d:%-3d → src %2d:%-3d  %S\n"
        s.gen_line s.gen_col (s.src_line + 1) s.src_col snip)
