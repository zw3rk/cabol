(** AdaBasic BasicIR — thin host DSL for REQUIRE-shaped prototypes.

    Distinct from PasCard [Ast]/[Lower]: module name [Basic_ir], constructs
    [Dim] / [Require] / [Accept] / [Reject], host-fold of constant
    comparisons. Surface flavour (later): [DIM x AS INT], [REQUIRE x > 0].

    A2: optional [type_table] + [TEnum] Dim; init checked via [Basic_types].
    Not a full language. Host-folds where possible, then emits
    [Cps_builder] Accept/Reject under [No_fields]. *)

open Cabol_backend
open Cabol_cps

(** Host types for Dim — map via [Basic_types] when [type_table] present. *)
type host_type =
  | TInt
  | TBool
  | TEnum of string
      (** Enum type name; tags live in program [type_table]. *)
  | TMap
      (** ABAS-2 (W14): host STRING→INT map. Entries live in the program
          [maps] table; a [Map_dim] declares the binding. See {!Map_dim}. *)

(** ABAS-2 (W14): a host STRING→INT map declaration.

    Entries are integer values keyed by string. This is a host-side container:
    the on-chain program never stores the map as a runtime value. The residual
    path extracts the integer value list and walks it at UPLC runtime
    ([Residual_map_sum]) — exactly the existing residual list-walk, over the
    map's values instead of a literal list. *)
type map_decl = {
  mname : string;
  entries : (string * int) list;
}

(** ABAS-3 (W15): a host [Tx.Outputs] stand-in — a named list of output lovelace
    ints.

    This is the same class of residual stand-in as [map_decl]: a host-prepared
    integer list that the residual path walks at UPLC runtime
    ([Residual_tx_outputs]). It is {e not} a real decoded on-chain
    [TxInfo.outputs] list — it stands in for the host-prepared "each output's
    lovelace amount" list that a real outputs walk would decode (output Value
    map → lovelace). See the open-gaps note in [Residual_tx_outputs]. *)
type tx_output_decl = {
  txoname : string;
  amounts : int list;
}

type expr =
  | Lit_int of int
  | Lit_bool of bool
  | Lit_enum of string
      (** Concrete enum tag (e.g. "Ok"). *)
  | Var of string
  | Gt of expr * expr
  | Ge of expr * expr
  | Eq of expr * expr
  (** ABAS-0 (W13): widened comparison surface [<], [<=], [<>]. Host-folded like
      [Gt]/[Ge]/[Eq] for Require/IF conditions; dossier §11 admits a plain
      readable comparison surface, not only [>]/[>=]/[=]. *)
  | Lt of expr * expr
  | Le of expr * expr
  | Neq of expr * expr
  (** ABAS-3: host arithmetic for multi-arg FUNCTION bodies. *)
  | Add of expr * expr
  (** ABAS-3: call a declared pure multi-arg function by name. *)
  | Call of string * expr list

(** ABAS-3 pure host function (multi-arg). Body is an expression over [params]. *)
type func_def = {
  name : string;
  params : string list;
  body : expr;
}

(** ABAS L2: ScriptContext policy legs stated in the CANONICAL grammar.

    These exist so an AdaBasic source can state a residual policy through
    [Surface.parse_program] -- the language's own parser -- instead of only
    through the residual line scanner that [parse_and_compile] tries first.
    Until now every family port was line-scanned and no AdaBasic cell could
    pass L2 (L2-D001).

    They carry no lowering of their own on purpose. A program made of these is
    recognised whole and dispatched to the shared [Residual_sc_pred] builders,
    exactly as the line scanner does, so both routes emit the same artifact.
    Hand-lowering them here would duplicate those builders and the two copies
    would drift. *)
type cardano_predicate =
  | Ada_always_accept
      (** FC00. Not the same as a bare ACCEPT, which takes the host path and
          emits no residual (W10-D007). *)
  | Ada_has_signer of string  (** FC01/FC05/FC07: signer membership. *)
  | Ada_lower_bound of int  (** FC01/FC05: validity starts at or after. *)
  | Ada_value_paid_to of string * int  (** FC05: address-filtered output sum. *)
  | Ada_signer_count of int * string list  (** FC03: N-of-M threshold. *)
  | Ada_redeemer_message of string  (** FC02: exact redeemer message. *)
  | Ada_redeemer_sha256 of string  (** FC06: preimage of a fixed digest. *)
  | Ada_authority of string * int  (** FC04: TxOutRef that must be spent. *)
  | Ada_mints_one  (** FC04: exactly one token under the policy. *)

type stmt =
  | Accept
  | Reject of string
  | Require_cardano of cardano_predicate * stmt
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
  (** ABAS-3 bounded FOR loop: [FOR var = from TO to UP TO n] host-fold.

      Inclusive integer range; range length must be ≤ [up_to] or fold errors
      with [ABAS-BOUND]. Body Accept continues the next index; body Reject
      short-circuits the whole loop; after all indices, [cont] runs. *)
  | For_each of {
      var : string;
      from_e : expr;
      to_e : expr;
      up_to : int;
      body : stmt;
      cont : stmt;
    }
  (** ABAS-5 (W7): residual bounded list-walk sum over a fixed amount list.

      [items] is the residual integer list; [threshold] is the value the
      summed items must reach to accept (sum ≥ threshold). This node does NOT
      host-fold the sum: [fold_stmt] reduces the item list to a literal so the
      explain/host path can report the outcome, but [compile_program] routes a
      top-level [Residual_sum] to [Residual.compile_outcome] — the decision is
      made at UPLC runtime by the on-chain list walk (headList/tailList/unIData
      + PAdd + PLte), observed via [Eval_reference]. This is the surface/IR
      entry that reaches the residual path, not host-fold alone.

      [reject_message] (defaults to [Residual.default_reject_message]) is
      threaded into the residual CPS error term. *)
  | Residual_sum of {
      items : int list;          (** Fixed residual integer list. *)
      threshold : int;           (** Accept when sum ≥ threshold. *)
      reject_message : string option;
      cont : stmt;               (** What the host/explain path runs after. *)
    }
  (** ABAS-5 (W10): residual bounded FOR stand-in.

      A [FOR i = lo TO hi UP TO n] interpreted as a {e residual} list walk: the
      range [lo..hi] becomes the residual integer list, summed at UPLC runtime
      (headList/tailList/unIData + PAdd), and the program accepts iff
      [sum ≥ threshold] ([PLte]). This reuses the W6/W7 list-walk
      ([Residual.compile_bounded_for_residual]), reached via FOR rather than
      [REQUIRE SUM] — so a bounded FOR that compiles to a residual list walk
      (not only a host-fold) is now observable.

      This is a residual-FOR {e stand-in}: it unrolls residual adds for the
      inclusive integer range [from_i..to_i] and thresholds at [threshold]. It
      is NOT the host-folded [For_each] (whose sum is a pre-folded boolean),
      and it is NOT real [Tx.Outputs] FOR EACH (it walks a host-derived range
      list, not a decoded on-chain outputs list). [from_i] must be ≤ [to_i];
      the range length must be ≤ [Residual.max_n] (else [compile_program]
      surfaces [ABAS-RESIDUAL-BOUND]).

      [reject_message] (defaults to [Residual.default_reject_message]) is
      threaded into the residual CPS error term. *)
  | Residual_for of {
      var : string;             (** Loop index name (FOR i = …). *)
      from_i : int;             (** Inclusive lower bound of the residual range. *)
      to_i : int;               (** Inclusive upper bound of the residual range. *)
      threshold : int;          (** Accept when range sum ≥ threshold. *)
      reject_message : string option;
      cont : stmt;              (** What the host/explain path runs after. *)
    }
  (** ABAS-2 (W14): host STRING→INT map declaration.

      Declares a map binding [name] → [decl] in the program [maps] table. The
      map is a host-side container — the on-chain program never stores it as a
      runtime value. The residual path extracts the integer value list and walks
      it at UPLC runtime ([Residual_map_sum]); [MAP_LOOKUP(name, key)] resolves
      to a host integer at fold time. [_] is the continuation (typically ACCEPT). *)
  | Map_dim of {
      name : string;
      decl : map_decl;
      body : stmt;
    }
  (** ABAS-2/ABAS-3 (W14): residual FOR EACH over a host map's value list.

      A [FOR EACH RESIDUAL v IN map] that compiles to the residual on-chain list
      walk over the map's integer values — the same walk as [Residual_sum] /
      [Residual_for], over [map.values] instead of a literal list or range. The
      program accepts iff the summed map values ≥ [threshold] (decided at UPLC
      runtime via [PLte], observed via [Eval_reference]). This is the MAP
      counterpart of [Residual_sum]: it reuses the W6/W7 list walk, not a new
      residual. [map.values] length must be ≤ [Residual.max_n] (else
      [compile_program] surfaces [ABAS-RESIDUAL-BOUND]).

      This is {e not} a real [Tx.Outputs] FOR EACH (it walks a host-derived
      value list, not a decoded on-chain outputs list) — the same honest
      residual stand-in as [Residual_for]. *)
  | Residual_map_sum of {
      map_name : string;        (** Declared map name (looked up in maps). *)
      threshold : int;          (** Accept when summed map values ≥ threshold. *)
      reject_message : string option;
      cont : stmt;
    }
  (** ABAS-3 (W15): host [Tx.Outputs] stand-in declaration.

      Declares a [Tx.Outputs] stand-in binding [name] → [decl] in the program
      [tx_outputs] table. The stand-in is a host-prepared list of output
      lovelace ints (what a real outputs walk would decode); the residual path
      extracts that integer list and walks it at UPLC runtime
      ([Residual_tx_outputs]). [_] is the continuation (typically ACCEPT). *)
  | Tx_output_dim of {
      name : string;
      decl : tx_output_decl;
      body : stmt;
    }
  (** ABAS-3 (W15): residual FOR EACH over a host [Tx.Outputs] stand-in's amount
      list.

      A [FOR EACH RESIDUAL o IN tx_outputs] that compiles to the residual
      on-chain list walk over the stand-in's output lovelace ints — the same
      walk as [Residual_sum] / [Residual_for] / [Residual_map_sum], over the
      host-prepared amounts instead of a literal list, range, or map values.
      The program accepts iff the summed output amounts ≥ [threshold] (decided
      at UPLC runtime via [PLte], observed via [Eval_reference]). This reuses
      the W6/W7 list walk, not a new residual. [amounts] length must be ≤
      [Residual.max_n] (else [compile_program] surfaces [ABAS-RESIDUAL-BOUND]).

      This is the closest residual stand-in to the dossier's real
      [Tx.Outputs] FOR EACH: it documents the host-prepared outputs list →
      residual list walk, and is honest that a real decoded on-chain
      [TxInfo.outputs] walk (output Value map → lovelace) is still open. *)
  | Residual_tx_outputs of {
      txo_name : string;        (** Declared stand-in name (looked up in tx_outputs). *)
      threshold : int;          (** Accept when summed output amounts ≥ threshold. *)
      reject_message : string option;
      cont : stmt;
    }
  (** Tier-12 A1: residual FOR EACH over [real] SC Data TxInfo.outputs list.

      Walks every TxOut in the ScriptContext outputs field at UPLC runtime
      (Z-combinator recursive sum of each output's REAL V3 Value Ada —
      [Map CurrencySymbol (Map TokenName Integer)] decode, S1 ABI port
      2026-08-22), not the host [TX_OUTPUTS] stand-in and not head-only.
      Accept iff summed Ada ≥ [threshold]. Observed via
      [evaluate_validator_with_data]. *)
  | Residual_sc_outputs_foreach of {
      threshold : int;
      reject_message : string option;
      cont : stmt;
    }

