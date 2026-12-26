(** Semantic-tokens provider — P5.

    Classifies user-defined names by what they are in the AST so an
    editor can apply differential highlighting on top of the static
    TextMate grammar:

      paragraph name   → [function]
      level-01 LINKAGE → [parameter]
      WS / sub-field   → [variable]  /  [property] when nested
      88-level cond    → [enumMember]

    Static keywords / literals / comments are left to the TextMate
    grammar. We only emit tokens for names the AST tells us about.

    Token transport follows the LSP spec: a single flat int array
    of 5-tuples (deltaLine, deltaStart, length, tokenType,
    tokenModifiers). Token types are looked up by their position
    in the [legend] this module exposes — the server passes the
    legend in its [initialize] response. *)

open Cabol_common
open Lsp.Types

(* ── Legend ─────────────────────────────────────────────────────── *)

(** Order matters: the integer encoding refers to a token's
    position in this list. Keep stable. *)
let token_types : SemanticTokenTypes.t list =
  [ Variable      (* WS scalars + sub-fields by default *)
  ; Parameter     (* level-01 LINKAGE bindings *)
  ; Function      (* PROCEDURE-DIVISION paragraph names *)
  ; EnumMember    (* 88-level condition names *)
  ; Property      (* future: distinguish nested sub-fields if useful *)
  ]

(** Lookup table for the textual name of each SemanticTokenTypes
    variant we use. [SemanticTokenTypes.to_string] isn't exposed
    publicly by the lsp library, so we do the mapping here — keeps
    the legend stable and the order matches [type_index]. *)
let type_name : SemanticTokenTypes.t -> string = function
  | Variable -> "variable"
  | Parameter -> "parameter"
  | Function -> "function"
  | EnumMember -> "enumMember"
  | Property -> "property"
  | _ -> "variable"

(** Appended token-type names for the sibling frontends
    ([Frontend_adapter] indices 5-8). Appending preserves every
    existing CABOL index; the CABOL provider emits none of these. *)
let extended_token_type_names = [ "keyword"; "string"; "number"; "comment" ]

let legend : SemanticTokensLegend.t =
  SemanticTokensLegend.create
    ~tokenTypes:
      (List.map type_name token_types @ extended_token_type_names)
    ~tokenModifiers:[]

let type_index ty =
  let rec idx i = function
    | [] -> 0
    | x :: _ when x = ty -> i
    | _ :: rest -> idx (i + 1) rest
  in
  idx 0 token_types

(* ── Name classification ────────────────────────────────────────── *)

type kind = Var | Param | Func | Cond

let classify_index = function
  | Var -> type_index Variable
  | Param -> type_index Parameter
  | Func -> type_index Function
  | Cond -> type_index EnumMember

(** Build a name → kind table. Keys are case-sensitive — CABOL
    identifiers preserve their source casing. *)
let build_kind_table (prog : Ast.program) =
  let tbl = Hashtbl.create 64 in
  let rec walk_entries kind entries =
    List.iter (fun (entry : Ast.data_entry Ast.node) ->
      match entry.node with
      | Ast.DataDescription d ->
        Hashtbl.replace tbl d.name kind;
        walk_entries Var d.subordinates
      | Ast.ConditionName cn ->
        Hashtbl.replace tbl cn.cn_name Cond
    ) entries
  in
  walk_entries Var prog.data.node.working_storage;
  List.iter (fun (rec_name, _loc, entries) ->
    Hashtbl.replace tbl rec_name Param;
    walk_entries Var entries
  ) prog.data.node.linkage_records;
  List.iter (fun (para : Ast.paragraph Ast.node) ->
    Hashtbl.replace tbl para.node.name Func
  ) prog.procedure.node.paragraphs;
  tbl

(* ── Text scan ──────────────────────────────────────────────────── *)

let is_ident_char c =
  (c >= 'A' && c <= 'Z')
  || (c >= 'a' && c <= 'z')
  || (c >= '0' && c <= '9')
  || c = '_' || c = '-'

(** Walk the document line by line, find whole-word identifier
    occurrences, and emit a [(line, col, length, kind)] tuple for
    each name present in [tbl]. *)
let scan_tokens content tbl =
  (* R2: honor CRLF / lone-CR endings so line numbers and token
     lengths never count a trailing CR. *)
  let lines = Lsp_protocol.split_lines content in
  List.mapi (fun line_no line ->
    let acc = ref [] in
    let n = String.length line in
    let i = ref 0 in
    while !i < n do
      if is_ident_char line.[!i]
         && (!i = 0 || not (is_ident_char line.[!i - 1])) then begin
        let start = !i in
        while !i < n && is_ident_char line.[!i] do incr i done;
        let len = !i - start in
        let word = String.sub line start len in
        (match Hashtbl.find_opt tbl word with
         | None -> ()
         | Some kind ->
             (* deltaStart/length are UTF-16 code units, not UTF-8
                bytes: convert start and end against this line. *)
             let u16_start =
               Lsp_protocol.utf16_col_of_utf8_byte_col line start
             in
             let u16_end =
               Lsp_protocol.utf16_col_of_utf8_byte_col line !i
             in
             acc := (line_no, u16_start, u16_end - u16_start, kind) :: !acc)
      end else
        incr i
    done;
    List.rev !acc
  ) lines |> List.flatten

(* ── LSP encoding ───────────────────────────────────────────────── *)

(** Encode the sorted token list into the LSP-required flat int
    array of delta-tuples. *)
let encode_data tokens =
  let sorted =
    List.sort (fun (l1, c1, _, _) (l2, c2, _, _) ->
      let cmp = compare l1 l2 in
      if cmp <> 0 then cmp else compare c1 c2
    ) tokens
  in
  let prev_line = ref 0 in
  let prev_col = ref 0 in
  let buf = ref [] in
  List.iter (fun (line, col, len, kind) ->
    let dline = line - !prev_line in
    let dcol = if dline = 0 then col - !prev_col else col in
    buf := 0 :: (classify_index kind) :: len :: dcol :: dline :: !buf;
    prev_line := line;
    prev_col := col
  ) sorted;
  List.rev !buf |> Array.of_list

(** Public entry point: compute the full SemanticTokens response for
    [content]. *)
let tokens_for_document prog content =
  let tbl = build_kind_table prog in
  let toks = scan_tokens content tbl in
  let data = encode_data toks in
  SemanticTokens.create ~data ()
