module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

let language_id = "cardalog"
let language_version = "0.2.0"

let ir_of_source ?check_policy ~filename source =
  match Cardalog_parse.parse ~filename source with
  | Error d -> Error [ d ]
  | Ok program -> (
      match Cardalog_check.analyze program with
      | Error ds -> Error ds
      | Ok an -> (
          match Cardalog_lower.to_program ?check_policy an with
          | Error ds -> Error ds
          | Ok prog -> Ok (an, prog)))

let declared_params (an : Cardalog_check.analysis) =
  List.map fst an.Cardalog_check.script_params

(** Key the D2 bit off the effective level, as the CABOL route does:
    [merge] never sets it, the backend drops the D2-eligible kind
    probes only at O3. *)
let cabol_checks_for_level requested_optimization cabol_checks =
  Option.map
    (Cabol_common.Check_policy.with_d2_for_level
       (Option.value requested_optimization
          ~default:(Cabol_backend.Backend_config.default ()).optimization))
    cabol_checks

(* ------------------------------------------------------------------ *)
(* Authentic foreign predicates: [:- foreign(pred(+i32,-i32), ...)]    *)
(* ------------------------------------------------------------------ *)

module FP = Cabol_backend.Ffi_program
module BC = Cabol_backend.Backend_config
module FF = Cabol_backend.Foreign_ffi
module U = Cabol_uplc.Uplc_ast

exception Ffi_refuse of D.t

let ffi_refuse ~filename ~line ~code msg =
  raise (Ffi_refuse (FP.diag ~language_id ~filename ~line ~code msg))

let strip_comments src =
  let buf = Buffer.create (String.length src) in
  let n = String.length src in
  let rec go i quote =
    if i < n then
      let c = src.[i] in
      match quote with
      | Some q ->
          Buffer.add_char buf c;
          go (i + 1) (if c = q then None else Some q)
      | None ->
          if c = '%' then begin
            let rec skip j =
              if j < n && src.[j] <> '\n' then skip (j + 1) else j
            in
            go (skip i) None
          end
          else if c = '\'' || c = '"' then begin
            Buffer.add_char buf c;
            go (i + 1) (Some c)
          end
          else begin
            Buffer.add_char buf c;
            go (i + 1) None
          end
  in
  go 0 None;
  Buffer.contents buf

let starts_with s p =
  String.length s >= String.length p && String.sub s 0 (String.length p) = p

let paren_content s =
  match String.index_opt s '(' with
  | None -> ""
  | Some i ->
      let n = String.length s in
      let rec go j depth =
        if j >= n then n
        else if s.[j] = '(' then go (j + 1) (depth + 1)
        else if s.[j] = ')' then
          if depth <= 1 then j else go (j + 1) (depth - 1)
        else go (j + 1) depth
      in
      let j = go (i + 1) 1 in
      String.sub s (i + 1) (j - i - 1)

let atom_text s =
  let t = String.trim s in
  if String.length t >= 2 && t.[0] = '\'' && t.[String.length t - 1] = '\''
  then
    let inner = String.sub t 1 (String.length t - 2) in
    let inner =
      if String.length inner >= 2 then
        let buf = Buffer.create (String.length inner) in
        let i = ref 0 in
        while !i < String.length inner do
          if inner.[!i] = '\'' && !i + 1 < String.length inner
             && inner.[!i + 1] = '\''
          then begin
            Buffer.add_char buf '\'';
            i := !i + 2
          end
          else begin
            Buffer.add_char buf inner.[!i];
            incr i
          end
        done;
        Buffer.contents buf
      else inner
    in
    inner
  else t

let ty_of_name = function
  | "i8" -> Some FF.Ffi_i8
  | "u8" -> Some FF.Ffi_u8
  | "i16" -> Some FF.Ffi_i16
  | "u16" -> Some FF.Ffi_u16
  | "i32" -> Some FF.Ffi_i32
  | "u32" -> Some FF.Ffi_u32
  | "i64" -> Some FF.Ffi_i64
  | "u64" -> Some FF.Ffi_u64
  | "size_t" | "z" -> Some FF.Ffi_size_t
  | "cstr" -> Some FF.Ffi_cstr
  | "ptr" -> Some FF.Ffi_ptr
  | "f32" -> Some FF.Ffi_f32_int
  | "f64" -> Some FF.Ffi_f64_int
  | "bool" -> Some FF.Ffi_bool
  | "void" -> Some FF.Ffi_void
  | _ -> None