type program = {
  name : string;
  params : string list;
  body : stmt;
  (** Optional TYPE/ENUM table (A2). Empty means legacy INT/BOOL only. *)
  type_table : Basic_types.type_table;
  (** ABAS-3 pure functions (host-fold Call). *)
  functions : func_def list;
  (** ABAS-0 (W13): top-level immutable int constants (dossier §9
      [CONST name = n]). Folded into env at the start of every fold/explain so
      a [REQUIRE x > Threshold] where [Threshold] is a CONST resolves. *)
  consts : (string * int) list;
  (** ABAS-2 (W14): host STRING→INT map declarations. A [Map_dim] / [DIM m AS
      MAP OF STRING TO INT] adds a binding here. Maps are host-side containers;
      the residual path extracts the value list and walks it at UPLC runtime
      ([Residual_map_sum]), and [MAP_LOOKUP(name, key)] resolves to a host int. *)
  maps : map_decl list;
  (** ABAS-3 (W15): host [Tx.Outputs] stand-in declarations. A [Tx_output_dim] /
      [DIM outs AS TX_OUTPUTS = [..]] adds a binding here. Stand-ins are
      host-prepared integer lists (output lovelace amounts); the residual path
      extracts the amount list and walks it at UPLC runtime
      ([Residual_tx_outputs]). This is {e not} a real decoded on-chain
      [TxInfo.outputs] list — see the open-gaps note. *)
  tx_outputs : tx_output_decl list;
  (** ABAS-4 seed: script purpose (default Spending when [None] at compile). *)
  purpose : Cabol_kernel.Script_context.purpose option;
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
  | TMap ->
      (* A host STRING→INT map has no [Basic_types.host_kind] of its own — a
         [Map_dim] declares the binding, never type-checks an init literal, so
         this branch is unreachable in [check_init]. Returning [Int] keeps the
         total match honest; the real map type is carried by [map_decl]. *)
      Basic_types.Int

let lit_kind (e : expr) : (Basic_types.host_kind, string) result =
  match e with
  | Lit_int _ -> Ok Basic_types.KInt
  | Lit_bool _ -> Ok Basic_types.KBool
  | Lit_enum tag -> Ok (Basic_types.KEnum_tag tag)
  | _ -> Error "AdaBasic Basic_ir: expected folded literal for type check"

let lookup_func (functions : func_def list) (name : string) : func_def option =
  List.find_opt (fun (f : func_def) -> String.equal f.name name) functions

(** ABAS-2 (W14): look up a declared map by name. *)
let lookup_map (maps : map_decl list) (name : string) : map_decl option =
  List.find_opt (fun (m : map_decl) -> String.equal m.mname name) maps

(** ABAS-2 (W14): the integer value list of a map (entry values, in declaration
    order). This is the residual list [Residual_map_sum] walks at UPLC runtime. *)
let map_values (m : map_decl) : int list = List.map snd m.entries

(** ABAS-2 (W14): look up a map key's integer value, or [None] if the key is
    absent. Used by [MAP_LOOKUP(name, key)] host resolution. *)
let map_lookup (m : map_decl) (key : string) : int option =
  List.assoc_opt (String.lowercase_ascii key)
    (List.map (fun (k, v) -> (String.lowercase_ascii k, v)) m.entries)

(** ABAS-3 (W15): look up a declared [Tx.Outputs] stand-in by name. *)
let lookup_tx_outputs (xs : tx_output_decl list) (name : string)
  : tx_output_decl option =
  List.find_opt
    (fun (d : tx_output_decl) -> String.equal d.txoname name)
    xs

(** ABAS-3 (W15): the output lovelace amount list of a [Tx.Outputs] stand-in
    (in declaration order). This is the residual list [Residual_tx_outputs]
    walks at UPLC runtime. *)
let tx_output_amounts (d : tx_output_decl) : int list = d.amounts

(** ABAS-0 (W13): build an initial env from top-level [CONST name = n] bindings.

    A CONST is a compile-time/global integer (dossier §9); it is immutable and
    folds into [env] so a [REQUIRE x > Threshold] resolves the named constant to
    its [Lit_int] before folding the comparison. Used as the seed env for every
    program fold/explain/to_cps entry point. *)
let const_env (consts : (string * int) list) : env =
  List.map (fun (n, v) -> (n, Lit_int v)) consts

(** Host-fold expressions to literals when every operand is known. *)
let rec fold_expr (functions : func_def list) (env : env) (e : expr) :
    (expr, string) result =
  match e with
  | Lit_int _ | Lit_bool _ | Lit_enum _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr functions env e'
      | None ->
          Error
            (Printf.sprintf
               "AdaBasic Basic_ir: unbound or non-foldable variable %S" x))
  | Gt (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x > y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Gt requires Int operands")
  | Ge (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x >= y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Ge requires Int operands")
  | Eq (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x = y))
      | Ok (Lit_bool x), Ok (Lit_bool y) -> Ok (Lit_bool (x = y))
      | Ok (Lit_enum x), Ok (Lit_enum y) -> Ok (Lit_bool (String.equal x y))
      | Ok _, Ok _ ->
          Error
            "AdaBasic Basic_ir: Eq requires matching Int/Bool/Enum operands")
  | Lt (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x < y))
      | Ok _, Ok _ -> Error "AdaBasic Basic_ir: Lt requires Int operands")
  | Le (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x <= y))
      | Ok _, Ok _ -> Error "AdaBasic Basic_ir: Le requires Int operands")
  | Neq (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_bool (x <> y))
      | Ok (Lit_bool x), Ok (Lit_bool y) -> Ok (Lit_bool (x <> y))
      | Ok (Lit_enum x), Ok (Lit_enum y) -> Ok (Lit_bool (not (String.equal x y)))
      | Ok _, Ok _ ->
          Error
            "AdaBasic Basic_ir: Neq requires matching Int/Bool/Enum operands")
  | Add (a, b) -> (
      match (fold_expr functions env a, fold_expr functions env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int x), Ok (Lit_int y) -> Ok (Lit_int (x + y))
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: Add requires Int operands")
  | Call (fname, args) -> (
      match lookup_func functions fname with
      | None ->
          Error
            (Printf.sprintf "AdaBasic Basic_ir: unknown function %S" fname)
      | Some f ->
          if List.length f.params <> List.length args then
            Error
              (Printf.sprintf
                 "AdaBasic Basic_ir: function %S expects %d args, got %d" fname
                 (List.length f.params) (List.length args))
          else
            let rec fold_args acc = function
              | [] -> Ok (List.rev acc)
              | a :: rest -> (
                  match fold_expr functions env a with
                  | Error m -> Error m
                  | Ok lit -> fold_args (lit :: acc) rest)
            in
            match fold_args [] args with
            | Error m -> Error m
            | Ok arg_lits ->
                let env' =
                  List.map2 (fun p v -> (p, v)) f.params arg_lits @ env
                in
                fold_expr functions env' f.body)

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
  | Var _, _ | Gt _, _ | Ge _, _ | Eq _, _ | Lt _, _ | Le _, _ | Neq _, _
  | Add _, _ | Call _, _ ->
      None

(** Host fold outcome: accept, or reject with the stable A3 message. *)
type fold_outcome =
  | Fold_accept
  | Fold_reject of string
      (** Always [require_fail_message] for Require failures; raw for Reject. *)

(** Fold a program body to Accept or Reject (host decision).

    [maps] carries the program's declared STRING→INT maps so a
    [Residual_map_sum] node can resolve its value list. (Map_dim itself just
    declares into [maps] — it carries the decl directly, so it needs no lookup.) *)
let rec fold_stmt (functions : func_def list) (tt : Basic_types.type_table)
    (maps : map_decl list) (tx_outputs : tx_output_decl list) (env : env)
    (s : stmt) : (fold_outcome, string) result =
  match s with
  | Accept -> Ok Fold_accept
  | Reject msg -> Ok (Fold_reject msg)
  | Require_cardano _ ->
      (* A Cardano policy is recognised whole by the surface and dispatched to
         the shared residual builders; it never reaches the host fold. Getting
         here means the program mixed policy legs with host statements. *)
      Error
        "AdaBasic: Cardano policy predicates must form the whole program \
         (REQUIRE legs then ACCEPT)"
  | Dim { name; ty; init; body } -> (
      match fold_expr functions env init with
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
              | Ok () ->
                  fold_stmt functions tt maps tx_outputs ((name, init') :: env)
                    body)))
  | Require { cond; message; cont } -> (
      match fold_expr functions env cond with
      | Error m -> Error m
      | Ok (Lit_bool true) -> fold_stmt functions tt maps tx_outputs env cont
      | Ok (Lit_bool false) -> Ok (Fold_reject (require_fail_message message))
      | Ok (Lit_int n) ->
          if n <> 0 then fold_stmt functions tt maps tx_outputs env cont
          else Ok (Fold_reject (require_fail_message message))
      | Ok
          ( Lit_enum _ | Var _ | Gt _ | Ge _ | Eq _ | Lt _ | Le _ | Neq _
          | Add _ | Call _ ) ->
          Error "AdaBasic Basic_ir: Require condition did not fold to literal")
  | If_then { cond; then_s; else_s } -> (
      match fold_expr functions env cond with
      | Error m -> Error m
      | Ok folded -> (
          match cond_truthy folded with
          | None ->
              Error
                "AdaBasic Basic_ir: IF condition did not fold to literal"
          | Some true -> fold_stmt functions tt maps tx_outputs env then_s
          | Some false -> fold_stmt functions tt maps tx_outputs env else_s))
  | Evaluate { scrutinee; cases; otherwise } -> (
      match fold_expr functions env scrutinee with
      | Error m -> Error m
      | Ok target -> (
          let rec pick = function
            | [] -> fold_stmt functions tt maps tx_outputs env otherwise
            | (pat, body) :: rest -> (
                (* Pattern arms must be literals — no residual matching. *)
                match fold_expr functions env pat with
                | Error m -> Error m
                | Ok pat_lit -> (
                    match lit_equal target pat_lit with
                    | None ->
                        Error
                          "AdaBasic Basic_ir: EVALUATE WHEN arm is not a \
                           literal"
                    | Some true -> fold_stmt functions tt maps tx_outputs env body
                    | Some false -> pick rest))
          in
          pick cases))
  | For_each { var; from_e; to_e; up_to; body; cont } -> (
      match
        ( fold_expr functions env from_e,
          fold_expr functions env to_e )
      with
      | Error m, _ | _, Error m -> Error m
      | Ok (Lit_int lo), Ok (Lit_int hi) ->
          let count = if hi < lo then 0 else hi - lo + 1 in
          if count > up_to then
            Error
              (Printf.sprintf
                 "ABAS-BOUND: FOR exceeds UP TO %d (range length %d)" up_to
                 count)
          else if count = 0 then fold_stmt functions tt maps tx_outputs env cont
          else
            let rec loop i =
              if i > hi then fold_stmt functions tt maps tx_outputs env cont
              else
                match
                  fold_stmt functions tt maps tx_outputs
                    ((var, Lit_int i) :: env) body
                with
                | Error m -> Error m
                | Ok Fold_accept -> loop (i + 1)
                | Ok (Fold_reject msg) -> Ok (Fold_reject msg)
            in
            loop lo
      | Ok _, Ok _ ->
          Error "AdaBasic Basic_ir: FOR bounds must fold to Int")
  | Residual_sum { items; threshold; reject_message = _; cont } ->
      (* Honest host outcome for the fold/explain path: the residual walk would
         accept when sum ≥ threshold and reject otherwise. We compute that here
         so [fold_reject_message] / [explain] report the true accept/reject,
         even though [compile_program] routes a top-level Residual_sum to the
         residual path (the UPLC makes the decision at runtime). [items] must
         be integer literals — a non-int item is a malformed program. *)
      let rec sum_items acc = function
        | [] -> Ok acc
        | n :: rest -> sum_items (acc + n) rest
      in
      (match sum_items 0 items with
      | Error m -> Error m
      | Ok sum ->
          if sum >= threshold then fold_stmt functions tt maps tx_outputs env cont
          else
            let msg =
              Residual.default_reject_message
              ^ Printf.sprintf " (sum %d < threshold %d)" sum threshold
            in
            Ok (Fold_reject msg))
  | Residual_for { var = _; from_i; to_i; threshold; reject_message = _; cont }
    ->
    (* Honest host outcome for the fold/explain path: the residual FOR walk
       would accept when the inclusive range [from_i..to_i] sums to ≥ threshold
       and reject otherwise. We compute that here so [fold_reject_message] /
       [explain] report the true accept/reject, even though [compile_program]
       routes a top-level Residual_for to the residual path (the UPLC makes the
       decision at runtime). A range with [from_i > to_i] is empty (sum 0),
       matching the residual list-walk's empty-list branch. *)
    let range = Residual.range from_i to_i in
    let sum = List.fold_left ( + ) 0 range in
    if sum >= threshold then fold_stmt functions tt maps tx_outputs env cont
    else
      let msg =
        Residual.default_reject_message
        ^ Printf.sprintf " (sum %d < threshold %d)" sum threshold
      in
      Ok (Fold_reject msg)
  | Map_dim { name = _; decl; body } ->
      (* Fold the body with the map declared in the program [maps] table. A
         [Map_dim] carries its own [decl], so the declaration is added here and
         visible to any inner [Residual_map_sum] that names it. No init literal
         to type-check — the map is a host STRING→INT container. The binding
         name lives on [decl.mname]. *)
      fold_stmt functions tt (decl :: maps) tx_outputs env body
  | Residual_map_sum { map_name; threshold; reject_message = _; cont } -> (
      (* Honest host outcome for the fold/explain path: the residual map walk
         would accept when the summed map values ≥ threshold and reject
         otherwise. The map is looked up by name in [maps]; its integer value
         list is exactly the residual list [compile_program] routes to the
         on-chain walk. A missing map is a malformed program. *)
      match lookup_map maps map_name with
      | None ->
          Error
            (Printf.sprintf
               "AdaBasic Basic_ir: residual map %S not declared" map_name)
      | Some m ->
          let values = map_values m in
          let sum = List.fold_left ( + ) 0 values in
          if sum >= threshold then fold_stmt functions tt maps tx_outputs env cont
          else
            let msg =
              Residual.default_reject_message
              ^ Printf.sprintf " (map sum %d < threshold %d)" sum threshold
            in
            Ok (Fold_reject msg))
  | Tx_output_dim { name = _; decl; body } ->
      (* Fold the body with the [Tx.Outputs] stand-in declared in the program
         [tx_outputs] table. A [Tx_output_dim] carries its own [decl], so the
         declaration is added here and visible to any inner
         [Residual_tx_outputs] that names it. No init literal to type-check —
         the stand-in is a host-prepared integer list. The binding name lives
         on [decl.txoname]. *)
      fold_stmt functions tt maps (decl :: tx_outputs) env body
  | Residual_tx_outputs { txo_name; threshold; reject_message = _; cont } -> (
      (* Honest host outcome for the fold/explain path: the residual outputs
         walk would accept when the summed output amounts ≥ threshold and
         reject otherwise. The stand-in is looked up by name in [tx_outputs];
         its integer amount list is exactly the residual list [compile_program]
         routes to the on-chain walk. A missing stand-in is a malformed
         program. *)
      match lookup_tx_outputs tx_outputs txo_name with
      | None ->
          Error
            (Printf.sprintf
               "AdaBasic Basic_ir: residual Tx.Outputs stand-in %S not declared"
               txo_name)
      | Some d ->
          let amounts = tx_output_amounts d in
          let sum = List.fold_left ( + ) 0 amounts in
          if sum >= threshold then fold_stmt functions tt maps tx_outputs env cont
          else
            let msg =
              Residual.default_reject_message
              ^ Printf.sprintf
                  " (outputs sum %d < threshold %d)" sum threshold
            in
            Ok (Fold_reject msg))
  | Residual_sc_outputs_foreach { threshold = _; reject_message = _; cont = _ }
    ->
      (* 2026-08-22 (adversarial review, honesty): the SC outputs walk's
         accept/reject depends on runtime ScriptContext Data this host fold
         cannot decode. The old behavior treated the node as residual-only
         and continued into [cont] — so a mixed program folded to whatever
         [cont] folded to (typically ACCEPT), [to_cps] silently compiled a
         plain accept, and [fold_reject_message] reported "no reject": a
         fabricated verdict. A top-level walk never reaches the fold
         ([compile_program] routes it to the residual compile first); getting
         here means the walk sits among host statements, which is exactly the
         program shape that must be refused loudly, not guessed. *)
      Error
        "AdaBasic: FOR EACH o IN SC.OUTPUTS is residual-only — it must form \
         the whole program body (REQUIRE legs then ACCEPT); the host fold \
         cannot decode ScriptContext outputs to decide its outcome"


(** Explain-shaped host lines for a program (A3 / ABAS-1 teaching path).

    No codegen — statement walk with folded Require/FOR/FUNCTION outcomes.
    Declared [FUNCTION]s are listed up front; [Call] Dim inits emit a
    [CALL name → value] line; [For_each] walks the body so nested FOR /
    REQUIRE lines appear (not only a silent host fold). *)
let explain (p : program) : (string list, string) result =
  let lines = ref [ "program " ^ p.name ] in
  let funcs = p.functions in
  (* ABAS-1: surface declared FUNCTIONs so explain covers FUNCTION, not
     only the control-flow constructs that host-fold through them. *)
  List.iter
    (fun (f : func_def) ->
      lines :=
        !lines
        @ [
            Printf.sprintf "FUNCTION %s(%s)" f.name
              (String.concat ", " f.params);
          ])
    funcs;
  (* ABAS-0 (W13): surface declared CONSTs so explain covers the
     compile-time/global constants a REQUIRE may name. *)
  List.iter
    (fun (n, v) ->
      lines := !lines @ [ Printf.sprintf "CONST %s = %d" n v ])
    p.consts;
  (* ABAS-2 (W14): surface declared maps so explain covers the host
     STRING→INT containers a residual map walk sums. *)
  List.iter
    (fun (m : map_decl) ->
      let entries_s =
        m.entries
        |> List.map (fun (k, v) -> Printf.sprintf "%s=%d" k v)
        |> String.concat ", "
      in
      lines :=
        !lines @ [ Printf.sprintf "MAP %s {%s}" m.mname entries_s ])
    p.maps;
  (match p.purpose with
  | None -> ()
  | Some purp ->
      lines :=
        !lines
        @ [
            "PURPOSE "
            ^ Cabol_kernel.Script_context.purpose_to_string purp;
          ]);
  let lit_explain = function
    | Lit_int n -> string_of_int n
    | Lit_bool b -> if b then "true" else "false"
    | Lit_enum t -> t
    | _ -> "?"
  in
  (* Walk returns [fold_outcome] so FOR can short-circuit on body Reject
     while still emitting nested body explain lines. [maps] threads the
     declared maps so a [Residual_map_sum] can resolve its value list. *)
  let rec walk (maps : map_decl list) (tx_outputs : tx_output_decl list)
      (tt : Basic_types.type_table) (env : env) (s : stmt) :
      (fold_outcome, string) result =
    match s with
    | Require_cardano _ ->
        Error
          "AdaBasic: Cardano policy predicates must form the whole program \
           (REQUIRE legs then ACCEPT)"
    | Accept ->
        lines := !lines @ [ "ACCEPT" ];
        Ok Fold_accept
    | Reject msg ->
        lines := !lines @ [ "REJECT " ^ msg ];
        Ok (Fold_reject msg)
    | Dim { name; ty; init; body } -> (
        let ty_s =
          match ty with
          | TInt -> "INT"
          | TBool -> "BOOL"
          | TEnum e -> "ENUM " ^ e
          | TMap -> "MAP"
        in
        lines := !lines @ [ Printf.sprintf "DIM %s AS %s" name ty_s ];
        match fold_expr funcs env init with
        | Error m -> Error m
        | Ok init' -> (
            (match init with
            | Call (fname, _) ->
                lines :=
                  !lines
                  @ [
                      Printf.sprintf "CALL %s → %s" fname
                        (lit_explain init');
                    ]
            | _ -> ());
            match lit_kind init' with
            | Error m -> Error m
            | Ok ik -> (
                match
                  Basic_types.check_init tt ~surface:(host_type_to_surface ty)
                    ~init_kind:ik
                with
                | Error m -> Error m
                | Ok () -> walk maps tx_outputs tt ((name, init') :: env) body)))
    | Require { cond; message; cont } -> (
        match fold_expr funcs env cond with
        | Error m -> Error m
        | Ok folded -> (
            match cond_truthy folded with
            | None ->
                Error
                  "AdaBasic explain: Require condition did not fold to literal"
            | Some true ->
                lines := !lines @ [ "REQUIRE ok" ];
                walk maps tx_outputs tt env cont
            | Some false ->
                let m = require_fail_message message in
                lines := !lines @ [ "REQUIRE failed → " ^ m ];
                Ok (Fold_reject m)))
    | If_then { cond; then_s; else_s } -> (
        match fold_expr funcs env cond with
        | Error m -> Error m
        | Ok folded -> (
            match cond_truthy folded with
            | None ->
                Error "AdaBasic explain: IF condition did not fold to literal"
            | Some true ->
                lines := !lines @ [ "IF true" ];
                walk maps tx_outputs tt env then_s
            | Some false ->
                lines := !lines @ [ "IF false" ];
                walk maps tx_outputs tt env else_s))
    | Evaluate { scrutinee; cases; otherwise } -> (
        match fold_expr funcs env scrutinee with
        | Error m -> Error m
        | Ok target -> (
            let rec pick = function
              | [] ->
                  lines := !lines @ [ "EVALUATE → WHEN OTHER" ];
                  walk maps tx_outputs tt env otherwise
              | (pat, body) :: rest -> (
                  match fold_expr funcs env pat with
                  | Error m -> Error m
                  | Ok pat_lit -> (
                      match lit_equal target pat_lit with
                      | None ->
                          Error
                            "AdaBasic explain: EVALUATE WHEN arm is not a \
                             literal"
                      | Some true ->
                          lines := !lines @ [ "EVALUATE → WHEN matched" ];
                          walk maps tx_outputs tt env body
                      | Some false -> pick rest))
            in
            pick cases))
    | For_each { var; from_e; to_e; up_to; body; cont } -> (
        match
          ( fold_expr funcs env from_e,
            fold_expr funcs env to_e )
        with
        | Error m, _ | _, Error m -> Error m
        | Ok (Lit_int lo), Ok (Lit_int hi) ->
            let count = if hi < lo then 0 else hi - lo + 1 in
            if count > up_to then
              Error
                (Printf.sprintf
                   "ABAS-BOUND: FOR exceeds UP TO %d (range length %d)" up_to
                   count)
            else (
              lines :=
                !lines
                @ [
                    Printf.sprintf "FOR %s = %d TO %d UP TO %d" var lo hi up_to;
                  ];
              let rec loop i =
                if i > hi then (
                  lines := !lines @ [ "FOR done" ];
                  walk maps tx_outputs tt env cont)
                else (
                  lines := !lines @ [ Printf.sprintf "FOR step %s=%d" var i ];
                  (* Walk body (not silent fold) so nested FOR / REQUIRE
                     explain lines are visible. *)
                  match walk maps tx_outputs tt ((var, Lit_int i) :: env) body with
                  | Error m -> Error m
                  | Ok Fold_accept -> loop (i + 1)
                  | Ok (Fold_reject msg) ->
                      lines := !lines @ [ "FOR reject → " ^ msg ];
                      Ok (Fold_reject msg))
              in
              if count = 0 then (
                lines := !lines @ [ "FOR empty" ];
                walk maps tx_outputs tt env cont)
              else loop lo)
        | Ok _, Ok _ ->
            Error "AdaBasic explain: FOR bounds must fold to Int")
    | Residual_sum { items; threshold; reject_message = _; cont } ->
        (* Explain the residual sum: list the items, the host-computed sum, the
           threshold, and the outcome (accept → walk cont; reject → the residual
           reject message). This is the host-fold view of what the on-chain list
           walk decides, surfaced for teaching/explain. *)
        let items_s =
          items |> List.map string_of_int |> String.concat ", "
        in
        lines :=
          !lines
          @ [ Printf.sprintf "RESIDUAL SUM [%s] >= %d" items_s threshold ];
        let sum = List.fold_left ( + ) 0 items in
        if sum >= threshold then begin
          lines := !lines @ [ "RESIDUAL SUM accept" ];
          walk maps tx_outputs tt env cont
        end
        else begin
          let msg =
            Residual.default_reject_message
            ^ Printf.sprintf " (sum %d < threshold %d)" sum threshold
          in
          lines := !lines @ [ "RESIDUAL SUM reject → " ^ msg ];
          Ok (Fold_reject msg)
        end
    | Residual_for { var; from_i; to_i; threshold; reject_message = _; cont }
      ->
      (* Explain the residual FOR: list the range, the host-computed sum, the
         threshold, and the outcome (accept → walk cont; reject → the residual
         reject message). This is the host-fold view of what the on-chain list
         walk decides for the range [from_i..to_i], surfaced for teaching. *)
      let range = Residual.range from_i to_i in
      let items_s = range |> List.map string_of_int |> String.concat ", " in
      lines :=
        !lines
        @ [ Printf.sprintf "RESIDUAL FOR %s = %d TO %d [%s] >= %d" var from_i
              to_i items_s threshold ];
      let sum = List.fold_left ( + ) 0 range in
      if sum >= threshold then begin
        lines := !lines @ [ "RESIDUAL FOR accept" ];
        walk maps tx_outputs tt env cont
      end
      else begin
        let msg =
          Residual.default_reject_message
          ^ Printf.sprintf " (sum %d < threshold %d)" sum threshold
        in
        lines := !lines @ [ "RESIDUAL FOR reject → " ^ msg ];
        Ok (Fold_reject msg)
      end
    | Map_dim { name; decl; body } ->
      (* Explain a map declaration: list the entries, then walk the body with
         the map declared. Surfaces the host STRING→INT container a residual
         map walk sums. *)
      let entries_s =
        decl.entries
        |> List.map (fun (k, v) -> Printf.sprintf "%s=%d" k v)
        |> String.concat ", "
      in
      lines :=
        !lines @ [ Printf.sprintf "DIM %s AS MAP {%s}" name entries_s ];
      walk (decl :: maps) tx_outputs tt env body
    | Residual_map_sum { map_name; threshold; reject_message = _; cont } -> (
        (* Explain the residual map walk: list the map's values, the
           host-computed sum, the threshold, and the outcome. This is the
           host-fold view of what the on-chain list walk decides over the map's
           values, surfaced for teaching. A missing map is a malformed program. *)
        match lookup_map maps map_name with
        | None ->
            Error
              (Printf.sprintf
                 "AdaBasic explain: residual map %S not declared" map_name)
        | Some m ->
            let values = map_values m in
            let values_s =
              values |> List.map string_of_int |> String.concat ", "
            in
            lines :=
              !lines
              @ [
                  Printf.sprintf "RESIDUAL MAP %s [%s] >= %d" map_name values_s
                    threshold;
                ];
            let sum = List.fold_left ( + ) 0 values in
            if sum >= threshold then begin
              lines := !lines @ [ "RESIDUAL MAP accept" ];
              walk maps tx_outputs tt env cont
            end
            else begin
              let msg =
                Residual.default_reject_message
                ^ Printf.sprintf " (map sum %d < threshold %d)" sum threshold
              in
              lines := !lines @ [ "RESIDUAL MAP reject → " ^ msg ];
              Ok (Fold_reject msg)
            end)
    | Tx_output_dim { name; decl; body } ->
        (* Explain a [Tx.Outputs] stand-in declaration: list the amounts, then
           walk the body with the stand-in declared. Surfaces the host-prepared
           output lovelace list a residual outputs walk sums. *)
        let amounts_s =
          decl.amounts |> List.map string_of_int |> String.concat ", "
        in
        lines :=
          !lines
          @ [ Printf.sprintf "DIM %s AS TX_OUTPUTS [%s]" name amounts_s ];
        walk maps (decl :: tx_outputs) tt env body
    | Residual_sc_outputs_foreach { threshold; reject_message = _; cont = _ }
      ->
        (* 2026-08-22 (adversarial review, honesty): explain used to print
           the threshold note and then keep walking into [cont], ending the
           listing with a bare ACCEPT as if the host had decided the walk —
           a fabricated verdict. The SC outputs sum is decided by the
           on-chain CEK walk over runtime ScriptContext Data; report
           cannot-determine instead, and do not print [cont]'s ACCEPT. *)
        lines :=
          !lines
          @ [
              Printf.sprintf
                "RESIDUAL SC_OUTPUTS_SUM FOR EACH (threshold %d)" threshold;
              "VERDICT: cannot-determine (the SC outputs sum is decided by \
               the on-chain walk over the runtime ScriptContext; use \
               `adabasic eval` for the observational verdict)";
            ];
        (* Structural ACCEPT for nested-FOR bookkeeping only — the printed
           verdict above is cannot-determine, never a claimed accept. *)
        Ok Fold_accept
    | Residual_tx_outputs { txo_name; threshold; reject_message = _; cont } -> (
        (* Explain the residual outputs walk: list the amounts, the
           host-computed sum, the threshold, and the outcome. This is the
           host-fold view of what the on-chain list walk decides over the
           stand-in's amounts, surfaced for teaching. A missing stand-in is a
           malformed program. *)
        match lookup_tx_outputs tx_outputs txo_name with
        | None ->
            Error
              (Printf.sprintf
                 "AdaBasic explain: residual Tx.Outputs stand-in %S not declared"
                 txo_name)
        | Some d ->
            let amounts = tx_output_amounts d in
            let amounts_s =
              amounts |> List.map string_of_int |> String.concat ", "
            in
            lines :=
              !lines
              @ [
                  Printf.sprintf "RESIDUAL TX_OUTPUTS %s [%s] >= %d" txo_name
                    amounts_s threshold;
                ];
            let sum = List.fold_left ( + ) 0 amounts in
            if sum >= threshold then begin
              lines := !lines @ [ "RESIDUAL TX_OUTPUTS accept" ];
              walk maps tx_outputs tt env cont
            end
            else begin
              let msg =
                Residual.default_reject_message
                ^ Printf.sprintf
                    " (outputs sum %d < threshold %d)" sum threshold
              in
              lines := !lines @ [ "RESIDUAL TX_OUTPUTS reject → " ^ msg ];
              Ok (Fold_reject msg)
            end)
  in
  match walk p.maps p.tx_outputs p.type_table (const_env p.consts) p.body with
  | Error m -> Error m
  | Ok _ -> Ok !lines

(** Host-only reject message after fold (stable for failed Require). *)
let fold_reject_message (p : program) : (string option, string) result =
  match fold_stmt p.functions p.type_table p.maps p.tx_outputs (const_env p.consts) p.body with
  | Error m -> Error m
  | Ok Fold_accept -> Ok None
  | Ok (Fold_reject msg) -> Ok (Some msg)

let to_cps (p : program) : (Cabol_cps.Cps_ast.program, string) result =
  if String.trim p.name = "" then Error "AdaBasic Basic_ir: empty program name"
  else
    match fold_stmt p.functions p.type_table p.maps p.tx_outputs (const_env p.consts) p.body with
    | Error m -> Error m
    | Ok Fold_accept ->
        (* Raw BasicIR has no source occurrence. Do not invent one from the
           program name when returning its folded CPS. *)
        let body = Cps_ast.THalt (Cps_ast.TValue Cps_ast.VUnit) in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())
    | Ok (Fold_reject msg) ->
        let body = Cps_ast.TError msg in
        Ok (Cps_builder.program ~name:p.name ~params:p.params ~body ())

(* Residual builders historically terminate successful checks with [THalt
   unit].  Compose an explicit BasicIR continuation into that success branch,
   preserving the residual decision and the existing [cont = Accept] artifact
   shape. *)
let rec replace_success_halt (replacement : Cps_ast.term) (term : Cps_ast.term) :
    Cps_ast.term =
  match term with
  | Cps_ast.TValue _ | Cps_ast.TVar _ | Cps_ast.TError _ -> term
  | Cps_ast.TLet (name, bound, body) ->
      Cps_ast.TLet
        (name, replace_success_halt replacement bound,
         replace_success_halt replacement body)
  | Cps_ast.TLetCont (name, params, body, rest) ->
      Cps_ast.TLetCont
        (name, params, replace_success_halt replacement body,
         replace_success_halt replacement rest)
  | Cps_ast.TApp (fn, args) ->
      Cps_ast.TApp
        (replace_success_halt replacement fn,
         List.map (replace_success_halt replacement) args)
  | Cps_ast.TContApp (name, args) ->
      Cps_ast.TContApp
        (name, List.map (replace_success_halt replacement) args)
  | Cps_ast.TPrimApp (op, args, cont) ->
      Cps_ast.TPrimApp
        (op, List.map (replace_success_halt replacement) args, cont)
  | Cps_ast.TIf (test, then_term, else_term) ->
      Cps_ast.TIf
        (replace_success_halt replacement test,
         replace_success_halt replacement then_term,
         replace_success_halt replacement else_term)
  | Cps_ast.TSelect (term, field) ->
      Cps_ast.TSelect (replace_success_halt replacement term, field)
  | Cps_ast.TLocated (loc, term) ->
      Cps_ast.TLocated (loc, replace_success_halt replacement term)
  | Cps_ast.THalt _ -> replacement

let residual_config_for (name : string) : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id = "adabasic";
    language_version = "0.0.0";
    compiler_version = "adabasic-residual";
    deterministic_seed = "adabasic-residual-" ^ name;
    emit_source_map = false;
    residual_mode = Some Backend_artifacts.Residual;
  }

let compile_residual_with_continuation_with ?requested_optimization (p : program) ~residual:(r : Cps_ast.program)
    ~(cont : stmt) ~(purpose : Cabol_kernel.Script_context.purpose) :
    Compile.compile_outcome =
  match to_cps { p with body = cont } with
  | Error msg ->
      {
        Compile.artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"ADABASIC-E001" ~message:msg
              ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
          ];
      }
  | Ok k ->
      let program =
        { r with body = replace_success_halt k.body r.body }
      in
      let input : Backend_input.t =
        {
          program;
          source_files = [];
          field_strategy = No_fields;
          language_id = "adabasic";
          language_version = "0.0.0";
          purpose = Some purpose;
          source_map_locs = None;
        }
      in
      Compile.compile_from_cps ?requested_optimization (residual_config_for r.name) input

(** Compile a fully host-folded BasicIR program through the pure backend.

    Default config requests a source-map v3 skeleton ([emit_source_map =
    true]). FE does not yet supply full Class-A [source_map_locs] tables;
    with [None] locs the backend still emits a valid map JSON (empty
    name→loc tables) so teaching C01 artifacts satisfy “UPLC + source map”.

    A program whose top-level body is [Residual_sum] is routed to the residual
    path ([Residual.compile_outcome]) instead of the host-fold: the decision is
    made at UPLC runtime by an on-chain list walk, not a pre-folded boolean.
    This is the surface/IR entry that reaches the residual — not host-fold
    alone. A non-top-level [Residual_sum] falls through to [to_cps], whose host
    fold reduces it to a plain Accept/Reject program. *)
let compile_residual_with_continuation __p1 ~residual:__p2 ~cont ~purpose =
  compile_residual_with_continuation_with __p1 ~residual:__p2 ~cont ~purpose

let compile_program_with ?requested_optimization ?config (p : program) : Compile.compile_outcome =
  (* Peel a top-level host-declaration wrapper ([Map_dim] / [Tx_output_dim]):
     a [DIM m AS MAP …] / [DIM outs AS TX_OUTPUTS …] is a pure host declaration
     (no runtime effect), so the residual route looks through it to reach an
     inner [Residual_map_sum] / [Residual_tx_outputs]. This lets a surface
     [DIM m AS MAP …] followed by [REQUIRE MAP_SUM m >= N] (or a [DIM outs AS
     TX_OUTPUTS …] followed by [REQUIRE TX_OUTPUT_SUM outs >= N]) route to the
     on-chain values walk even though the host declaration syntactically wraps
     the residual node. Returns the inner body, or the original body when it is
     neither wrapper. *)
  let peel_map_dim (s : stmt) : stmt =
    match s with
    | Map_dim { body; _ } -> body
    | Tx_output_dim { body; _ } -> body
    | _ -> s
  in
  (* Residual route: a top-level Residual_sum (or a Residual_map_sum under a
     top-level Map_dim) compiles to the on-chain list walk
     (Residual.compile_outcome), not the host fold. Items beyond the residual
     bound surface as a single ABAS-RESIDUAL-BOUND diagnostic with no artifacts
     — the same shape as the ABAS-BOUND FOR exceed. Returns [Some outcome] when
     a residual compile happened, [None] for a non-residual program so the
     caller falls through to the host fold. *)
  let try_residual () : Compile.compile_outcome option =
    match peel_map_dim p.body with
    | Residual_sum { items; threshold; reject_message; cont } ->
        let name = p.name in
        (match Residual.make ~name items with
        | Error m ->
            Some
              {
                Compile.artifacts = None;
                diagnostics =
                  [
                    Diagnostic.error ~code:"ABAS-RESIDUAL-BOUND" ~message:m
                      ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
                  ];
              }
        | Ok c ->
            Some
              (compile_residual_with_continuation_with ?requested_optimization p ~cont
                 ~residual:
                   (Residual.compile_bounded_sum_residual ?reject_message
                      ~threshold c)
                 ~purpose:Cabol_kernel.Script_context.Spending))
    | Residual_for { var = _; from_i; to_i; threshold; reject_message; cont }
      ->
      (* Residual FOR route: the inclusive range [from_i..to_i] becomes the
         residual integer list, summed at UPLC runtime by the same on-chain
         list walk ([Residual.compile_bounded_for_residual]). Range length
         beyond the residual bound surfaces as a single ABAS-RESIDUAL-BOUND
         diagnostic with no artifacts — the same shape as Residual_sum / the
         ABAS-BOUND FOR exceed. *)
      let name = p.name in
      (match Residual.make_for ~name ~from_i ~to_i with
       | Error m ->
           Some
             {
               Compile.artifacts = None;
               diagnostics =
                 [
                   Diagnostic.error ~code:"ABAS-RESIDUAL-BOUND" ~message:m
                     ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
                 ];
             }
       | Ok c ->
           (* [make_for] packed the range [from_i..to_i] into a [Residual.t] as
              its items list, so [compile_outcome] runs the same on-chain list
              walk over the range — [compile_bounded_for_residual] is the named
              CPS-level entry that backs this. *)
           Some
             (compile_residual_with_continuation_with ?requested_optimization p ~cont
                ~residual:
                  (Residual.compile_bounded_for_residual ?reject_message
                     ~threshold c)
                ~purpose:Cabol_kernel.Script_context.Spending))
    | Residual_map_sum { map_name; threshold; reject_message; cont } ->
        (* Residual map route: the declared map's integer value list becomes the
           residual list, walked at UPLC runtime by the same on-chain list walk.
           The map is looked up by name in [p.maps] (a [Map_dim] declares it).
           Value-list length beyond the residual bound surfaces as a single
           ABAS-RESIDUAL-BOUND diagnostic with no artifacts — the same shape as
           Residual_sum / Residual_for. A missing map is a malformed program
           (surface parse rejects it; this is a defensive lower-layer guard). *)
        let name = p.name in
        (match lookup_map p.maps map_name with
         | None ->
             Some
               {
                 Compile.artifacts = None;
                 diagnostics =
                   [
                     Diagnostic.error
                       ~code:"ABAS-RESIDUAL-MAP"
                       ~message:
                         (Printf.sprintf
                            "AdaBasic residual map %S not declared" map_name)
                       ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
                   ];
               }
         | Some m ->
             let values = map_values m in
             (match Residual.make ~name values with
              | Error mmsg ->
                  Some
                    {
                      Compile.artifacts = None;
                      diagnostics =
                        [
                          Diagnostic.error ~code:"ABAS-RESIDUAL-BOUND"
                            ~message:mmsg ~origin:Diagnostic.Lowering
                            ~language_id:"adabasic" ();
                        ];
                    }
              | Ok c ->
                  Some
                    (compile_residual_with_continuation_with ?requested_optimization p ~cont
                       ~residual:
                         (Residual.compile_bounded_sum_residual ?reject_message
                            ~threshold c)
                       ~purpose:Cabol_kernel.Script_context.Spending)))
    | Residual_sc_outputs_foreach { threshold; reject_message; cont } ->
        (* A1: real SC Data FOR EACH over TxInfo.outputs (not host stand-in). *)
        let purpose =
          Option.value p.purpose
            ~default:Cabol_kernel.Script_context.Spending
        in
        Some
          (compile_residual_with_continuation_with ?requested_optimization p ~cont ~purpose
             ~residual:
               (Residual.compile_tx_outputs_foreach_cps ?reject_message
                  ~need:threshold ()))
    | Residual_tx_outputs { txo_name; threshold; reject_message; cont } ->
        (* Residual Tx.Outputs route: the declared stand-in's output lovelace
           amount list becomes the residual list, walked at UPLC runtime by the
           same on-chain list walk. The stand-in is looked up by name in
           [p.tx_outputs] (a [Tx_output_dim] declares it). Amount-list length
           beyond the residual bound surfaces as a single ABAS-RESIDUAL-BOUND
           diagnostic with no artifacts — the same shape as the other residual
           routes. A missing stand-in is a malformed program (surface parse
           rejects it; this is a defensive lower-layer guard) and surfaces a
           distinct [ABAS-RESIDUAL-TX_OUTPUTS] code. *)
        let name = p.name in
        (match lookup_tx_outputs p.tx_outputs txo_name with
         | None ->
             Some
               {
                 Compile.artifacts = None;
                 diagnostics =
                   [
                     Diagnostic.error
                       ~code:"ABAS-RESIDUAL-TX_OUTPUTS"
                       ~message:
                         (Printf.sprintf
                            "AdaBasic residual Tx.Outputs stand-in %S not \
                             declared"
                            txo_name)
                       ~origin:Diagnostic.Lowering ~language_id:"adabasic" ();
                   ];
               }
         | Some d ->
             let amounts = tx_output_amounts d in
             (match Residual.make ~name amounts with
              | Error mmsg ->
                  Some
                    {
                      Compile.artifacts = None;
                      diagnostics =
                        [
                          Diagnostic.error ~code:"ABAS-RESIDUAL-BOUND"
                            ~message:mmsg ~origin:Diagnostic.Lowering
                            ~language_id:"adabasic" ();
                        ];
                    }
              | Ok c ->
                  Some
                    (compile_residual_with_continuation_with ?requested_optimization p ~cont
                       ~residual:
                         (Residual.compile_bounded_sum_residual ?reject_message
                            ~threshold c)
                       ~purpose:Cabol_kernel.Script_context.Spending)))
    | _ -> None
  in
  (* [None] from try_residual means "not a residual program" → fall through. *)
  match try_residual () with
  | Some outcome -> outcome
  | None -> (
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
        (* W5-008: a host-folded BasicIR program decides accept/reject at
           compile time (this [fold_stmt] path), so stamp [Host_fold]. The
           residual routes above ([try_residual]) already stamp [Residual]
           inside their own [Backend_config] (see {!Residual.config_for}). *)
        residual_mode = Some Backend_artifacts.Host_fold;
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
      let purpose =
        match p.purpose with
        | Some purp -> Some purp
        | None -> Some Cabol_kernel.Script_context.Spending
      in
      let input : Backend_input.t =
        {
          program;
          source_files = [];
          field_strategy = No_fields;
          language_id = "adabasic";
          language_version = "0.0.0";
          purpose;
          source_map_locs = None;
        }
      in
      Compile.compile_from_cps ?requested_optimization config input)

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Host-folded Accept → unit success; Reject → Failure (error term). A
    top-level [Residual_sum] routes through the residual compile path, so the
    accept/reject decision is made by the on-chain list walk — not a host
    fold — and is observed here via [Eval_reference]. *)
let compile_program ?config __p1 =
  compile_program_with ?config __p1

let evaluate_program_with ?requested_optimization ?config (p : program) : Eval_reference.t =
  let out = compile_program_with ?requested_optimization ?config p in
  match out.artifacts with
  | None -> Eval_reference.Failure "AdaBasic compile failed before eval"
  | Some arts -> Eval_reference.evaluate_validator arts

(** Fixture: [DIM x AS INT = n; REQUIRE x > 0; ACCEPT]. *)
let evaluate_program ?config __p1 =
  evaluate_program_with ?config __p1

let require_positive ~(name : string) ~(x : int) : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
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
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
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
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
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
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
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
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Dim
        {
          name = "flag";
          ty = TBool;
          init = Lit_int 1;
          body = Accept;
        };
  }

(** ABAS-3: bounded FOR gate.

    [FOR i = from_ TO to_ UP TO up_to: REQUIRE i < limit; ACCEPT after loop].

    When every index satisfies [i < limit], the loop Accepts each step and
    [cont = Accept] wins. When some index fails the REQUIRE, the loop
    short-circuits with [ABAS-REQUIRE: …]. When range length > [up_to],
    [to_cps] returns [ABAS-BOUND]. *)
let for_each_require_lt
    ~(name : string)
    ~(from_ : int)
    ~(to_ : int)
    ~(up_to : int)
    ~(limit : int)
    : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      For_each
        {
          var = "i";
          from_e = Lit_int from_;
          to_e = Lit_int to_;
          up_to;
          body =
            Require
              {
                cond = Gt (Lit_int limit, Var "i");
                (* limit > i  ≡  i < limit *)
                message =
                  Printf.sprintf "REQUIRE i < %d failed in FOR" limit;
                cont = Accept;
              };
          cont = Accept;
        };
  }

(** ABAS-3 nested FOR: an outer [For_each i] whose body is an inner [For_each j].

    The host fold is already recursive in [fold_stmt] — the inner [For_each] is
    folded with [j] bound on top of the still-in-scope [i], so an inner REQUIRE
    may reference either loop variable through the accumulated env. This fixture
    drives the accept path (every inner [j < inner_limit] holds → both loops
    complete → ACCEPT) and the reject path (some inner [j] fails → the inner
    loop short-circuits with [ABAS-REQUIRE], which propagates out of the outer
    loop). Distinct from the single-level [for_each_require_lt]. *)
let for_each_nested_require
    ~(name : string)
    ~(outer_from : int)
    ~(outer_to : int)
    ~(outer_up : int)
    ~(inner_from : int)
    ~(inner_to : int)
    ~(inner_up : int)
    ~(inner_limit : int)
    : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      For_each
        {
          var = "i";
          from_e = Lit_int outer_from;
          to_e = Lit_int outer_to;
          up_to = outer_up;
          body =
            For_each
              {
                var = "j";
                from_e = Lit_int inner_from;
                to_e = Lit_int inner_to;
                up_to = inner_up;
                body =
                  Require
                    {
                      (* inner_limit > j  ≡  j < inner_limit *)
                      cond = Gt (Lit_int inner_limit, Var "j");
                      message =
                        Printf.sprintf
                          "REQUIRE j < %d failed in nested FOR" inner_limit;
                      cont = Accept;
                    };
                cont = Accept;
              };
          cont = Accept;
        };
  }

(** ABAS-3 nested FOR reject via the OUTER loop variable: the inner REQUIRE
    references [i] (bound by the enclosing [For_each]) rather than [j]. Proves
    the nested env exposes the outer index to the inner body. When [outer_min]
    is large enough that [i > 0] always holds the loop accepts; otherwise the
    inner REQUIRE fails and the outer loop short-circuits. *)
let for_each_nested_outer_var_require
    ~(name : string)
    ~(outer_from : int)
    ~(outer_to : int)
    ~(outer_up : int)
    ~(inner_from : int)
    ~(inner_to : int)
    ~(inner_up : int)
    : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      For_each
        {
          var = "i";
          from_e = Lit_int outer_from;
          to_e = Lit_int outer_to;
          up_to = outer_up;
          body =
            For_each
              {
                var = "j";
                from_e = Lit_int inner_from;
                to_e = Lit_int inner_to;
                up_to = inner_up;
                body =
                  Require
                    {
                      cond = Gt (Var "i", Lit_int 0);
                      message = "REQUIRE i > 0 failed in nested FOR";
                      cont = Accept;
                    };
                cont = Accept;
              };
          cont = Accept;
        };
  }

(** ABAS-3: multi-arg FUNCTION Add2(a,b) = a + b; DIM x = Add2(a,b); REQUIRE. *)
let function_add2_gate ~(name : string) ~(a : int) ~(b : int) ~(expect : int) :
    program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions =
      [
        {
          name = "Add2";
          params = [ "a"; "b" ];
          body = Add (Var "a", Var "b");
        };
      ];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Dim
        {
          name = "x";
          ty = TInt;
          init = Call ("Add2", [ Lit_int a; Lit_int b ]);
          body =
            Require
              {
                cond = Eq (Var "x", Lit_int expect);
                message =
                  Printf.sprintf "REQUIRE x = %d failed" expect;
                cont = Accept;
              };
        };
  }

