(* PasCard facade — parse, check and compile through the single lowering
   path:

     source → Pascard_parse → Pascard_lower (Pascard_check elaboration)
            → Cabol_backend.Cardano_ir.program
            → Cardano_ir_lower.compile → UPLC + Source Map v3.

   There is no second route: no closed-world recognizers, no per-contract
   fragment builders. Script parameters (SUB-PARAM-1) are typed
   [Cardano_ir.program.script_params]; a deployment sidecar values them. *)

open Cabol_backend

let language_id = "pascard"
let language_version = "0.2.0-open-world"

(** Minimal always-accept CPS via [Cps_builder] (smoke path). *)
let smoke_program () : Cabol_cps.Cps_ast.program =
  Cps_builder.c00_accept ~name:"PasCard-smoke" ()

let make_input ?(purpose = Some Cabol_kernel.Script_context.Spending)
    (program : Cabol_cps.Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id;
    language_version;
    purpose;
    source_map_locs = None;
  }

let default_spending_view () : Cabol_kernel.Spending.spending_view =
  match
    Cabol_kernel.Spending.of_purpose Cabol_kernel.Script_context.Spending
  with
  | Ok view -> view
  | Error _ -> failwith "Pascard.default_spending_view: of_purpose Spending failed"

let default_config () : Backend_config.t =
  {
    (Backend_config.default ()) with
    language_id;
    language_version;
    compiler_version = "pascard-dev";
    deterministic_seed = "pascard-smoke";
    emit_source_map = true;
  }

let compile_smoke_with ?requested_optimization ?config () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  Compile.compile_from_cps ?requested_optimization config
    (make_input (smoke_program ()))

let compile_smoke ?config () = compile_smoke_with ?config ()

(* -------------------------------------------------------------------- *)
(* Check policy                                                         *)
(* -------------------------------------------------------------------- *)

let switch_diagnostic (err : Pascard_lex.error) =
  Diagnostic.error ~code:err.Pascard_lex.code ~message:err.Pascard_lex.message
    ~origin:Diagnostic.Parser ~language_id
    ~primary:(Pascard_ast.to_loc err.Pascard_lex.at) ()

(** Merge source [{$…CHECKS OFF}] switches with the command line.
    Returns the merged policy (for reporting/annotation) and the policy
    to hand the backend: [Some] only when a class flag was named or a
    class is actually off, so an unflagged compile keeps the backend's
    default preamble bytes (CardaLog/Karda parity). [--checked] beats
    source and [--unchecked] via [Check_policy.merge]. *)
let resolve_check_policy ~filename src cli =
  match Pascard_lex.compiler_switches ~file:filename src with
  | Error lex -> Error (switch_diagnostic lex)
  | Ok source ->
      let policy = Cabol_common.Check_policy.merge ~cli ~source in
      let cabol_checks =
        if
          Cabol_common.Check_policy.cli_requested cli
          || policy.Cabol_common.Check_policy.suppressed <> []
        then Some policy
        else None
      in
      Ok (policy, cabol_checks)

(** Key the D2 bit off the effective level, as the CABOL/CardaLog/Karda
    routes do: [merge] never sets it, the backend drops the D2-eligible
    kind probes only at O3. *)
let cabol_checks_for_level level cabol_checks =
  Option.map (Cabol_common.Check_policy.with_d2_for_level level) cabol_checks

(* -------------------------------------------------------------------- *)
(* Compile                                                              *)
(* -------------------------------------------------------------------- *)

let failed diags : Compile.compile_outcome =
  { Compile.artifacts = None; diagnostics = diags }

(** Parse and lower to the shared IR. *)
let lower_source ~filename ?check_lengths src :
    (Cardano_ir.program, Diagnostic.t) result =
  match Pascard_parse.parse ~filename src with
  | Error d -> Error d
  | Ok comp ->
      Pascard_lower.lower_program ~filename ?check_policy:check_lengths comp