type foreign_decl = {
  fd_decl : FP.decl;
  fd_positions : (bool * FF.ffi_ty) list;
      (** [(is_output, ty)] in source order. *)
  fd_line : int;
}

type clog_scan = {
  cs_target : BC.target option;
  cs_decls : foreign_decl list;
  cs_main : (string option * string) option;
      (** [(head variable, goals text)] *)
  cs_text : string; (** Comment-stripped source. *)
}

let parse_foreign_piece ~filename ~src piece : foreign_decl option =
  let prefix = ":- foreign(" in
  if not (starts_with piece prefix) then None
  else
    let line =
      FP.line_at src
        (match FP.find_ci_from src 0 ":- foreign(" with -1 -> 0 | i -> i)
    in
    let lib_idx = FP.find_ci_from piece 0 "library(" in
    let sym_idx = String.rindex piece '(' in
    ignore sym_idx;
    let sym_kw = FP.find_ci_from piece 0 "symbol(" in
    if lib_idx < 0 || sym_kw < 0 then
      ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
        "malformed foreign directive (expected foreign(Pred, library('Lib'), symbol('Sym')))";
    let spec =
      let raw = String.sub piece 0 lib_idx in
      let raw = String.trim raw in
      let raw =
        if String.length raw > 0 && raw.[String.length raw - 1] = ','
        then String.sub raw 0 (String.length raw - 1)
        else raw
      in
      String.trim raw
    in
    let spec_body = String.trim (String.sub spec (String.length prefix)
                          (String.length spec - String.length prefix)) in
    let pred_name =
      match String.index_opt spec_body '(' with
      | Some i -> String.trim (String.sub spec_body 0 i)
      | None ->
          ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
            "malformed foreign predicate specification"
    in
    let args_s = paren_content spec_body in
    let positions =
      if String.trim args_s = "" then []
      else
        List.map
          (fun a ->
            let a = String.trim a in
            let is_out, ty_s =
              if starts_with a "+" then (false, String.trim (String.sub a 1 (String.length a - 1)))
              else if starts_with a "-" then (true, String.trim (String.sub a 1 (String.length a - 1)))
              else (false, a)
            in
            match ty_of_name (String.lowercase_ascii ty_s) with
            | Some ty -> (is_out, ty)
            | None ->
                ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                  (Printf.sprintf "unknown foreign type %S" ty_s))
          (FP.split_top_level ',' args_s)
    in
    let outputs = List.filter fst positions in
    if List.length outputs > 1 then
      ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
        "foreign predicate has more than one output (-) position";
    let lib_piece =
      String.sub piece lib_idx (String.length piece - lib_idx)
    in
    let sym_piece =
      String.sub piece sym_kw (String.length piece - sym_kw)
    in
    let lib = atom_text (paren_content lib_piece) in
    let sym = atom_text (paren_content sym_piece) in
    let cif =
      {
        FF.cif_args = List.filter_map (fun (o, t) -> if o then None else Some t) positions;
        cif_fixed =
          List.length
            (List.filter (fun (o, _) -> not o) positions);
        cif_variadic = false;
        cif_ret =
          (match outputs with
          | [ (_, t) ] -> t
          | _ -> FF.Ffi_void);
      }
    in
    Some
      {
        fd_decl = { FP.d_name = pred_name; d_lib = lib; d_symbol = sym; d_cif = cif };
        fd_positions = positions;
        fd_line = line;
      }

let balanced_from s i =
  (* s.[i] = '('; returns (content, end_index). *)
  let n = String.length s in
  let finish acc j =
    let b = Buffer.create 32 in
    List.iter (Buffer.add_char b) (List.rev acc);
    (Buffer.contents b, j)
  in
  let rec go j depth quote acc =
    if j >= n then finish acc j
    else
      let c = s.[j] in
      (match quote with
      | Some q ->
          if c = q then go (j + 1) depth None (c :: acc)
          else go (j + 1) depth quote (c :: acc)
      | None ->
          if c = '\'' || c = '"' then go (j + 1) depth (Some c) (c :: acc)
          else if c = '(' then go (j + 1) (depth + 1) None (c :: acc)
          else if c = ')' then
            if depth <= 1 then finish acc j
            else go (j + 1) (depth - 1) None (c :: acc)
          else go (j + 1) depth None (c :: acc))
  in
  go (i + 1) 1 None []