(** ABAS-5 (W7): residual bounded list-walk sum fixture.

    A top-level [Residual_sum] node. [compile_program] routes it to the
    residual path ([Residual.compile_outcome]), so the accept/reject decision
    is made at UPLC runtime by an on-chain list walk over [items]
    (headList/tailList/unIData + PAdd + PLte), observed via
    [Eval_reference] — not a host-folded boolean.

    [items] length must be ≤ [Residual.max_n] (else [compile_program] emits an
    [ABAS-RESIDUAL-BOUND] diagnostic with no artifacts). [~reject_message]
    (optional) threads a custom message into the residual error term. *)
let residual_sum_program ~(name : string) ~(items : int list) ~(threshold : int)
    ?(reject_message : string option) () : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body = Residual_sum { items; threshold; reject_message; cont = Accept };
  }

(** ABAS-5 (W10): residual bounded FOR stand-in fixture.

    A top-level [Residual_for] node: [FOR var = from_i TO to_i] interpreted as
    a residual list walk over the inclusive range [from_i..to_i].
    [compile_program] routes it to [Residual.compile_bounded_for_residual], so
    the accept/reject decision is made at UPLC runtime by an on-chain list walk
    (headList/tailList/unIData + PAdd + PLte), observed via
    [Eval_reference] — not a host-folded boolean.

    The range length [to_i - from_i + 1] must be ≤ [Residual.max_n] (else
    [compile_program] emits an [ABAS-RESIDUAL-BOUND] diagnostic with no
    artifacts). [from_i] may exceed [to_i] (empty range, sum 0).
    [~reject_message] (optional) threads a custom message into the residual
    error term. *)
