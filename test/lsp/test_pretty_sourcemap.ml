let () = ignore Lsp_test_helper.ready
(** Regression test: after the pretty-print change, source-map
    segments still decode correctly and land on real source
    positions. *)

open OUnit2

(* ── Source-map decoder (small, inline) ──────────────────────────── *)

let base64 =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let b64_index c = String.index base64 c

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

type seg = { gen_line: int; gen_col: int; src_line: int; src_col: int }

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
             out := { gen_line = !gen_line; gen_col = !gen_col;
                      src_line = !src_line; src_col = !src_col } :: !out
           | _ -> ())
        | [] -> ()
      end
    );
    incr gen_line
  ) (String.split_on_char ';' mappings);
  List.rev !out

let extract_mappings json =
  (* Find the literal key for "mappings" (followed by colon + quote)
     and copy chars up to the next unescaped quote. *)
  let key = "\"mappings\": \"" in
  let klen = String.length key in
  let n = String.length json in
  let rec find i =
    if i + klen > n then None
    else if String.sub json i klen = key then Some (i + klen)
    else find (i + 1)
  in
  match find 0 with
  | None -> ""
  | Some start ->
    let rec find_end i =
      if i >= n then n
      else if json.[i] = '"' then i
      else find_end (i + 1)
    in
    String.sub json start (find_end start - start)

(* ── Tests ───────────────────────────────────────────────────────── *)

let pretty_is_multi_line _ =
  let path = "examples/aiken/fortuna.cabol" in
  let content = In_channel.with_open_text path In_channel.input_all in
  match Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content with
  | Error _ -> assert_failure "fortuna should compile"
  | Ok { uplc; _ } ->
    let lines = String.split_on_char '\n' uplc |> List.length in
    assert_bool
      (Printf.sprintf "pretty fortuna expected >10 lines, got %d" lines)
      (lines > 10)

let sourcemap_decodes_to_real_source _ =
  let path = "examples/aiken/fortuna.cabol" in
  let content = In_channel.with_open_text path In_channel.input_all in
  let src_lines =
    String.split_on_char '\n' content
    |> Array.of_list
  in
  match Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content with
  | Error _ -> assert_failure "compile failed"
  | Ok { sourcemap; _ } ->
    let mappings = extract_mappings sourcemap in
    let segs = decode_mappings mappings in
    assert_bool "expected non-empty segments" (List.length segs > 0);
    (* Every segment's src_line must reference a real source line. *)
    List.iter (fun s ->
      assert_bool
        (Printf.sprintf "src_line %d out of range [0,%d)"
           s.src_line (Array.length src_lines))
        (s.src_line >= 0 && s.src_line < Array.length src_lines)
    ) segs

let suite =
  "lsp_pretty_sourcemap" >::: [
    "pretty UPLC is multi-line" >:: pretty_is_multi_line;
    "decoded segments reference real source lines"
    >:: sourcemap_decodes_to_real_source;
  ]

let () = run_test_tt_main suite