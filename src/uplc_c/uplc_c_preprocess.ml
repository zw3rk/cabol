(* C translation phases 2–4. Every output character retains its physical
   source location; expanded macro tokens point at their invocation. *)
open Uplc_c_ast
module D = Cabol_backend.Diagnostic

type source = { text : string; origins : Loc.t array }
type result = { source : source; target : string; pragmas : pragma list }
exception Error of D.t

let fail ?help at message =
  raise (Error (D.error ~code:"UPLC-E3001" ~message ~primary:at ?help
                  ~origin:D.Parser ~language_id:"uplc_c" ()))

let loc filename line col =
  { D.filename; line_start = line; line_end = line;
    col_start = col; col_end = col + 1 }

let splice ~filename text =
  let out = Buffer.create (String.length text) and origins = ref [] in
  let line = ref 1 and col = ref 0 and i = ref 0 in
  let n = String.length text in
  while !i < n do
    if text.[!i] = '\\' && !i + 1 < n && text.[!i+1] = '\n' then
      (i := !i + 2; incr line; col := 0)
    else if text.[!i] = '\\' && !i + 2 < n
            && text.[!i+1] = '\r' && text.[!i+2] = '\n' then
      (i := !i + 3; incr line; col := 0)
    else begin
      let c = text.[!i] in
      Buffer.add_char out c;
      origins := loc filename !line !col :: !origins;
      if c = '\n' then (incr line; col := 0) else incr col;
      incr i
    end
  done;
  { text = Buffer.contents out;
    origins = Array.of_list (List.rev (loc filename !line !col :: !origins)) }