let residual_for_program ~(name : string) ~(var : string) ~from_i ~to_i
    ~(threshold : int) ?(reject_message : string option) () : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Residual_for
        { var; from_i; to_i; threshold; reject_message; cont = Accept };
  }

(** ABAS-2/ABAS-3 (W14): residual FOR EACH over a host map's value list.

    A top-level [Residual_map_sum] node over a declared map [map_name]. The
    map's integer value list is walked at UPLC runtime by the same on-chain
    list walk as [Residual_sum] / [Residual_for] — observed via
    [Eval_reference], not a host-folded boolean. The map is carried in the
    program [maps] table.

    [map_name] must resolve to a [map_decl] in [~map]'s entries. The value-list
    length must be ≤ [Residual.max_n] (else [compile_program] emits an
    [ABAS-RESIDUAL-BOUND] diagnostic with no artifacts). [~reject_message]
    (optional) threads a custom message into the residual error term. *)
let residual_map_sum_program ~(name : string) ~(map_name : string)
    ~(map : map_decl) ~(threshold : int) ?(reject_message : string option) ()
    : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [ map ];
    tx_outputs = [];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Residual_map_sum { map_name; threshold; reject_message; cont = Accept };
  }

(** ABAS-3 (W15): residual FOR EACH over a host [Tx.Outputs] stand-in's amount
    list.

    A top-level [Residual_tx_outputs] node over a declared stand-in
    [txo_name]. The stand-in's output lovelace amount list is walked at UPLC
    runtime by the same on-chain list walk as [Residual_sum] /
    [Residual_for] / [Residual_map_sum] — observed via [Eval_reference], not a
    host-folded boolean. The stand-in is carried in the program [tx_outputs]
    table.

    [txo_name] must resolve to the [~tx_outputs] [tx_output_decl]. The
    amount-list length must be ≤ [Residual.max_n] (else [compile_program] emits
    an [ABAS-RESIDUAL-BOUND] diagnostic with no artifacts). [~reject_message]
    (optional) threads a custom message into the residual error term. *)