(** Expected sidecar shapes from the declared script parameter types. *)
let param_expectations (params : (string * Cardano_ir.ty) list) :
    Apply_params.param_expect list =
  List.map
    (fun (name, t) ->
      let shape, label =
        match t with
        | Cardano_ir.THash28 ->
            (Apply_params.Bytes_data (Some 28), "is declared PaymentKeyHash (28 bytes)")
        | THash32 ->
            (Apply_params.Bytes_data (Some 32), "is declared TxId (32 bytes)")
        | TInt | TPosixTime -> (Apply_params.Integer_data, "is declared Integer")
        | TBytes | TAssetName -> (Apply_params.Bytes_data None, "is declared Bytes")
        | _ -> (Apply_params.Any_data, "")
      in
      { Apply_params.pe_name = name; pe_shape = shape; pe_label = label })
    params

(** Bind the deployment sidecar against the declared parameters. *)
let bind_sidecar (prog : Cardano_ir.program)
    (params_sidecar : (string * string) option) :
    ((string * Cabol_uplc.Uplc_ast.data) list option, Diagnostic.t list) result =
  match params_sidecar with
  | None -> Ok None
  | Some (path, text) -> (
      let declared = List.map fst prog.Cardano_ir.script_params in
      match Apply_params.parse_and_bind ~declared ~path ~text with
      | Error ds -> Error ds
      | Ok bound -> (
          match
            Apply_params.check_types ~sidecar:(path, text)
              ~expect:(param_expectations prog.Cardano_ir.script_params)
              bound
          with
          | [] ->
              Ok
                (Some
                   (List.filter_map
                      (fun (p : Backend_config.script_param) ->
                        Option.map
                          (fun d -> (p.Backend_config.sp_name, d))
                          p.Backend_config.sp_data)
                      bound))
          | ds -> Error ds))

(* ------------------------------------------------------------------ *)
(* Authentic foreign declarations: [external 'lib' name 'sym']         *)
(* ------------------------------------------------------------------ *)

module FP = Cabol_backend.Ffi_program
module FF = Cabol_backend.Foreign_ffi
module U = Cabol_uplc.Uplc_ast

exception Ffi_refuse of Diagnostic.t

let ffi_refuse ~filename ~code msg =
  raise (Ffi_refuse (FP.diag ~language_id ~filename ~line:1 ~code msg))

let pascal_ty = function
  | "INT32" | "INTEGER" -> Some FF.Ffi_i32
  | "UINT32" | "CARDINAL" -> Some FF.Ffi_u32
  | "INT64" | "NATIVEINT" -> Some FF.Ffi_i64
  | "UINT64" -> Some FF.Ffi_u64
  | "SMALLINT" -> Some FF.Ffi_i16
  | "WORD" -> Some FF.Ffi_u16
  | "BYTE" -> Some FF.Ffi_u8
  | "CHAR" -> Some FF.Ffi_i8
  | "CSTRING" -> Some FF.Ffi_cstr
  | "POINTER" -> Some FF.Ffi_ptr
  | "FLOAT32" | "SINGLE" -> Some FF.Ffi_f32_int
  | "FLOAT64" | "DOUBLE" -> Some FF.Ffi_f64_int
  | "BOOLEAN" -> Some FF.Ffi_bool
  | "VOID" -> Some FF.Ffi_void
  | _ -> None

type pp = { ps : string; mutable pi : int; pfile : string }

let pp_ws p =
  while p.pi < String.length p.ps && p.ps.[p.pi] = ' ' do p.pi <- p.pi + 1 done

let pp_fail p msg = ffi_refuse ~filename:p.pfile ~code:"PASC-EFFI1" msg

let pp_name p =
  pp_ws p;
  let start = p.pi in
  while
    p.pi < String.length p.ps
    && ((p.ps.[p.pi] >= 'a' && p.ps.[p.pi] <= 'z')
        || (p.ps.[p.pi] >= 'A' && p.ps.[p.pi] <= 'Z')
        || p.ps.[p.pi] = '_'
        || (p.ps.[p.pi] >= '0' && p.ps.[p.pi] <= '9'))
  do p.pi <- p.pi + 1 done;
  if p.pi = start then pp_fail p "expected a name";
  String.sub p.ps start (p.pi - start)

