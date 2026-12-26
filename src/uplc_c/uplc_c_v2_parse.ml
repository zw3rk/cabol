(* Dedicated C99/C11 parser for the uplcrane-v2 backend. Reuses the shared
   preprocessor and lexer; never feeds the Cardano V3 AST, so extending the
   surface here (while/do/goto/arrays/function pointers/packed structs)
   cannot change cardano-uplc-v3 behavior. *)
open Uplc_c_v2_ast
module L = Uplc_c_lex
module D = Cabol_backend.Diagnostic

exception Parse_error of D.t

type state = {
  tokens : L.token array;
  mutable pos : int;
  typedefs : (string, ty) Hashtbl.t;
  struct_tags : (string, unit) Hashtbl.t;
  enum_tags : (string, unit) Hashtbl.t;
  constants : (string, Z.t) Hashtbl.t;
  mutable structs_rev : struct_def list;
  mutable enums_rev : (string * (string * Z.t) list) list;
  mutable anon : int;
  mutable decl_counter : int;
  mutable static_fns : string list;
  mutable static_globals : string list;
  pack_pragmas : (Loc.t * string) list;
  (* Descent 3.9-3.11: block-scoped variable names that shadow
     typedef names, innermost scope first; file-scope variables
     shadow for the rest of the translation unit. *)
  mutable scopes : string list list;
  mutable file_shadow : string list;
  (* Set when the most recent parameter list was a bare-identifier
     (K&R) list; consumed by the top-level declarator logic. *)
  mutable kr_pending : bool;
}

(* Compound-literal occurrence ids: process-wide (not per-TU) so ids stay
   unique when several TUs are parsed in one compiler invocation and
   merged (multi-TU linking keys per-function frame temps by id). *)
let compound_seq = ref 0
let fresh_compound () = incr compound_seq; !compound_seq

let fail ?(code = "UPLCC-V2-E3001") ?help at message =
  raise (Parse_error (D.error ~code ~message ~primary:at ?help ~origin:D.Parser ~language_id:"uplc_c_v2" ()))
let peek s = s.tokens.(min s.pos (Array.length s.tokens - 1))
let at s = (peek s).L.at
let take s = let t = peek s in s.pos <- s.pos + 1; t
let is s spelling = match (peek s).L.kind with L.Id x | L.Symbol x -> x = spelling | _ -> false
let accept s spelling = if is s spelling then (ignore (take s); true) else false
let found_token s = match (peek s).L.kind with
  | L.Id x -> "'" ^ x ^ "'"
  | L.Integer (z, _, _) -> "'" ^ Z.to_string z ^ "'"
  | L.Float _ -> "a floating-point literal"
  | L.Str _ -> "a string literal"
  | L.Symbol x -> "'" ^ x ^ "'"
  | L.Eof -> "end of input"
let expect s spelling =
  if not (accept s spelling) then
    fail (at s) (Printf.sprintf "expected '%s', found %s" spelling (found_token s))
(* The shared lexer merges adjacent closers into the []] attribute
   token, so [a[b[i]]] lexes with one []]] token. Splitting it here
   lets nested subscripts parse: consume the first bracket virtually
   by rewriting the token to a single ']'. *)
let expect_close_bracket s =
  if accept s "]" then ()
  else if is s "]]" then begin
    let t = peek s in
    s.tokens.(s.pos) <- { t with L.kind = L.Symbol "]" }
  end else fail (at s) "Expected ']'"
let kind_at s i = if i < Array.length s.tokens then s.tokens.(i).L.kind else L.Eof

let reserved =
  [ "auto"; "break"; "case"; "char"; "const"; "continue"; "default"; "do";
    "double"; "else"; "enum"; "extern"; "float"; "for"; "goto"; "if";
    "inline"; "int"; "long"; "register"; "restrict"; "return"; "short";
    "signed"; "sizeof"; "static"; "struct"; "switch"; "typedef"; "union";
    "unsigned"; "void"; "volatile"; "while"; "_Alignas"; "_Alignof";
    "_Atomic"; "_Bool"; "_Complex"; "_Generic"; "_Imaginary"; "_Noreturn";
    "_Static_assert"; "_Thread_local" ]

let identifier s =
  match take s with
  | { L.kind = L.Id name; at } ->
      if List.mem name reserved then
        fail at ("Reserved C keyword cannot name a declaration: " ^ name);
      (name, at)
  | token -> fail token.at "Expected identifier"

let mk at node : expr = { node; at }
let mkstmt at stmt : stmt = { stmt; at }
let fresh s prefix = s.anon <- s.anon + 1; prefix ^ string_of_int s.anon
let fresh_decl s = s.decl_counter <- s.decl_counter + 1; s.decl_counter

let stdint_types =
  [ ("int8_t", int_ty 8 true); ("uint8_t", int_ty 8 false);
    ("int16_t", int_ty 16 true); ("uint16_t", int_ty 16 false);
    ("int32_t", i32_ty); ("uint32_t", u32_ty);
    ("int64_t", i64_ty); ("uint64_t", u64_ty);
    ("intptr_t", i32_ty); ("uintptr_t", u32_ty);
    ("size_t", u32_ty); ("ssize_t", i32_ty); ("ptrdiff_t", i32_ty);
    ("intmax_t", i64_ty); ("uintmax_t", u64_ty);
    ("bool", bool_ty); ("_Bool", bool_ty);
    (* Clang's [typedef __builtin_va_list va_list;] in freestanding
       shim <stdarg.h> headers (preprocessed via [-target wasm32]):
       opaque pointer, identical to [unsigned char *].  Only the type
       is accepted; [__builtin_va_arg] & friends remain unsupported. *)
    ("__builtin_va_list", Ptr (int_ty 8 false)) ]

let is_shadowed s name =
  List.mem name s.file_shadow
  || List.exists (fun scope -> List.mem name scope) s.scopes

let shadow_add s name =
  match s.scopes with
  | scope :: rest -> s.scopes <- (name :: scope) :: rest
  | [] -> s.file_shadow <- name :: s.file_shadow

let is_type_name s name =
  (* Descent 3.9-3.11: a shadowed typedef name is a variable here. *)
  not (is_shadowed s name)
  && (Hashtbl.mem s.typedefs name || List.mem_assoc name stdint_types
      || List.mem name [ "void"; "char"; "short"; "int"; "long"; "float"; "double" ])

let type_start s =
  match (peek s).L.kind with
  | L.Id name ->
      List.mem name
        [ "const"; "volatile"; "restrict"; "static"; "extern"; "typedef";
          "register"; "inline"; "struct"; "union"; "enum"; "signed";
          "unsigned"; "_Atomic"; "_Noreturn"; "__attribute__"; "__extension__";
          "__inline"; "__inline__"; "__restrict"; "__restrict__";
          "__const"; "__const__"; "__volatile__" ]
      || is_type_name s name
  | L.Symbol "[[" -> true
  | _ -> false

