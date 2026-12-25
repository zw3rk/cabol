(** AdaBasic frontend facade: source → [Basic_parse] → [Basic_check] →
    [Basic_lower] → [Cabol_backend.Cardano_ir.program] →
    [Cardano_ir_lower.compile] (UPLC + Source Map v3). One lowering path;
    there are no per-contract recognizers. *)

module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

let language_id = "adabasic"
let language_version = "0.2.0"

let parse = Basic_parse.parse

let check ~filename source =
  match parse ~filename source with
  | Error ds -> Error ds
  | Ok c -> Basic_check.build ~filename c

(** Validator names declared by the contract, in source order. *)
let validators (g : Basic_check.genv) =
  List.map (fun (v : Basic_check.validator) -> v.vname) g.validators

(** Select a validator: the named one, or the only one. *)
let select (g : Basic_check.genv) ?validator () =
  match (validator, g.validators) with
  | Some n, vs -> (
      match
        List.find_opt
          (fun (v : Basic_check.validator) ->
            Basic_ast.norm v.vname = Basic_ast.norm n)
          vs
      with
      | Some v -> Ok v
      | None ->
          Error
            [ D.error ~code:"ABAS-E2501"
                ~message:
                  (Printf.sprintf "no VALIDATOR named '%s' (declared: %s)" n
                     (String.concat ", " (validators g)))
                ~primary:(List.hd g.validators).vloc ~origin:D.Resolver
                ~language_id () ])
  | None, [ v ] -> Ok v
  | None, vs ->
      Error
        [ D.error ~code:"ABAS-E2502"
            ~message:
              (Printf.sprintf
                 "the contract declares %d validators (%s); choose one with \
                  --validator NAME" (List.length vs)
                 (String.concat ", " (validators g)))
            ~primary:(List.hd vs).vloc ~origin:D.Resolver ~language_id () ]

(** Lower the (selected) validator to the shared compositional IR. *)
let to_program ?validator ~filename source : (IR.program, D.t list) result =
  match check ~filename source with
  | Error ds -> Error ds
  | Ok g -> (
      match select g ?validator () with
      | Error ds -> Error ds
      | Ok v -> Basic_lower.lower_validator g v)

(** Source directives ([PRAGMA SUPPRESS …]) carried by a checked
    environment, for merging with the command line. *)
let checks_of_genv (g : Basic_check.genv) =
  g.Basic_check.checks

(** Merge command-line classes with source directives. Returns the
    merged policy (for reporting/annotation) and the policy to hand
    the backend: [Some] only when a class flag was named or a class is
    off, so an unflagged compile keeps the backend's default preamble
    bytes (CardaLog/Karda parity). [--checked] beats source and
    [--unchecked] via [Check_policy.merge]. *)
let resolve_check_policy ~cli ~source =
  let policy = Cabol_common.Check_policy.merge ~cli ~source in
  let cabol_checks =
    if
      Cabol_common.Check_policy.cli_requested cli
      || policy.Cabol_common.Check_policy.suppressed <> []
    then Some policy
    else None
  in
  (policy, cabol_checks)

(** Key the D2 bit off the effective level, as the CABOL/CardaLog/Karda
    routes do: [merge] never sets it, the backend drops the D2-eligible
    kind probes only at O3. *)
let cabol_checks_for_level requested_optimization cabol_checks =
  Option.map
    (Cabol_common.Check_policy.with_d2_for_level
       (Option.value requested_optimization
          ~default:(Cabol_backend.Backend_config.default ()).optimization))
    cabol_checks