(* Comments become spaces, preserving physical newlines and token boundaries.
   In particular a phase-2 splice can extend a // comment onto the next line. *)
let remove_comments (source : source) =
  let text = Bytes.of_string source.text and n = String.length source.text in
  let rec quoted quote i =
    if i >= n then i
    else if source.text.[i] = '\\' then quoted quote (min n (i + 2))
    else if source.text.[i] = quote then i + 1
    else quoted quote (i + 1)
  in
  let blank i = if Bytes.get text i <> '\n' then Bytes.set text i ' ' in
  let rec scan i =
    if i >= n then ()
    else match source.text.[i] with
    | '"' | '\'' as quote -> scan (quoted quote (i + 1))
    | '/' when i + 1 < n && source.text.[i+1] = '/' ->
        let j = ref i in
        while !j < n && source.text.[!j] <> '\n' do blank !j; incr j done;
        scan !j
    | '/' when i + 1 < n && source.text.[i+1] = '*' ->
        blank i; blank (i+1);
        let rec block j =
          if j + 1 >= n then fail source.origins.(i) "Unterminated block comment"
          else if source.text.[j] = '*' && source.text.[j+1] = '/' then
            (blank j; blank (j+1); scan (j+2))
          else (blank j; block (j+1))
        in block (i+2)
    | _ -> scan (i+1)
  in
  scan 0; { source with text = Bytes.to_string text }

let ident_start = function 'a'..'z' | 'A'..'Z' | '_' -> true | _ -> false
let ident_char = function '0'..'9' -> true | c -> ident_start c
let space = function ' ' | '\t' | '\r' | '\n' -> true | _ -> false

let split_word text =
  let text = String.trim text in
  let n = String.length text and i = ref 0 in
  while !i < n && ident_char text.[!i] do incr i done;
  (String.sub text 0 !i, String.trim (String.sub text !i (n - !i)))

let preprocess ~filename ?(include_dirs = []) text =
  let macros = Hashtbl.create 32 and pragmas = ref [] in
  let target = ref "cardano-uplc-v3" and explicit_target = ref None in
  let out = Buffer.create (String.length text) and locations = ref [] in
  let size = ref 0 in
  let emit s origins =
    size := !size + String.length s;
    if !size > 16 * 1024 * 1024 then
      fail origins.(0) "Preprocessed source exceeds 16 MiB";
    Buffer.add_string out s;
    Array.iter (fun at -> locations := at :: !locations) origins
  in
  let rec expand emit disabled depth text origins =
    if depth > 128 then fail origins.(0) "Object macro expansion is too deeply nested";
    let n = String.length text in
    let rec scan i =
      if i >= n then ()
      else if text.[i] = '"' || text.[i] = '\'' then begin
        let quote = text.[i] and j = ref (i+1) in
        let closed = ref false in
        while !j < n && not !closed do
          if text.[!j] = '\\' then j := min n (!j+2)
          else if text.[!j] = quote then (incr j; closed := true)
          else incr j
        done;
        emit (String.sub text i (!j-i)) (Array.sub origins i (!j-i)); scan !j
      end else if ident_start text.[i] then begin
        let j = ref (i+1) in
        while !j < n && ident_char text.[!j] do incr j done;
        let name = String.sub text i (!j-i) in
        (match Hashtbl.find_opt macros name with
        | Some value when not (List.mem name disabled) ->
            (* Macro replacement operates on preprocessing tokens. Separate
               the replacement from its neighbours so A+ with A defined as
               + cannot accidentally become the ++ token. *)
            emit " " [|origins.(i)|];
            expand emit (name :: disabled) (depth+1) value
              (Array.make (String.length value + 1) origins.(i));
            emit " " [|origins.(i)|]
        | _ -> emit name (Array.sub origins i (!j-i)));
        scan !j
      end else (emit (String.make 1 text.[i]) [|origins.(i)|]; scan (i+1))
    in scan 0
  in
  let rec file depth filename input =
    let source = remove_comments (splice ~filename input) in
    if depth > 64 then fail source.origins.(0) "Include nesting exceeds 64 files";
    let conditionals = ref [] in
    (* Wave P1: [#line]/linemarker adjustment ([clang -E] without [-P]
       emits [# <line> "<file>"] markers): following origins are
       re-mapped to the marked file/line so diagnostics survive
       preprocessing. *)
    let adj_file = ref filename and adj_delta = ref 0 in
    let adj (at : Loc.t) =
      if at.D.filename = filename then
        { at with D.filename = !adj_file;
                  line_start = at.line_start + !adj_delta;
                  line_end = at.line_end + !adj_delta }
      else at in
    let active () = List.for_all (fun (_, enabled, _) -> enabled) !conditionals in
    let n = String.length source.text in
    let process start finish =
      let line = String.sub source.text start (finish-start) in
      let first = ref start in
      while !first < finish && space source.text.[!first] do incr first done;
      let at = source.origins.(!first) in
      let trimmed = String.trim line in
      let expanded_text text =
        let buffer = Buffer.create (String.length text) in
        expand (fun text _ -> Buffer.add_string buffer text) [] 0 text
          (Array.make (String.length text + 1) at);
        String.trim (Buffer.contents buffer)
      in
      let require_name text =
        let name, rest = split_word text in
        if name = "" || not (ident_start name.[0]) || rest <> "" then
          fail at "Expected one preprocessor identifier";
        name
      in
      let linemarker =
        if String.starts_with ~prefix:"#" trimmed then begin
          let body = String.trim (String.sub trimmed 1 (String.length trimmed - 1)) in
          let body = if String.starts_with ~prefix:"line" body
                     && (String.length body = 4 || body.[4] = ' ' || body.[4] = '\t')
                     then String.trim (String.sub body 4 (String.length body - 4))
                     else body in
          let i = ref 0 in
          while !i < String.length body && body.[!i] >= '0' && body.[!i] <= '9' do incr i done;
          if !i > 0 then begin
            let num = int_of_string_opt (String.sub body 0 !i) in
            let rest = String.trim (String.sub body !i (String.length body - !i)) in
            if String.length rest >= 2 && rest.[0] = '"' then begin
              match String.index_from_opt rest 1 '"' with
              | Some j -> Some (Option.value ~default:1 num, String.sub rest 1 (j-1))
              | None -> None
            end else None
          end else None
        end else None in
      (match linemarker with
       | Some (marker_line, marker_file) ->
           let physical_next = source.origins.(start).line_start + 1 in
           adj_file := marker_file;
           adj_delta := marker_line - physical_next
       | None -> ());
      if linemarker <> None then ()
      else if String.starts_with ~prefix:"#" trimmed then begin
        let directive, args = split_word
            (String.sub trimmed 1 (String.length trimmed-1)) in
        match directive with
        | "ifdef" | "ifndef" ->
            let name = require_name args in
            let defined = Hashtbl.mem macros name in
            let enabled = if directive = "ifdef" then defined else not defined in
            conditionals := (active (), enabled, false) :: !conditionals
        | "else" -> (match !conditionals with
            | (parent, enabled, false) :: rest when args = "" ->
                conditionals := (parent, not enabled, true) :: rest
            | _ -> fail at "Unmatched or repeated #else")
        | "endif" -> (match !conditionals with
            | _ :: rest when args = "" -> conditionals := rest
            | _ -> fail at "Unmatched #endif")
        | _ when not (active ()) -> ()
        | "define" ->
            let name, value = split_word args in
            if name = "" || not (ident_start name.[0]) then fail at "Expected macro name";
            let after_name = String.sub args (String.length name)
                (String.length args-String.length name) in
            if String.starts_with ~prefix:"(" after_name then
              fail at "Only object-like #define macros are supported";
            (match Hashtbl.find_opt macros name with
            | Some old when old <> value -> fail at ("Conflicting definition of macro " ^ name)
            | _ -> Hashtbl.replace macros name value)
        | "undef" -> Hashtbl.remove macros (require_name args)
        | "include" ->
            let args = if String.starts_with ~prefix:"\"" args
                          || String.starts_with ~prefix:"<" args
              then args else expanded_text args in
            let len = String.length args in
            let quoted = len >= 2 && args.[0] = '"' && args.[len-1] = '"' in
            let angled = len >= 2 && args.[0] = '<' && args.[len-1] = '>' in
            if not (quoted || angled) then fail at "Expected #include \"file\" or <file>";
            let name = String.sub args 1 (len-2) in
            let dirs = if quoted then Filename.dirname filename :: include_dirs else include_dirs in
            let candidates = if Filename.is_relative name then List.map (fun d -> Filename.concat d name) dirs else [name] in
            (match List.find_opt Sys.file_exists candidates with
            | Some path ->
                let contents = try In_channel.with_open_bin path In_channel.input_all
                  with Sys_error message -> fail at message in
                file (depth+1) path contents
            | None when List.mem name ["stdint.h"; "stdbool.h"; "stddef.h"; "plutus.h"; "string.h"; "stdlib.h"; "limits.h"; "stdarg.h"; "ctype.h"] -> ()
            | None -> fail at ("Include file not found: " ^ name))
        | "pragma" ->
            let kind, body = split_word args in
            let body = expanded_text body in
            (match kind with
            | "target" ->
                if not (List.mem body ["cardano-uplc-v3"; "uplcrane-v1"; "uplcrane-v1-ext"; "uplcrane-v2"]) then
                  fail at ("Unknown uplC target: " ^ body);
                (match !explicit_target with
                | Some old when old <> body -> fail at "Conflicting #pragma target declarations"
                | _ -> explicit_target := Some body; target := body)
            | "blaster" | "test" | "pack" -> pragmas := { kind; text = body; at } :: !pragmas
            | _ ->
                let known = ["target"; "blaster"; "test"; "pack"] in
                (match Cabol_backend.Diagnostic_suggest.did_you_mean kind known with
                 | Some s -> fail ~help:(Printf.sprintf "did you mean '%s'? known pragmas: target, blaster, test, pack" s)
                                at (Printf.sprintf "Unknown #pragma: %s; did you mean '%s'?" kind s)
                 | None -> fail ~help:"known pragmas: target, blaster, test, pack"
                                at (Printf.sprintf "Unknown #pragma: %s" kind)))
        | "" -> ()
        | _ -> fail at ("Unsupported preprocessor directive #" ^ directive)
      end else if active () then
        expand (fun s o -> emit s (Array.map adj o)) [] 0 line
          (Array.sub source.origins start (finish-start+1));
      emit "\n" [|adj source.origins.(min finish n)|]
    in
    let rec lines start =
      if start < n then
        let finish = match String.index_from_opt source.text start '\n' with Some i -> i | None -> n in
        process start finish;
        lines (finish+1)
    in lines 0;
    if !conditionals <> [] then fail source.origins.(n) "Unterminated #ifdef/#ifndef"
  in
  try
    file 0 filename text;
    let eof = match !locations with at :: _ -> at | [] -> loc filename 1 0 in
    Ok { source = { text = Buffer.contents out;
                    origins = Array.of_list (List.rev (eof :: !locations)) };
         target = !target; pragmas = List.rev !pragmas }
  with Error d -> Error d