(* Pack limit in effect at [loc] from [#pragma pack] directives, in
   chronological (location) order. Mirrors push/pop/N semantics. *)
let pack_at s loc =
  let key (l : Loc.t) = (l.D.filename, l.line_start, l.col_start) in
  let loc_key = key loc in
  let stack = ref [ 8 ] in
  let limit = ref 8 in
  List.iter
    (fun (ploc, body) ->
      if key ploc <= loc_key then begin
        let body = String.trim body in
        let toks =
          String.split_on_char ',' body
          |> List.map (fun t ->
                 let t = String.trim t in
                 let t = if String.starts_with ~prefix:"(" t then String.trim (String.sub t 1 (String.length t - 1)) else t in
                 let t = if String.ends_with ~suffix:")" t then String.trim (String.sub t 0 (String.length t - 1)) else t in
                 String.trim t)
        in
        (match toks with
        | [ "push" ] -> stack := !limit :: !stack
        | [ "push"; n ] -> (match int_of_string_opt n with Some n -> stack := !limit :: !stack; limit := n | None -> ())
        | [ "pop" ] -> (match !stack with _ :: rest when rest <> [] -> stack := rest; limit := List.hd rest | _ -> ())
        | [ "pop"; _ ] -> (match !stack with _ :: rest when rest <> [] -> stack := rest; limit := List.hd rest | _ -> ())
        | [ n ] -> (match int_of_string_opt n with Some n -> limit := n | None -> ())
        | _ -> ())
      end)
    s.pack_pragmas;
  !limit

let skip_balanced s open_sym close_sym =
  if accept s open_sym then begin
    let depth = ref 1 in
    while !depth > 0 do
      let t = take s in
      (match t.L.kind with
       | L.Symbol x when x = open_sym -> incr depth
       | L.Symbol x when x = close_sym -> decr depth
       | L.Eof -> fail t.at "Unterminated attribute"
       | _ -> ())
    done
  end

(* Returns (export_loop_seen, packed_seen, weak_seen). Consumes any
   run of [[...]] and __attribute__((...)) items at the cursor. *)
let scan_attributes s =
  let export_loop = ref false and packed = ref false and weak = ref false in
  let rec loop () =
    if accept s "[[" then begin
      let rec inner () =
        if accept s "]]" then ()
        else if accept s "::" then inner ()
        else if accept s "(" then (skip_balanced_after s; inner ())
        else (match (take s).L.kind with
              | L.Id "export_loop" | L.Id "export" -> export_loop := true; inner ()
              | L.Eof -> fail (at s) "Unterminated [[attribute]]"
              | _ -> inner ())
      and skip_balanced_after _s = ()
      in inner (); loop ()
    end else if is s "__attribute__" then begin
      ignore (take s);
      if accept s "(" then begin
        let depth = ref 1 in
        while !depth > 0 do
          let t = take s in
          (match t.L.kind with
           | L.Symbol "(" -> incr depth
           | L.Symbol ")" -> decr depth
           | L.Id "packed" -> packed := true
           | L.Id "export_loop" -> export_loop := true
           | L.Id ("weak" | "__weak" | "__weak__") -> weak := true
           | L.Eof -> fail t.at "Unterminated __attribute__"
           | _ -> ())
        done
      end;
      loop ()
    end
  in loop (); (!export_loop, !packed, !weak)

type declarator = { dname : string option; dwrap_name_at : Loc.t; wrap : ty -> ty }

type spec = {
  sty : ty;
  sconst : bool;
  sstatic : bool;
  sextern : bool;
  stypedef : bool;
  sexport : bool;
  spacked : bool;
  sweak : bool;
}

let rec constant s (e : expr) : Z.t =
  match e.node with
  | IntLit (n, _, _) -> n
  | Name name ->
      (match Hashtbl.find_opt s.constants name with
       | Some n -> n
       | None -> fail e.at ("Expected integer constant; unknown " ^ name))
  | Unary ("-", a) -> Z.neg (constant s a)
  | Unary ("+", a) -> constant s a
  | Unary ("~", a) -> Z.lognot (constant s a)
  | Binary (op, a, b) ->
      let a = constant s a and b = constant s b in
      (match op with
       | "+" -> Z.add a b | "-" -> Z.sub a b | "*" -> Z.mul a b
       | "/" when not (Z.equal b Z.zero) -> Z.div a b
       | "%" when not (Z.equal b Z.zero) -> Z.rem a b
       | "|" -> Z.logor a b | "&" -> Z.logand a b | "^" -> Z.logxor a b
       | "<<" | ">>" when Z.sign b >= 0 && Z.fits_int b && Z.to_int b <= 65536 ->
           if op = "<<" then Z.shift_left a (Z.to_int b) else Z.shift_right a (Z.to_int b)
       | _ -> fail e.at "Invalid integer constant expression")
  | Cast (_, a) -> constant s a
  | _ -> fail e.at "Expected integer constant expression"

let precedence = function
  | "||" -> 1 | "&&" -> 2 | "|" -> 3 | "^" -> 4 | "&" -> 5
  | "==" | "!=" -> 6 | "<" | "<=" | ">" | ">=" -> 7 | "<<" | ">>" -> 8
  | "+" | "-" -> 9 | "*" | "/" | "%" -> 10 | _ -> 0

let rec expression s min_prec =
  let lhs = unary s in
  let rec tail (lhs : expr) =
    let op = match (peek s).L.kind with L.Symbol op -> op | _ -> "" in
    let prec = precedence op in
    if prec > 0 && prec >= min_prec then begin
      ignore (take s);
      let rhs = expression s (prec + 1) in
      tail (mk lhs.at (Binary (op, lhs, rhs)))
    end else if min_prec <= 1 && accept s "?" then begin
      let yes = parse_assign s in
      expect s ":";
      let no = parse_assign s in
      mk lhs.at (Ternary (lhs, yes, no))
    end else lhs
  in tail lhs

and parse_assign s =
  let lhs = expression s 1 in
  match (peek s).L.kind with
  | L.Symbol ("=" | "+=" | "-=" | "*=" | "/=" | "%=" | "&=" | "|=" | "^=" | "<<=" | ">>=" as op) ->
      ignore (take s);
      let rhs = parse_assign s in
      mk lhs.at (Assign (op, lhs, rhs))
  | _ -> lhs

and parse_comma s =
  let first = parse_assign s in
  let rec loop (acc : expr) =
    if accept s "," then loop (mk acc.at (Comma (acc, parse_assign s))) else acc
  in loop first

and unary s =
  let start = at s in
  match (peek s).L.kind with
  | L.Symbol ("++" | "--" as op) ->
      ignore (take s);
      let delta = if op = "++" then 1 else -1 in
      mk start (IncDec (unary s, delta, false))
  | L.Symbol ("!" | "~" | "+" | "-" | "&" | "*" as op) ->
      ignore (take s); mk start (Unary (op, unary s))
  | L.Id "sizeof" ->
      ignore (take s);
      if accept s "(" then begin
        let saved = s.pos in
        (try
           let sp = specifier s in
           let d = declarator s in
           expect s ")";
           mk start (SizeofTy (d.wrap sp.sty))
         with Parse_error _ ->
           s.pos <- saved;
           let e = expression s 1 in
           expect s ")";
           mk start (SizeofExpr e))
      end else mk start (SizeofExpr (unary s))
  | L.Symbol "(" ->
      let saved = s.pos in
      ignore (take s);
      if type_start s then begin
        (try
           let sp = specifier s in
           let d = declarator s in
           expect s ")";
           let ty = d.wrap sp.sty in
           if is s "{" then begin
             match (primary s).node with
             | InitList items -> mk start (CompoundLit (fresh_compound (), ty, items))
             | _ -> fail start "Compound literal requires a brace-enclosed initializer"
           end
           else mk start (Cast (ty, unary s))
         with Parse_error _ -> s.pos <- saved; postfix s (primary s))
      end else begin s.pos <- saved; postfix s (primary s) end
  | _ -> postfix s (primary s)

and primary s =
  let token = take s in
  match token.L.kind with
  | L.Integer (n, base, suffix) ->
      let base = match base with L.Dec -> Dec | L.Hex -> Hex | L.Oct -> Oct | L.Bin -> Bin in
      let suffix = match suffix with
        | L.No_suffix -> No_suffix | L.U_suffix -> U_suffix | L.L_suffix -> L_suffix
        | L.UL_suffix -> UL_suffix | L.LL_suffix -> LL_suffix | L.ULL_suffix -> ULL_suffix in
      mk token.at (IntLit (n, base, suffix))
  | L.Float f -> mk token.at (FloatLit f)
  | L.Str text ->
      let buf = Buffer.create (String.length text) in
      Buffer.add_string buf text;
      let rec strings () =
        match (peek s).L.kind with
        | L.Str next -> ignore (take s); Buffer.add_string buf next; strings ()
        | _ -> ()
      in strings (); mk token.at (StringLit (Buffer.contents buf))
  | L.Id "true" -> mk token.at (IntLit (Z.one, Dec, No_suffix))
  | L.Id "false" -> mk token.at (IntLit (Z.zero, Dec, No_suffix))
  | L.Id "__builtin_offsetof" when is s "(" ->
      (* G3: __builtin_offsetof(T, designator) desugars to the
         null-base address expression, which const_eval folds in
         global initializers. *)
      ignore (take s);
      let sp = specifier s in
      let d = declarator s in
      let ty = d.wrap sp.sty in
      expect s ",";
      let base =
        mk token.at (Cast (Ptr ty, mk token.at (IntLit (Z.zero, Dec, No_suffix))))
      in
      let rec designator (acc : expr) (first : bool) =
        if accept s "." then begin
          let fname, _ = identifier s in
          designator
            (mk acc.at
               ((if first then Arrow (acc, fname) else Member (acc, fname))))
            false
        end else if accept s "[" then begin
          let idx = parse_assign s in
          expect_close_bracket s;
          designator (mk acc.at (Index (acc, idx))) false
        end else if first then begin
          let fname, _ = identifier s in
          designator (mk acc.at (Arrow (acc, fname))) false
        end else acc
      in
      let desig = designator base true in
      expect s ")";
      mk token.at (Unary ("&", desig))
  | L.Id "__builtin_va_arg" when is s "(" ->
      (* Descent 3.1/3.3: full C99 type_name as the second argument;
         the type travels in a [Cast (T, 0)] marker argument. *)
      ignore (take s);
      let ap = parse_assign s in
      expect s ",";
      let sp = specifier s in
      let d = declarator s in
      let ty = d.wrap sp.sty in
      expect s ")";
      mk token.at
        (Call
           (mk token.at (Name "__builtin_va_arg"),
            [ ap; mk token.at (Cast (ty, mk token.at (IntLit (Z.zero, Dec, No_suffix)))) ]))
  | L.Id name -> mk token.at (Name name)
  | L.Symbol "(" -> let e = parse_comma s in expect s ")"; e
  | L.Symbol "{" ->
      let rec items acc =
        if accept s "}" then List.rev acc
        else begin
          let field =
            if accept s "." then
              let name, _ = identifier s in expect s "="; Some name
            else if accept s "[" then begin
              (* Array designator: encoded as "#<index>" in the shared
                 (string option) designator slot; '#' cannot start a
                 struct field name, so the encodings never collide. *)
              let idx_expr = parse_assign s in
              expect_close_bracket s;
              expect s "=";
              Some ("#" ^ Z.to_string (constant s idx_expr))
            end else None in
          let value = parse_assign s in
          let acc = (field, value) :: acc in
          if accept s "," then items acc else (expect s "}"; List.rev acc)
        end
      in mk token.at (InitList (items []))
  | _ -> fail token.at "Expected C expression"

and postfix s (value : expr) =
  let rec loop (value : expr) =
    if accept s "." then begin
      let name, _ = identifier s in loop (mk value.at (Member (value, name)))
    end else if accept s "->" then begin
      let name, _ = identifier s in loop (mk value.at (Arrow (value, name)))
    end else if accept s "[" then begin
      let idx = parse_assign s in expect_close_bracket s;
      loop (mk value.at (Index (value, idx)))
    end else if accept s "(" then begin
      let rec args acc =
        if accept s ")" then List.rev acc
        else begin
          let a = parse_assign s in
          if accept s "," then args (a :: acc) else (expect s ")"; List.rev (a :: acc))
        end
      in loop (mk value.at (Call (value, args [])))
    end else if is s "++" then (ignore (take s); mk value.at (IncDec (value, 1, true)))
    else if is s "--" then (ignore (take s); mk value.at (IncDec (value, -1, true)))
    else value
  in loop value

(* Declarator machinery *)
and specifier s : spec =
  let export_loop = ref false and packed = ref false and weak = ref false in
  let is_const = ref false and is_static = ref false in
  let is_extern = ref false and is_typedef = ref false in
  let note_attrs () =
    let e, p, w = scan_attributes s in
    if e then export_loop := true; if p then packed := true; if w then weak := true
  in
  let rec qualifiers () =
    note_attrs ();
    (match (peek s).L.kind with
     | L.Id ("const" | "__const" | "__const__") ->
         ignore (take s); is_const := true; qualifiers ()
     | L.Id ("volatile" | "__volatile__" | "restrict" | "__restrict" | "__restrict__"
             | "register" | "inline" | "__inline" | "__inline__"
             | "_Noreturn" | "__extension__") ->
         ignore (take s); qualifiers ()
     | L.Id "static" -> ignore (take s); is_static := true; qualifiers ()
     | L.Id "extern" -> ignore (take s); is_extern := true; qualifiers ()
     | L.Id "typedef" -> ignore (take s); is_typedef := true; qualifiers ()
     | L.Id "_Atomic" ->
         ignore (take s);
         if accept s "(" then (ignore (specifier s); ignore (declarator s); expect s ")"; qualifiers ())
         else qualifiers ()
     | _ -> ())
  in qualifiers ();
  note_attrs ();
  let start = at s in
  let sign = ref 0 in (* -1 unsigned, 1 signed *)
  (* C type words may appear in any order ([long unsigned int],
     [unsigned long long]); gather the integer-word run first. *)
  let n_long = ref 0 and saw_short = ref false and saw_char = ref false
  and saw_int = ref false in
  let rec words () =
    match (peek s).L.kind with
    | L.Id "signed" -> ignore (take s); sign := 1; words ()
    | L.Id "unsigned" -> ignore (take s); sign := -1; words ()
    | L.Id "long" -> ignore (take s); incr n_long; words ()
    | L.Id "short" -> ignore (take s); saw_short := true; words ()
    | L.Id "char" -> ignore (take s); saw_char := true; words ()
    | L.Id "int" -> ignore (take s); saw_int := true; words ()
    | _ -> ()
  in
  let peek_is_int_word =
    match (peek s).L.kind with
    | L.Id ("signed" | "unsigned" | "long" | "short" | "char" | "int") -> true
    | _ -> false
  in
  if peek_is_int_word then words ();
  let tz = if peek_is_int_word then (match (peek s).L.kind with L.Id w -> { L.kind = L.Id w; at = at s } | _ -> peek s) else take s in
  let base : ty =
    if peek_is_int_word && is s "double" then begin
      (* [long double] (system headers): consume [double], carry as
         f64 (documented approximation in the ILP32 layout). *)
      ignore (take s);
      FloatTy 64
    end else if peek_is_int_word then
      (* Plain [char] is signed in this target ABI (matching the
         legacy uplc_c frontend: char = signed char = int8_t, cf.
         uplc_c_lower Ffi_i8).  Portable code that needs a specific
         representation must spell [signed char]/[unsigned char]/
         [int8_t]/[uint8_t] explicitly; do not rely on the host
         clang's plain-char signedness (unsigned on arm64). *)
      if !saw_char then int_ty 8 (!sign >= 0)
      else if !saw_short then int_ty 16 (!sign >= 0)
      else if !n_long >= 2 then int_ty 64 (!sign >= 0)
      else if !n_long = 1 then begin
        (* ILP32 wasm32: [long] is 32-bit, [long long] is 64-bit. *)
        ignore !saw_int; int_ty 32 (!sign >= 0)
      end else int_ty 32 (!sign >= 0)
    else
    match tz.L.kind with
    | L.Id "void" -> Void
    | L.Id "float" -> FloatTy 32
    | L.Id "double" -> ignore (accept s "long"); FloatTy 64
    | L.Id "_Bool" | L.Id "bool" -> bool_ty
    | L.Id "char" -> int_ty 8 (!sign >= 0) (* plain char: signed, see above *)
    | L.Id "short" -> ignore (accept s "int"); int_ty 16 (!sign >= 0)
    | L.Id "long" ->
        ignore (accept s "long"); ignore (accept s "int"); int_ty 64 (!sign >= 0)
    | L.Id "int" -> ignore (accept s "long"); ignore (accept s "long"); int_ty 32 (!sign >= 0)
    | L.Id ("struct" | "union" as kw) -> struct_or_union s kw start
    | L.Id "enum" -> enum_type s start
    | L.Id name ->
        (match Hashtbl.find_opt s.typedefs name with
         | Some ty -> ty
         | None ->
             (match List.assoc_opt name stdint_types with
              | Some ty -> ty
              | None -> fail tz.at ("Expected C type, found " ^ name)))
    | _ -> fail tz.at "Expected C type"
  in
  note_attrs ();
  (* post-type qualifiers: [char const *p] *)
  qualifiers ();
  note_attrs ();
  { sty = base; sconst = !is_const; sstatic = !is_static; sextern = !is_extern;
    stypedef = !is_typedef; sexport = !export_loop; spacked = !packed;
    sweak = !weak }

and struct_or_union s kw start =
  let is_struct = kw = "struct" in
  let e, p, _w = scan_attributes s in
  ignore e;
  let tag_opt =
    match (peek s).L.kind with
    | L.Id name when not (List.mem name reserved) ->
        ignore (take s); Some name
    | _ -> None
  in
  let _e2, p2, _w2 = scan_attributes s in
  let packed_here = p || p2 in
  if accept s "{" then begin
    let tag = match tag_opt with Some t -> t | None -> fresh s "__anon_" in
    if Hashtbl.mem s.struct_tags tag && tag_opt <> None then
      fail start ("Repeated struct/union definition: " ^ tag);
    Hashtbl.replace s.struct_tags tag ();
    let rec fields acc =
      if accept s "}" then acc
      else begin
        ignore (accept s ";");
        if accept s "}" then acc
        else begin
          let fty = (specifier s).sty in
          let rec declarators acc =
            let d = declarator s in
            let fty2 = d.wrap fty in
            (* Bitfields: encoded in the field name (existing record
               fields stay untouched for cross-frontend construction):
               named -> "<name>$bf<width>", unnamed -> "$bfpad<width>".
               The backend layout decodes the width and allocates the
               SysV-style storage unit; see uplc_c_v2_backend. *)
            let width =
              if accept s ":" then
                Some (Z.to_int (constant s (parse_assign s)))
              else None
            in
            let acc =
              match width with
              | None ->
                  (match d.dname with Some n -> (n, fty2) | None -> ("", fty2)) :: acc
              | Some w ->
                  if w < 0 then fail (at s) "Negative bitfield width";
                  (match fty2 with
                   | Int { bits; _ } ->
                       if w > bits then
                         fail (at s) "Bitfield width exceeds the width of its declared type"
                   | Named _ ->
                       if w > 32 then
                         fail (at s) "Bitfield width exceeds the width of its declared type"
                   | _ -> fail (at s) "Bitfield declared type must be an integer type");
                  (match d.dname with
                   | Some n ->
                       if w = 0 then fail (at s) "Named bitfield cannot have width 0";
                       (n ^ "$bf" ^ string_of_int w, fty2) :: acc
                   | None -> ("$bfpad" ^ string_of_int w, fty2) :: acc)
            in
            if accept s "," then declarators acc else acc
          in
          (* [acc] holds earlier declarations in order; [declarators]
             prepends, so reverse it before appending.  (The previous
             rev_append + final rev reversed multi-declarator fields
             such as [int u, v, l;], corrupting positional
             initializers for that shape.) *)
          let acc = acc @ List.rev (declarators []) in
          expect s ";";
          fields acc
        end
      end
    in
    let flds = fields [] in
    let pack = if packed_here then 1 else pack_at s start in
    s.structs_rev <-
      { stag = tag; skind = (if is_struct then `Struct else `Union); sfields = flds; spack = pack; sat = start } :: s.structs_rev;
    if is_struct then Struct (tag, flds, pack) else Union (tag, flds, pack)
  end else begin
    match tag_opt with
    | Some tag ->
        if is_struct then Named tag
        else Named tag (* union tags share the registry; backend reads kind *)
    | None -> fail start "Expected struct/union tag or body"
  end

and enum_type s start =
  let tag =
    match (peek s).L.kind with
    | L.Id name when not (List.mem name reserved) -> ignore (take s); name
    | _ -> fresh s "__uplc_enum_"
  in
  if accept s "{" then begin
    let rec values next acc =
      if accept s "}" then List.rev acc
      else begin
        let member, where = identifier s in
        let value =
          if accept s "=" then
            let v = constant s (parse_assign s) in v
          else next
        in
        if Hashtbl.mem s.constants member then fail where ("Repeated enumerator: " ^ member);
        Hashtbl.replace s.constants member value;
        if accept s "," then values (Z.succ value) ((member, value) :: acc)
        else (expect s "}"; List.rev ((member, value) :: acc))
      end
    in
    let members = values Z.zero [] in
    if members = [] then fail start "An enum must declare at least one enumerator";
    Hashtbl.replace s.enum_tags tag ();
    s.enums_rev <- (tag, members) :: s.enums_rev;
    Named tag
  end else Named tag

and declarator (s : state) : declarator =
  let stars = ref 0 in
  let rec star_loop () =
    if accept s "*" then begin
      incr stars;
      (match (peek s).L.kind with
       | L.Id ("const" | "__const" | "__const__" | "volatile" | "__volatile__"
               | "restrict" | "__restrict" | "__restrict__" | "__extension__") ->
           ignore (take s)
       | _ -> ());
      scan_attributes s |> ignore;
      star_loop ()
    end
  in star_loop ();
  let star_wrap (ty : ty) : ty =
    let rec go t n = if n <= 0 then t else go (Ptr t) (n - 1) in go ty !stars
  in
  let name = ref None and name_at = ref (at s) in
  let inner_wrap = ref (fun (t : ty) -> t) in
  if accept s "(" then begin
    let inner = declarator s in
    expect s ")";
    inner_wrap := (fun t -> inner.wrap t);
    (match inner.dname with Some n -> name := Some n; name_at := inner.dwrap_name_at | None -> ())
  end else begin
    match (peek s).L.kind with
    | L.Id id when not (List.mem id reserved) ->
        let n, where = identifier s in name := Some n; name_at := where
    | _ -> ()
  end;
  ignore (scan_attributes s);
  (* suffixes: first suffix is outermost *)
  let suffixes = ref [] in
  let rec suffix_loop () =
    ignore (scan_attributes s);
    if accept s "[" then begin
      if accept s "static" then ();
      ignore (accept s "const");
      let len =
        if is s "]" || is s "]]" then -1 else Z.to_int (constant s (parse_assign s)) in
      expect_close_bracket s;
      let len = if len < -1 then fail (at s) "Negative array size" else len in
      suffixes := (fun (t : ty) -> Array (t, len)) :: !suffixes;
      suffix_loop ()
    end else if is s "(" then begin
      ignore (take s);
      let params = parameter_list s in
      suffixes := (fun (t : ty) -> Fn (t, params)) :: !suffixes;
      suffix_loop ()
    end
  in suffix_loop ();
  let suffix_wrap (ty : ty) : ty =
    (* [!suffixes] is reverse-chronological (head = last suffix); folding
       left applies the last suffix innermost and the first suffix
       outermost, matching C declarator precedence (a[2][3] : [2] outer). *)
    List.fold_left (fun t f -> f t) ty !suffixes
  in
  { dname = !name; dwrap_name_at = !name_at;
    wrap = (fun ty -> !inner_wrap (suffix_wrap (star_wrap ty))) }

and parameter_list s : (string * ty) list =
  if accept s ")" then []
  else if is s "void" && kind_at s (s.pos + 1) = L.Symbol ")" then begin
    ignore (take s); ignore (take s); []
  end else
  (* G1: K&R bare-identifier parameter list [(a, b, n)] — record the
     names with placeholder types; the top-level definition logic
     merges the real types from the intervening declarations. *)
  let kr_names =
    let i = ref s.pos and names = ref [] in
    let rec loop () =
      match kind_at s !i with
      | L.Id name when not (List.mem name reserved) && not (is_type_name s name) ->
          names := name :: !names;
          incr i;
          (match kind_at s !i with
           | L.Symbol "," -> incr i; loop ()
           | L.Symbol ")" -> true
           | _ -> false)
      | _ -> false
    in
    if loop () && !names <> [] then begin
      s.pos <- !i + 1;
      s.kr_pending <- true;
      Some (List.rev !names)
    end else None
  in
  (match kr_names with
   | Some names -> List.map (fun n -> (n, i32_ty)) names
   | None ->
    let rec params acc =
      if accept s "..." then
        (expect s ")";
         (* Descent 3.2: hidden varargs buffer parameter. *)
         List.rev acc @ [ ("__va_ptr", Ptr (int_ty 8 false)) ])
      else begin
        let ty = (specifier s).sty in
        let d = declarator s in
        let ty = d.wrap ty in
        let ty =
          match ty with
          | Array (el, _) -> Ptr el
          | Fn _ -> Ptr ty
          | t -> t
        in
        let name = match d.dname with Some n -> n | None -> fresh s "__arg_" in
        if List.mem_assoc name acc then fail (at s) ("Duplicate parameter: " ^ name);
        let acc = (name, ty) :: acc in
        if accept s "," then params acc else (expect s ")"; List.rev acc)
      end
    in params [])

let rec parse_stmt s : stmt =
  let start = at s in
  if accept s "{" then begin
    (* Descent 3.9-3.11: fresh block scope for shadowing. *)
    s.scopes <- [] :: s.scopes;
    let items = block_items s in
    s.scopes <- List.tl s.scopes;
    mkstmt start (Block items)
  end
  else if accept s ";" then mkstmt start (Block [])
  else if is s "_Static_assert" then begin
    ignore (take s); expect s "("; ignore (parse_assign s);
    if accept s "," then ignore (parse_assign s);
    expect s ")"; expect s ";"; mkstmt start (Block [])
  end else if accept s "if" then begin
    expect s "("; let cond = parse_assign s in expect s ")";
    let yes = parse_stmt s in
    let no = if accept s "else" then Some (parse_stmt s) else None in
    mkstmt start (If (cond, yes, no))
  end else if accept s "while" then begin
    expect s "("; let cond = parse_assign s in expect s ")";
    mkstmt start (While (cond, parse_stmt s))
  end else if accept s "do" then begin
    let body = parse_stmt s in
    expect s "while"; expect s "("; let cond = parse_assign s in expect s ")"; expect s ";";
    mkstmt start (DoWhile (body, cond))
  end else if accept s "for" then begin
    expect s "(";
    s.scopes <- [] :: s.scopes;
    let init =
      if accept s ";" then None
      else if type_start s then Some (decl_stmt s)
      else begin let e = parse_comma s in expect s ";"; Some (mkstmt start (ExprStmt (Some e))) end
    in
    let cond = if is s ";" then None else Some (parse_assign s) in
    expect s ";";
    let step = if is s ")" then None else Some (parse_comma s) in
    expect s ")";
    let body = parse_stmt s in
    s.scopes <- List.tl s.scopes;
    mkstmt start (For (init, cond, step, body))
  end else if accept s "switch" then begin
    expect s "("; let value = parse_assign s in expect s ")"; expect s "{";
    let rec cases acc =
      if accept s "}" then List.rev acc
      else begin
        let label =
          if accept s "case" then Some (parse_assign s)
          else if accept s "default" then None
          else fail (at s) "Expected case/default label"
        in
        expect s ":";
        let rec body acc =
          if is s "case" || is s "default" || is s "}" then List.rev acc
          else body (parse_stmt s :: acc)
        in cases ((label, body []) :: acc)
      end
    in mkstmt start (Switch (value, cases []))
  end else if accept s "break" then (expect s ";"; mkstmt start Break)
  else if accept s "continue" then (expect s ";"; mkstmt start Continue)
  else if accept s "return" then begin
    if accept s ";" then mkstmt start (Return None)
    else begin let v = parse_assign s in expect s ";"; mkstmt start (Return (Some v)) end
  end else if accept s "goto" then begin
    let name, _ = identifier s in expect s ";"; mkstmt start (Goto name)
  end else if type_start s then decl_stmt s
  else begin
    (* label?  Id ':' stmt -- checked here because type_start excludes it *)
    let label =
      match (peek s).L.kind, kind_at s (s.pos + 1) with
      | L.Id name, L.Symbol ":" when not (List.mem name reserved) -> Some name
      | _ -> None
    in
    match label with
    | Some name -> ignore (take s); ignore (take s); mkstmt start (Label (name, parse_stmt s))
    | None ->
        let e = parse_comma s in expect s ";"; mkstmt start (ExprStmt (Some e))
  end

and block_items s =
  if accept s "}" then []
  else if (peek s).L.kind = L.Eof then fail (at s) "Unterminated block"
  else begin
    (* label at block level *)
    let is_label =
      match (peek s).L.kind, kind_at s (s.pos + 1) with
      | L.Id name, L.Symbol ":" when not (List.mem name reserved) -> true
      | _ -> false
    in
    if is_label then begin
      let start = at s in
      let name, _ = identifier s in expect s ":";
      let labelled = parse_stmt s in
      mkstmt start (Label (name, labelled)) :: block_items s
    end else if type_start s then begin
      let decls = decl_stmts s in
      decls @ block_items s
    end else begin
      let head = parse_stmt s in
      head :: block_items s
    end
  end

and decl_stmts s : stmt list =
  let start = at s in
  let sp = specifier s in
  if sp.stypedef then begin
    (* local typedef: register and emit nothing *)
    let rec go () =
      let d = declarator s in
      (match d.dname with
       | Some n -> Hashtbl.replace s.typedefs n (d.wrap sp.sty)
       | None -> fail start "Typedef requires a name");
      if accept s "," then go ()
    in go (); expect s ";";
    []
  end else if accept s ";" then []
  else begin
    let base = sp.sty in
    let rec declarators acc =
      let d = declarator s in
      let name =
        match d.dname with
        | Some n -> n
        | None -> fail (at s) "Declaration requires a name"
      in
      let ty = d.wrap base in
      (* Descent 3.9-3.11: the declared name shadows any typedef
         of the same spelling from here on in this scope. *)
      shadow_add s name;
      let init =
        if accept s "=" then Some (parse_assign s) else None
      in
      (* An in-body function declaration (e.g. [void f(int);] inside a
         block) declares no variable: emit no [Decl].  Materialising it
         as an uninitialised local slot would shadow the function and
         route calls through garbage frame contents.  Function-pointer
         variables ([Ptr (Fn ...)]) are unaffected. *)
      let is_fn_decl =
        Option.is_none init
        && (match ty with Fn _ -> true | Named tag ->
              (match Hashtbl.find_opt s.typedefs tag with
               | Some (Fn _) -> true
               | _ -> false)
            | _ -> false)
      in
      let acc =
        if is_fn_decl then acc
        else
          let info =
            { dty = ty; dname = name; did = fresh_decl s; dinit = init;
              dis_static = sp.sstatic; dis_const = sp.sconst;
              dis_extern = sp.sextern; dat = start }
          in
          mkstmt start (Decl info) :: acc
      in
      if accept s "," then declarators acc else acc
    in
    let decls = List.rev (declarators []) in
    expect s ";";
    decls
  end

and decl_stmt s : stmt =
  (match decl_stmts s with
   | [] -> mkstmt (at s) (Block [])
   | [single] -> single
   | _ :: _ as decls -> mkstmt (List.hd decls).at (Block decls))

(* One top-level declaration; returns the declarations it produces. *)
let top_declaration s : declaration list =
  let start = at s in
  let _pre_export, _pre_packed, _pre_weak = scan_attributes s in
  if accept s ";" then []
  else if is s "_Static_assert" then begin
    ignore (take s); expect s "("; ignore (parse_assign s);
    if accept s "," then ignore (parse_assign s);
    expect s ")"; expect s ";"; []
  end else begin
    let sp = specifier s in
    let _e2, _p2, _w2 = scan_attributes s in
    if accept s ";" then []
    else begin
      let rec declarators acc =
        s.kr_pending <- false;
        let d = declarator s in
        let kr = s.kr_pending in
        s.kr_pending <- false;
        let name =
          match d.dname with
          | Some n -> n
          | None -> fail (at s) "Top-level declaration requires a name"
        in
        let ty = d.wrap sp.sty in
        let e3, _p3, w3 = scan_attributes s in
        let export_loop = sp.sexport || _pre_export || e3 in
        let weak = sp.sweak || _pre_weak || _w2 || w3 in
        let stored_name = if weak then name ^ "#weak" else name in
        (match ty with
         | Fn (ret, params) when not sp.stypedef ->
             let parse_body params =
               (* Descent 3.10: parameters shadow typedef names. *)
               s.scopes <- List.map fst params :: s.scopes;
               s.pos <- s.pos - 1;
               let b = parse_stmt s in
               s.scopes <- List.tl s.scopes;
               Some b
             in
             let params, body =
               if kr && not (is s "{") && not (is s ";") && not (is s ",") then begin
                 (* G1: K&R declarations between [)] and [{]. *)
                 let rec kr_decls acc =
                   if is s "{" then List.rev acc
                   else begin
                     let ksp = specifier s in
                     let rec kds acc =
                       let kd = declarator s in
                       let kname =
                         match kd.dname with
                         | Some n -> n
                         | None -> fail (at s) "K&R declaration requires a name"
                       in
                       let acc = (kname, kd.wrap ksp.sty) :: acc in
                       if accept s "," then kds acc else acc
                     in
                     let acc = kds acc in
                     expect s ";";
                     kr_decls acc
                   end
                 in
                 let kdecls = kr_decls [] in
                 let merged =
                   List.map
                     (fun (pn, pty) ->
                       (pn, Option.value (List.assoc_opt pn kdecls) ~default:pty))
                     params
                 in
                 (merged, (ignore (take s); parse_body merged))
               end else if is s "{" then begin
                 ignore (take s);
                 (params, parse_body params)
               end else (params, None)
             in
             (* Descent 3.13: a comma separates further declarators
                sharing these specifiers; only consume [;] here when
                the next token is not that comma. *)
             if body = None && not (is s ",") then expect s ";";
             if sp.sstatic then s.static_fns <- stored_name :: s.static_fns;
             let f =
               { fname = stored_name; fret = ret; fparams = params; fbody = body;
                 fexport_loop = export_loop; fat = start }
             in
             acc @ [ FunctionDecl f ]
         | _ ->
             let init =
               if accept s "=" then Some (parse_assign s) else None
             in
             if sp.stypedef then begin
               Hashtbl.replace s.typedefs name ty;
               acc @ [ TypedefDecl (name, ty, start) ]
             end else begin
               (* File-scope variables shadow typedef names. *)
               shadow_add s name;
               if sp.sstatic && not sp.sextern then
                 s.static_globals <- stored_name :: s.static_globals;
               acc @ [ GlobalDecl
                         { gty = ty; gname = stored_name; ginit = init;
                           gconst = sp.sconst; gextern = sp.sextern; gat = start } ]
             end)
        |> fun acc ->
        if accept s "," then declarators acc else acc
      in
      let decls = declarators [] in
      if List.exists (function FunctionDecl _ -> true | _ -> false) decls then
        (* function declarator already consumed ';' or body *)
        decls
      else (expect s ";"; decls)
    end
  end

(* [clang -E] output can carry foreign [#pragma] directives the shared
   preprocessor does not know (PureDOOM emits MSVC-style
   [#pragma warning(...)], [#pragma comment(...)],
   [#pragma implementation ...]). Wave P1: clearly-foreign pragmas are
   still dropped (keeping line numbers intact), but unknown pragmas in
   the uplC vocabulary — including typos of known kinds — are refused
   with a did-you-mean suggestion instead of being silently dropped. *)
let foreign_pragmas =
  [ "warning"; "comment"; "implementation"; "GCC"; "clang"; "once";
    "STDC"; "push_macro"; "pop_macro"; "region"; "endregion"; "message";
    "push"; "pop"; "omp"; "ident"; "sccs"; "copyright" ]

let drop_unknown_pragmas ~filename source =
  let known = [ "target"; "blaster"; "test"; "pack" ] in
  let lines = String.split_on_char '\n' source in
  let buf = Buffer.create (String.length source) in
  let first = ref true in
  List.iteri
    (fun idx line ->
      if not !first then Buffer.add_char buf '\n';
      first := false;
      let trimmed = String.trim line in
      let pragma_word =
        if String.starts_with ~prefix:"#pragma" trimmed then begin
          let rest = String.trim (String.sub trimmed 7 (String.length trimmed - 7)) in
          let endw = ref 0 in
          while !endw < String.length rest
                && (let c = rest.[!endw] in
                    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_') do
            incr endw
          done;
          Some (String.sub rest 0 !endw)
        end else None in
      (match pragma_word with
       | Some word when not (List.mem word known) && not (List.mem word foreign_pragmas) ->
           let at : Loc.t =
             { filename; line_start = idx + 1; line_end = idx + 1;
               col_start = 0; col_end = String.length word + 8 } in
           let suggestion =
             Cabol_backend.Diagnostic_suggest.did_you_mean word known in
           let msg, help =
             match suggestion with
             | Some sug ->
                 (Printf.sprintf "unknown #pragma: %s; did you mean '%s'?" word sug,
                  Some "known pragmas: target, blaster, test, pack")
             | None ->
                 (Printf.sprintf "unknown #pragma: %s" word,
                  Some "known pragmas: target, blaster, test, pack") in
           fail ?help at msg
       | _ -> ());
      let drop =
        match pragma_word with
        | Some word -> List.mem word foreign_pragmas
        | None -> false in
      if drop then () else Buffer.add_string buf line)
    lines;
  Buffer.contents buf

(* [.867] leading-dot float literals: the shared lexer only starts a
   number at a digit. Insert a [0] before a [.digit] that does not
   follow an identifier/digit/dot (member access, [1.5], [...]) and is
   outside any string/character literal. Runs before the shared
   preprocessor so source origins stay consistent. *)
let fix_leading_dot_floats source =
  let n = String.length source in
  let buf = Buffer.create n in
  let quote = ref '\x00' in
  let prev = ref '\x00' in
  let is_digit c = c >= '0' && c <= '9' in
  let is_ident c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c = '_'
  in
  let i = ref 0 in
  while !i < n do
    let c = source.[!i] in
    if !quote <> '\x00' then begin
      Buffer.add_char buf c;
      if c = '\\' && !i + 1 < n then begin
        Buffer.add_char buf source.[!i + 1];
        prev := source.[!i + 1];
        i := !i + 2
      end else begin
        if c = !quote then quote := '\x00';
        prev := c;
        incr i
      end
    end else if c = '"' || c = '\'' then begin
      Buffer.add_char buf c;
      quote := c;
      prev := c;
      incr i
    end else if
      c = '.' && !i + 1 < n && is_digit source.[!i + 1]
      && not (is_ident !prev || !prev = '.')
    then begin
      Buffer.add_char buf '0';
      Buffer.add_char buf '.';
      prev := '.';
      incr i
    end else begin
      Buffer.add_char buf c;
      prev := c;
      incr i
    end
  done;
  Buffer.contents buf

(* ---- per-TU isolation renaming (multi-TU linking) ---- *)

(* With a [tu_prefix] (e.g. [__tu0_]), rename this TU's file-scope
   [static] functions/globals, its defined struct/union/enum tags, and
   its enumerator names so several TUs can merge into one program
   without collisions.  Extern linkage names are untouched.  Renames
   are scope-aware: a local/parameter shadowing a file-scope name is
   left alone.  Existing AST record fields are preserved exactly. *)
let rename_tu_program ~prefix ~static_fns ~static_globals (prog : program) :
    program =
  let defined_tags =
    List.map (fun (d : struct_def) -> d.stag) prog.structs
    @ List.map fst prog.enums
  in
  let enum_members =
    List.concat_map (fun (_, ms) -> List.map fst ms) prog.enums
  in
  let rename_tag t = if List.mem t defined_tags then prefix ^ t else t in
  let rename_name bound n =
    if List.mem n bound then n
    else if List.mem n static_fns || List.mem n static_globals then prefix ^ n
    else if List.mem n enum_members then prefix ^ n
    else n
  in
  let rec rty (t : ty) : ty =
    match t with
    | Ptr u -> Ptr (rty u)
    | Array (u, n) -> Array (rty u, n)
    | Struct (tag, fs, pk) ->
        Struct (rename_tag tag, List.map (fun (n, u) -> (n, rty u)) fs, pk)
    | Union (tag, fs, pk) ->
        Union (rename_tag tag, List.map (fun (n, u) -> (n, rty u)) fs, pk)
    | Named tag -> Named (rename_tag tag)
    | Fn (r, ps) -> Fn (rty r, List.map (fun (n, u) -> (n, rty u)) ps)
    | Void | Int _ | FloatTy _ as t -> t
  in
  let rec rexpr bound (e : expr) : expr =
    let node =
      match e.node with
      | Name n -> Name (rename_name bound n)
      | Member (a, f) -> Member (rexpr bound a, f)
      | Arrow (a, f) -> Arrow (rexpr bound a, f)
      | Index (a, b) -> Index (rexpr bound a, rexpr bound b)
      | Call (c, args) -> Call (rexpr bound c, List.map (rexpr bound) args)
      | Unary (op, a) -> Unary (op, rexpr bound a)
      | Binary (op, a, b) -> Binary (op, rexpr bound a, rexpr bound b)
      | Ternary (a, b, c) -> Ternary (rexpr bound a, rexpr bound b, rexpr bound c)
      | Cast (t, a) -> Cast (rty t, rexpr bound a)
      | Assign (op, a, b) -> Assign (op, rexpr bound a, rexpr bound b)
      | IncDec (a, d, p) -> IncDec (rexpr bound a, d, p)
      | SizeofTy t -> SizeofTy (rty t)
      | SizeofExpr a -> SizeofExpr (rexpr bound a)
      | InitList items ->
          InitList (List.map (fun (f, v) -> (f, rexpr bound v)) items)
      | CompoundLit (id, t, items) ->
          CompoundLit (id, rty t, List.map (fun (f, v) -> (f, rexpr bound v)) items)
      | Comma (a, b) -> Comma (rexpr bound a, rexpr bound b)
      | IntLit _ | FloatLit _ | StringLit _ as node -> node
    in
    { e with node }
  and rstmt bound (s : stmt) : stmt * string list =
    match s.stmt with
    | Block ss ->
        let bound' = ref bound and acc = ref [] in
        List.iter
          (fun st ->
            let st', b' = rstmt !bound' st in
            acc := st' :: !acc;
            bound' := b')
          ss;
        ({ s with stmt = Block (List.rev !acc) }, !bound')
    | Decl info ->
        let info' =
          { info with
            dty = rty info.dty;
            dinit = Option.map (rexpr (info.dname :: bound)) info.dinit }
        in
        ({ s with stmt = Decl info' }, info.dname :: bound)
    | ExprStmt e ->
        ({ s with stmt = ExprStmt (Option.map (rexpr bound) e) }, bound)
    | If (c, a, b) ->
        let a', _ = rstmt bound a in
        let b' = Option.map (fun x -> fst (rstmt bound x)) b in
        ({ s with stmt = If (rexpr bound c, a', b') }, bound)
    | While (c, b) ->
        let b', _ = rstmt bound b in
        ({ s with stmt = While (rexpr bound c, b') }, bound)
    | DoWhile (b, c) ->
        let b', _ = rstmt bound b in
        ({ s with stmt = DoWhile (b', rexpr bound c) }, bound)
    | For (i, c, st, b) ->
        let i', bound1 =
          match i with
          | Some x -> let x', b' = rstmt bound x in (Some x', b')
          | None -> (None, bound)
        in
        let b', _ = rstmt bound1 b in
        ({ s with
           stmt =
             For (i', Option.map (rexpr bound1) c, Option.map (rexpr bound1) st, b') },
         bound)
    | Switch (v, cases) ->
        let cases' =
          List.map
            (fun (lab, ss) ->
              let _, ss' =
                List.fold_left
                  (fun (bacc, acc) st ->
                    let st', b' = rstmt bacc st in
                    (b', acc @ [ st' ]))
                  (bound, []) ss
              in
              (Option.map (rexpr bound) lab, ss'))
            cases
        in
        ({ s with stmt = Switch (rexpr bound v, cases') }, bound)
    | Return e ->
        ({ s with stmt = Return (Option.map (rexpr bound) e) }, bound)
    | Label (lbl, inner) ->
        let inner', b' = rstmt bound inner in
        ({ s with stmt = Label (lbl, inner') }, b')
    | Break | Continue | Goto _ as node ->
        ({ s with stmt = node }, bound)
  in
  let rmembers ms = List.map (fun (n, z) -> (prefix ^ n, z)) ms in
  let declarations =
    List.map
      (function
        | TypedefDecl (n, t, at) -> TypedefDecl (n, rty t, at)
        | EnumDecl (tag, ms, at) -> EnumDecl (rename_tag tag, rmembers ms, at)
        | GlobalDecl g ->
            GlobalDecl
              { g with
                gty = rty g.gty;
                gname =
                  (if List.mem g.gname static_globals then prefix ^ g.gname
                   else g.gname);
                ginit = Option.map (rexpr []) g.ginit }
        | FunctionDecl f ->
            FunctionDecl
              { f with
                fname =
                  (if List.mem f.fname static_fns then prefix ^ f.fname else f.fname);
                fret = rty f.fret;
                fparams = List.map (fun (n, t) -> (n, rty t)) f.fparams;
                fbody =
                  Option.map
                    (fun b -> fst (rstmt (List.map fst f.fparams) b)) f.fbody })
      prog.declarations
  in
  { prog with
    declarations;
    structs =
      List.map
        (fun (d : struct_def) ->
          { d with
            stag = rename_tag d.stag;
            sfields = List.map (fun (n, t) -> (n, rty t)) d.sfields })
        prog.structs;
    enums = List.map (fun (tag, ms) -> (rename_tag tag, rmembers ms)) prog.enums }

let parse ~filename ?include_dirs ?tu_prefix source =
  let source_ref = try Ok (drop_unknown_pragmas ~filename source) with Parse_error d -> Error d in
  match source_ref with
  | Error d -> Error d
  | Ok source ->
  let source = fix_leading_dot_floats source in
  match Uplc_c_preprocess.preprocess ~filename ?include_dirs source with
  | Error d -> Error d
  | Ok processed ->
      (match L.lex processed.source with
       | Error d -> Error d
       | Ok tokens ->
           let pack_pragmas =
             List.filter_map
               (fun (p : Uplc_c_ast.pragma) ->
                 if p.kind = "pack" then Some (p.at, p.text) else None)
               processed.pragmas
           in
           let s =
             { tokens; pos = 0;
               typedefs = Hashtbl.create 32;
               struct_tags = Hashtbl.create 32;
               enum_tags = Hashtbl.create 32;
               constants = Hashtbl.create 32;
               structs_rev = []; enums_rev = []; anon = 0; decl_counter = 0;
               static_fns = []; static_globals = [];
               pack_pragmas;
               scopes = []; file_shadow = []; kr_pending = false }
           in
           List.iter (fun (n, ty) -> Hashtbl.replace s.typedefs n ty) stdint_types;
           try
             let rec decls acc =
               if (peek s).L.kind = L.Eof then List.rev acc
               else decls (List.rev_append (top_declaration s) acc)
             in
             let declarations = decls [] in
             let prog =
               { declarations;
                 structs = List.rev s.structs_rev;
                 enums = List.rev s.enums_rev;
                 pack_pragmas;
                 target = processed.target }
             in
             (match tu_prefix with
              | None -> Ok prog
              | Some pfx ->
                  Ok (rename_tu_program ~prefix:pfx
                        ~static_fns:s.static_fns
                        ~static_globals:s.static_globals prog))
           with Parse_error d -> Error d)
