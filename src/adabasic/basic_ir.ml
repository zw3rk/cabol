(** AdaBasic BasicIR — thin host DSL for REQUIRE-shaped prototypes.

    Distinct from PasCard [Ast]/[Lower]: module name [Basic_ir], constructs
    [Dim] / [Require] / [Accept] / [Reject], host-fold of constant
    comparisons. Surface flavour (later): [DIM x AS INT], [REQUIRE x > 0].

    A2: optional [type_table] + [TEnum] Dim; init checked via [Basic_types].
    Not a full language. Host-folds where possible, then emits
    [Cps_builder] Accept/Reject under [No_fields]. *)

open Cabol_backend

(** Host types for Dim — map via [Basic_types] when [type_table] present. *)
type host_type =
  | TInt
  | TBool
  | TEnum of string
      (** Enum type name; tags live in program [type_table]. *)

type expr =
  | Lit_int of int
  | Lit_bool of bool
  | Lit_enum of string
      (** Concrete enum tag (e.g. "Ok"). *)
  | Var of string
  | Gt of expr * expr
  | Ge of expr * expr
  | Eq of expr * expr

type stmt =
  | Accept
  | Reject of string
  | Dim of {
      name : string;
      ty : host_type;
      init : expr;
      body : stmt;
    }
  | Require of { cond : expr; message : string; cont : stmt }
  (** M3 AdaBasic/Ada-style IF (distinct from PasCard's bare [If] tuple):
      explicit labelled record, host-folded condition, no residual lowering. *)
  | If_then of { cond : expr; then_s : stmt; else_s : stmt }
  (** M3 COBOL EVALUATE / Ada CASE (SELECT CASE): no PasCard equivalent. Scrutinise
      one [expr] and dispatch on concrete literal [WHEN] arms; the first arm whose
      literal equals the folded scrutinee wins, otherwise [otherwise]. *)
  | Evaluate of {
      scrutinee : expr;
      cases : (expr * stmt) list;  (** each arm: (literal pattern, body) *)
      otherwise : stmt;            (** WHEN OTHER *)
    }

type program = {
  name : string;
  params : string list;
  body : stmt;
  (** Optional TYPE/ENUM table (A2). Empty means legacy INT/BOOL only. *)
  type_table : Basic_types.type_table;
}

type env = (string * expr) list

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("adabasic:" ^ name) ()

let lookup (env : env) (x : string) : expr option =
  List.find_map
    (fun (y, e) -> if String.equal x y then Some e else None)
    env

let host_type_to_surface (ty : host_type) : Basic_types.surface =
  match ty with
  | TInt -> Basic_types.Int
  | TBool -> Basic_types.Bool
  | TEnum name -> Basic_types.Enum name

let lit_kind (e : expr) : (Basic_types.host_kind, string) result =
  match e with
  | Lit_int _ -> Ok Basic_types.KInt
  | Lit_bool _ -> Ok Basic_types.KBool
  | Lit_enum tag -> Ok (Basic_types.KEnum_tag tag)
  | _ -> Error "AdaBasic Basic_ir: expected folded literal for type check"

(** Host-fold expressions to literals when every operand is known. *)
let rec fold_expr (env : env) (e : expr) : (expr, string) result =
  match e with
  | Lit_int _ | Lit_bool _ | Lit_enum _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr env e'
      | None ->
          Error
            (Printf.sprintf
               "AdaBasic Basic_ir: unbound or non-foldable variable %S" x))
  | Gt (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x > y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Gt requires Int operands")
  | Ge (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x >= y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Ge requires Int operands")
  | Eq (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x = y))
      | Ok (Lit_bool x), Ok (Lit_bool y) -> Ok (Lit_bool (x = y))
      | Ok (Lit_enum x), Ok (Lit_enum y) -> Ok (Lit_bool (String.equal x y))
      | Ok _, Ok _ ->
          Error
            "AdaBasic Basic_ir: Eq requires matching Int/Bool/Enum operands")

(** A3 — stable host message for a failed Require (teaching / explain).

    Format is fixed so tests and future explain tooling can match:
    ["ABAS-REQUIRE: <user message>"]. Does not redesign backend diagnostics. *)
let require_fail_message (user_message : string) : string =
  "ABAS-REQUIRE: " ^ user_message