(** Compile end to end. [params] supplies valued [PARAMETER]s
    (SUB-PARAM-1). [?cabol_checks] is the run-time check-class policy
    forwarded to [Cardano_ir_lower.compile] (the FAM-2 length policy
    stays the source's [OPTION LENIENT], independent of it). With no
    [?cabol_checks], the source's [PRAGMA SUPPRESS] directives are
    resolved (and reported) here; an explicit value is trusted as-is
    (the CLI already merged and reported). *)
(* ------------------------------------------------------------------ *)
(* Authentic foreign declarations: [DECLARE SUB/FUNCTION ... LIB ...]  *)
(* ------------------------------------------------------------------ *)

module FP = Cabol_backend.Ffi_program
module BC = Cabol_backend.Backend_config
module FF = Cabol_backend.Foreign_ffi
module U = Cabol_uplc.Uplc_ast

exception Ffi_refuse of D.t

let ffi_refuse ~filename ~line ~code msg =
  raise (Ffi_refuse (FP.diag ~language_id ~filename ~line ~code msg))

let strip_basic_comment line =
  let n = String.length line in
  let rec go i in_str =
    if i >= n then line
    else if in_str then
      go (i + 1) (line.[i] <> '"')
    else if line.[i] = '"' then go (i + 1) true
    else if line.[i] = '\'' then String.sub line 0 i
    else go (i + 1) false
  in
  go 0 false

let words_of s_src =
  FP.split_top_level ' ' (strip_basic_comment s_src)
  |> List.map String.trim
  |> List.filter (fun w -> w <> "")

let basic_ty = function
  | "LONG" -> Some FF.Ffi_i32
  | "ULONG" -> Some FF.Ffi_u32
  | "LONG64" | "INTEGER64" -> Some FF.Ffi_i64
  | "ULONG64" | "UINTEGER64" -> Some FF.Ffi_u64
  | "INTEGER" -> Some FF.Ffi_i16
  | "UINTEGER" -> Some FF.Ffi_u16
  | "BYTE" -> Some FF.Ffi_u8
  | "CSTRING" | "STRING" -> Some FF.Ffi_cstr
  | "POINTER" | "ANY" | "LONGPTR" -> Some FF.Ffi_ptr
  | "SINGLE" -> Some FF.Ffi_f32_int
  | "DOUBLE" -> Some FF.Ffi_f64_int
  | "BOOLEAN" -> Some FF.Ffi_bool
  | "VOID" -> Some FF.Ffi_void
  | _ -> None

type bp = { bs : string; mutable bi : int; bfile : string; bline : int }

let bp_ws p =
  while p.bi < String.length p.bs && p.bs.[p.bi] = ' ' do p.bi <- p.bi + 1 done

let bp_fail p msg =
  ffi_refuse ~filename:p.bfile ~line:p.bline ~code:"ABAS-EFFI1" msg

let bp_name p =
  bp_ws p;
  let start = p.bi in
  while
    p.bi < String.length p.bs
    && ((p.bs.[p.bi] >= 'a' && p.bs.[p.bi] <= 'z')
        || (p.bs.[p.bi] >= 'A' && p.bs.[p.bi] <= 'Z')
        || p.bs.[p.bi] = '_'
        || (p.bs.[p.bi] >= '0' && p.bs.[p.bi] <= '9')
        || p.bs.[p.bi] = '.')
  do p.bi <- p.bi + 1 done;
  if p.bi = start then bp_fail p "expected a name";
  String.sub p.bs start (p.bi - start)

let bp_string p =
  bp_ws p;
  if p.bi >= String.length p.bs || p.bs.[p.bi] <> '"' then
    bp_fail p "expected a string literal";
  p.bi <- p.bi + 1;
  let buf = Buffer.create 8 in
  let rec go () =
    if p.bi >= String.length p.bs then bp_fail p "unterminated string";
    let c = p.bs.[p.bi] in
    if c = '"' then begin
      if p.bi + 1 < String.length p.bs && p.bs.[p.bi + 1] = '"' then begin
        Buffer.add_char buf '"';
        p.bi <- p.bi + 2;
        go ()
      end
      else p.bi <- p.bi + 1
    end
    else begin
      Buffer.add_char buf c;
      p.bi <- p.bi + 1;
      go ()
    end
  in
  go ();
  Buffer.contents buf

let bp_expect_word p want =
  let got = bp_name p in
  if String.uppercase_ascii got <> want then
    bp_fail p
      (Printf.sprintf "expected %s, found %s" want got)

type abas_scan = {
  as_target : BC.target option;
  as_decls : FP.decl list;
  as_decls_lines : (string * int) list;
  as_stmts : (string * int) list;
}

let parse_declare_line ~filename ~line text : FP.decl option =
  let p = { bs = text; bi = 0; bfile = filename; bline = line } in
  let first =
    try String.uppercase_ascii (bp_name p) with Ffi_refuse _ -> ""
  in
  p.bi <- 0;
  if first <> "DECLARE" then None
  else begin
    bp_expect_word p "DECLARE";
    let kind = String.uppercase_ascii (bp_name p) in
    if kind <> "SUB" && kind <> "FUNCTION" then
      bp_fail p "expected SUB or FUNCTION after DECLARE";
    let name = bp_name p in
    bp_expect_word p "LIB";
    let lib = bp_string p in
    bp_expect_word p "ALIAS";
    let sym = bp_string p in
    bp_ws p;
    let params_s =
      if p.bi < String.length p.bs && p.bs.[p.bi] = '(' then begin
        let start = p.bi in
        let rec find j depth =
          if j >= String.length p.bs then String.length p.bs
          else if p.bs.[j] = '(' then find (j + 1) (depth + 1)
          else if p.bs.[j] = ')' then
            if depth <= 1 then j else find (j + 1) (depth - 1)
          else find (j + 1) depth
        in
        let close = find (start + 1) 1 in
        p.bi <- close + 1;
        String.sub p.bs (start + 1) (close - start - 1)
      end
      else ""
    in
    let arg_tys =
      if String.trim params_s = "" then []
      else
        List.map
          (fun param ->
            let param = String.trim param in
            let ws = words_of param in
            let ty_word =
              match List.rev ws with
              | [] -> ""
              | w :: _ -> String.uppercase_ascii w
            in
            let has_as =
              List.exists
                (fun w -> String.uppercase_ascii w = "AS") ws
            in
            if not has_as then
              bp_fail p "foreign parameter needs AS <type>";
            (match basic_ty ty_word with
            | Some ty -> ty
            | None ->
                bp_fail p
                  (Printf.sprintf "unknown AdaBasic foreign type %s" ty_word)))
          (FP.split_top_level ',' params_s)
    in
    let ret =
      if kind = "FUNCTION" then begin
        let rest = String.trim (String.sub p.bs p.bi
                        (String.length p.bs - p.bi)) in
        let ws = words_of rest in
        match ws with
        | [ "AS"; t ] -> (
            match basic_ty (String.uppercase_ascii t) with
            | Some ty -> ty
            | None -> bp_fail p "unknown AdaBasic return type")
        | _ -> bp_fail p "DECLARE FUNCTION needs AS <return type>"
      end
      else FF.Ffi_void
    in
    Some
      {
        FP.d_name = name;
        d_lib = lib;
        d_symbol = sym;
        d_cif =
          {
            FF.cif_args = arg_tys;
            cif_fixed = List.length arg_tys;
            cif_variadic = false;
            cif_ret = ret;
          };
      }
  end

let scan_abas ~filename source : abas_scan option =
  let lines = String.split_on_char '\n' source in
  let target = ref None and decls = ref [] and decl_lines = ref []
  and stmts = ref [] in
  let line_no = ref 0 in
  let handle_line raw =
    incr line_no;
    let text_trim = String.trim (strip_basic_comment raw) in
    if text_trim <> "" then
      match parse_declare_line ~filename ~line:!line_no text_trim with
      | Some d ->
          decls := !decls @ [ d ];
          decl_lines := !decl_lines @ [ (d.FP.d_name, !line_no) ]
      | None -> (
          match List.map String.uppercase_ascii (words_of text_trim) with
          | "OPTION" :: "TARGET" :: w :: _ ->
              target := BC.target_of_string_opt w
          | _ -> stmts := !stmts @ [ (text_trim, !line_no) ])
  in
  List.iter handle_line lines;
  if !decls = [] then None
  else
    Some
      {
        as_target = !target;
        as_decls = !decls;
        as_decls_lines = !decl_lines;
        as_stmts = !stmts;
      }

let eval_abas_stmts ~filename ~ctx (stmts : (string * int) list) =
  (* Structured execution of the foreign-route statement list:
     [IF]/[ELSEIF]/[ELSE]/[END IF], [SELECT CASE]/[CASE]/[END SELECT]
     and [FOR]/[NEXT] are genuinely lowered (branch conditions,
     taken-arm selection, per-iteration loop-variable bindings and
     left-to-right sequencing through [Ffi_program] calls). Constant
     conditions execute only the taken arm; symbolic conditions merge
     branch environments with [ifThenElse] so untaken-arm assignments
     and calls never execute. The result is the last evaluated term,
     as before. *)
  let lines = Array.of_list stmts in
  let nlines = Array.length lines in
  let key n = String.lowercase_ascii n in
  let copy_env env =
    let e = Hashtbl.create 16 in
    Hashtbl.iter (fun k v -> Hashtbl.replace e k v) env;
    e
  in
  let bool_term b = U.Constant (U.Bool b) in
  let if_term c t e =
    (* Polymorphic [ifThenElse]: force the builtin, delay both
       branches (only the chosen one evaluates), force the result.
       R1-6: an integer constant condition (e.g. a defaulted BOOLEAN
       DIM read through the int fallback) is coerced to Bool
       (nonzero = true) instead of feeding IfThenElse a non-Bool. *)
    let c =
      match c with
      | U.Constant (U.Integer z) -> bool_term (not (Z.equal z Z.zero))
      | _ -> c
    in
    U.Force
      (U.Apply
         ( U.Apply
             ( U.Apply (U.Force (U.Builtin U.IfThenElse), c), U.Delay t ),
           U.Delay e ))
  in
  let const_int_of line_no t =
    match t with
    | U.Constant (U.Integer z) -> Some z
    | _ ->
        ignore line_no;
        None
  in
  let rec expr env p =
    let t = and_expr env p in
    let rec loop acc =
      match peek_word p with
      | Some "OR" ->
          ignore (bp_name p);
          let r = and_expr env p in
          loop (or_term acc r)
      | _ -> acc
    in
    loop t
  and peek_word p =
    let save = p.bi in
    let w =
      try Some (String.uppercase_ascii (bp_name p)) with Ffi_refuse _ -> None
    in
    p.bi <- save;
    w
  and and_term a b = if_term a b (bool_term false)
  and or_term a b = if_term a (bool_term true) b
  and and_expr env p =
    let t = cmp_expr env p in
    let rec loop acc =
      match peek_word p with
      | Some "AND" ->
          ignore (bp_name p);
          let r = cmp_expr env p in
          loop (and_term acc r)
      | _ -> acc
    in
    loop t
  and cmp_expr env p =
    let a = add_expr env p in
    match peek_op p with
    | None -> a
    | Some op ->
        p.bi <- p.bi + String.length op;
        let b = add_expr env p in
        cmp_term op a b
  and peek_op p =
    bp_ws p;
    if p.bi >= String.length p.bs then None
    else
      let c = p.bs.[p.bi] in
      if c = '<' || c = '>' || c = '=' then begin
        if p.bi + 1 < String.length p.bs && p.bs.[p.bi + 1] = '='
        then Some (String.make 1 c ^ "=")
        else if c = '<' && p.bi + 1 < String.length p.bs && p.bs.[p.bi + 1] = '>'
        then Some "<>"
        else Some (String.make 1 c)
      end
      else None
  and cmp_term op a b =
    match (a, b) with
    | U.Constant (U.Integer x), U.Constant (U.Integer y) ->
        bool_term
          (match op with
           | "=" -> Z.equal x y
           | "<>" -> not (Z.equal x y)
           | "<" -> Z.compare x y < 0
           | ">" -> Z.compare x y > 0
           | "<=" -> Z.compare x y <= 0
           | ">=" -> Z.compare x y >= 0
           | _ -> assert false)
    | U.Constant (U.ByteString x), U.Constant (U.ByteString y) ->
        bool_term
          (match op with
           | "=" -> Bytes.equal x y
           | "<>" -> not (Bytes.equal x y)
           | "<" -> Bytes.compare x y < 0
           | ">" -> Bytes.compare x y > 0
           | "<=" -> Bytes.compare x y <= 0
           | ">=" -> Bytes.compare x y >= 0
           | _ -> assert false)
    | _ ->
        let eq =
          let is_bytes t =
            match t with U.Constant (U.ByteString _) -> true | _ -> false
          in
          if is_bytes a || is_bytes b
          then U.apply_builtin U.EqualsByteString [ a; b ]
          else U.apply_builtin U.EqualsInteger [ a; b ]
        in
        (match op with
         | "=" -> eq
         | "<>" -> if_term eq (bool_term false) (bool_term true)
         | "<" -> U.apply_builtin U.LessThanInteger [ a; b ]
         | ">" -> U.apply_builtin U.LessThanInteger [ b; a ]
         | "<=" -> U.apply_builtin U.LessThanEqualsInteger [ a; b ]
         | ">=" -> U.apply_builtin U.LessThanEqualsInteger [ b; a ]
         | _ -> assert false)
  and add_expr env p =
    let t = term env p in
    let rec loop acc =
      bp_ws p;
      if p.bi < String.length p.bs && (p.bs.[p.bi] = '+' || p.bs.[p.bi] = '-')
      then begin
        let op = p.bs.[p.bi] in
        p.bi <- p.bi + 1;
        loop (binop op acc (term env p))
      end
      else acc
    in
    loop t
  and binop op a b =
    match (a, b) with
    | U.Constant (U.Integer x), U.Constant (U.Integer y) ->
        FP.int_term
          (match op with '+' -> Z.add x y | '-' -> Z.sub x y | _ -> Z.mul x y)
    | _ ->
        U.apply_builtin
          (match op with
           | '+' -> U.AddInteger
           | '-' -> U.SubtractInteger
           | _ -> U.MultiplyInteger)
          [ a; b ]
  and term env p =
    let t = factor env p in
    let rec loop acc =
      bp_ws p;
      if p.bi < String.length p.bs && p.bs.[p.bi] = '*' then begin
        p.bi <- p.bi + 1;
        loop (binop '*' acc (factor env p))
      end
      else acc
    in
    loop t
  and factor env p =
    bp_ws p;
    if p.bi >= String.length p.bs then bp_fail p "expected an expression";
    match peek_word p with
    | Some "NOT" ->
        ignore (bp_name p);
        (match factor env p with
         | U.Constant (U.Bool b) -> bool_term (not b)
         | t -> if_term t (bool_term false) (bool_term true))
    | _ -> factor_atom env p
  and factor_atom env p =
    bp_ws p;
    if p.bi >= String.length p.bs then bp_fail p "expected an expression";
    match p.bs.[p.bi] with
    | '-' ->
        p.bi <- p.bi + 1;
        (match factor env p with
        | U.Constant (U.Integer z) -> FP.int_term (Z.neg z)
        | t -> U.apply_builtin U.SubtractInteger [ FP.int_term Z.zero; t ])
    | '+' -> p.bi <- p.bi + 1; factor env p
    | '(' ->
        p.bi <- p.bi + 1;
        let t = expr env p in
        bp_ws p;
        if p.bi < String.length p.bs && p.bs.[p.bi] = ')' then p.bi <- p.bi + 1
        else bp_fail p "expected ')'";
        t
    | c when c >= '0' && c <= '9' ->
        let start = p.bi in
        while p.bi < String.length p.bs && p.bs.[p.bi] >= '0'
              && p.bs.[p.bi] <= '9'
        do p.bi <- p.bi + 1 done;
        FP.int_term (Z.of_string (String.sub p.bs start (p.bi - start)))
    | '"' -> FP.bytes_term (bp_string p)
    | _ ->
        let name = bp_name p in
        let upper_name = String.uppercase_ascii name in
        if upper_name = "TRUE" then bool_term true
        else if upper_name = "FALSE" then bool_term false
        else begin
          bp_ws p;
          if p.bi < String.length p.bs && p.bs.[p.bi] = '(' then begin
            match FP.find_decl ctx name with
            | None ->
                bp_fail p
                  (Printf.sprintf "call to undeclared foreign %s" name)
            | Some d ->
                p.bi <- p.bi + 1;
                let args = ref [] in
                bp_ws p;
                if p.bi < String.length p.bs && p.bs.[p.bi] = ')' then
                  p.bi <- p.bi + 1
                else begin
                  let rec more () =
                    args := !args @ [ expr env p ];
                    bp_ws p;
                    if p.bi < String.length p.bs && p.bs.[p.bi] = ',' then begin
                      p.bi <- p.bi + 1;
                      more ()
                    end
                  in
                  more ();
                  bp_ws p;
                  if p.bi < String.length p.bs && p.bs.[p.bi] = ')' then
                    p.bi <- p.bi + 1
                  else bp_fail p "expected ')' after foreign arguments"
                end;
                let tys = d.FP.d_cif.FF.cif_args in
                if List.length !args <> List.length tys then
                  bp_fail p
                    (Printf.sprintf "%s expects %d argument(s)" name
                       (List.length tys));
                FP.call ctx d
                  (List.map2 (fun ty a -> FP.data_arg ty a) tys !args)
          end
          else
            (match Hashtbl.find_opt env (key name) with
            | Some t -> t
            | None -> FP.int_term Z.zero)
        end
  in
  let first_word text =
    let p = { bs = text; bi = 0; bfile = filename; bline = 1 } in
    try String.uppercase_ascii (bp_name p) with Ffi_refuse _ -> ""
  in
  let second_word text =
    let p = { bs = text; bi = 0; bfile = filename; bline = 1 } in
    try
      ignore (bp_name p);
      String.uppercase_ascii (bp_name p)
    with Ffi_refuse _ -> ""
  in
  let last_word text =
    match List.rev (words_of text) with
    | w :: _ -> String.uppercase_ascii w
    | [] -> ""
  in
  let is_block_if idx =
    let text, _ = lines.(idx) in
    first_word text = "IF" && last_word text = "THEN"
  in
  (* Stack-based scan for the terminator matching the construct at
     [start]; [open_kind]/[close_kind] classify lines. *)
  let find_end start hi kind =
    let stack = ref [ kind ] in
    let i = ref (start + 1) in
    let result = ref None in
    while !i < hi && !result = None do
      let text, line = lines.(!i) in
      let w1 = first_word text in
      let w2 = second_word text in
      let classify =
        match w1 with
        | "FOR" -> Some (`Open `For)
        | "NEXT" -> Some (`Close `For)
        | "SELECT" -> Some (`Open `Select)
        | "END" when w2 = "SELECT" -> Some (`Close `Select)
        | "IF" -> if is_block_if !i then Some (`Open `If) else None
        | "END" when w2 = "IF" -> Some (`Close `If)
        | _ -> None
      in
      (match classify with
       | Some (`Open k) -> stack := k :: !stack
       | Some (`Close k) -> (
           match !stack with
           | k' :: rest when k' = k ->
               stack := rest;
               if rest = [] then result := Some !i
           | _ ->
               let p =
                 { bs = text; bi = 0; bfile = filename; bline = line }
               in
               bp_fail p "mismatched block terminator in foreign program")
       | None -> ());
      incr i
    done;
    match !result with
    | Some j -> j
    | None ->
        let _, line = lines.(start) in
        ffi_refuse ~filename ~line ~code:"ABAS-EFFI1"
          "unterminated structured block in foreign program"
  in
  let merge_envs env ~snapshot ~branches ~last_ref =
    (* [branches]: [(condition option, branch env, branch last)];
       [None] condition is the ELSE/default arm. *)
    let snap_val v =
      match Hashtbl.find_opt snapshot v with
      | Some t -> t
      | None -> FP.int_term Z.zero
    in
    let branch_val benv v =
      match Hashtbl.find_opt benv v with
      | Some t -> t
      | None -> snap_val v
    in
    let else_branch =
      List.find_opt (fun (c, _, _) -> c = None) branches
    in
    let cond_branches =
      List.filter (fun (c, _, _) -> c <> None) branches
    in
    let merge_one get fallback =
      let init =
        match else_branch with
        | Some (_, benv, blast) -> get benv blast
        | None -> fallback
      in
      List.fold_right
        (fun (c, benv, blast) acc ->
          match c with
          | None -> acc
          | Some cond -> if_term cond (get benv blast) acc)
        cond_branches init
    in
    let vars = Hashtbl.create 16 in
    Hashtbl.iter (fun k _ -> Hashtbl.replace vars k ()) snapshot;
    List.iter
      (fun (_, benv, _) ->
        Hashtbl.iter (fun k _ -> Hashtbl.replace vars k ()) benv)
      branches;
    Hashtbl.iter
      (fun v () ->
        match Hashtbl.find_opt snapshot v with
        | Some _ ->
            let merged =
              merge_one (fun benv _ -> branch_val benv v) (snap_val v)
            in
            Hashtbl.replace env v merged
        | None ->
            let merged =
              merge_one (fun benv _ -> branch_val benv v)
                (FP.int_term Z.zero)
            in
            Hashtbl.replace env v merged)
      vars;
    last_ref :=
      Some
        (merge_one (fun _ blast -> blast) (Option.value !last_ref ~default:(FP.int_term Z.zero)))
  in
  let rec exec_range env lo hi last_ref =
    let i = ref lo in
    while !i < hi do
      let text, line = lines.(!i) in
      let w1 = first_word text in
      let p = { bs = text; bi = 0; bfile = filename; bline = line } in
      match w1 with
      | "FOR" -> exec_for env i hi last_ref
      | "SELECT" -> exec_select env i hi last_ref
      | "IF" -> exec_if env i hi last_ref
      | "NEXT" | "CASE" | "ELSE" | "ELSEIF" -> i := hi
      | "END" -> i := hi
      | "CONST" ->
          (* R1-6: resolve named CONST bindings into the env instead
             of skipping the line (skipped bounds silently became
             0-iteration FOR loops). Forms: [CONST n = e] and
             [CONST n AS Ty = e]. Non-constant RHS forms the foreign
             evaluator cannot evaluate keep the old skip behavior. *)
          (try
             bp_expect_word p "CONST";
             let cname = bp_name p in
             (match peek_word p with
              | Some "AS" ->
                  ignore (bp_name p);
                  ignore (bp_name p)
              | _ -> ());
             bp_ws p;
             if p.bi < String.length p.bs && p.bs.[p.bi] = '=' then begin
               p.bi <- p.bi + 1;
               let v = expr env p in
               Hashtbl.replace env (key cname) v
             end
           with Ffi_refuse _ -> ());
          incr i
      | "CONTRACT" | "FUNCTION" | "SUB" | "OPTION" | "PRAGMA" | "TYPE"
      | "ENUM" | "DATA" | "LOOP" | "WEND" | "DECLARE" ->
          incr i
      | _ ->
          exec_simple env p w1 last_ref;
          incr i
    done
  and exec_simple env p first last_ref =
    if first = "DIM" then begin
      try
        bp_expect_word p "DIM";
        let name = bp_name p in
        ignore (bp_name p);
        let ty_word = String.uppercase_ascii (bp_name p) in
        Hashtbl.replace env (key name)
          (match basic_ty ty_word with
           | Some FF.Ffi_cstr -> FP.bytes_term ""
           | Some FF.Ffi_bool -> bool_term false
           | _ -> FP.int_term Z.zero)
      with Ffi_refuse _ -> ()
    end
    else if first = "LET" then begin
      bp_expect_word p "LET";
      let name = bp_name p in
      bp_ws p;
      if p.bi < String.length p.bs && p.bs.[p.bi] = '=' then p.bi <- p.bi + 1
      else bp_fail p "expected '=' in LET";
      let v = expr env p in
      Hashtbl.replace env (key name) v;
      last_ref := Some v
    end
    else if first = "CALL" then begin
      bp_expect_word p "CALL";
      last_ref := Some (expr env p)
    end
    else begin
      let saved = p.bi in
      let assign =
        try
          let name = bp_name p in
          bp_ws p;
          if p.bi < String.length p.bs && p.bs.[p.bi] = '='
          then Some name
          else None
        with Ffi_refuse _ -> None
      in
      p.bi <- saved;
      (match assign with
       | Some name ->
           ignore (bp_name p);
           bp_ws p;
           p.bi <- p.bi + 1;
           let v = expr env p in
           Hashtbl.replace env (key name) v;
           last_ref := Some v
       | None -> last_ref := Some (expr env p))
    end
  and exec_for env i_ref hi last_ref =
    let text, line = lines.(!i_ref) in
    let p = { bs = text; bi = 0; bfile = filename; bline = line } in
    bp_expect_word p "FOR";
    let var = bp_name p in
    bp_ws p;
    if p.bi < String.length p.bs && p.bs.[p.bi] = '=' then p.bi <- p.bi + 1
    else bp_fail p "expected '=' in FOR";
    let lo_t = add_expr env p in
    bp_expect_word p "TO";
    let hi_t = add_expr env p in
    let step_t =
      match peek_word p with
      | Some "STEP" ->
          ignore (bp_name p);
          add_expr env p
      | _ -> FP.int_term Z.one
    in
    let const t =
      match const_int_of line t with
      | Some v -> v
      | None ->
          bp_fail p
            "FOR bounds must be constant integers in the foreign route \
             (no silent flattening)"
    in
    let lo_z = const lo_t and hi_z = const hi_t and step_z = const step_t in
    if Z.equal step_z Z.zero then bp_fail p "FOR STEP must be nonzero";
    let j = find_end !i_ref hi `For in
    let count = ref 0 in
    let v = ref lo_z in
    let continues () =
      if Z.compare step_z Z.zero > 0 then Z.compare !v hi_z <= 0
      else Z.compare !v hi_z >= 0
    in
    while continues () do
      if !count >= 100000 then
        bp_fail p "FOR loop exceeds the foreign-route iteration cap";
      Hashtbl.replace env (key var) (FP.int_term !v);
      let bi = ref (!i_ref + 1) in
      exec_range env !bi j last_ref;
      v := Z.add !v step_z;
      incr count
    done;
    Hashtbl.replace env (key var) (FP.int_term !v);
    i_ref := j + 1;
    ignore (const_int_of line step_t)
  and arm_markers start j kind =
    (* [(line index)] of [CASE]/[ELSEIF]/[ELSE] markers at nesting
       depth 0 between [start+1] and [j-1], with the terminator stack
       shared with [find_end] semantics. *)
    let stack = ref [] in
    let marks = ref [] in
    let k = ref (start + 1) in
    while !k < j do
      let text, _line = lines.(!k) in
      let w1 = first_word text in
      let w2 = second_word text in
      (match w1 with
       | "FOR" -> stack := `For :: !stack
       | "NEXT" -> stack := (match !stack with _ :: r -> r | [] -> [])
       | "SELECT" -> stack := `Select :: !stack
       | "END" when w2 = "SELECT" ->
           stack := (match !stack with _ :: r -> r | [] -> [])
       | "IF" ->
           if is_block_if !k then stack := `If :: !stack
       | "END" when w2 = "IF" ->
           stack := (match !stack with _ :: r -> r | [] -> [])
       | "CASE" when kind = `Select && !stack = [] -> marks := !k :: !marks
       | "ELSEIF" when kind = `If && !stack = [] -> marks := !k :: !marks
       | "ELSE" when !stack = [] -> marks := !k :: !marks
       | _ -> ());
      incr k
    done;
    List.rev !marks
  and exec_select env i_ref hi last_ref =
    let text, line = lines.(!i_ref) in
    let p = { bs = text; bi = 0; bfile = filename; bline = line } in
    bp_expect_word p "SELECT";
    (match peek_word p with
     | Some "CASE" -> ignore (bp_name p)
     | _ -> ());
    let scrut = expr env p in
    let j = find_end !i_ref hi `Select in
    let marks = arm_markers !i_ref j `Select in
    let bounds =
      List.mapi
        (fun idx st ->
          let en =
            match List.nth_opt marks (idx + 1) with
            | Some nxt -> nxt
            | None -> j
          in
          (st, en))
        marks
    in
    let parse_case idx =
      let t2, l2 = lines.(idx) in
      let p2 = { bs = t2; bi = 0; bfile = filename; bline = l2 } in
      bp_expect_word p2 "CASE";
      match peek_word p2 with
      | Some "ELSE" ->
          ignore (bp_name p2);
          None
      | _ ->
          let lits = ref [] in
          let rec more () =
            bp_ws p2;
            let neg =
              if p2.bi < String.length p2.bs && p2.bs.[p2.bi] = '-' then begin
                p2.bi <- p2.bi + 1;
                true
              end
              else false
            in
            bp_ws p2;
            if p2.bi < String.length p2.bs && p2.bs.[p2.bi] = '"' then
              lits := U.Constant (U.ByteString (Bytes.of_string (bp_string p2))) :: !lits
            else begin
              let start = p2.bi in
              while p2.bi < String.length p2.bs && p2.bs.[p2.bi] >= '0'
                    && p2.bs.[p2.bi] <= '9'
              do p2.bi <- p2.bi + 1 done;
              if p2.bi = start then bp_fail p2 "expected a CASE literal";
              let z = Z.of_string (String.sub p2.bs start (p2.bi - start)) in
              lits := FP.int_term (if neg then Z.neg z else z) :: !lits
            end;
            bp_ws p2;
            if p2.bi < String.length p2.bs && p2.bs.[p2.bi] = ',' then begin
              p2.bi <- p2.bi + 1;
              more ()
            end
          in
          more ();
          Some (List.rev !lits)
    in
    let arms =
      List.map (fun (st, en) -> (parse_case st, st + 1, en)) bounds
    in
    (match scrut with
     | U.Constant (U.Integer z) ->
         let chosen =
           List.find_opt
             (fun (lits, _, _) ->
               match lits with
               | None -> false
               | Some ls ->
                   List.exists
                     (fun l ->
                       match l with
                       | U.Constant (U.Integer lz) -> Z.equal lz z
                       | _ -> false)
                     ls)
             arms
         in
         let chosen =
           match chosen with
           | Some _ as c -> c
           | None ->
               List.find_opt (fun (lits, _, _) -> lits = None) arms
         in
         (match chosen with
          | Some (_, s, e) ->
              let bi = ref s in
              exec_range env !bi e last_ref
          | None -> ());
         i_ref := j + 1
     | U.Constant (U.ByteString zb) ->
         let eq_lit l =
           match l with
           | U.Constant (U.ByteString lb) -> Bytes.equal lb zb
           | _ -> false
         in
         let chosen =
           match
             List.find_opt
               (fun (lits, _, _) ->
                 match lits with Some ls -> List.exists eq_lit ls | None -> false)
               arms
           with
           | Some _ as c -> c
           | None -> List.find_opt (fun (lits, _, _) -> lits = None) arms
         in
         (match chosen with
          | Some (_, s, e) ->
              let bi = ref s in
              exec_range env !bi e last_ref
          | None -> ());
         i_ref := j + 1
     | _ ->
         let snapshot = copy_env env in
         let eq_cond lits =
           match lits with
           | None -> None
           | Some ls ->
               let one l =
                 match l with
                 | U.Constant (U.Integer _) ->
                     U.apply_builtin U.EqualsInteger [ scrut; l ]
                 | U.Constant (U.ByteString _) ->
                     U.apply_builtin U.EqualsByteString [ scrut; l ]
                 | _ -> bool_term false
               in
               Some
                 (List.fold_left
                    (fun acc l -> or_term acc (one l))
                    (bool_term false) ls)
         in
         let branches =
           List.map
             (fun (lits, s, e) ->
               let benv = copy_env env in
               let blast = ref !last_ref in
               let bi = ref s in
               exec_range benv !bi e blast;
               (eq_cond lits, benv, Option.value !blast ~default:(FP.int_term Z.zero)))
             arms
         in
         merge_envs env ~snapshot ~branches ~last_ref;
         i_ref := j + 1)
  and exec_if env i_ref hi last_ref =
    let text, line = lines.(!i_ref) in
    let p = { bs = text; bi = 0; bfile = filename; bline = line } in
    bp_expect_word p "IF";
    let cond = expr env p in
    bp_expect_word p "THEN";
    bp_ws p;
    if is_block_if !i_ref then begin
      let j = find_end !i_ref hi `If in
      let marks = arm_markers !i_ref j `If in
      (* Branch ranges: [(cond line option, start, end)] for the
         initial [IF] branch, each [ELSEIF] and the [ELSE]. *)
      let branch_ranges =
        let heads = !i_ref :: marks in
        List.mapi
          (fun idx st ->
            let en =
              match List.nth_opt heads (idx + 1) with
              | Some nxt -> nxt
              | None -> j
            in
            (st, st + 1, en))
          heads
      in
      let branch_cond (idx, _, _) =
        if idx = !i_ref then Some cond
        else
          let t2, l2 = lines.(idx) in
          let w = first_word t2 in
          if w = "ELSE" then None
          else begin
            let p2 = { bs = t2; bi = 0; bfile = filename; bline = l2 } in
            bp_expect_word p2 "ELSEIF";
            let c2 = expr env p2 in
            bp_expect_word p2 "THEN";
            Some c2
          end
      in
      let branches =
        List.map (fun (idx, s, e) -> (branch_cond (idx, s, e), s, e)) branch_ranges
      in
      exec_branch_chain env branches last_ref;
      i_ref := j + 1
    end
    else begin
      (* Single-line [IF c THEN stmt]. *)
      let rest =
        String.sub text p.bi (String.length text - p.bi) |> String.trim
      in
      (match cond with
       | U.Constant (U.Bool true) ->
           let p2 = { bs = rest; bi = 0; bfile = filename; bline = line } in
           exec_simple env p2 (first_word rest) last_ref
       | U.Constant (U.Bool false) -> ()
       | _ ->
           let snapshot = copy_env env in
           let benv = copy_env env in
           let blast = ref !last_ref in
           let p2 = { bs = rest; bi = 0; bfile = filename; bline = line } in
           exec_simple benv p2 (first_word rest) blast;
           merge_envs env ~snapshot
             ~branches:[ (Some cond, benv, Option.value !blast ~default:(FP.int_term Z.zero)) ]
             ~last_ref);
      incr i_ref
    end
  and exec_branch_chain env branches last_ref =
    (* [branches]: [(condition option, start, end)] in source order;
       [None] is [ELSE]. Constant conditions execute only the first
       taken arm in [env]; symbolic conditions merge copies. *)
    let rec first_const = function
      | [] -> `None
      | (Some (U.Constant (U.Bool true)), s, e) :: _ -> `Take (s, e)
      | (Some (U.Constant (U.Bool false)), _, _) :: r -> first_const r
      | (None, s, e) :: _ -> `Take (s, e)
      | _ -> `Symbolic
    in
    match first_const branches with
    | `Take (s, e) ->
        let bi = ref s in
        exec_range env !bi e last_ref
    | `None -> ()
    | `Symbolic ->
        let snapshot = copy_env env in
        let mbranches =
          List.map
            (fun (c, s, e) ->
              let benv = copy_env env in
              let blast = ref !last_ref in
              let bi = ref s in
              exec_range benv !bi e blast;
              (c, benv, Option.value !blast ~default:(FP.int_term Z.zero)))
            branches
        in
        merge_envs env ~snapshot ~branches:mbranches ~last_ref
  in
  let env = Hashtbl.create 16 in
  let last = ref None in
  exec_range env 0 nlines last;
  match !last with
  | Some t -> t
  | None ->
      ffi_refuse ~filename ~line:1 ~code:"ABAS-EFFI1"
        "foreign program has no main statement"

let try_compile_abas_ffi ?config ~filename source :
    [ `Not_ffi | `Failed of D.t list | `Outcome of Cabol_backend.Compile.compile_outcome ] =
  (* A malformed DECLARE line refuses during scanning, before the
     inner try — catch it here so it surfaces as a diagnostic. *)
  try
  match scan_abas ~filename source with
  | None -> `Not_ffi
  | Some scan -> (
      let cfg = Option.value config ~default:(BC.default ()) in
      try
        let eff =
          FP.effective_target ~cfg_target:cfg.BC.target
            ~in_source:scan.as_target
        in
        match FP.guard_target ~language_id ~filename ~line:1 eff with
        | Error d -> `Failed [ d ]
        | Ok () ->
            let line_of name =
              match List.assoc_opt name scan.as_decls_lines with
              | Some l -> l
              | None -> 1
            in
            let rec check_all = function
              | [] -> Ok ()
              | d :: rest -> (
                  match
                    FP.check_decl ~language_id ~filename
                      ~line:(line_of d.FP.d_name) eff d
                  with
                  | Error diag -> Error diag
                  | Ok () -> check_all rest)
            in
            (match check_all scan.as_decls with
            | Error diag -> `Failed [ diag ]
            | Ok () ->
                let ctx = FP.make_ctx scan.as_decls in
                let body = eval_abas_stmts ~filename ~ctx scan.as_stmts in
                let cfg =
                  {
                    cfg with
                    BC.target = eff;
                    BC.entry_mode = BC.Main_zero;
                  }
                in
                `Outcome (FP.finish ~config:cfg ~target:eff ~language_id ctx body))
      with Ffi_refuse d -> `Failed [ d ])
  with Ffi_refuse d -> `Failed [ d ]

