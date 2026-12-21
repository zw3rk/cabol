type span = Cabol_backend.Diagnostic.loc

(* Wave P1: [Refuse (code, span, message, help, related)]. *)
exception Refuse of string * span * string * string option
  * Cabol_backend.Diagnostic.related_span list

let refuse ?help ?(related = []) code sp msg =
  raise (Refuse (code, sp, msg, help, related))

let language_id = "lamada"
let lovelace_max = Z.of_string "45000000000000000"

let counter = ref 0
let node_counter () =
  incr counter;
  !counter

type sx_node =
  | SInt of Z.t
  | SBytes of bytes
  | SStr of string
  | SBool of bool
  | SIdent of string
  | SDefRef of string
  | SList of sx list

and sx = {
  sx_id : int;
  sx_node : sx_node;
  sx_span : span;
  sx_scopes : int list;
  (* Wave P1: for macro-template nodes, the [define-syntax]
      template span this node was instantiated from ([sx_span] is
      re-stamped to the macro call site). *)
  sx_def_span : span option;
}

let mk ?(scopes = []) sp node =
  { sx_id = node_counter (); sx_node = node; sx_span = sp; sx_scopes = scopes;
    sx_def_span = None }

let ident sp name = mk sp (SIdent name)
let name_of = function
  | { sx_node = SIdent n; _ } -> Some n
  | { sx_node = SDefRef n; _ } -> Some n
  | _ -> None

let is_ident sx name = name_of sx = Some name
let span_of sx = sx.sx_span
let list_of = function { sx_node = SList xs; _ } -> Some xs | _ -> None

type ty =
  | TInt
  | TBool
  | TBytes
  | THash28_nom of string
  | THash32
  | TAssetName
  | TPosix
  | TUnit
  | TOpaque
  | TLovelace
  | TBps
  | TList of ty
  | TOption of ty
  | TMap of ty * ty
  | TTuple of ty list
  | TRecord_ref of string
  | TVariant_ref of string
  | TBls_g1
  | TBls_g2
  | TBls_ml
  | TVar of (int * ty ref)

let var_counter = ref 0
let ty_var () =
  incr var_counter;
  let n = !var_counter in
  let rec r = ref (TVar (n, r)) in
  TVar (n, r)

let rec prune = function
  | TVar (_, r) as v ->
      let t = !r in
      if t == v then v
      else
        let t = prune t in
        r := t;
        t
  | t -> t

let rec string_of_ty t =
  match prune t with
  | TInt -> "int"
  | TBool -> "bool"
  | TBytes -> "bytes"
  | THash28_nom n -> n
  | THash32 -> "hash32"
  | TAssetName -> "asset-name"
  | TPosix -> "posix-time"
  | TUnit -> "unit"
  | TOpaque -> "data"
  | TLovelace -> "lovelace"
  | TBps -> "basis-points"
  | TList a -> "(list " ^ string_of_ty a ^ ")"
  | TOption a -> "(option " ^ string_of_ty a ^ ")"
  | TMap (a, b) -> "(map " ^ string_of_ty a ^ " " ^ string_of_ty b ^ ")"
  | TTuple ts -> "(tuple " ^ String.concat " " (List.map string_of_ty ts) ^ ")"
  | TRecord_ref n -> n
  | TVariant_ref n -> n
  | TBls_g1 -> "bls-g1"
  | TBls_g2 -> "bls-g2"
  | TBls_ml -> "bls-ml-result"
  | TVar _ -> "?int"

let is_int_like = function
  | TInt | TLovelace | TBps | TPosix -> true
  | _ -> false

let is_bytes_like = function
  | TBytes | THash28_nom _ | THash32 | TAssetName -> true
  | _ -> false

type field_info = { fi_name : string; fi_ty : ty; fi_span : span }

type record_info = {
  ri_name : string;
  ri_tag : int;
  ri_fields : field_info list;
  ri_span : span;
}

type arm_info = {
  ai_name : string;
  ai_tag : int;
  ai_fields : field_info list;
  ai_span : span;
}

type variant_info = {
  vi_name : string;
  vi_arms : arm_info list;
  vi_span : span;
}

type program = { prog_name : string; prog_span : span; prog_decls : sx list }

let program_of_sx path forms =
  let err sp msg = Error ("LAMA-E-PARSE", sp, msg) in
  match forms with
  | [ ({ sx_node = SList (h :: name :: decls); sx_span = sp; _ } as _whole) ] ->
      (match name_of h with
      | Some "module" -> (
          match name_of name with
          | Some n -> Ok { prog_name = n; prog_span = sp; prog_decls = decls }
          | None -> err sp "module name must be an identifier")
      | _ ->
          (* Bare declaration sequence (tests / fragments). *)
          Ok { prog_name = "lamada"; prog_span = sp; prog_decls = forms })
  | _ ->
      let sp =
        match forms with
        | f :: _ -> span_of f
        | [] ->
            {
              Cabol_backend.Diagnostic.filename = path;
              line_start = 1;
              line_end = 1;
              col_start = 0;
              col_end = 0;
            }
      in
      if forms = [] then err sp "empty source: expected (module <name> ...)"
      else
        Ok { prog_name = "lamada"; prog_span = sp; prog_decls = forms }
