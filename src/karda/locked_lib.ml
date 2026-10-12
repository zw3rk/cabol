(* Karda locked libraries in source (EP-KARDA M3).

   A library file declares [module X;] and nominal checked data types with
   [constrType] (design AUTH:943-960). [imports:] resolves front to back:
   [X.karda] beside the importing file, the embedded library, then
   Family_datums. The [.karda] extension is provisional: the design names
   the files [PlutusV3.q] and [VestingDatumV1.q]. Library shape failures
   are KARD-E2906; lexing shares the surface lexer (KARD-E2800). *)

open Locked_ast
open Locked_lex

(** The provisional library extension. *)
let source_extension = ".karda"

exception Lib_fail of S.span * string

type cursor = { toks : ltoken array; mutable idx : int }

let peek (c : cursor) =
  if c.idx < Array.length c.toks then Some c.toks.(c.idx).tok else None

let current (c : cursor) =
  if c.idx < Array.length c.toks then Some c.toks.(c.idx) else None

let take (c : cursor) =
  let t = current c in
  if c.idx < Array.length c.toks then c.idx <- c.idx + 1;
  t

let tok_span (t : ltoken) =
  span_of ~line:t.line ~start_col:t.col ~end_col:t.end_col

let fail span message = raise (Lib_fail (span, message))

let expect (c : cursor) (kind : token) (what : string) =
  match current c with
  | Some t when t.tok = kind ->
      ignore (take c);
      t
  | Some t ->
      fail (tok_span t) (Printf.sprintf "expected %s" what)
  | None ->
      fail (point_span ~line:1 ~col:1) (Printf.sprintf "expected %s" what)

let expect_ident (c : cursor) (what : string) =
  match take c with
  | Some t -> (
      match t.tok with
      | TIdent name -> (name, tok_span t)
      | _ -> fail (tok_span t) ("expected " ^ what))
  | None -> fail (point_span ~line:1 ~col:1) ("expected " ^ what)

(** A backtick symbol vector ([`a`b…]), possibly empty. *)
let parse_syms (c : cursor) : (string * S.span) list =
  let rec loop acc =
    match current c with
    | Some ({ tok = TSym name; _ } as t) ->
        ignore (take c);
        loop ((name, tok_span t) :: acc)
    | _ -> List.rev acc
  in
  loop []

type typedef = {
  tname : string;
  ttag : int;
  tfields : (string * FD.plutus_type) list;
  tspan : S.span;
}

type library = {
  lmodule : string * S.span;
  limports : (string * S.span) list;
  ltypes : typedef list;
}

let parse_dotted (c : cursor) : (string * S.span) * (string * S.span) =
  let (m, mspan) = expect_ident c "a module name" in
  ignore (expect c TDot "`.` between the module and the type");
  let (t, tspan) = expect_ident c "a type name" in
  ((m, mspan), (t, tspan))

let scalar_of_dotted (((m, _), (t, tspan)) : (string * S.span) * (string * S.span))
    : FD.plutus_type =
  match m, t with
  | "PlutusV3", "PubKeyHash" -> FD.T_pub_key_hash
  | "PlutusV3", "POSIXTime" -> FD.T_posix_time
  | _ ->
      fail tspan
        (Printf.sprintf
           "unknown scalar type `%s.%s`: M3 libraries spell \
            PlutusV3.PubKeyHash and PlutusV3.POSIXTime" m t)

let parse_typedef (c : cursor) : typedef =
  let (name, name_span) = expect_ident c "a type name" in
  ignore (expect c TColon "`:` after the type name");
  let ((m, _), (t, _)) = parse_dotted c in
  if m <> "PlutusV3" || t <> "constrType" then
    fail name_span
      (Printf.sprintf
         "`%s` must be defined with PlutusV3.constrType (M3 libraries define \
          nominal checked data types only)" name);
  ignore (expect c TLbrack "`[` (constrType[tag; keys!(types)])");
  let tag =
    match take c with
    | Some { tok = TInt z; _ } -> z
    | Some t -> fail (tok_span t) "expected the constructor index integer"
    | None -> fail name_span "expected the constructor index integer"
  in
  let tag =
    if Z.sign tag < 0 || not (Z.fits_int tag) then
      fail name_span
        "the constructor index must be a non-negative integer fitting the host"
    else Z.to_int tag
  in
  ignore (expect c TSemi "`;` between the constructor index and the fields");
  let keys = parse_syms c in
  ignore (expect c TBang "`!` between the field keys and the field types");
  ignore (expect c TLParen "`(` opening the field types");
  let types = ref [] in
  let rec type_loop () =
    match peek c with
    | Some TRParen -> ignore (take c)
    | Some _ ->
        let dotted = parse_dotted c in
        types := scalar_of_dotted dotted :: !types;
        (match peek c with
         | Some TSemi ->
             ignore (take c);
             type_loop ()
         | Some TRParen -> ignore (take c)
         | Some _ ->
             fail
               (match current c with
                | Some t -> tok_span t
                | None -> name_span)
               "expected `;` or `)` in the field types"
         | None -> fail name_span "expected `)` closing the field types")
    | None -> fail name_span "expected `)` closing the field types"
  in
  type_loop ();
  ignore (expect c TRbrack "`]` closing the constrType");
  (match peek c with
   | Some TSemi -> ignore (take c)
   | _ -> ());
  let key_names = List.map fst keys in
  let unique = List.sort_uniq String.compare key_names in
  if List.length unique <> List.length key_names then
    fail name_span
      "the field dictionary must have unique keys and the same number of \
       type values (AUTH:943-960)";
  if List.length key_names <> List.length !types then
    fail name_span
      (Printf.sprintf
         "the field dictionary must have unique keys and the same number of \
          type values (AUTH:943-960): %d keys, %d types" (List.length key_names)
         (List.length !types));
  { tname = name;
    ttag = tag;
    tfields = List.combine key_names (List.rev !types);
    tspan = name_span }

