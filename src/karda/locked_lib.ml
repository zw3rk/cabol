(* Karda locked libraries in source (EP-KARDA M3/M4).

   A library file declares [module X;] and nominal checked data types with
   [constrType] (design AUTH:943-960). [imports:] resolves front to back:
   [X.karda] beside the importing file, the embedded library, then
   Family_datums. The [.karda] extension is provisional: the design names
   the files [PlutusV3.q] and [VestingDatumV1.q]. Library shape failures
   are KARD-E2906; lexing shares the surface lexer (KARD-E2800).

   M4 adds the PlutusV3 adapter itself: library lambdas (the validator
   combinators, inlined where applied), extended field types (Data,
   nominal and opaque references besides the M3 scalars), arity-only
   types ([TxInfo:PlutusV3.constrType[0; 16]]), opaque types
   ([ScriptInfo:PlutusV3.opaqueType]), checked-view declarations
   ([view TxInfo.validity.from;], provisional) and validator-combinator
   declarations ([combinator spendingValidator[spending; datum; 2];],
   provisional). *)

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

(** A dotted path ([TxInfo.validity.from]): at least two identifiers. *)
let parse_dotted_path (c : cursor) : (string * S.span) list =
  let first = expect_ident c "a dotted path" in
  let rest = ref [] in
  let rec loop () =
    match peek c with
    | Some TDot ->
        ignore (take c);
        let (name, span) = expect_ident c "a name after `.`" in
        rest := (name, span) :: !rest;
        loop ()
    | _ -> ()
  in
  loop ();
  if !rest = [] then
    fail (snd first) "a dotted path names at least two parts, as in TxInfo.signatories";
  first :: List.rev !rest

type field_type =
  | FScalar of FD.plutus_type
  | FData
  | FOpaque of string
  | FNominal of string
  | FShape of shape_kind

type typedef = {
  tname : string;
  ttag : int option;         (* None = opaque: reads below refuse E2903 *)
  tarity_only : int option;  (* Some n = tag + arity, fields via views *)
  tfields : (string * field_type) list;
  tspan : S.span;
}