let is_var_text t =
  let t = String.trim t in
  t <> ""
  && ((t.[0] >= 'A' && t.[0] <= 'Z') || t.[0] = '_')
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '_')
       t

let scan_clog ~filename src : clog_scan option =
  let text = strip_comments src in
  let pieces =
    FP.split_top_level '.' text
    |> List.map String.trim
    |> List.filter (fun p -> p <> "")
  in
  let target = ref None in
  let decls = ref [] in
  let main = ref None in
  List.iter
    (fun piece ->
      if starts_with piece ":- target(" then begin
        let inner =
          String.lowercase_ascii (String.trim (paren_content piece))
        in
        let inner = String.map (fun c -> if c = '_' then '-' else c) inner in
        target := BC.target_of_string_opt inner
      end
      else
        match parse_foreign_piece ~filename ~src:text piece with
        | Some d -> decls := !decls @ [ d ]
        | None ->
            let is_main =
              starts_with piece "main(" || starts_with piece "main:-"
              || starts_with piece "main :-"
            in
            if is_main then begin
              let head_var, goals =
                match String.index_opt piece '(' with
                | Some i when starts_with piece "main(" -> (
                    let head, _hend = balanced_from piece i in
                    let head = String.trim head in
                    let hv =
                      let args =
                        List.filter_map
                          (fun s ->
                            let s = String.trim s in
                            if s = "" then None else Some s)
                          (FP.split_top_level ',' head)
                      in
                      (* Wave-5A 5a: only the first head argument was
                         kept, so extra/non-variable head positions
                         were silently ignored instead of unified or
                         refused. The foreign-main evaluator returns a
                         single head variable; anything else refuses. *)
                      let line =
                        FP.line_at piece
                          (match String.index_opt piece '(' with
                          | Some i -> i
                          | None -> 0)
                      in
                      match args with
                      | [] -> None
                      | [ h ] when is_var_text h && h <> "_" -> Some h
                      | [ _ ] ->
                          ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                            "foreign main head must be a single named variable"
                      | _ ->
                          ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                            "foreign main head must be a single named \
                             variable (multiple head arguments are not \
                             supported in the foreign route)"
                    in
                    let arrow = FP.find_ci_from piece i ":-" in
                    let g =
                      if arrow < 0 then ""
                      else String.sub piece (arrow + 2)
                             (String.length piece - arrow - 2)
                    in
                    (hv, g))
                | _ -> (
                    let arrow = FP.find_ci_from piece 0 ":-" in
                    ( None,
                      if arrow < 0 then ""
                      else String.sub piece (arrow + 2)
                             (String.length piece - arrow - 2) ))
              in
              main := Some (head_var, goals)
            end)
    pieces;
  if !decls = [] then None
  else Some { cs_target = !target; cs_decls = !decls; cs_main = !main; cs_text = text }

let check_bans ~filename (scan : clog_scan) =
  let names = List.map (fun d -> d.fd_decl.FP.d_name) scan.cs_decls in
  let s = scan.cs_text in
  let hit_pred text =
    List.exists
      (fun n ->
        FP.contains_ci text (n ^ "(") || FP.contains_ci text (n ^ " (")
        || String.trim text = n)
      names
  in
  (* [\+ pred(...)] negation ban. *)
  let rec find_neg from =
    let i = FP.find_ci_from s from "\\+" in
    if i >= 0 then begin
      let j = ref (i + 2) in
      while !j < String.length s && s.[!j] = ' ' do incr j done;
      let start = !j in
      while
        !j < String.length s
        && ((s.[!j] >= 'a' && s.[!j] <= 'z')
            || (s.[!j] >= 'A' && s.[!j] <= 'Z')
            || s.[!j] = '_'
            || (s.[!j] >= '0' && s.[!j] <= '9'))
      do incr j done;
      let name = String.sub s start (!j - start) in
      if List.mem name names then
        ffi_refuse ~filename ~line:(FP.line_at s i) ~code:"FFI-E4008"
          (Printf.sprintf
             "impure foreign predicate %s may not be called inside \\+ \
              (negation as failure); foreign goals are effectful and \
              must run unconditionally in left-to-right order" name);
      find_neg (i + 2)
    end
  in
  find_neg 0;
  (* [sum_all]/[count_all] bans. *)
  List.iter
    (fun kw ->
      let rec find_agg from =
        let i = FP.find_ci_from s from (kw ^ "(") in
        if i >= 0 then begin
          let open_at = i + String.length kw in
          let content, _end = balanced_from s open_at in
          let parts = FP.split_top_level ',' content in
          (match parts with
          | _ :: goal :: _ when hit_pred goal ->
              ffi_refuse ~filename ~line:(FP.line_at s i) ~code:"FFI-E4008"
                (Printf.sprintf
                   "impure foreign predicate may not be called inside \
                    %s; aggregating an effectful goal would repeat or \
                    discard the foreign call" kw)
          | _ -> ());
          find_agg (i + 1)
        end
      in
      find_agg 0)
    [ "sum_all"; "count_all" ]