let parse_library (toks : ltoken list) : library =
  let c = { toks = Array.of_list toks; idx = 0 } in
  (match peek c with
   | Some (TIdent "module") -> ignore (take c)
   | Some _ ->
       fail
         (match current c with
          | Some t -> tok_span t
          | None -> point_span ~line:1 ~col:1)
         "a library file must start with `module X;`"
   | None -> fail (point_span ~line:1 ~col:1) "expected `module X;`");
  let (module_name, module_span) = expect_ident c "the module name" in
  ignore (expect c TSemi "`;` after the module name");
  let imports = ref [] in
  (match peek c with
   | Some (TIdent "imports") ->
       ignore (take c);
       ignore (expect c TColon "`:` after `imports`");
       let syms = parse_syms c in
       ignore (expect c TSemi "`;` closing the imports line");
       if syms = [] then fail module_span "imports takes a backtick symbol vector";
       imports := syms
   | _ -> ());
  List.iter
    (fun (name, span) ->
      if name <> "PlutusV3" then
        fail span
          (Printf.sprintf
             "library imports resolve only `PlutusV3` in M3; `%s` is not \
              importable here (no transitive library imports yet)" name))
    !imports;
  let types = ref [] in
  let rec loop () =
    match peek c with
    | None -> ()
    | Some (TIdent _) ->
        let td = parse_typedef c in
        if List.exists (fun (t : typedef) -> t.tname = td.tname) !types then
          fail td.tspan
            (Printf.sprintf "duplicate type definition `%s`" td.tname);
        types := td :: !types;
        loop ()
    | Some _ ->
        fail
          (match current c with
           | Some t -> tok_span t
           | None -> module_span)
          "expected a type definition (`Name:PlutusV3.constrType[tag; \
           keys!(types)];)"
  in
  loop ();
  { lmodule = (module_name, module_span);
    limports = !imports;
    ltypes = List.rev !types }

let snake_of (name : string) : string =
  let buf = Buffer.create (String.length name + 4) in
  String.iteri
    (fun i c ->
      if c >= 'A' && c <= 'Z' then (
        if i > 0 then Buffer.add_char buf '_';
        Buffer.add_char buf (Char.lowercase_ascii c))
      else Buffer.add_char buf (Char.lowercase_ascii c))
    name;
  Buffer.contents buf

let schema_of_library ~(source : string) (lib : library) : FD.schema =
  let (module_name, _) = lib.lmodule in
  { FD.module_name;
    snake_name = snake_of module_name;
    constructors =
      List.map
        (fun (td : typedef) ->
          { FD.cname = td.tname;
            ctag = td.ttag;
            cfields =
              List.map
                (fun (fname, ftype) -> { FD.fname; ftype })
                td.tfields })
        lib.ltypes;
    shape_source = source;
    note = None;
    alternates = [] }

let parse_text ~(expect : string) ~(source : string) (text : string) :
    FD.schema =
  (match lex text with
   | Error (span, message) -> refuse code_lex span message
   | Ok toks -> (
       match
         (try Ok (parse_library toks) with Lib_fail (span, message) ->
           Error (span, message))
       with
       | Error (span, message) ->
           refuse code_lib span (Printf.sprintf "%s (in %s)" message source)
       | Ok lib ->
           let (got, _) = lib.lmodule in
           if got <> expect then
             refuse code_lib
               (snd lib.lmodule)
               (Printf.sprintf
                  "library file %s declares module %s; expected module %s"
                  source got expect);
           schema_of_library ~source lib))

(** The embedded libraries: import name → source text. *)
let embedded =
  [ ("VestingDatumV1", Locked_lib_text.vesting_datum_v1) ]

let load_embedded (name : string) : FD.schema option =
  match List.assoc_opt name embedded with
  | None -> None
  | Some text ->
      Some
        (parse_text ~expect:name
           ~source:("embedded src/karda/lib/" ^ name ^ source_extension)
           text)

let load_file ~(dir : string) (name : string) : FD.schema option =
  let path = Filename.concat dir (name ^ source_extension) in
  if not (Sys.file_exists path) then None
  else
    let text =
      try
        let ic = open_in_bin path in
        Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
            really_input_string ic (in_channel_length ic))
      with Sys_error message ->
        refuse code_lib
          (point_span ~line:1 ~col:1)
          (Printf.sprintf "cannot read library file %s: %s" path message)
    in
    Some (parse_text ~expect:name ~source:path text)

(** The installed module set (moved from check_program: exact-canonical
    spelling first, the either-spelling lookup second — the colliding
    CamelCase siblings keep their own shapes, KRD-14). *)
let find_installed (name : string) : FD.schema option =
  match
    List.find_opt
      (fun (s : FD.schema) ->
        String.equal s.FD.module_name name || String.equal s.FD.snake_name name)
      (FD.load ())
  with
  | Some schema -> Some schema
  | None -> FD.find name

(** Resolve one import, front to back: the sibling file, the embedded
    library, the installed set. A present-but-broken sibling file is a
    located error, never a fall-through. *)
let load ~(dir : string) (name : string) : FD.schema option =
  match load_file ~dir name with
  | Some _ as found -> found
  | None -> (
      match load_embedded name with
      | Some _ as found -> found
      | None -> find_installed name)
