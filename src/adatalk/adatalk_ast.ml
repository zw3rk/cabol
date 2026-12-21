(** AdaTalk AST. Spans are [Diagnostic.loc] with 1-based lines and
    0-based columns (the [spada_lex] convention). *)

type span = Cabol_backend.Diagnostic.loc

(* Wave P1: [Refuse (code, span, message, help, related)]. *)
exception Refuse of string * span * string * string option
  * Cabol_backend.Diagnostic.related_span list

let refuse ?help ?(related = []) code sp msg =
  raise (Refuse (code, sp, msg, help, related))

let dummy_span ~path =
  { Cabol_backend.Diagnostic.filename = path; line_start = 1; col_start = 0;
    line_end = 1; col_end = 0 }

(** Bijective ASCII mangler for IR/UPLC binder names: [_] -> [__],
    any other non-alphanumeric character [c] -> [_xHH_] (uppercase hex).
    The encoding is injective because a literal [_] is always escaped,
    so a single [_x.._] sequence can only arise from an escape. *)
let mangle name =
  let buf = Buffer.create (String.length name * 2 + 4) in
  Buffer.add_string buf "at_";
  let hex = "0123456789ABCDEF" in
  String.iter
    (fun c ->
      if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') then Buffer.add_char buf c
      else if c = '_' then Buffer.add_string buf "__"
      else begin
        let n = Char.code c in
        Buffer.add_char buf '_';
        Buffer.add_char buf 'x';
        Buffer.add_char buf hex.[n / 16];
        Buffer.add_char buf hex.[n mod 16];
        Buffer.add_char buf '_'
      end)
    name;
  Buffer.contents buf

let reserved_prefixes = [ "cir_"; "cirjoin_"; "at_"; "adatalk$"; "talk$" ]

let starts_with ~prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let is_reserved name =
  List.exists (fun prefix -> starts_with ~prefix:prefix name) reserved_prefixes

type block = { blk_params : string list; blk_body : expr list; blk_span : span }

and expr = { e_node : expr_node; e_span : span; e_paren : bool }

and expr_node =
  | EInt of Z.t
  | EStr of string
  | ESym of string
  | EBool of bool
  | ENil
  | EChar of int
  | EVar of string
  | ESelf
  | ESuper
  | EBlockLit of block
  | EArrayLit of expr list
  | ESend of { recv : expr; sel : string; args : expr list }
  | ECascade of {
      recv : expr;
      first_sel : string;
      first_args : expr list;
      rest : (string * expr list * span) list;
    }
  | EAssign of string * expr
  | EReturn of expr

type method_def = {
  m_selector : string;
  m_params : string list;
  m_temps : string list;
  m_body : expr list;
  m_span : span;
  m_category : string;
  m_class : string;
}

type class_def = {
  c_super : string;
  c_name : string;
  c_ivars : string list;
  c_uses : string list;
  c_span : span;
}

type protocol_def = {
  p_name : string;
  p_selectors : string list;
  p_span : span;
}

type program = {
  prog_classes : class_def list;
  prog_protocols : protocol_def list;
  prog_methods : method_def list list; (* grouped by method set *)
  prog_span : span;
}

let all_methods prog = List.concat prog.prog_methods

let mk_method ~cls ~category ~sel ~params ~temps ~body ~span =
  { m_selector = sel; m_params = params; m_temps = temps; m_body = body;
    m_span = span; m_category = category; m_class = cls }