type ep = { es : string; mutable ei : int; efile : string; eline : int }

let ep_ws p =
  while p.ei < String.length p.es && p.es.[p.ei] = ' ' do p.ei <- p.ei + 1 done

let ep_fail p msg = ffi_refuse ~filename:p.efile ~line:p.eline ~code:"CLOG-EFFI1" msg

let ep_name p =
  ep_ws p;
  let start = p.ei in
  while
    p.ei < String.length p.es
    && ((p.es.[p.ei] >= 'a' && p.es.[p.ei] <= 'z')
        || (p.es.[p.ei] >= 'A' && p.es.[p.ei] <= 'Z')
        || p.es.[p.ei] = '_'
        || (p.es.[p.ei] >= '0' && p.es.[p.ei] <= '9'))
  do p.ei <- p.ei + 1 done;
  if p.ei = start then ep_fail p "expected a name";
  String.sub p.es start (p.ei - start)

(* Location-insensitive term equality for the foreign-main
   unification guard (wave-5A 5c): rebinding a bound variable to an
   equal term is a no-op unify; rebinding to a different term refuses
   instead of silently overwriting. *)
let rec const_eq a b =
  match (a, b) with
  | U.Integer x, U.Integer y -> Z.equal x y
  | U.Bool x, U.Bool y -> x = y
  | U.Unit, U.Unit -> true
  | U.String x, U.String y -> String.equal x y
  | U.ByteString x, U.ByteString y -> Bytes.equal x y
  | U.List (_, xs), U.List (_, ys) ->
      List.length xs = List.length ys
      && List.for_all2 const_eq xs ys
  | U.Pair (_, _, x1, y1), U.Pair (_, _, x2, y2) ->
      const_eq x1 x2 && const_eq y1 y2
  | _ -> false

let rec term_eq a b =
  let strip = function U.TLocated (_, t) -> t | t -> t in
  match (strip a, strip b) with
  | U.Var x, U.Var y -> x = y
  | U.Constant x, U.Constant y -> const_eq x y
  | U.Builtin x, U.Builtin y -> x = y
  | U.Error, U.Error -> true
  | U.Force x, U.Force y -> term_eq x y
  | U.Delay x, U.Delay y -> term_eq x y
  | U.Apply (x1, y1), U.Apply (x2, y2) -> term_eq x1 x2 && term_eq y1 y2
  | U.Constr (n, xs), U.Constr (m, ys) ->
      n = m && List.length xs = List.length ys && List.for_all2 term_eq xs ys
  | _ -> false

