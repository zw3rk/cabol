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
  let env : (string, U.term) Hashtbl.t = Hashtbl.create 8 in
  let key n = String.lowercase_ascii n in
  let rec expr p =
    let t = term p in
    let rec loop acc =
      bp_ws p;
      if p.bi < String.length p.bs && (p.bs.[p.bi] = '+' || p.bs.[p.bi] = '-')
      then begin
        let op = p.bs.[p.bi] in
        p.bi <- p.bi + 1;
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
      bp_ws p;
      if p.bi < String.length p.bs && p.bs.[p.bi] = '*' then begin
        p.bi <- p.bi + 1;
        loop (binop '*' acc (factor p))
      end
      else acc
    in
    loop t
  and factor p =
    bp_ws p;
    if p.bi >= String.length p.bs then bp_fail p "expected an expression";
    match p.bs.[p.bi] with
    | '-' ->
        p.bi <- p.bi + 1;
        (match factor p with
        | U.Constant (U.Integer z) -> FP.int_term (Z.neg z)
        | t -> U.apply_builtin U.SubtractInteger [ FP.int_term Z.zero; t ])
    | '+' -> p.bi <- p.bi + 1; factor p
    | '(' ->
        p.bi <- p.bi + 1;
        let t = expr p in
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
                  args := !args @ [ expr p ];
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
  in
  let skipped =
    [
      "CONTRACT"; "END"; "FUNCTION"; "SUB"; "SELECT"; "CASE"; "IF"; "THEN";
      "ELSE"; "FOR"; "NEXT"; "LOOP"; "WEND"; "OPTION"; "PRAGMA"; "TYPE";
      "ENUM"; "CONST"; "DIM"; "DATA";
    ]
  in
  let last = ref None in
  List.iter
    (fun (text, line) ->
      let p = { bs = text; bi = 0; bfile = filename; bline = line } in
      let first =
        try String.uppercase_ascii (bp_name p) with Ffi_refuse _ -> ""
      in
      p.bi <- 0;
      if List.mem first skipped && first <> "DIM" then ()
      else if first = "DIM" then begin
        (* [DIM name AS type] — default zero/empty. *)
        try
          bp_expect_word p "DIM";
          let name = bp_name p in
          ignore (bp_name p);
          let ty_word = String.uppercase_ascii (bp_name p) in
          Hashtbl.replace env (key name)
            (match basic_ty ty_word with
            | Some FF.Ffi_cstr -> FP.bytes_term ""
            | _ -> FP.int_term Z.zero)
        with Ffi_refuse _ -> ()
      end
      else if first = "LET" then begin
        bp_expect_word p "LET";
        let name = bp_name p in
        bp_ws p;
        if p.bi < String.length p.bs && p.bs.[p.bi] = '=' then p.bi <- p.bi + 1
        else bp_fail p "expected '=' in LET";
        let v = expr p in
        Hashtbl.replace env (key name) v;
        last := Some v
      end
      else if first = "CALL" then begin
        bp_expect_word p "CALL";
        let v = expr p in
        last := Some v
      end
      else begin
        (* Assignment [name = expr] or bare expression. *)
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
            let v = expr p in
            Hashtbl.replace env (key name) v;
            last := Some v
        | None ->
            let v = expr p in
            last := Some v)
      end)
    stmts;
  match !last with
  | Some t -> t
  | None ->
      ffi_refuse ~filename ~line:1 ~code:"ABAS-EFFI1"
        "foreign program has no main statement"

let try_compile_abas_ffi ?config ~filename source :
    [ `Not_ffi | `Failed of D.t list | `Outcome of Cabol_backend.Compile.compile_outcome ] =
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