let pp_pascal_string p =
  pp_ws p;
  if p.pi >= String.length p.ps || p.ps.[p.pi] <> '\'' then
    pp_fail p "expected a string literal";
  p.pi <- p.pi + 1;
  let buf = Buffer.create 8 in
  let rec go () =
    if p.pi >= String.length p.ps then pp_fail p "unterminated string";
    let c = p.ps.[p.pi] in
    if c = '\'' then begin
      if p.pi + 1 < String.length p.ps && p.ps.[p.pi + 1] = '\'' then begin
        Buffer.add_char buf '\'';
        p.pi <- p.pi + 2;
        go ()
      end
      else p.pi <- p.pi + 1
    end
    else begin
      Buffer.add_char buf c;
      p.pi <- p.pi + 1;
      go ()
    end
  in
  go ();
  Buffer.contents buf

let pp_expect_ci p want =
  let got = pp_name p in
  if String.uppercase_ascii got <> String.uppercase_ascii want then
    pp_fail p (Printf.sprintf "expected %s, found %s" want got)

let pascal_target_of src =
  match FP.find_ci_from src 0 "{$target" with
  | -1 -> None
  | i ->
      let rest = String.sub src i (String.length src - i) in
      (match String.index_opt rest '}' with
      | None -> None
      | Some j ->
          let inner = String.trim (String.sub rest 0 j) in
          let ws =
            String.split_on_char ' ' inner
            |> List.map String.trim
            |> List.filter (fun w -> w <> "")
          in
          (match ws with
          | _ :: w :: _ -> Backend_config.target_of_string_opt w
          | _ -> None))

let parse_pascal_decls ~filename src : FP.decl list =
  let frags = FP.split_top_level ';' src in
  let decls = ref [] in
  let pending = ref "" in
  List.iter
    (fun frag ->
      if FP.contains_ci frag "external" then begin
        let head = !pending ^ ";" ^ frag in
        let kw =
          let fi = FP.find_ci_from head 0 "function" in
          let pi = FP.find_ci_from head 0 "procedure" in
          if fi >= 0 && (pi < 0 || fi < pi) then fi else pi
        in
        if kw < 0 then
          ffi_refuse ~filename ~code:"PASC-EFFI1"
            "external without function/procedure";
        let text = String.sub head kw (String.length head - kw) in
        let p = { ps = text; pi = 0; pfile = filename } in
        let kind = String.lowercase_ascii (pp_name p) in
        let name = pp_name p in
        pp_ws p;
        let params_s =
          if p.pi < String.length p.ps && p.ps.[p.pi] = '(' then begin
            let start = p.pi in
            let rec find j depth =
              if j >= String.length p.ps then String.length p.ps
              else if p.ps.[j] = '(' then find (j + 1) (depth + 1)
              else if p.ps.[j] = ')' then
                if depth <= 1 then j else find (j + 1) (depth - 1)
              else find (j + 1) depth
            in
            let close = find (start + 1) 1 in
            p.pi <- close + 1;
            String.sub p.ps (start + 1) (close - start - 1)
          end
          else ""
        in
        let arg_tys =
          if String.trim params_s = "" then []
          else
            List.concat_map
              (fun param ->
                let param = String.trim param in
                match String.index_opt param ':' with
                | None -> pp_fail p "foreign parameter needs a type"
                | Some ci ->
                    let ty_s =
                      String.trim (String.sub param (ci + 1)
                                     (String.length param - ci - 1))
                    in
                    let ty_s =
                      String.lowercase_ascii ty_s |> String.uppercase_ascii
                    in
                    (match pascal_ty ty_s with
                    | Some ty ->
                        let names =
                          String.sub param 0 ci
                          |> FP.split_top_level ','
                          |> List.map String.trim
                          |> List.filter (fun n ->
                                 let u = String.uppercase_ascii n in
                                 u <> "CONST" && u <> "VAR" && n <> "")
                        in
                        List.map (fun _ -> ty) names
                    | None ->
                        pp_fail p
                          (Printf.sprintf "unknown PasCard foreign type %s" ty_s)))
              (FP.split_top_level ';' params_s)
        in
        let ret =
          if kind = "function" then begin
            pp_ws p;
            if p.pi < String.length p.ps && p.ps.[p.pi] = ':' then begin
              p.pi <- p.pi + 1;
              let ty_s =
                String.uppercase_ascii (String.lowercase_ascii (pp_name p))
              in
              (match pascal_ty ty_s with
              | Some ty -> ty
              | None -> pp_fail p "unknown PasCard return type")
            end
            else pp_fail p "foreign function needs a return type"
          end
          else FF.Ffi_void
        in
        (* The [external] tail: ['lib' name 'sym']. *)
        let ext_at = p.pi in
        ignore ext_at;
        let tail = String.sub p.ps p.pi (String.length p.ps - p.pi) in
        let tp = { ps = tail; pi = 0; pfile = filename } in
        (* Skip anything up to [external]. *)
        let eidx = FP.find_ci_from tail 0 "external" in
        if eidx < 0 then pp_fail p "expected external";
        tp.pi <- eidx;
        pp_expect_ci tp "external";
        let lib = pp_pascal_string tp in
        pp_expect_ci tp "name";
        let sym = pp_pascal_string tp in
        decls :=
          !decls
          @ [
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
              };
            ];
        pending := ""
      end
      else pending := !pending ^ ";" ^ frag)
    frags;
  !decls