let eval_clog_main ~filename ~ctx ~decls (head_var : string option)
    (goals_s : string) : U.term =
  let env : (string, U.term) Hashtbl.t = Hashtbl.create 8 in
  let line = 1 in
  let bind_unify name v =
    match Hashtbl.find_opt env name with
    | Some existing when not (term_eq existing v) ->
        ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
          (Printf.sprintf
             "variable %s is already bound to a different value \
              (unification mismatch in foreign main)"
             name)
    | _ -> Hashtbl.replace env name v
  in
  let rec expr p =
    let t = term p in
    let rec loop acc =
      ep_ws p;
      if p.ei < String.length p.es && (p.es.[p.ei] = '+' || p.es.[p.ei] = '-')
      then begin
        let op = p.es.[p.ei] in
        p.ei <- p.ei + 1;
        loop (binop op acc (term p))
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
  and term p =
    let t = factor p in
    let rec loop acc =
      ep_ws p;
      if p.ei < String.length p.es && p.es.[p.ei] = '*' then begin
        p.ei <- p.ei + 1;
        loop (binop '*' acc (factor p))
      end
      else acc
    in
    loop t
  and factor p =
    ep_ws p;
    if p.ei >= String.length p.es then ep_fail p "expected an expression";
    match p.es.[p.ei] with
    | '-' ->
        p.ei <- p.ei + 1;
        (match factor p with
        | U.Constant (U.Integer z) -> FP.int_term (Z.neg z)
        | t -> U.apply_builtin U.SubtractInteger [ FP.int_term Z.zero; t ])
    | '(' ->
        p.ei <- p.ei + 1;
        let t = expr p in
        ep_ws p;
        if p.ei < String.length p.es && p.es.[p.ei] = ')' then p.ei <- p.ei + 1
        else ep_fail p "expected ')'";
        t
    | c when c >= '0' && c <= '9' ->
        let start = p.ei in
        while p.ei < String.length p.es && p.es.[p.ei] >= '0'
              && p.es.[p.ei] <= '9'
        do p.ei <- p.ei + 1 done;
        FP.int_term (Z.of_string (String.sub p.es start (p.ei - start)))
    | '\'' ->
        p.ei <- p.ei + 1;
        let buf = Buffer.create 8 in
        let rec go2 () =
          if p.ei >= String.length p.es then ep_fail p "unterminated atom";
          let c = p.es.[p.ei] in
          if c = '\'' then p.ei <- p.ei + 1
          else begin
            Buffer.add_char buf c;
            p.ei <- p.ei + 1;
            go2 ()
          end
        in
        go2 ();
        FP.bytes_term (Buffer.contents buf)
    | _ ->
        let name = ep_name p in
        (match Hashtbl.find_opt env name with
        | Some t -> t
        | None ->
            (* Wave-5A 5b: an unbound variable in a foreign-main
               arithmetic operand silently defaulted to 0, so
               [X is Y+Z] with Z unbound computed X=Y. Unbound fails. *)
            ep_fail p
              (Printf.sprintf "unbound variable %s in foreign main" name))
  in
  let last = ref None in
  let goals = FP.split_top_level ',' goals_s in
  List.iter
    (fun goal ->
      let goal = String.trim goal in
      if goal <> "" then begin
        let p = { es = goal; ei = 0; efile = filename; eline = line } in
        let saved = p.ei in
        let assigned =
          try
            let name = ep_name p in
            ep_ws p;
            let is_eq =
              p.ei < String.length p.es && p.es.[p.ei] = '='
              && (p.ei + 1 >= String.length p.es || p.es.[p.ei + 1] <> '=')
            in
            let is_is =
              p.ei + 1 < String.length p.es && p.es.[p.ei] = 'i'
              && p.es.[p.ei + 1] = 's'
              && (p.ei + 2 >= String.length p.es
                  ||
                  let c = p.es.[p.ei + 2] in
                  not ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                       || c = '_' || (c >= '0' && c <= '9')))
            in
            if is_var_text name && is_eq then begin
              p.ei <- p.ei + 1;
              Some (name, expr p)
            end
            else if is_var_text name && is_is then begin
              p.ei <- p.ei + 2;
              Some (name, expr p)
            end
            else None
          with Ffi_refuse _ -> None
        in
        match assigned with
        | Some (name, v) ->
            ep_ws p;
            (* Wave-5A 5c: [=]/[is] on a bound variable unifies, it
               does not overwrite. *)
            bind_unify name v;
            last := Some v
        | None ->
            p.ei <- saved;
            let name = ep_name p in
            (match List.find_opt (fun d -> d.fd_decl.FP.d_name = name) decls with
            | None ->
                ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                  (Printf.sprintf
                     "unsupported goal %s in foreign main (only declared \
                      foreign predicates, = and is are supported)" name)
            | Some fd ->
                ep_ws p;
                if p.ei >= String.length p.es || p.es.[p.ei] <> '(' then
                  ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                    "expected '(' after foreign predicate name";
                let content, _end = balanced_from goal p.ei in
                let arg_texts =
                  if String.trim content = "" then []
                  else List.map String.trim (FP.split_top_level ',' content)
                in
                if List.length arg_texts <> List.length fd.fd_positions then
                  ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                    (Printf.sprintf "%s expects %d argument(s), got %d" name
                       (List.length fd.fd_positions) (List.length arg_texts));
                let data_args = ref [] in
                let out_var = ref None in
                List.iter2
                  (fun (is_out, ty) arg ->
                    if is_out then begin
                      if not (is_var_text arg) then
                        ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
                          "foreign output (-) argument must be a variable";
                      out_var := Some arg
                    end
                    else begin
                      let ap =
                        { es = arg; ei = 0; efile = filename; eline = line }
                      in
                      let v = expr ap in
                      data_args := !data_args @ [ FP.data_arg ty v ]
                    end)
                  fd.fd_positions arg_texts;
                let result =
                  FP.call ctx fd.fd_decl !data_args
                in
                (match !out_var with
                | Some v -> bind_unify v result
                | None -> ());
                last := Some result)
      end)
    goals;
  match head_var with
  | Some hv -> (
      match Hashtbl.find_opt env hv with
      | Some t -> t
      | None ->
          ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
            (Printf.sprintf "main head variable %s is not bound" hv))
  | None -> (
      match !last with
      | Some t -> t
      | None ->
          ffi_refuse ~filename ~line ~code:"CLOG-EFFI1"
            "foreign main has no goals")