let ffi_outcome ?config ~filename source =
  match try_compile_abas_ffi ?config ~filename source with
  | `Not_ffi -> None
  | `Failed ds -> Some (Error ds)
  | `Outcome o -> Some (Ok o)

let compile ?requested_optimization ?params ?debug_labels ?validator
    ?config ?cabol_checks ~filename source :
    (Cabol_backend.Compile.compile_outcome, D.t list) result =
  match ffi_outcome ?config ~filename source with
  | Some (Error ds) -> Error ds
  | Some (Ok o) -> Ok o
  | None -> (
  match check ~filename source with
  | Error ds -> Error ds
  | Ok g -> (
      match select g ?validator () with
      | Error ds -> Error ds
      | Ok v -> (
          match Basic_lower.lower_validator g v with
          | Error ds -> Error ds
          | Ok prog ->
              let cabol_checks =
                match cabol_checks with
                | Some _ as supplied -> supplied
                | None ->
                    let policy, resolved =
                      resolve_check_policy
                        ~cli:Cabol_common.Check_policy.empty_cli
                        ~source:(checks_of_genv g)
                    in
                    Cabol_common.Check_policy.report policy;
                    resolved
              in
              let cabol_checks =
                cabol_checks_for_level requested_optimization cabol_checks
              in
              Cabol_backend.Cardano_ir_lower.compile ?requested_optimization
                ?params ?debug_labels ?cabol_checks
                (Option.value config
                   ~default:(Cabol_backend.Backend_config.default ()))
                prog)))