let eval_pascal_main ~filename ~ctx src =
  let env : (string, U.term) Hashtbl.t = Hashtbl.create 8 in
  let key n = String.lowercase_ascii n in
  let rec expr p =
    let t = term p in
    let rec loop acc =
      pp_ws p;
      if p.pi < String.length p.ps && (p.ps.[p.pi] = '+' || p.ps.[p.pi] = '-')
      then begin
        let op = p.ps.[p.pi] in
        p.pi <- p.pi + 1;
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
      pp_ws p;
      if p.pi < String.length p.ps && p.ps.[p.pi] = '*' then begin
        p.pi <- p.pi + 1;
        loop (binop '*' acc (factor p))
      end
      else acc
    in
    loop t
  and factor p =
    pp_ws p;
    if p.pi >= String.length p.ps then pp_fail p "expected an expression";
    match p.ps.[p.pi] with
    | '-' ->
        p.pi <- p.pi + 1;
        (match factor p with
        | U.Constant (U.Integer z) -> FP.int_term (Z.neg z)
        | t -> U.apply_builtin U.SubtractInteger [ FP.int_term Z.zero; t ])
    | '+' -> p.pi <- p.pi + 1; factor p
    | '(' ->
        p.pi <- p.pi + 1;
        let t = expr p in
        pp_ws p;
        if p.pi < String.length p.ps && p.ps.[p.pi] = ')' then p.pi <- p.pi + 1
        else pp_fail p "expected ')'";
        t
    | c when c >= '0' && c <= '9' ->
        let start = p.pi in
        while p.pi < String.length p.ps && p.ps.[p.pi] >= '0'
              && p.ps.[p.pi] <= '9'
        do p.pi <- p.pi + 1 done;
        FP.int_term (Z.of_string (String.sub p.ps start (p.pi - start)))
    | '\'' -> FP.bytes_term (pp_pascal_string p)
    | _ ->
        let name = pp_name p in
        pp_ws p;
        if p.pi < String.length p.ps && p.ps.[p.pi] = '(' then begin
          match FP.find_decl ctx name with
          | None ->
              pp_fail p
                (Printf.sprintf "call to undeclared foreign %s" name)
          | Some d ->
              p.pi <- p.pi + 1;
              let args = ref [] in
              pp_ws p;
              if p.pi < String.length p.ps && p.ps.[p.pi] = ')' then
                p.pi <- p.pi + 1
              else begin
                let rec more () =
                  args := !args @ [ expr p ];
                  pp_ws p;
                  if p.pi < String.length p.ps && p.ps.[p.pi] = ',' then begin
                    p.pi <- p.pi + 1;
                    more ()
                  end
                in
                more ();
                pp_ws p;
                if p.pi < String.length p.ps && p.ps.[p.pi] = ')' then
                  p.pi <- p.pi + 1
                else pp_fail p "expected ')' after foreign arguments"
              end;
              let tys = d.FP.d_cif.FF.cif_args in
              if List.length !args <> List.length tys then
                pp_fail p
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
  (* Main block: after the last [begin], up to its [end]. *)
  let begin_at =
    let rec last_from from acc =
      let i = FP.find_ci_from src from "begin" in
      if i < 0 then acc
      else last_from (i + 5) i
    in
    last_from 0 (-1)
  in
  if begin_at < 0 then
    ffi_refuse ~filename ~code:"PASC-EFFI1"
      "foreign program has no begin...end main block";
  let body =
    String.sub src (begin_at + 5)
      (String.length src - begin_at - 5)
  in
  let body =
    match FP.find_ci_from body 0 "end" with
    | -1 -> body
    | i -> String.sub body 0 i
  in
  let last = ref None in
  List.iter
    (fun stmt ->
      let stmt = String.trim stmt in
      if stmt <> "" then begin
        let p = { ps = stmt; pi = 0; pfile = filename } in
        let saved = p.pi in
        let assign =
          try
            let name = pp_name p in
            pp_ws p;
            if p.pi + 1 < String.length p.ps && p.ps.[p.pi] = ':'
               && p.ps.[p.pi + 1] = '='
            then Some name
            else None
          with Ffi_refuse _ -> None
        in
        p.pi <- saved;
        match assign with
        | Some name ->
            ignore (pp_name p);
            pp_ws p;
            p.pi <- p.pi + 2;
            let v = expr p in
            Hashtbl.replace env (key name) v;
            last := Some v
        | None ->
            let v = expr p in
            last := Some v
      end)
    (FP.split_top_level ';' body);
  match !last with
  | Some t -> t
  | None ->
      ffi_refuse ~filename ~code:"PASC-EFFI1"
        "foreign program main block is empty"