let try_compile_ffi ?config ~filename source :
    [ `Not_ffi | `Failed of D.t list | `Outcome of Cabol_backend.Compile.compile_outcome ] =
  match (try Ok (scan_clog ~filename source) with Ffi_refuse d -> Error d) with
  | Error d -> `Failed [ d ]
  | Ok None -> `Not_ffi
  | Ok (Some scan) -> (
      let cfg =
        Option.value config ~default:(BC.default ())
      in
      try
        (match
           FP.guard_target ~language_id ~filename ~line:1
             (FP.effective_target ~cfg_target:cfg.BC.target
                ~in_source:scan.cs_target)
         with
        | Error d -> `Failed [ d ]
        | Ok () ->
            let eff =
              FP.effective_target ~cfg_target:cfg.BC.target
                ~in_source:scan.cs_target
            in
            let rec check_all = function
              | [] -> Ok ()
              | d :: rest -> (
                  match
                    FP.check_decl ~language_id ~filename ~line:d.fd_line eff
                      d.fd_decl
                  with
                  | Error diag -> Error diag
                  | Ok () -> check_all rest)
            in
            (match check_all scan.cs_decls with
            | Error diag -> `Failed [ diag ]
            | Ok () ->
                check_bans ~filename scan;
                (match scan.cs_main with
                | None ->
                    `Failed
                      [ FP.diag ~language_id ~filename ~line:1
                          ~code:"CLOG-EFFI1"
                          "foreign program needs a main clause" ]
                | Some (hv, goals) ->
                    let ctx =
                      FP.make_ctx (List.map (fun d -> d.fd_decl) scan.cs_decls)
                    in
                    let body =
                      eval_clog_main ~filename ~ctx ~decls:scan.cs_decls hv goals
                    in
                    let cfg =
                      {
                        cfg with
                        BC.target = eff;
                        BC.entry_mode = BC.Main_zero;
                      }
                    in
                    `Outcome
                      (FP.finish ~config:cfg ~target:eff ~language_id ctx body))))
      with Ffi_refuse d -> `Failed [ d ])

let ffi_outcome ?config ~filename source =
  match try_compile_ffi ?config ~filename source with
  | `Not_ffi -> None
  | `Failed ds -> Some (Error ds)
  | `Outcome o -> Some (Ok o)

let compile_source ?requested_optimization ?params ?check_policy ?cabol_checks
    ?config ?debug_labels ~filename source =
  match try_compile_ffi ?config ~filename source with
  | `Failed ds -> Error ds
  | `Outcome o -> Ok o
  | `Not_ffi -> (
      match ir_of_source ?check_policy ~filename source with
      | Error ds -> Error ds
      | Ok (_, prog) ->
          let cfg =
            { (Option.value config
                 ~default:(Cabol_backend.Backend_config.default ())) with
              language_id;
              language_version }
          in
          let cabol_checks =
            cabol_checks_for_level requested_optimization cabol_checks
          in
          Cabol_backend.Cardano_ir_lower.compile ?requested_optimization ?params
            ?debug_labels ?cabol_checks cfg prog)