(** A checked-view declaration (provisional): [view TxInfo.validity.from;]
    lowers that keypath through primitive [TxInfo.validity.from]; an
    [= alias] lowers through the alias's primitive instead. *)
type view_decl = {
  vtype : string;
  vpath : string list;
  vprim : string;
  vspan : S.span;
}

(** A validator-combinator declaration (provisional):
    [combinator spendingValidator[spending; datum; 2];] is metadata only: it
    fixes the backend purpose stamp, the subject noun for unknown-key
    diagnostics and the policy arity. What the script checks and reads is
    the combinator's lambda in the same library. *)
type combinator_decl = {
  cname : string;
  cpurpose : string;
  cnoun : string;
  carity : int;
  cspan : S.span;
}

type library = {
  lmodule : string * S.span;
  limports : (string * S.span) list;
  ltypes : typedef list;
  lviews : view_decl list;
  lcombinators : combinator_decl list;
  llambdas : lambda list;
}

let parse_dotted (c : cursor) : (string * S.span) * (string * S.span) =
  let (m, mspan) = expect_ident c "a module name" in
  ignore (expect c TDot "`.` between the module and the type");
  let (t, tspan) = expect_ident c "a type name" in
  ((m, mspan), (t, tspan))

let expect_nonneg_int (c : cursor) ~(what : string) ~(span : S.span) : int =
  let z =
    match take c with
    | Some { tok = TInt z; _ } -> z
    | Some t -> fail (tok_span t) ("expected the " ^ what)
    | None -> fail span ("expected the " ^ what)
  in
  if Z.sign z < 0 || not (Z.fits_int z) then
    fail span
      (Printf.sprintf "the %s must be a non-negative integer fitting the host"
         what)
  else Z.to_int z

(** A parsed-but-unresolved typedef shell: field types resolve in a
    second pass so forward references ([ScriptContext] before [TxInfo])
    work. *)
type typedef_shell = {
  sname : string;
  stag : int option;
  sarity_only : int option;
  skeys : string list;
  sraw : ((string * S.span) * (string * S.span)) list;
  sspan : S.span;
}

let parse_typedef_after_name (c : cursor) ~(name : string)
    ~(name_span : S.span) : typedef_shell =
  let ((m, _), (t, _)) = parse_dotted c in
  if m <> "PlutusV3" || (t <> "constrType" && t <> "opaqueType") then
    fail name_span
      (Printf.sprintf
         "`%s` must be defined with PlutusV3.constrType or \
          PlutusV3.opaqueType (libraries define nominal checked data types \
          only)" name);
  if t = "opaqueType" then (
    ignore (expect c TSemi "`;` after the opaque type");
    { sname = name; stag = None; sarity_only = None; skeys = []; sraw = [];
      sspan = name_span })
  else (
    ignore (expect c TLbrack "`[` (constrType[tag; keys!(types)])");
    let tag = expect_nonneg_int c ~what:"constructor index" ~span:name_span in
    ignore (expect c TSemi "`;` between the constructor index and the fields");
    match peek c with
    | Some (TInt _) ->
        (* The arity-only form ([TxInfo:PlutusV3.constrType[0; 16]]): tag
           plus arity, fields read through declared views. *)
        let arity =
          match take c with
          | Some { tok = TInt z; _ } -> z
          | _ -> assert false
        in
        if Z.sign arity < 0 || not (Z.fits_int arity) then
          fail name_span
            "the arity must be a non-negative integer fitting the host";
        ignore (expect c TRbrack "`]` closing the constrType");
        (match peek c with
         | Some TSemi -> ignore (take c)
         | _ -> ());
        { sname = name; stag = Some tag; sarity_only = Some (Z.to_int arity);
          skeys = []; sraw = []; sspan = name_span }
    | _ ->
        let keys = parse_syms c in
        ignore (expect c TBang "`!` between the field keys and the field types");
        ignore (expect c TLParen "`(` opening the field types");
        let types = ref [] in
        let rec type_loop () =
          match peek c with
          | Some TRParen -> ignore (take c)
          | Some _ ->
              let dotted = parse_dotted c in
              types := dotted :: !types;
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
            "the field dictionary must have unique keys and the same number \
             of type values (AUTH:943-960)";
        if List.length key_names <> List.length !types then
          fail name_span
            (Printf.sprintf
               "the field dictionary must have unique keys and the same \
                number of type values (AUTH:943-960): %d keys, %d types"
               (List.length key_names) (List.length !types));
        { sname = name; stag = Some tag; sarity_only = None;
          skeys = key_names; sraw = List.rev !types; sspan = name_span })

let parse_view (c : cursor) ~(kw_span : S.span) : view_decl =
  let path = parse_dotted_path c in
  let prim =
    match peek c with
    | Some TEq ->
        ignore (take c);
        let alias = parse_dotted_path c in
        List.map fst alias
    | _ -> List.map fst path
  in
  ignore (expect c TSemi "`;` closing the view declaration");
  match path with
  | (vtype, _) :: rest ->
      { vtype; vpath = List.map fst rest; vprim = String.concat "." prim;
        vspan = kw_span }
  | [] -> assert false (* parse_dotted_path returns at least two parts *)

let known_purposes =
  [ "spending"; "rewarding"; "minting"; "certifying"; "voting"; "proposing";
    "none" ]

let parse_combinator (c : cursor) ~(kw_span : S.span) : combinator_decl =
  let (name, _) = expect_ident c "the combinator name" in
  ignore (expect c TLbrack "`[` (combinator name[purpose; noun; arity])");
  let (purpose, purpose_span) = expect_ident c "the purpose" in
  if not (List.mem purpose known_purposes) then
    fail purpose_span
      (Printf.sprintf
         "unknown purpose `%s`: combinator purposes are spending, \
          rewarding, minting, certifying, voting, proposing, none" purpose);
  ignore (expect c TSemi "`;` between the purpose and the subject noun");
  let (noun, _) = expect_ident c "the subject noun" in
  ignore (expect c TSemi "`;` between the subject noun and the policy arity");
  let arity = expect_nonneg_int c ~what:"policy arity" ~span:kw_span in
  if purpose = "none" && arity > 1 then
    fail kw_span
      "a `none`-purpose combinator's policy arity is 0 or 1 (R1 takes [], R2 \
       takes [ctx])";
  if purpose <> "none" && arity <> 2 then
    fail kw_span
      "a named-purpose combinator's policy arity is 2 ([tx;subject])";
  ignore (expect c TRbrack "`]` closing the combinator declaration");
  (match peek c with
   | Some TSemi -> ignore (take c)
   | _ -> ());
  { cname = name; cpurpose = purpose; cnoun = noun; carity = arity;
    cspan = kw_span }

(** Structural name resolution for one library lambda: parameters,
    primitive names, sibling lambdas and type names are all in scope
    (library lambdas are generic — typed where applied, like M2
    helpers — so this pass only proves names resolve). *)
let check_lib_names ~(typenames : string list)
    ~(siblings : string list) (lam : lambda) : unit =
  List.iter
    (fun param ->
      if Locked_prim.is_reserved param then
        fail lam.lspan
          (Printf.sprintf
             "parameter `%s` reuses the primitive name `%s`: rename it"
             param param);
      if List.mem param typenames then
        fail lam.lspan
          (Printf.sprintf
             "parameter `%s` shadows the library type `%s`: rename it" param
             param);
      if List.mem param siblings then
        fail lam.lspan
          (Printf.sprintf
             "parameter `%s` shadows the library lambda `%s`: rename it"
             param param))
    lam.lparams;
  let env = ref lam.lparams in
  let bind name span =
    if Locked_prim.is_reserved name then
      fail span
        (Printf.sprintf
           "binding `%s` reuses the primitive name `%s`: rename it" name name);
    if List.mem name typenames then
      fail span
        (Printf.sprintf
           "binding `%s` shadows the library type `%s`: rename it" name name);
    if List.mem name siblings then
      fail span
        (Printf.sprintf
           "binding `%s` shadows the library lambda `%s`: rename it" name name);
    env := name :: !env
  in
  let rec names_of (e : expr) =
    match e with
    | EBool _ | EInt _ | EStr _ | EHash _ -> ()
    | EName (n, span) ->
        if Locked_prim.is_expression_prim n then
          fail span
            (Printf.sprintf
               "primitive `%s` is not a value: call it, as in %s[...]" n n)
        else if not (List.mem n !env || List.mem n typenames
                     || List.mem n siblings)
        then
          fail span
            (Printf.sprintf
               "unknown name `%s` in the library: names resolve through the \
                lambda's parameters and bindings, the primitive table, \
                sibling lambdas and library types" n)
    | EKey (s, _, _) | EIndex (s, _, _) -> names_of s
    | EMintAsset _ | EMintCountAt _ | EMintCount _ -> ()
    | EPaidTo (key, _) -> names_of key
    | EIn (l, r, _) | ECmp (_, l, r, _) | EAnd (l, r, _) | EOr (l, r, _)
    | EAdd (l, r, _) | EMul (l, r, _) | EWhere (l, r, _) ->
        names_of l;
        names_of r
    | EReduce (_, e, _) -> names_of e
    | EByteView (_, args, _) | EList (args, _) -> List.iter names_of args
    | ECast (_, subj, _) -> names_of subj
    | ECall (callee, args, span) ->
        if not (List.mem callee !env || List.mem callee siblings
                || Locked_prim.is_expression_prim callee)
        then
          fail span
            (Printf.sprintf
               "unknown function `%s` in the library: calls apply a \
                parameter, a sibling lambda or a primitive" callee);
        List.iter names_of args
    | EProj (callee, args, span) ->
        if not (List.mem callee !env || List.mem callee siblings) then
          fail span
            (Printf.sprintf
               "unknown function `%s` in the library: projections project a \
                parameter or a sibling lambda" callee);
        List.iter names_of args
    | ETypeRef ((m, _), (t, tspan)) ->
        if m <> "PlutusV3" || not (List.mem t typenames) then
          fail tspan
            (Printf.sprintf
               "unknown library type `%s.%s`: types resolve through this \
                library's own declarations" m t)
  in
  List.iter
    (fun (stmt, _) ->
      match stmt with
      | SRequire (_, cond, _) -> names_of cond
      | SExpr (e, _) -> names_of e
      | SBind (name, value, _) ->
          names_of value;
          bind name lam.lspan
      | SConstrDecl _ -> ()
      | SOn { on_scrut = scrut, _; _ } -> names_of scrut)
    lam.lbody;
  Option.iter (fun (e, _) -> names_of e) lam.lfinal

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
  let shells = ref [] in
  let views = ref [] in
  let combinators = ref [] in
  let lambdas = ref [] in
  let rec loop () =
    match peek c with
    | None -> ()
    | Some (TIdent "view") ->
        let kw = Option.get (take c) in
        let decl = parse_view c ~kw_span:(tok_span kw) in
        if List.exists
             (fun (v : view_decl) ->
               v.vtype = decl.vtype && v.vpath = decl.vpath)
             !views
        then
          fail decl.vspan
            (Printf.sprintf "duplicate view `%s.%s`" decl.vtype
               (String.concat "." decl.vpath));
        views := decl :: !views;
        loop ()
    | Some (TIdent "combinator") ->
        let kw = Option.get (take c) in
        let decl = parse_combinator c ~kw_span:(tok_span kw) in
        if Locked_prim.is_reserved decl.cname then
          fail decl.cspan
            (Printf.sprintf
               "combinator `%s` reuses the primitive name `%s`: rename it"
               decl.cname decl.cname);
        if List.exists
             (fun (d : combinator_decl) -> d.cname = decl.cname)
             !combinators
        then fail decl.cspan
               (Printf.sprintf "duplicate combinator `%s`" decl.cname);
        combinators := decl :: !combinators;
        loop ()
    | Some (TIdent _) ->
        let (name, name_span) = expect_ident c "a type or lambda name" in
        ignore (expect c TColon "`:` after the name");
        (match peek c with
         | Some TLbrace ->
             (* A library lambda, parsed by the shared lambda grammar. *)
             let p : Locked_parse.parser_state =
               { toks = c.toks; idx = c.idx }
             in
             let lam =
               try Locked_parse.parse_lambda_tail p ~name ~name_span
               with Locked_parse.Parse_fail (span, message) ->
                 fail span message
             in
             c.idx <- p.idx;
             if Locked_prim.is_reserved name then
               fail name_span
                 (Printf.sprintf
                    "lambda `%s` reuses the primitive name `%s`: rename it"
                    name name);
             if List.exists
                  (fun (l : lambda) -> l.lname = name)
                  !lambdas
             then fail name_span
                    (Printf.sprintf "duplicate lambda definition `%s`" name);
             lambdas := { lam with lrole = RoleLibrary } :: !lambdas;
             loop ()
         | _ ->
             let shell = parse_typedef_after_name c ~name ~name_span in
             if Locked_prim.is_reserved name then
               fail name_span
                 (Printf.sprintf
                    "type `%s` reuses the primitive name `%s`: rename it"
                    name name);
             if List.exists
                  (fun (s : typedef_shell) -> s.sname = name)
                  !shells
             then fail name_span
                    (Printf.sprintf "duplicate type definition `%s`" name);
             shells := shell :: !shells;
             loop ())
    | Some _ ->
        fail
          (match current c with
           | Some t -> tok_span t
           | None -> module_span)
          "expected a type definition (`Name:PlutusV3.constrType[tag; \
           keys!(types)];`), a view (`view T.key;`), a combinator \
           (`combinator f[purpose; noun; arity];`) or a lambda \
           (`name:{[params] body};`)"
  in
  loop ();
  (* Second pass: resolve field types (forward references allowed). *)
  let shell_names = List.map (fun (s : typedef_shell) -> s.sname) !shells in
  let opaque_names =
    List.filter_map
      (fun (s : typedef_shell) ->
        if s.stag = None then Some s.sname else None)
      !shells
  in
  let resolve_field (((m, _), (t, tspan)) :
      (string * S.span) * (string * S.span)) : field_type =
    if m <> "PlutusV3" then
      fail tspan
        (Printf.sprintf
           "unknown scalar type `%s.%s`: field types spell \
            PlutusV3.PubKeyHash, PlutusV3.POSIXTime, PlutusV3.Data, \
            PlutusV3.Bytes, PlutusV3.Integer, or a nominal type declared \
            in this library" m t)
    else
      match t with
      | "PubKeyHash" -> FScalar FD.T_pub_key_hash
      | "POSIXTime" -> FScalar FD.T_posix_time
      | "Data" -> FData
      | "Bytes" -> FShape Shape_bytes
      | "Integer" -> FShape Shape_int
      | _ ->
          if List.mem t opaque_names then FOpaque t
          else if List.mem t shell_names then FNominal t
          else
            fail tspan
              (Printf.sprintf
                 "unknown scalar type `%s.%s`: field types spell \
                  PlutusV3.PubKeyHash, PlutusV3.POSIXTime, PlutusV3.Data, \
                  PlutusV3.Bytes, PlutusV3.Integer, or a nominal type \
                  declared in this library" m t)
  in
  let types =
    List.rev_map
      (fun (s : typedef_shell) ->
        { tname = s.sname;
          ttag = s.stag;
          tarity_only = s.sarity_only;
          tfields =
            List.map2
              (fun key raw -> (key, resolve_field raw))
              s.skeys s.sraw;
          tspan = s.sspan })
      !shells
  in
  let typenames = List.map (fun (t : typedef) -> t.tname) types in
  (* Views resolve against declared types, and never shadow a field. *)
  List.iter
    (fun (v : view_decl) ->
      match List.find_opt (fun (t : typedef) -> t.tname = v.vtype) types with
      | None ->
          fail v.vspan
            (Printf.sprintf
               "unknown type `%s` in the view declaration: views attach to \
                a type declared in this library" v.vtype)
      | Some td -> (
          match v.vpath with
          | first :: _ when List.mem_assoc first td.tfields ->
              fail v.vspan
                (Printf.sprintf
                   "view `%s.%s` shadows the field `%s`: a view keypath \
                    never starts where a field stands" v.vtype
                   (String.concat "." v.vpath) first)
          | _ -> ()))
    !views;
  (* Every combinator needs its lambda; lambdas get structural names. *)
  let lambdas = List.rev !lambdas in
  let siblings = List.map (fun (l : lambda) -> l.lname) lambdas in
  List.iter
    (fun (d : combinator_decl) ->
      if not (List.mem d.cname siblings) then
        fail d.cspan
          (Printf.sprintf
             "combinator `%s` declares no lambda: the library defines no \
              `%s:{[params] body};`" d.cname d.cname))
    !combinators;
  List.iter (check_lib_names ~typenames ~siblings) lambdas;
  { lmodule = (module_name, module_span);
    limports = !imports;
    ltypes = types;
    lviews = List.rev !views;
    lcombinators = List.rev !combinators;
    llambdas = lambdas }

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

(** Datum-lib types with all-scalar fields convert to installed schemas
    (the M3 path); opacity, arity-only shapes, Data and nominal fields
    have no installed-schema spelling and convert through ntypes in
    M4-step3 instead. *)
let schema_of_library ~(source : string) (lib : library) : FD.schema =
  let (module_name, _) = lib.lmodule in
  { FD.module_name;
    snake_name = snake_of module_name;
    constructors =
      List.filter_map
        (fun (td : typedef) ->
          match (td.ttag, td.tarity_only, td.tfields) with
          | Some tag, None, fields -> (
              let scalar_fields =
                List.map
                  (fun (fname, ftype) ->
                    match ftype with
                    | FScalar ftype -> Some { FD.fname; ftype }
                    (* Extension E: shape-checked library fields record by
                       their checked kind, so datum modules can declare
                       byte and integer fields (hashlock, minimum). *)
                    | FShape Shape_bytes ->
                        Some { FD.fname; ftype = FD.T_bytes }
                    | FShape Shape_int ->
                        Some { FD.fname; ftype = FD.T_int }
                    | FShape _ | FData | FOpaque _ | FNominal _ -> None)
                  fields
              in
              if List.exists Option.is_none scalar_fields then None
              else
                Some
                  { FD.cname = td.tname;
                    ctag = tag;
                    cfields = List.filter_map Fun.id scalar_fields })
          | _ -> None)
        lib.ltypes;
    shape_source = source;
    note = None;
    alternates = [] }

let parse_full_text ~(expect : string) ~(source : string) (text : string) :
    library =
  match lex text with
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
          lib)

let parse_text ~(expect : string) ~(source : string) (text : string) :
    FD.schema =
  schema_of_library ~source (parse_full_text ~expect ~source text)

(** The embedded libraries: import name → source text. *)
let embedded =
  [ ("VestingDatumV1", Locked_lib_text.vesting_datum_v1);
    ("GiftDatumV1", Locked_lib_text.gift_datum_v1);
    ("VaultDatumV1", Locked_lib_text.vault_datum_v1);
    ("HtlcDatumV1", Locked_lib_text.htlc_datum_v1);
    ("FoundationHtlcV1", Locked_lib_text.foundation_htlc_v1);
    ("PlutusV3", Locked_lib_text.plutus_v3) ]

let read_sibling ~(dir : string) (name : string) : (string * string) option =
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
    Some (path, text)

let lib_text_trusted ~(dir : string) (name : string) :
    (string * string * bool) option =
  match read_sibling ~dir name with
  | Some (source, text) -> Some (source, text, false)
  | None -> (
      match List.assoc_opt name embedded with
      | None -> None
      | Some text ->
          Some
            ( "embedded src/karda/lib/" ^ name ^ source_extension,
              text,
              true ))

let lib_text ~(dir : string) (name : string) : (string * string) option =
  match lib_text_trusted ~dir name with
  | None -> None
  | Some (source, text, _) -> Some (source, text)

let load_embedded (name : string) : FD.schema option =
  match List.assoc_opt name embedded with
  | None -> None
  | Some text ->
      Some
        (parse_text ~expect:name
           ~source:("embedded src/karda/lib/" ^ name ^ source_extension)
           text)

let load_file ~(dir : string) (name : string) : FD.schema option =
  match read_sibling ~dir name with
  | None -> None
  | Some (source, text) -> Some (parse_text ~expect:name ~source text)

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

(** The full library (types, views, combinators, lambdas): the sibling
    file, else the embedded library. Installed schemas have no full
    form. A present-but-broken sibling file is a located error, never
    a fall-through. *)
let load_full ~(dir : string) (name : string) : library option =
  match lib_text ~dir name with
  | None -> None
  | Some (source, text) ->
      Some (parse_full_text ~expect:name ~source text)

(** As [load_full], with the trusted bit: true only for the embedded
    library text. A sibling file shadowing it is user code. *)
let load_full_trusted ~(dir : string) (name : string) :
    (library * bool) option =
  match lib_text_trusted ~dir name with
  | None -> None
  | Some (source, text, trusted) ->
      Some (parse_full_text ~expect:name ~source text, trusted)