let ffi_outcome_pascal ?config ~filename src :
    [ `Not_ffi | `Failed of Diagnostic.t list | `Outcome of Compile.compile_outcome ] =
  let decls =
    try parse_pascal_decls ~filename src with Ffi_refuse d -> raise (Ffi_refuse d)
  in
  if decls = [] then `Not_ffi
  else
    let cfg = Option.value config ~default:(default_config ()) in
    try
      let eff =
        FP.effective_target ~cfg_target:cfg.Backend_config.target
          ~in_source:(pascal_target_of src)
      in
      match FP.guard_target ~language_id ~filename ~line:1 eff with
      | Error d -> `Failed [ d ]
      | Ok () ->
          let rec check_all = function
            | [] -> Ok ()
            | d :: rest -> (
                match FP.check_decl ~language_id ~filename ~line:1 eff d with
                | Error diag -> Error diag
                | Ok () -> check_all rest)
          in
          (match check_all decls with
          | Error diag -> `Failed [ diag ]
          | Ok () ->
              let ctx = FP.make_ctx decls in
              let body = eval_pascal_main ~filename ~ctx src in
              let cfg =
                {
                  cfg with
                  Backend_config.target = eff;
                  Backend_config.entry_mode = Backend_config.Main_zero;
                }
              in
              `Outcome (FP.finish ~config:cfg ~target:eff ~language_id ctx body))
    with Ffi_refuse d -> `Failed [ d ]

let ffi_outcome ?config ~filename src =
  match ffi_outcome_pascal ?config ~filename src with
  | `Not_ffi -> None
  | `Failed ds -> Some (Error ds)
  | `Outcome o -> Some (Ok o)

let ffi_validate ~filename src : Diagnostic.t list option =
  match ffi_outcome_pascal ~filename src with
  | `Not_ffi -> None
  | `Failed ds -> Some ds
  | `Outcome _ -> Some []

let compile_source_with_cardano ?requested_optimization ?config ?purpose:_
    ?params_sidecar ?cabol_checks ?check_policy ?(filename = "<input>")
    ?output_file:_ ?debug_labels ?check_lengths (src : string) :
    Compile.compile_outcome =
  (* Explicit [?cabol_checks]/[?check_policy] (the CLI already merged and
     reported): trust it, never re-resolve or re-report. Legacy
     [?check_policy] with a class off forwards likewise; an all-on
     legacy value preserves the default preamble bytes. With neither,
     resolve source switches here (reporting each class left off). *)
  let resolved =
    match cabol_checks with
    | Some policy -> Ok (Some policy)
    | None -> (
        match check_policy with
        | Some policy
          when policy.Cabol_common.Check_policy.suppressed <> [] ->
            Ok (Some policy)
        | Some _ -> Ok None
        | None -> (
            match
              resolve_check_policy ~filename src
                Cabol_common.Check_policy.empty_cli
            with
            | Error diag -> Error diag
            | Ok (policy, cabol_checks) ->
                Cabol_common.Check_policy.report policy;
                Ok cabol_checks))
  in
  match resolved with
  | Error d -> failed [ d ]
  | Ok cabol_checks -> (
      match lower_source ~filename ?check_lengths src with
      | Error d -> failed [ d ]
      | Ok prog -> (
          match bind_sidecar prog params_sidecar with
          | Error ds -> failed ds
          | Ok params -> (
              let cfg = Option.value config ~default:(default_config ()) in
              let level =
                Option.value requested_optimization
                  ~default:cfg.Backend_config.optimization
              in
              let cabol_checks = cabol_checks_for_level level cabol_checks in
              match
                Cardano_ir_lower.compile ?requested_optimization ?params
                  ?debug_labels ?cabol_checks cfg prog
              with
              | Error ds -> failed ds
              | Ok out -> out)))

let compile_source_with ?requested_optimization ?config ?purpose ?params_sidecar
    ?cabol_checks ?check_policy ?filename ?output_file ?debug_labels
    ?check_lengths (src : string) : Compile.compile_outcome =
  let filename = Option.value filename ~default:"<input>" in
  match ffi_outcome ?config ~filename src with
  | Some (Error ds) -> failed ds
  | Some (Ok o) -> o
  | None ->
      compile_source_with_cardano ?requested_optimization ?config ?purpose
        ?params_sidecar ?cabol_checks ?check_policy ~filename ?output_file
        ?debug_labels ?check_lengths src

let compile_source ?config ?purpose ?params_sidecar ?cabol_checks
    ?check_policy ?filename src =
  compile_source_with ?config ?purpose ?params_sidecar ?cabol_checks
    ?check_policy ?filename src

(** Parse + lower + validate; no backend compile and no artifacts. *)
let check_source ?(filename = "<input>") (src : string) : Diagnostic.t list =
  match ffi_validate ~filename src with
  | Some ds -> ds
  | None -> (
      match lower_source ~filename src with
      | Error d -> [ d ]
      | Ok prog -> (
          match Cardano_ir.validate prog with
          | Error ds -> ds
          | Ok () ->
              Option.to_list
                (Cardano_ir.unconditional_accept_warning prog)))

let read_source path =
  try Ok (In_channel.with_open_bin path In_channel.input_all)
  with Sys_error msg -> Error msg

let io_failure path msg =
  Diagnostic.error ~code:"PASC-IO" ~message:msg
    ~primary:{ Diagnostic.filename = path; line_start = 1; line_end = 1; col_start = 1; col_end = 2 }
    ~origin:Diagnostic.Parser ~language_id ()

let check_file (path : string) : Diagnostic.t list =
  match read_source path with
  | Error msg -> [ io_failure path msg ]
  | Ok src -> check_source ~filename:path src

let compile_file_with ?requested_optimization ?config ?purpose ?output_file
    ?params_sidecar ?cabol_checks ?check_policy path :
    Compile.compile_outcome =
  match read_source path with
  | Error msg -> failed [ io_failure path msg ]
  | Ok src ->
      compile_source_with ?requested_optimization ?config ?purpose ?output_file
        ?params_sidecar ?cabol_checks ?check_policy ~filename:path src

let compile_file ?config ?purpose ?output_file ?params_sidecar ?cabol_checks
    ?check_policy path =
  compile_file_with ?config ?purpose ?output_file ?params_sidecar ?cabol_checks
    ?check_policy path

(** Syntax-only parse (the [pascard parse] command). *)
let parse_file (path : string) :
    (Pascard_ast.compilation, Diagnostic.t) result =
  match read_source path with
  | Error msg -> Error (io_failure path msg)
  | Ok src -> Pascard_parse.parse ~filename:path src

let json_escape (s : string) : string =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(** W11 / PASC-5: ledger-era execution cost via [pluc --costs-stdout].

    Writes the program's UPLC text to a temp file and runs
    [pluc --costs-stdout] with an applied argument. Scalar residuals force
    under [(con unit ())]; ScriptContext validators need a [con data …]
    fixture (same spelling as [Flagship_envelope.pluc_data_argument]). When
    pluc is absent or neither argument yields a cost line, returns [None] —
    callers then fall back to the honest non-ledger text-size unit.

    M25: the invocation runs through the bounded [Flagship_process] runner
    (wall-clock timeout, live output policing, captured stderr, terminate +
    reap) instead of an unbounded [Sys.command] shell redirect that
    discarded stderr, and the cost line is parsed by the shared strict
    backend grammar ([Pluc_process.cost_line_of_output]) instead of a
    PasCard-private copy. The OX-I03 contract is preserved: measured units
    are accepted only on a clean, non-timed-out exit 0; a nonzero pluc that
    still prints a cost line must not become [pluc-exunits]. *)
let pluc_costs (uplc_text : string) : (int * int) option =
  (* Same bounded budget as [Measurement_tools] (raised from 5.0 on
     2026-08-17 for parallel-load flakiness). *)
  let timeout_seconds = 20.0 in
  let run_cost_attempt arg =
    let input_path = ref None in
    let cleanup () =
      Option.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        !input_path
    in
    Fun.protect ~finally:cleanup (fun () ->
        try
          input_path := Some (Filename.temp_file "pascard_cost_" ".uplc");
          Option.iter
            (fun path -> try Unix.chmod path 0o600 with Unix.Unix_error _ -> ())
            !input_path;
          match !input_path with
          | None -> None
          | Some input_path -> (
              Out_channel.with_open_bin input_path (fun channel ->
                  Out_channel.output_string channel uplc_text);
              let result =
                Flagship_process.run ~timeout_seconds ~command:"pluc"
                  (Array.of_list
                     ("pluc"
                     :: Pluc_process.argv_costs_stdout ~arg ~input:input_path))
              in
              match result.status with
              | Flagship_process.Process_exited 0
                when not result.timed_out -> (
                  match result.stdout with
                  | Error _ -> None
                  | Ok stdout -> (
                      match
                        Measurement_tools.parse_cost_line (Bytes.to_string stdout)
                      with
                      | Some cost -> Some cost
                      | None -> None))
              | _ -> None)
        with Sys_error _ -> None)
  in
  match run_cost_attempt "(con unit ())" with
  | Some _ as ok -> ok
  | None ->
      (* ScriptContext validators reject [unit]; apply a C01-shaped
         ScriptContext Data constant so pluc still emits exunits.
         FAM-2 (user decision 2026-11-03): v2 key-hash slots carry
         28-byte keys, so the probe carries the family frozen ben
         credential, not the retired "ben" teaching atom, to match
         current v2 programs. *)
      let probe_keyhash =
        match
          Cabol_common.Hex.decode
            "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
        with
        | Some bytes -> Bytes.to_string bytes
        | None -> "ben"
      in
      let data =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ probe_keyhash ] ~validity_lower:1000
          ~output_addrs:[ (probe_keyhash, 40) ]
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ())
      in
      let printed =
        Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
      in
      let replace_all ~needle ~replacement text =
        let n = String.length needle in
        let buf = Buffer.create (String.length text) in
        let rec loop i =
          if i >= String.length text then Buffer.contents buf
          else if
            i + n <= String.length text
            && String.sub text i n = needle
          then (
            Buffer.add_string buf replacement;
            loop (i + n))
          else (
            Buffer.add_char buf text.[i];
            loop (i + 1))
        in
        loop 0
      in
      let arg =
        List.fold_left
          (fun text (lower, upper) ->
            replace_all ~needle:lower ~replacement:upper text)
          printed
          [
            ("(constr ", "(Constr ");
            ("(map ", "(Map ");
            ("(list ", "(List ");
            ("(i ", "(I ");
            ("(b ", "(B ");
          ]
      in
      run_cost_attempt arg