let residual_tx_outputs_program ~(name : string) ~(txo_name : string)
    ~(txo : tx_output_decl) ~(threshold : int)
    ?(reject_message : string option) () : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [ txo ];
    purpose = Some Cabol_kernel.Script_context.Spending;
    body =
      Residual_tx_outputs { txo_name; threshold; reject_message; cont = Accept };
  }

(** ABAS-4: always-accept program stamped with a script purpose.

    Purpose is threaded into [Backend_input.purpose] at [compile_program]
    (default Spending when [None]). Used for multi-purpose teaching paths
    (SPENDING / MINTING / REWARDING / CERTIFYING / VOTING / PROPOSING). *)
let purpose_accept ~(name : string)
    ~(purpose : Cabol_kernel.Script_context.purpose) : program =
  {
    name;
    params = [ "ctx" ];
    type_table = Basic_types.empty_table;
    functions = [];
    consts = [];
    maps = [];
    tx_outputs = [];
    purpose = Some purpose;
    body = Accept;
  }

(** ABAS-4 seed: minting-purpose always-accept program. *)
let purpose_minting_accept ~(name : string) : program =
  purpose_accept ~name ~purpose:Cabol_kernel.Script_context.Minting

(** All six Plutus V3 purposes (canonical order for multi-purpose tests). *)
let all_script_purposes : Cabol_kernel.Script_context.purpose list =
  [
    Cabol_kernel.Script_context.Spending;
    Cabol_kernel.Script_context.Minting;
    Cabol_kernel.Script_context.Rewarding;
    Cabol_kernel.Script_context.Certifying;
    Cabol_kernel.Script_context.Voting;
    Cabol_kernel.Script_context.Proposing;
  ]