(** Truthiness of a folded Require/IF condition (None = non-literal). *)
let cond_truthy (e : expr) : bool option =
  match e with
  | Lit_bool b -> Some b
  | Lit_int n -> Some (n <> 0)
  | _ -> None

(** Structural equality of two folded literals (None if either is non-literal).

    Used by [Evaluate] (SELECT CASE) to match a scrutinee against a [WHEN]
    arm's literal pattern. Int/Bool/Enum literals are compared by value;
    mixed-type literals never equal (no coercion). *)
let lit_equal (a : expr) (b : expr) : bool option =
  match (a, b) with
  | Lit_int x, Lit_int y -> Some (x = y)
  | Lit_bool x, Lit_bool y -> Some (x = y)
  | Lit_enum x, Lit_enum y -> Some (String.equal x y)
  | Lit_int _, _ | Lit_bool _, _ | Lit_enum _, _ -> Some false
  | Var _, _ | Gt _, _ | Ge _, _ | Eq _, _ -> None

(** Host fold outcome: accept, or reject with the stable A3 message. *)
type fold_outcome =
  | Fold_accept
  | Fold_reject of string
      (** Always [require_fail_message] for Require failures; raw for Reject. *)

(** Fold a program body to Accept or Reject (host decision). *)
let rec fold_stmt (tt : Basic_types.type_table) (env : env) (s : stmt) :
    (fold_outcome, string) result =
  match s with
  | Accept -> Ok Fold_accept
  | Reject msg -> Ok (Fold_reject msg)
  | Dim { name; ty; init; body } -> (
      match fold_expr env init with
      | Error m -> Error m
      | Ok init' -> (
          match lit_kind init' with
          | Error m -> Error m
          | Ok ik -> (
              match
                Basic_types.check_init tt ~surface:(host_type_to_surface ty)
                  ~init_kind:ik
              with
              | Error m -> Error m
              | Ok () -> fold_stmt tt ((name, init') :: env) body)))
  | Require { cond; message; cont } -> (
      match fold_expr env cond with
      | Error m -> Error m
      | Ok (Lit_bool true) -> fold_stmt tt env cont
      | Ok (Lit_bool false) -> Ok (Fold_reject (require_fail_message message))
      | Ok (Lit_int n) ->
          if n <> 0 then fold_stmt tt env cont
          else Ok (Fold_reject (require_fail_message message))
      | Ok (Lit_enum _ | Var _ | Gt _ | Ge _ | Eq _) ->
          Error "AdaBasic Basic_ir: Require condition did not fold to literal")
  | If_then { cond; then_s; else_s } -> (
      match fold_expr env cond with
      | Error m -> Error m
      | Ok folded -> (
          match cond_truthy folded with
          | None ->
              Error
                "AdaBasic Basic_ir: IF condition did not fold to literal"
          | Some true -> fold_stmt tt env then_s
          | Some false -> fold_stmt tt env else_s))
  | Evaluate { scrutinee; cases; otherwise } -> (
      match fold_expr env scrutinee with
      | Error m -> Error m
      | Ok target -> (
          let rec pick = function
            | [] -> fold_stmt tt env otherwise
            | (pat, body) :: rest -> (
                (* Pattern arms must be literals — no residual matching. *)
                match fold_expr env pat with
                | Error m -> Error m
                | Ok pat_lit -> (
                    match lit_equal target pat_lit with
                    | None ->
                        Error
                          "AdaBasic Basic_ir: EVALUATE WHEN arm is not a \
                           literal"
                    | Some true -> fold_stmt tt env body
                    | Some false -> pick rest))
          in
          pick cases))

(** Explain-shaped host lines for a program (A3 teaching path).

    No codegen — statement walk with folded Require outcomes only. *)
let explain (p : program) : (string list, string) result =
  let lines = ref [ "program " ^ p.name ] in
  let rec walk (tt : Basic_types.type_table) (env : env) (s : stmt) :
      (unit, string) result =
    match s with
    | Accept ->
        lines := !lines @ [ "ACCEPT" ];
        Ok ()
    | Reject msg ->
        lines := !lines @ [ "REJECT " ^ msg ];
        Ok ()
    | Dim { name; ty; init; body } -> (
        let ty_s =
          match ty with
          | TInt -> "INT"
          | TBool -> "BOOL"
          | TEnum e -> "ENUM " ^ e
        in
        lines := !lines @ [ Printf.sprintf "DIM %s AS %s" name ty_s ];
        match fold_expr env init with
        | Error m -> Error m
        | Ok init' -> (
            match lit_kind init' with
            | Error m -> Error m
            | Ok ik -> (
                match
                  Basic_types.check_init tt ~surface:(host_type_to_surface ty)
                    ~init_kind:ik
                with
                | Error m -> Error m
                | Ok () -> walk tt ((name, init') :: env) body)))
    | Require { cond; message; cont } -> (
        match fold_expr env cond with
        | Error m -> Error m
        | Ok folded -> (
            match cond_truthy folded with
            | None ->
                Error
                  "AdaBasic explain: Require condition did not fold to literal"
            | Some true ->
                lines := !lines @ [ "REQUIRE ok" ];
                walk tt env cont
            | Some false ->
                let m = require_fail_message message in
                lines := !lines @ [ "REQUIRE failed → " ^ m ];
                Ok ()))
    | If_then { cond; then_s; else_s } -> (
        match fold_expr env cond with
        | Error m -> Error m
        | Ok folded -> (
            match cond_truthy folded with
            | None ->
                Error "AdaBasic explain: IF condition did not fold to literal"
            | Some true ->
                lines := !lines @ [ "IF true" ];
                walk tt env then_s
            | Some false ->
                lines := !lines @ [ "IF false" ];
                walk tt env else_s))
    | Evaluate { scrutinee; cases; otherwise } -> (
        match fold_expr env scrutinee with
        | Error m -> Error m
        | Ok target -> (
            let rec pick = function
              | [] ->
                  lines := !lines @ [ "EVALUATE → WHEN OTHER" ];
                  walk tt env otherwise
              | (pat, body) :: rest -> (
                  match fold_expr env pat with
                  | Error m -> Error m
                  | Ok pat_lit -> (
                      match lit_equal target pat_lit with
                      | None ->
                          Error
                            "AdaBasic explain: EVALUATE WHEN arm is not a \
                             literal"
                      | Some true ->
                          lines := !lines @ [ "EVALUATE → WHEN matched" ];
                          walk tt env body
                      | Some false -> pick rest))
            in
            pick cases))
  in
  match walk p.type_table [] p.body with
  | Error m -> Error m
  | Ok () -> Ok !lines

(** Host-only reject message after fold (stable for failed Require). *)
let fold_reject_message (p : program) : (string option, string) result =
  match fold_stmt p.type_table [] p.body with
  | Error m -> Error m
  | Ok Fold_accept -> Ok None
  | Ok (Fold_reject msg) -> Ok (Some msg)

let to_cps (p : program) : (Cabol_cps.Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "AdaBasic Basic_ir: empty program name"
  else
    let sp = span_for p.name in
    match fold_stmt p.type_table [] p.body with
    | Error m -> Error m
    | Ok Fold_accept ->
        let body = Cps_builder.halt sp (Cps_builder.unit sp) in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
    | Ok (Fold_reject msg) ->
        let body = Cps_builder.error sp msg in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())

(** Compile a fully host-folded BasicIR program through the pure backend.

    Default config requests a source-map v3 skeleton ([emit_source_map =
    true]). FE does not yet supply full Class-A [source_map_locs] tables;
    with [None] locs the backend still emits a valid map JSON (empty
    name→loc tables) so teaching C01 artifacts satisfy “UPLC + source map”. *)
let compile_program ?config (p : program) : Compile.compile_outcome =
  let config =
    Option.value config ~default:(
      let c = Backend_config.default () in
      {
        c with
        language_id = "adabasic";
        language_version = "0.0.0";
        compiler_version = "adabasic-basic-ir";
        deterministic_seed = "adabasic-basic-ir";
        emit_source_map = true;
      })
  in
  match to_cps p with
  | Error msg ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"ADABASIC-E001" ~message:msg
              ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
          ];
      }
  | Ok program ->
      let input : Backend_input.t =
        {
          program;
          source_files = [];
          field_strategy = No_fields;
          language_id = "adabasic";
          language_version = "0.0.0";
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = None;
        }
      in
      Compile.compile_from_cps config input

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Host-folded Accept → unit success; Reject → Failure (error term). *)
let evaluate_program ?config (p : program) : Eval_reference.t =
  let out = compile_program ?config p in
  match out.artifacts with
  | None -> Eval_reference.Failure "AdaBasic compile failed before eval"
  | Some arts -> Eval_reference.evaluate_validator arts

(** Fixture: [DIM x AS INT = n; REQUIRE x > 0; ACCEPT]. *)
let require_positive ~(name : string) ~(x : int) : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    body =
      Dim
        {
          name = "x";
          ty = TInt;
          init = Lit_int x;
          body =
            Require
              {
                cond = Gt (Var "x", Lit_int 0);
                message = "REQUIRE x > 0 failed";
                cont = Accept;
              };
        };
  }

(** A2 fixture: typed INT Dim (kernel Lovelace round-trip) + Status ENUM.
    [DIM n AS INT = amount; DIM s AS Status = Ok; REQUIRE n > 0; ACCEPT]. *)
let typed_dim_status_ok ~(name : string) ~(amount : int) : program =
  let tt = Basic_types.fixture_status_enum () in
  {
    name;
    params = [ "ctx" ];
    type_table = tt;
    body =
      Dim
        {
          name = "n";
          ty = TInt;
          init = Lit_int amount;
          body =
            Dim
              {
                name = "s";
                ty = TEnum "Status";
                init = Lit_enum "Ok";
                body =
                  Require
                    {
                      cond = Gt (Var "n", Lit_int 0);
                      message = "REQUIRE n > 0 failed";
                      cont = Accept;
                    };
              };
        };
  }

(** M3 fixture: Ada-style IF gating a positive amount.

    [DIM x AS INT = n; IF x > 0 THEN ACCEPT ELSE REJECT "x must be > 0"]. Host-
    folds the [Gt] condition; the committed branch lowers to Accept/Reject as
    before. Distinct from PasCard's bare [If]: AdaBasic uses an explicit
    labelled record and hosts the decision rather than emitting a CPS [if_]. *)
let if_then_gate ~(name : string) ~(x : int) : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    body =
      Dim
        {
          name = "x";
          ty = TInt;
          init = Lit_int x;
          body =
            If_then
              {
                cond = Gt (Var "x", Lit_int 0);
                then_s = Accept;
                else_s = Reject "x must be > 0";
              };
        };
  }

(** M3 C01-shaped fixture: EVALUATE over Status enum gating a positive amount.

    [DIM n AS INT = amount; DIM s AS Status = <status>;
     EVALUATE s WHEN Ok => IF n > 0 THEN ACCEPT ELSE REJECT ...
                 WHEN Pending => REJECT "pending"
                 WHEN OTHER => REJECT "bad status"].

    The C01 contract shape: only an [Ok] status with a positive amount accepts;
    everything else rejects with a clear message. Demonstrates the full M3
    vertical — [Dim] + [Evaluate] (SELECT CASE) + nested [If_then] + [Require]
    — host-folded and compiled end-to-end under [No_fields]. *)
let c01_evaluate_status_gate
    ~(name : string)
    ~(amount : int)
    ~(status : string)
    : program =
  let tt = Basic_types.fixture_status_enum () in
  {
    name;
    params = [ "ctx" ];
    type_table = tt;
    body =
      Dim
        {
          name = "n";
          ty = TInt;
          init = Lit_int amount;
          body =
            Dim
              {
                name = "s";
                ty = TEnum "Status";
                init = Lit_enum status;
                body =
                  Evaluate
                    {
                      scrutinee = Var "s";
                      cases =
                        [
                          ( Lit_enum "Ok",
                            If_then
                              {
                                cond = Gt (Var "n", Lit_int 0);
                                then_s = Accept;
                                else_s =
                                  Reject (require_fail_message "amount must be > 0");
                              } );
                          (Lit_enum "Pending", Reject "status still pending");
                        ];
                      otherwise = Reject "bad status";
                    };
              };
        };
  }

(** M3 no-implicit-coercion fixture: a BOOL Dim initialised with an INT literal.

    Folds to a [check_init] [Error] (ABAS-COERCE ...) at [to_cps]; the compile
    path surfaces it as a single [ADABASIC-E001] diagnostic with [artifacts =
    None]. Used to assert the no-coercion contract. *)
let coerce_fail_int_into_bool ~(name : string) : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    body =
      Dim
        {
          name = "flag";
          ty = TBool;
          init = Lit_int 1;
          body = Accept;
        };
  }