(** PASC-5 cost report from a compile outcome.

    Reports UPLC / source-map **character lengths** and build fingerprint, and
    — when [pluc] is on PATH — appends ledger-era execution units
    ([{"cpu":N,"mem":M,"unit":"pluc-exunits"}]) measured by
    [pluc --costs-stdout]. When pluc is absent or the program fails to
    evaluate, the report stays honest with
    [{"unit":"text-chars-not-ledger"}] and the character counts (no fake
    budget). Always returns a compact JSON object; [ok] is false when
    [artifacts = None]. *)
let cost_report_json (out : Compile.compile_outcome) : string =
  let diag_n = List.length out.diagnostics in
  let has_err = Diagnostic.has_error out.diagnostics in
  match out.artifacts with
  | None ->
      Printf.sprintf
        {|{"ok":false,"language_id":"%s","language_version":"%s","uplc_chars":0,"uplc_compact_chars":0,"source_map_chars":0,"has_source_map":false,"build_fingerprint":null,"diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
        language_id language_version diag_n
        (if has_err then "true" else "false")
  | Some arts ->
      let compact_n =
        match arts.uplc_compact_text with
        | None -> 0
        | Some t -> String.length t
      in
      let map_n, has_map =
        match arts.source_map_v3 with
        | None -> (0, false)
        | Some t -> (String.length t, true)
      in
      (match pluc_costs arts.uplc_text with
       | Some (cpu, mem) ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"cpu":%d,"mem":%d,"unit":"pluc-exunits"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false")
             cpu mem
       | None ->
           Printf.sprintf
             {|{"ok":true,"language_id":"%s","language_version":"%s","uplc_chars":%d,"uplc_compact_chars":%d,"source_map_chars":%d,"has_source_map":%s,"build_fingerprint":"%s","diagnostic_count":%d,"has_error":%s,"unit":"text-chars-not-ledger"}|}
             language_id language_version
             (String.length arts.uplc_text)
             compact_n map_n
             (if has_map then "true" else "false")
             (json_escape arts.build_fingerprint)
             diag_n
             (if has_err then "true" else "false"))

(** Flat-encode UPLC text via [pluc] (same approach as [cabol.ml] blueprint).
    Returns [Error] when pluc is missing or conversion fails.

    M25: routed through the bounded [Measurement_tools] runner — the raw
    [Sys.command] shell redirect (no timeout, discarded stderr, duplicated
    temp-file plumbing) is gone; timeout, live output policing and stderr
    capture come from the shared harness instead. Accept/refuse behavior is
    unchanged: only a clean exit 0 with nonempty flat output is [Ok]. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  Measurement_tools.flat_encode uplc_text

(** PASC-5 CIP-57-shaped blueprint with **real** double-CBOR [compiledCode]
    when [pluc] is available; otherwise reports failure (no silent empty
    compiledCode). [pascardStub] is [false] when hex is present. *)
let blueprint_stub_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  match out.artifacts with
  | None -> None
  | Some arts ->
      let uplc_chars = String.length arts.uplc_text in
      let compiled_code, is_stub, note =
        match pluc_flat_encode arts.uplc_text with
        | Ok flat ->
            let hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
            (hex, false, "double-CBOR hex via pluc flat encode")
        | Error msg ->
            ("", true, "compiledCode unavailable: " ^ msg)
      in
      let body =
        Printf.sprintf
          {|{"preamble":{"title":"%s","description":"PasCard CIP-57 blueprint (%s)","version":"%s","plutusVersion":"v3","license":"Apache-2.0","language":"%s"},"validators":[{"title":"%s","compiledCode":"%s","compiledCodeNote":"%s","sourceMapPresent":%s,"uplcTextChars":%d}],"definitions":{},"pascardStub":%s,"buildFingerprint":"%s"}|}
          (json_escape title) (json_escape note) language_version language_id
          (json_escape title) (json_escape compiled_code) (json_escape note)
          (match arts.source_map_v3 with
          | Some _ -> "true"
          | None -> "false")
          uplc_chars
          (if is_stub then "true" else "false")
          (json_escape arts.build_fingerprint)
      in
      Some body

(** W11: alias for [blueprint_stub_json]. Same implementation; the
    [pascardStub] flag is [false] when [pluc] produces a real
    [compiledCode]. Exposed so callers can use the non-stub spelling now that
    pluc ledger costs and flat-encode are wired. *)
let blueprint_json ~(title : string) (out : Compile.compile_outcome) :
    string option =
  blueprint_stub_json ~title out
