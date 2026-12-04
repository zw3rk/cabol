(* EP-F1 M3 — shared lowering layer, split out of [Locked_lower]:
   representations, scope, CPS helpers, unification, patterns, scalar
   primitives, and the inline prefix shared by the boolean spine and
   the fold spine ([Locked_fold]). The lowering [mode] lives here:
   boolean lowering fails to false, fold lowering to the running
   seen-list. *)

module Backend = Cabol_backend
module C = Cabol_cps.Cps_ast
module Builder = Backend.Cps_builder
module CP = Cabol_common.Check_policy
module T = Locked_typed
type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

let lower_error span message = Error { code = "CLOG-E3103"; span; message }

let ( let* ) = Result.bind
(* {1 Representations} *)

(* How a bound value is held: a decoded integer, decoded bytes, or raw
   Plutus Data. Unification only compares within one representation. *)
type rep = RInt | RBytes | RData

type binding =
  | Bound of {
      term : C.term;
      rep : rep;
      (* Data the program did not choose: a datum, a redeemer, or a
         value projected from one of those. A wrong kind or a short
         field list is the mode's ordinary failure. Ledger-built
         context data keeps the explicit check. *)
      user_data : bool;
    }
  | Alias of string

module StringMap = Map.Make (String)

type bound = binding StringMap.t

(* Lane 94 r20 (review r18 B1): per-predicate reading positions: a
   helper or library [(name, arity)] maps to the formal indexes that
   may still be unbound at an aggregate/negation input, each with the
   innermost consumer label. The two namespaces stay separate: user
   helpers and library clauses resolve by call kind at lowering. *)
(* Lane 94 r22 (review r20 N1): each reading position also carries
   the callee's own later binder for the formal, if any (the first
   goal after the reading goal that binds it, rendered like
   `=/2`), and each predicate carries the formal indexes whose head
   variable repeats in some clause head. Both feed [check_call_order]:
   a call that passes its unbound variable twice, or into a repeated
   head variable, names the true cause (the In-mode violation or the
   callee's own later binder) instead of the caller's later goal.
   Lane 94 r24 (review r22 B1/N2): the binder's owner (the predicate
   whose body holds that later binder), an alias flag (the formal is
   passed twice into one call inside the callee, so the variable is
   bound through itself one level down), and the owner's formal name
   at the position (so a wildcard-derived actual prints the formal
   instead of `_`). All three propagate through intermediate callers
   with the consumer label, so a chain names the true cause. *)
type sens_entry = {
  pos : int;
  consumer : string;
  binder : string option;
  owner : (string * int) option;
  alias : bool;
  formal : string option;
}

type call_sensitivity = {
  helper_sens : ((string * int) * sens_entry list) list;
  library_sens : ((string * int) * sens_entry list) list;
  helper_repeat : ((string * int) * int list) list;
  library_repeat : ((string * int) * int list) list;
}

(* Chase aliases. Aliases only ever point at a name that was unbound
   when the alias was recorded, so the chase terminates. *)
let rec resolve_binding bound name =
  match StringMap.find_opt name bound with
  | None -> None
  | Some (Alias target) -> resolve_binding bound target
  | Some (Bound { term; rep; _ }) -> Some (rep, term)

let rec root_of bound name =
  match StringMap.find_opt name bound with
  | Some (Alias target) -> root_of bound target
  | _ -> name

let rec user_data_of bound name =
  match StringMap.find_opt name bound with
  | None -> false
  | Some (Alias target) -> user_data_of bound target
  | Some (Bound { user_data; _ }) -> user_data

let bind_name ?(user_data = false) bound name term rep =
  StringMap.add (root_of bound name) (Bound { term; rep; user_data }) bound

(* An argument variable bound from datum or redeemer Data. A literal
   is not that Data. *)
let argument_user_data bound = function
  | T.A_var name -> user_data_of bound name
  | T.A_int _ | T.A_string _ | T.A_atom _ | T.A_pkh _ -> false

let rep_of_typ (env : Locked_schema.env) = function
  | Locked_core.LInteger -> RInt
  | Locked_core.LString -> RBytes
  (* EP-F1 M3: lists and maps are Data on chain. *)
  | Locked_core.LList _ | Locked_core.LMap _ -> RData
  | Locked_core.LNamed name -> (
      match Locked_schema.find_scalar env name with
      | Some (Locked_schema.Scalar_bytes | Locked_schema.Scalar_bytes_width _) -> RBytes
      | Some Locked_schema.Scalar_integer -> RInt
      | None -> RData)

let string_of_rep = function RInt -> "integer" | RBytes -> "bytes" | RData -> "data"

type scope = {
  (* Fresh-name counter, shared by reference: every copy of this record
     draws from the same supply. *)
  counter : int ref;
  env : Locked_schema.env;
  helpers : ((string * int) * T.clause list) list;
  (* EP-F1 M3: checked library clauses. Imported goals inline from here;
     user helpers never consult it. *)
  libraries : ((string * int) * T.clause list) list;
  (* Lane 94 r20 (review r18 B1): per-predicate reading positions for
     the call-site late-binding check ([check_call_order]), computed
     once per program in [Locked_lower.compile_program]. *)
  sens : call_sensitivity;
  (* Lane 94 r22 (review r20 N3): display names for compiler-freshened
     T-level variables, so no diagnostic prints an internal name.
     Fresh name -> (source spelling, source span of the freshened
     occurrence when it is itself in the source). Wildcard actuals
     record (`_`, the call span); inlined body locals record (the
     original name, no span: the reporting goal span already covers
     the occurrence). A miss prints the name as-is. *)
  src_names : (string, string * Syntax.span option) Hashtbl.t;
  (* R4-P1 (CLG-28, lane 91 r9): declared deployment facts, in
     declaration order. A binder of the same name rides the program's
     leading parameters ([Locked_lower] establishes them); a [K_param]
     goal reads its binder here. *)
  params : string list;
  (* G7 (lane 91): program-level `:- primitive` wirings ((name, arity),
     builtin name), resolved through Locked_primitive at the call site.
     User-wired calls lower through these before the library
     primitive table. *)
  user_primitives : ((string * int) * string) list;
  filename : string;
  (* Constructor fields of a variable already decoded on this success
     path, keyed by variable, tag, arity, and walked prefix. The entry
     exists only while that success continuation is generated, so a
     later match of the same value reuses the fields and a sibling
     alternative does not. The walked prefix is part of the key: a
     prefix walk binds fewer fields than a full one. *)
  decoded : (string * int * int * int * string, C.term list) Hashtbl.t;
  (* Lane 77r5, narrowed lane 77r6 (review r5 B1): context variables
     whose ScriptInfo field is Constr-kind proven on this success path,
     keyed by CPS variable name. An entry is added when Bool-mode
     lowering emits the ScriptInfo Constr check for that value, or
     matches its ScriptInfo with a purpose constructor (whose own decode
     proves the kind); it is removed when that continuation is
     generated, exactly like [decoded], so a later re-match of the same
     value on the path skips its check and a sibling alternative keeps
     its own. Marks from Fold/Count mode are never added: a filter
     there does not reject, so it proves nothing for a later Bool
     match. Lane 77r6: when the backend purpose gate wraps the program,
     [Locked_lower.compile_program] pre-marks the entry parameter
     ([context_var]) itself, since the gate unwraps field 2 (the
     ScriptInfo) on every path before dispatch runs. Only that value
     and the aliases the lowering establishes for it (see [unify_var])
     are marked: any other context value keeps its own check at its
     first match. *)
  si_proven : (string, unit) Hashtbl.t;
  (* Run-time check classes. [true] means the check is emitted. The
     default policy is every class on, and that path builds the same
     terms as before this field existed. *)
  policy : CP.t;
  (* A Bool-false failure at this point propagates to the top-level script
     reject: no enclosing clause, alternative, negation, or fold stands
     between here and the boundary. Only there may fault-guards drop a
     kind test for its builtin fault; anywhere else false would select
     another clause or alternative, which a fault cannot do. This cell is
     a reference because a disjunct's continuation is the caller's
     function: it closes over the caller's record, so an immutable field
     could not carry the disjunct's terminality into the subsequent
     goals. Lowering is synchronous, so [with_terminal] sets this cell
     around one disjunct's head, body, and continuation and restores it
     afterwards; record copies share the cell. *)
  terminal : bool ref;
}

(* Run [f] with the terminal cell set to [value], restoring the previous
   value afterwards. A nonfinal disjunct (or a helper alternative that
   can fall through to the next) runs with [false], so the subsequent
   goals it continues into keep the kind tests a recoverable failure
   needs; the final disjunct inherits the outer value. *)
let with_terminal scope value f =
  let previous = !(scope.terminal) in
  scope.terminal := value;
  Fun.protect ~finally:(fun () -> scope.terminal := previous) f

let checks_ledger scope = scope.policy.CP.ledger_context
let checks_fault scope = scope.policy.CP.fault_guards
let checks_purpose scope = scope.policy.CP.purpose

let loc_of_span (span : Syntax.span) : Builder.span =
  { filename = span.Syntax.start_pos.Syntax.filename;
    line_start = span.Syntax.start_pos.Syntax.line;
    line_end = span.Syntax.end_pos.Syntax.line;
    col_start = max 0 (span.Syntax.start_pos.Syntax.column - 1);
    col_end = max 0 (span.Syntax.end_pos.Syntax.column - 1);
  }

let sanitize stem =
  String.map
    (fun c ->
      match c with
      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> c
      | _ -> 'x')
    stem

let fresh scope stem =
  incr scope.counter;
  Printf.sprintf "ll_%s_%d" (sanitize stem) !(scope.counter)

let fresh_src scope stem =
  incr scope.counter;
  Printf.sprintf "_ll%s_%d" (sanitize stem) !(scope.counter)

(* Lane 94 r22 (review r20 N3): record the source spelling of a
   compiler-freshened T-level variable ([scope.src_names]). A miss
   prints the name as-is, so a source variable that happens to spell
   a name the compiler never generated is unaffected. *)
let record_src_name scope fresh source span_opt =
  Hashtbl.replace scope.src_names fresh (source, span_opt)

(* The name to print for [var] in a diagnostic, with the span to
   report: the recorded source spelling (and its span when the
   freshened occurrence is itself in the source, e.g. a `_` actual),
   else the variable and the reporting goal span unchanged. *)
let display_var scope var span =
  match Hashtbl.find_opt scope.src_names var with
  | None -> (var, span)
  | Some (source, span_opt) -> (source, Option.value span_opt ~default:span)

(* Run a primop and hand its result variable to [f]. *)
let with_prim scope (span : Builder.span) op args f =
  let k = fresh scope "k" in
  let r = fresh scope "r" in
  let* body = f (Builder.var span r) in
  Ok (Builder.letcont span k [ r ] body (Builder.prim span op args k))

let if_eq scope (span : Builder.span) rep left right ~then_ ~else_ =
  let op =
    match rep with RInt -> C.PEq | RBytes -> C.PEqualsByteString | RData -> C.PEqualsData
  in
  with_prim scope span op [ left; right ] (fun r ->
      Ok (Builder.if_ span r then_ else_))

let false_term (span : Builder.span) = Builder.bool span false
let true_term (span : Builder.span) = Builder.bool span true

(* The lowering mode: boolean goals fail to false. Sum and count folds
   fail to [fail], which starts equal to the accumulator. [with_acc]
   keeps that equality, so an ordinary later miss still returns every
   row already counted. [with_fail] is the only override: the validity
   endpoint fold points a well-formed miss at the next clause. A
   malformed closure is an error term and does not take that miss.
   A count fold whose leaf never reads the rowkey (the integer counter
   and the emptiness counter: no identity, no membership test) sets
   [no_rowkey]: the walks thread the rowkey through untouched instead
   of consing row identities onto it, and the fold entry needs no
   rowkey value. A sum fold over a marker leaf takes the same path:
   the plain cons-list leaf drops the rowkey. *)
type mode =
  | Bool
  | Fold of {
      acc : C.term;
      value : string;
      fail : C.term;
      no_rowkey : bool;
    }
  | Count of {
      acc : C.term;
      fail : C.term;
      no_rowkey : bool;
    }

let fail_term mode (span : Builder.span) =
  match mode with
  | Bool -> false_term span
  | Fold { fail; _ } -> fail
  | Count { fail; _ } -> fail

(* Read or replace the running accumulator of a fold mode. *)
let acc_of_mode loc mode =
  match mode with
  | Bool -> lower_error loc "cannot lower: fold lowering outside a fold"
  | Fold { acc; _ } | Count { acc; _ } -> Ok acc

let with_acc loc mode acc =
  match mode with
  | Bool -> lower_error loc "cannot lower: fold lowering outside a fold"
  | Fold { value; no_rowkey; _ } ->
      Ok (Fold { acc; value; fail = acc; no_rowkey })
  | Count count -> Ok (Count { count with acc; fail = acc })

let with_fail mode fail =
  match mode with
  | Bool -> mode
  | Fold fold -> Fold { fold with fail }
  | Count count -> Count { count with fail }

(* EP-F1 M3: context projection moved into library clauses over the
   `current_context` primitive; the M2 field projector is deleted. *)

(* {1 Unification} *)

(* Bind-or-test a pattern variable against a decoded value: a first
   occurrence binds, a repeated one tests equality. *)
(* CPS variable behind [scrutinee], if it is one. Defined early so
   [unify_var]'s alias propagation can use it. *)
let rec term_var = function
  | C.TVar name -> Some name
  | C.TLocated (_, term) -> term_var term
  | _ -> None

(* Lane 77r5, narrowed lane 77r6 (review r5 B1): the ScriptInfo kind
   of [scrutinee]'s value is already established on this lowering path
   when a Bool-mode check (or purpose-constructor match) of that same
   value was generated above, or when the value is the gate-proven entry
   parameter or an alias the lowering established for it (pre-marked in
   [si_proven] by [Locked_lower.compile_program] and propagated by
   [unify_var]). A non-variable scrutinee never counts as dominated:
   the check is kept. *)
let si_dominated scope scrutinee =
  match term_var scrutinee with
  | Some name -> Hashtbl.mem scope.si_proven name
  | None -> false

(* Lane 77r5: run [f] (the generation of the checked continuation) with
   [scrutinee]'s value recorded as ScriptInfo-kind-proven, removing the
   entry afterwards so sibling alternatives keep their own checks. A
   non-variable scrutinee records nothing. *)
let with_si_proven scope scrutinee f =
  match term_var scrutinee with
  | None -> f ()
  | Some name ->
      if Hashtbl.mem scope.si_proven name then f ()
      else (
        Hashtbl.add scope.si_proven name ();
        Fun.protect
          ~finally:(fun () -> Hashtbl.remove scope.si_proven name)
          f)

let unify_var scope ?(mode = Bool) ?(user_data = false) (span : Builder.span)
    (loc : Syntax.span) bound name rep value k =
  match resolve_binding bound name with
  | None ->
      let x = fresh scope ("v_" ^ name) in
      let bound' = bind_name ~user_data bound name (Builder.var span x) rep in
      (* Lane 77r6 (review r5 B1): [let x = value] aliases the same
         value, so a ScriptInfo-kind proof for [value] carries over to
         [x] for the rest of this path. This covers the entry context
         flowing into a whole-value entry variable ([main(Ctx)]) and
         into [context/1] results ([lower_current_context] binds its
         output here from [context_var]), including the library
         re-matches of the entry value (e.g. [context_redeemer]'s
         [script_context] head). A datum-derived or otherwise distinct
         value is never [term_var]-equal to a proven variable, so it
         starts unmarked and keeps its own check. The alias mark is
         scoped to this continuation exactly like a check mark. *)
      let* body =
        match term_var value with
        | Some v when Hashtbl.mem scope.si_proven v ->
            with_si_proven scope (Builder.var span x) (fun () -> k bound')
        | _ -> k bound'
      in
      Ok (Builder.let_ span x value body)
  | Some (previous_rep, previous_term) ->
      if previous_rep <> rep then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` holds %s and is unified with %s" name
             (string_of_rep previous_rep) (string_of_rep rep))
      else
        let* then_ = k bound in
        if_eq scope span rep value previous_term ~then_ ~else_:(fail_term mode span)

(* {1 Patterns} *)

let hex_to_bytes = Locked_core.hex_to_bytes

(* Plutus Data tags in [PChooseData] branch order. *)
let data_tag_map = 1
let data_tag_constr = 0
let data_tag_list = 2
let data_tag_int = 3
let data_tag_bytes = 4

type scalar_kind = Sk_bytes | Sk_int

(* What to do with one script_info field. [Skip_record] lowers the field
   as before. [Check_record] is the spent-reference law. [Refuse_record]
   is a located compile failure: ownership of that law is not resolved. *)
type record_check =
  | Skip_record
  | Check_record of {
      tag : int;
      kinds : scalar_kind list;
    }
  | Refuse_record of string

let constructors_in (file : Locked_schema.schema_file) type_head =
  List.filter
    (fun (decl : Locked_schema.constructor_decl) -> String.equal decl.type_head type_head)
    file.constructors

(* A field kind as declared by [file], not by the first import that
   happens to use the same scalar name. *)
let scalar_kind_in (file : Locked_schema.schema_file) (typ : Locked_schema.styp) =
  match typ with
  | Locked_schema.SInteger -> Some Sk_int
  | Locked_schema.SString -> Some Sk_bytes
  | Locked_schema.SNamed name -> (
      match Locked_schema.find_scalar_in file name with
      | Some (Locked_schema.Scalar_bytes | Locked_schema.Scalar_bytes_width _) ->
          Some Sk_bytes
      | Some Locked_schema.Scalar_integer -> Some Sk_int
      | None -> None)
  | Locked_schema.SApp _ | Locked_schema.SVar _ -> None

let string_of_scalar_repr = function
  | Locked_schema.Scalar_bytes -> "bytes"
  | Locked_schema.Scalar_bytes_width n -> Printf.sprintf "bytes(%d)" n
  | Locked_schema.Scalar_integer -> "integer"

(* Scalars of [name] declared by schemas other than the record's owner. *)
let foreign_scalars (env : Locked_schema.env) ~owner name =
  List.filter_map
    (fun (file : Locked_schema.schema_file) ->
      if String.equal file.module_name owner.Locked_schema.module_name then None
      else
        match Locked_schema.find_scalar_in file name with
        | None -> None
        | Some repr -> Some (file.module_name, repr))
    env.modules

let borrowed_kind_message ~record ~owner found =
  let parts =
    List.map
      (fun (field_name, decls) ->
        let listed =
          String.concat ", "
            (List.map
               (fun (module_name, repr) ->
                 Printf.sprintf "`%s` as %s" module_name (string_of_scalar_repr repr))
               decls)
        in
        Printf.sprintf "`%s` (%s)" field_name listed)
      found
  in
  Printf.sprintf
    "cannot lower: record `%s` in schema `%s` has scalar fields declared only by other imports: %s. The spent-reference check does not take a field kind from another schema"
    record owner
    (String.concat "; " parts)

(* Kinds from the schema that owns the record. A name that is a scalar
   only in some other import is not a kind of this record: using it
   would follow import order and emit a different law. A field that is
   not a scalar anywhere means this constructor is not a scalar record. *)
let resolve_owned_kinds (env : Locked_schema.env) ~owner (decl : Locked_schema.constructor_decl)
    =
  let rec walk types resolved borrowed structural =
    match types with
    | [] ->
        if structural then `Not_scalar
        else (
          match borrowed with
          | [] -> `Kinds (List.rev resolved)
          | found -> `Borrowed (List.rev found))
    | typ :: rest -> (
        match scalar_kind_in owner typ with
        | Some kind -> walk rest (kind :: resolved) borrowed structural
        | None -> (
            match typ with
            | Locked_schema.SNamed field_name -> (
                match foreign_scalars env ~owner field_name with
                | [] -> walk rest resolved borrowed true
                | decls -> walk rest resolved ((field_name, decls) :: borrowed) structural)
            | _ -> walk rest resolved borrowed true))
  in
  walk decl.field_types [] [] false

(* Constructors of [type_head] declared by a schema other than the one
   that owns the matched script_info constructor. *)
let foreign_record_modules (env : Locked_schema.env) ~boundary type_head =
  List.filter_map
    (fun (file : Locked_schema.schema_file) ->
      if String.equal file.module_name boundary.Locked_schema.module_name then None
      else
        match constructors_in file type_head with
        | [] -> None
        | _ -> Some file.module_name)
    env.modules

let unresolved_record_message ~record ~boundary modules =
  Printf.sprintf
    "cannot lower: record `%s` is not declared by schema `%s`, which owns the matched script_info constructor; other imports declare it (%s). Ownership is unresolved, so the spent-reference check does not lower unchecked"
    record boundary
    (String.concat ", " modules)

(* A script-info field whose type, in the schema that owns the matched
   constructor, is one constructor of scalar fields. Today that is
   [tx_out_ref]: Constr [tag] with one bytes field and one integer
   field. The datum option and the other purpose payloads are not
   records of scalars, so they stay on their own decode. Another
   import's constructor of the same type name is not part of this
   record. A type the boundary does not declare, but some other import
   does, has no owner here and is refused. A sum in the boundary
   (credential, for example) is not this record. *)
let script_info_scalar_record (env : Locked_schema.env) ~boundary ~type_head field_ty =
  if not (String.equal type_head "script_info") then Skip_record
  else
    match field_ty with
    | Locked_schema.SNamed name -> (
        match constructors_in boundary name with
        | [ decl ] -> (
            match resolve_owned_kinds env ~owner:boundary decl with
            | `Kinds kinds -> Check_record { tag = decl.index; kinds }
            | `Not_scalar -> Skip_record
            | `Borrowed found ->
                Refuse_record
                  (borrowed_kind_message ~record:name ~owner:boundary.Locked_schema.module_name
                     found))
        | [] -> (
            match foreign_record_modules env ~boundary name with
            | [] -> Skip_record
            | modules ->
                Refuse_record
                  (unresolved_record_message ~record:name
                     ~boundary:boundary.Locked_schema.module_name modules))
        | _ -> Skip_record)
    | _ -> Skip_record

(* Require Data tag [want] by [PChooseData]. A different kind runs the
   mode's reject; [unConstrData] is not asked to fault.
   [~fault:true] marks a test whose only job is to stop the builtin
   that follows it. With the fault-guards class off, that test is
   dropped and the builtin faults instead — but only in Bool mode at a
   terminal point, where false already means the script reject. Where
   false can select another clause or alternative, or skip a fold row,
   the test stays: a fault there would change the verdict. A call that
   is not a fault guard (the default) keeps the test under every class. *)
let terminal_bool scope mode =
  match mode with Bool -> !(scope.terminal) | Fold _ | Count _ -> false

(* D2 (user decision 2026-11-05): with the D2 bit set (default/O3
   level) a [~fault:true] kind test drops the same way — the terminal
   gate stays (a fault at a non-terminal point would preempt clause
   selection); -O0/-O1 keep every named check.
   B1 structural rule (2026-11-05): the drop must not trust the
   continuation to unwrap. The helper emits the matching strict unwrap
   itself — discarded but evaluated — so a wrong-kind scrutinee faults
   on exactly the inputs the probe rejected. Drops fire only at Bool
   terminal points, where the continuation's named miss is already the
   script reject, so the earlier fault cannot change an accept into a
   reject or vice versa on well-typed inputs. *)
let forced_unwrap_op want =
  if want = data_tag_constr then C.PUnConstrData
  else if want = data_tag_map then C.PUnMapData
  else if want = data_tag_list then C.PUnListData
  else if want = data_tag_int then C.PUnIData
  else C.PUnBData

(** B1 structural rule (2026-11-05): when [fault] is set, the helper
    binds the matching strict unwrap itself — on the drop path bare, on
    the named path wrapping that same binding — and passes the unwrapped
    value to [k]. The continuation uses it instead of unwrapping the
    scrutinee again, so there is exactly one faulting operation. When
    [fault] is not set the helper never unwraps: [k] receives the raw
    scrutinee (already kind-proven by the named check, which never
    drops) and must not use it as an unwrapped value. *)
let expect_data_tag scope ?(fault = false) (span : Builder.span) mode scrutinee want k =
  if
    fault && terminal_bool scope mode
    && (not (checks_fault scope) || CP.d2_on scope.policy)
  then with_prim scope span (forced_unwrap_op want) [ scrutinee ] k
  else if fault then
    let fail = fail_term mode span in
    with_prim scope span C.PChooseData
      [
        scrutinee;
        Builder.int span 0;
        Builder.int span 1;
        Builder.int span 2;
        Builder.int span 3;
        Builder.int span 4;
        Builder.int span 5;
      ]
      (fun tag ->
        with_prim scope span C.PEq [ tag; Builder.int span want ] (fun ok ->
            let* yes = with_prim scope span (forced_unwrap_op want) [ scrutinee ] k in
            Ok (Builder.if_ span ok yes fail)))
  else
    let fail = fail_term mode span in
    with_prim scope span C.PChooseData
      [
        scrutinee;
        Builder.int span 0;
        Builder.int span 1;
        Builder.int span 2;
        Builder.int span 3;
        Builder.int span 4;
        Builder.int span 5;
      ]
      (fun tag ->
        with_prim scope span C.PEq [ tag; Builder.int span want ] (fun ok ->
            let* yes = k scrutinee in
            Ok (Builder.if_ span ok yes fail)))

(* A constructor read of Data whose kind the program did not choose
   (a redeemer, an inline datum). A non-constructor is the mode's
   plain failure: false on a boolean goal, the fold accumulator on a
   fold or a count. It is not a builtin fault and not the script
   error. The one [unConstrData] runs only on a constructor. *)
let expect_constructor scope (span : Builder.span) mode scrutinee k =
  let fail = fail_term mode span in
  with_prim scope span C.PChooseData
    [
      scrutinee;
      Builder.bool span true;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
    ]
    (fun is_constr ->
      let* yes = k () in
      Ok (Builder.if_ span is_constr yes fail))

(* [Constr tag] with one field per [kinds], each field the named Data
   kind. Short and long field lists reject before a head projection.
   The byte length and the integer's sign are not checked. *)
let expect_scalar_record scope (span : Builder.span) mode ~scrutinee ~tag ~kinds k =
  let fail = fail_term mode span in
  let kind_tag = function Sk_bytes -> data_tag_bytes | Sk_int -> data_tag_int in
  let rec check_kinds terms kinds_left =
    match (terms, kinds_left) with
    | [], [] -> k ()
    | term :: rest, kind :: kinds_rest ->
        expect_data_tag scope span mode term (kind_tag kind) (fun _ ->
            check_kinds rest kinds_rest)
    | _ -> failwith "cardalog: scalar-record field count drifted"
  in
  let rec take n current acc =
    with_prim scope span C.PNullList [ current ] (fun is_null ->
        if n = 0 then
          let* yes = check_kinds (List.rev acc) kinds in
          Ok (Builder.if_ span is_null yes fail)
        else
          let* longer =
            with_prim scope span C.PHeadList [ current ] (fun head ->
                with_prim scope span C.PTailList [ current ] (fun tail ->
                    take (n - 1) tail (head :: acc)))
          in
          Ok (Builder.if_ span is_null fail longer))
  in
  expect_data_tag scope ~fault:true span mode scrutinee data_tag_constr (fun pair ->
      with_prim scope span C.PFstPair [ pair ] (fun found ->
          with_prim scope span C.PEq [ found; Builder.int span tag ] (fun tag_ok ->
              let* yes =
                with_prim scope span C.PSndPair [ pair ] (fun fields ->
                    take (List.length kinds) fields [])
              in
              Ok (Builder.if_ span tag_ok yes fail))))

(* A named scalar as the schema that owns [owner] declares it. The
   owner's declaration wins over a same-named scalar in another import.
   A name the owner does not declare is that unique other declaration,
   or unresolved when several imports declare it. *)
type resolved_scalar =
  | Resolved of Locked_schema.scalar_repr
  | Unresolved of string list
  | Not_scalar

let declaring_scalars (env : Locked_schema.env) name =
  List.filter_map
    (fun (file : Locked_schema.schema_file) ->
      match Locked_schema.find_scalar_in file name with
      | None -> None
      | Some repr -> Some (file, repr))
    env.modules

let owner_declares_record owner name = constructors_in owner name <> []

(* An owner scalar wins. Otherwise an owner record wins over a foreign
   scalar of the same name: the name is not borrowed. A name the owner
   declares as neither is the unique other scalar, or unresolved when
   several imports declare it. *)
let resolve_named_scalar (env : Locked_schema.env) ~owner name =
  match Locked_schema.find_scalar_in owner name with
  | Some repr -> Resolved repr
  | None when owner_declares_record owner name -> Not_scalar
  | None -> (
      match
        List.filter
          (fun (file, _) ->
            not (String.equal file.Locked_schema.module_name owner.Locked_schema.module_name))
          (declaring_scalars env name)
      with
      | [] -> Not_scalar
      | [ (_, repr) ] -> Resolved repr
      | many -> Unresolved (List.map (fun (file, _) -> file.Locked_schema.module_name) many))

let resolve_unique_scalar (env : Locked_schema.env) name =
  match declaring_scalars env name with
  | [] -> Not_scalar
  | [ (_, repr) ] -> Resolved repr
  | many -> Unresolved (List.map (fun (file, _) -> file.Locked_schema.module_name) many)

let scalar_pair = function
  | Locked_schema.Scalar_bytes -> (RBytes, None)
  | Locked_schema.Scalar_bytes_width n -> (RBytes, Some n)
  | Locked_schema.Scalar_integer -> (RInt, None)

let ambiguous_scalar_message ~scalar ~owner modules =
  Printf.sprintf
    "cannot lower: scalar `%s` is not declared by schema `%s`, and more than one import declares it (%s). Ownership is unresolved, so the boundary check does not lower unchecked"
    scalar owner
    (String.concat ", " modules)

(* How a constructor field is decoded. [Resolved_structural] is the
   owner's record, held as Data. The pattern must keep that reading:
   passing no scalar lets the global scalar table borrow a foreign one. *)
type field_resolution =
  | Resolved_scalar of (rep * int option)
  | Resolved_structural

(* The scalar a constructor field decodes as, from the schema that owns
   the constructor. [None] means the field is not a scalar and not an
   owner record (a list, a parameter, an unknown name). An owner record
   is [Resolved_structural] even when another import declares a scalar
   of that name. An unresolved borrowed scalar is a located refusal. *)
let field_boundary (env : Locked_schema.env) ~owner (typ : Locked_schema.styp) =
  match typ with
  | Locked_schema.SInteger -> Ok (Some (Resolved_scalar (RInt, None)))
  | Locked_schema.SString -> Ok (Some (Resolved_scalar (RBytes, None)))
  | Locked_schema.SNamed name -> (
      if Locked_schema.find_scalar_in owner name = None && owner_declares_record owner name then
        Ok (Some Resolved_structural)
      else
        match resolve_named_scalar env ~owner name with
        | Not_scalar -> Ok None
        | Resolved repr -> Ok (Some (Resolved_scalar (scalar_pair repr)))
        | Unresolved modules ->
            Error
              (ambiguous_scalar_message ~scalar:name ~owner:owner.Locked_schema.module_name
                 modules))
  | Locked_schema.SApp _ | Locked_schema.SVar _ -> Ok None

(* Byte width of a list element's scalar, from the schema that declares
   the relation. A width means every element is checked, including
   elements after a match. No width means the element is only unwrapped
   at its kind. *)
let list_element_width (env : Locked_schema.env) predicate (element : Locked_core.ltyp) =
  match element with
  | Locked_core.LNamed name -> (
      match
        List.find_map
          (fun (file : Locked_schema.schema_file) ->
            match Locked_schema.find_relation_in file predicate with
            | None -> None
            | Some _ -> Some file)
          env.modules
      with
      | None -> Ok None
      | Some owner -> (
          match resolve_named_scalar env ~owner name with
          | Not_scalar -> Ok None
          | Resolved (Locked_schema.Scalar_bytes_width n) -> Ok (Some n)
          | Resolved (Locked_schema.Scalar_bytes | Locked_schema.Scalar_integer) -> Ok None
          | Unresolved modules ->
              Error
                (ambiguous_scalar_message ~scalar:name ~owner:owner.Locked_schema.module_name
                   modules)))
  | Locked_core.LInteger | Locked_core.LString | Locked_core.LList _ | Locked_core.LMap _ ->
      Ok None

(* A record owner that also declares the scalar. The owner's scalar
   wins over a foreign one. No such scalar means the name stays Data. *)
let record_owner_scalar (env : Locked_schema.env) name =
  List.find_map
    (fun (file : Locked_schema.schema_file) ->
      if not (owner_declares_record file name) then None
      else Locked_schema.find_scalar_in file name)
    env.modules

let name_is_record (env : Locked_schema.env) name =
  List.exists (fun file -> owner_declares_record file name) env.modules

let scalar_from_type (env : Locked_schema.env) (typ : Locked_core.ltyp) =
  match typ with
  | Locked_core.LNamed name -> (
      match record_owner_scalar env name with
      | Some repr -> Ok (scalar_pair repr)
      | None when name_is_record env name -> Ok (RData, None)
      | None -> (
          match resolve_unique_scalar env name with
          | Not_scalar -> Ok (rep_of_typ env typ, None)
          | Resolved repr -> Ok (scalar_pair repr)
          | Unresolved modules ->
              Error
                (Printf.sprintf
                   "cannot lower: scalar `%s` is declared by more than one schema (%s). Ownership is unresolved, so the boundary check does not lower unchecked"
                   name
                   (String.concat ", " modules))))
  | Locked_core.LInteger | Locked_core.LString | Locked_core.LList _ | Locked_core.LMap _ ->
      Ok (rep_of_typ env typ, None)

(* Historic unwrap of ledger-built Data. A fold or a count of a
   ledger record keeps this: the failure term is the running
   accumulator, and a kind test there can turn a malformed ledger
   record into a success. User datum and redeemer Data do not. *)
let decode_unchecked scope (span : Builder.span) rep scrutinee f =
  match rep with
  | RData -> f scrutinee
  | RInt -> with_prim scope span C.PUnIData [ scrutinee ] f
  | RBytes -> with_prim scope span C.PUnBData [ scrutinee ] f

(* Decode a Data scrutinee to [rep]. On a boolean goal, and on user
   datum or redeemer Data in a fold, the kind is tested before the
   unwrap. A different kind is the mode's failure: false on a boolean
   goal, the fold accumulator on a fold or a count. Ledger-built Data
   in a fold keeps the historic unwrap. A byte [width] is the declared
   length of that scalar. *)
let decode_to scope ?(mode = Bool) ?(user_data = false) ?width (span : Builder.span)
    rep scrutinee f =
  match mode with
  | (Fold _ | Count _) when not user_data ->
      decode_unchecked scope span rep scrutinee f
  | Bool | Fold _ | Count _ ->
      let fail = fail_term mode span in
      let with_width bytes k =
        match width with
        | None -> k bytes
        | Some n ->
            with_prim scope span C.PLengthOfByteString [ bytes ] (fun len ->
                with_prim scope span C.PEq [ len; Builder.int span n ] (fun ok ->
                    let* yes = k bytes in
                    Ok (Builder.if_ span ok yes fail)))
      in
      match rep with
      | RData -> f scrutinee
      | RInt ->
          expect_data_tag scope ~fault:true span mode scrutinee data_tag_int f
      | RBytes ->
          expect_data_tag scope ~fault:true span mode scrutinee data_tag_bytes (fun bytes ->
              with_width bytes f)

(* Which constructor tests a class may drop. [closure] stays a tag test:
   the two endpoint clauses select on it, and dropping the tag would
   read an open bound as closed. [extended] keeps its arity so a finite
   bound still yields its integer. [script_info]'s tag is the purpose
   check and stays while that class is on; its arity stays unless the
   ledger-context class is also off. *)
let ledger_shape_name = function
  | "script_context" | "tx_info" | "validity_range" | "interval_bound"
  | "extended" | "tx_out_ref" | "script_info" ->
      true
  | _ -> false

(* The suppression below is Bool-only. A safe user-data Fold or Count
   keeps the mode's ordinary miss for a wrong kind and a short record
   under every class, so it takes no skip. *)
let constr_skips scope mode type_head =
  match mode with
  | Fold _ | Count _ -> (false, false, false)
  | Bool ->
  let name = Option.value type_head ~default:"" in
  let ledger = ledger_shape_name name in
  let closure = String.equal name "closure" in
  let script_info = String.equal name "script_info" in
  let extended = String.equal name "extended" in
  let purpose_keeps = script_info && checks_purpose scope in
  let ledger_off = ledger && not (checks_ledger scope) in
  let skip_tag =
    (not closure)
    && ((ledger_off && not purpose_keeps) || (script_info && not (checks_purpose scope)))
  in
  let skip_arity = ledger_off && (not purpose_keeps) && (not closure) && not extended in
  (* The fault-guards kind drop needs a terminal point, as in
     [expect_data_tag]. The ledger-context kind drop is that class's own
     verdict-allowed change on ledger-built shapes. D2 widens only the
     fault-guards disjunct, at default/O3. *)
  let skip_kind =
    (!(scope.terminal)
    && (not (checks_fault scope) || CP.d2_on scope.policy))
    || ((ledger || closure) && not (checks_ledger scope))
  in
  (skip_kind, skip_tag, skip_arity)

(* [Constr index] with exactly [arity] fields. On a boolean goal, and
   on user datum or redeemer Data in a fold, the kind is tested before
   [unConstrData], and the field list is tested for its end before
   every head or tail. A mismatch is the mode's failure. Ledger-built
   Data in a fold keeps the historic unwrap. *)
(* A constructor pattern binds only a prefix of the fields when the
   trailing fields are all ignored ([T.P_ignore] or a wildcard
   variable): walking them would emit dead lets for values nothing
   reads. [walk_arity] is that needed prefix; [arity] stays the
   declared width for the tag/arity checks and the cache key's shape
   part. The skip-arity ([project]) path is the only consumer: the
   arity-checking ([take]) path still walks the full width. *)
let decode_constr scope ?(mode = Bool) ?(user_data = false) ?type_head
    (span : Builder.span) ~scrutinee ~index ~arity ?(walk_arity = arity)
    ?(read_mask : bool list option = None) k =
  let fail = fail_term mode span in
  (* F5/F6: on the skip-arity walk ([project], ledger shapes with
     ledger-context off) positions nothing observes skip the head
     projection, leaving a unit dummy in its place; the last level
     also skips its (dead) tail. Sound exactly there: [skip_arity]
     implies checks off, so the only readers are the pattern itself
     ([P_ignore]/`_` never reference their term; literals, variables
     and nested patterns read) and same-mask cache reuse. Record and
     si-slot kind checks read ignored positions, but only when checks
     are on, so they cannot fire on a skip walk; the mask predicate
     still lists them so a future caller cannot silently widen it.
     The tail projection stays as the emptiness guard: a headList
     failure and the remaining guard fail on exactly the same inputs
     (the empty list), so verdicts are unchanged. The arity-checking
     walk ([take]) and the fold walk always bind every head: their
     readers include checks-time gates outside the pattern. The mask
     joins the cache
     key: different read sets over one variable need different
     bindings. *)
  let eff_mask len =
    match read_mask with
    | None -> List.init len (fun _ -> true)
    | Some m ->
        List.init len (fun i ->
            match List.nth_opt m i with Some b -> b | None -> true)
  in
  (* Only a skip-arity walk with an unread position binds a dummy;
     take/fold walks always bind every head. Splitting the cache key
     any wider needlessly duplicates shared walks (on pipelines
     without CSE the duplicates nest past the flat-encoder limit), so
     a full mask shares the unmasked key. *)
  let mask_bits =
    let m = eff_mask (max arity walk_arity) in
    let partial =
      match mode with
      | Bool ->
          let _, _, skip_arity_here = constr_skips scope mode type_head in
          skip_arity_here && List.exists (fun b -> not b) m
      | Fold _ | Count _ -> false
    in
    if not partial then ""
    else String.init (List.length m) (fun i -> if List.nth m i then '1' else '0')
  in
  let cache_key =
    match (mode, term_var scrutinee) with
    | Bool, Some name -> Some (name, index, arity, walk_arity, mask_bits)
    | Bool, None | Fold _, _ | Count _, _ -> None
  in
  let reuse =
    match cache_key with
    | Some key -> Hashtbl.find_opt scope.decoded key
    | None -> None
  in
  (* Record the fields only for the generation of [k]. A second match
     of this variable in that continuation reuses them. The entry is
     gone before a sibling alternative is generated. *)
  let call_success fields =
    match cache_key with
    | Some key when not (Hashtbl.mem scope.decoded key) ->
        Hashtbl.add scope.decoded key fields;
        Fun.protect
          ~finally:(fun () -> Hashtbl.remove scope.decoded key)
          (fun () -> k fields)
    | Some _ | None -> k fields
  in
  match reuse with
  | Some fields -> k fields
  | None ->
  match mode with
  | (Fold _ | Count _) when not user_data ->
      with_prim scope span C.PUnConstrData [ scrutinee ] (fun pair ->
          with_prim scope span C.PFstPair [ pair ] (fun tag ->
              with_prim scope span C.PEq [ tag; Builder.int span index ] (fun tag_ok ->
                  let* yes =
                    with_prim scope span C.PSndPair [ pair ] (fun fields ->
                        let rec walk n fields acc =
                          if n = 0 then
                            with_prim scope span C.PNullList [ fields ] (fun is_null ->
                                let* yes = call_success (List.rev acc) in
                                Ok (Builder.if_ span is_null yes fail))
                          else
                            with_prim scope span C.PHeadList [ fields ] (fun head ->
                                with_prim scope span C.PTailList [ fields ] (fun tail ->
                                    walk (n - 1) tail (head :: acc)))
                        in
                        walk arity fields [])
                  in
                  Ok (Builder.if_ span tag_ok yes fail))))
  | Bool | Fold _ | Count _ ->
      let project_mask = eff_mask walk_arity in
      let rec take n current acc =
        with_prim scope span C.PNullList [ current ] (fun is_null ->
            if n = 0 then
              let* yes = call_success (List.rev acc) in
              Ok (Builder.if_ span is_null yes fail)
            else
              let* longer =
                with_prim scope span C.PHeadList [ current ] (fun head ->
                    with_prim scope span C.PTailList [ current ] (fun tail ->
                        take (n - 1) tail (head :: acc)))
              in
              Ok (Builder.if_ span is_null fail longer))
      in
      let skip_kind, skip_tag, skip_arity = constr_skips scope mode type_head in
      let rec project n current acc mask =
        if n = 0 then call_success (List.rev acc)
        else
          let read, rest =
            match mask with r :: rs -> (r, rs) | [] -> (true, [])
          in
          (* F6: the last level's tail is dead (level 0 ignores its
             current), so skip that prim; at an unread last level skip
             both. Earlier tails thread the descent and stay. *)
          if n = 1 then
            if read then
              with_prim scope span C.PHeadList [ current ] (fun head ->
                  project 0 current (head :: acc) rest)
            else project 0 current (Builder.unit span :: acc) rest
          else if read then
            with_prim scope span C.PHeadList [ current ] (fun head ->
                with_prim scope span C.PTailList [ current ] (fun tail ->
                    project (n - 1) tail (head :: acc) rest))
          else
            with_prim scope span C.PTailList [ current ] (fun tail ->
                project (n - 1) tail (Builder.unit span :: acc) rest)
      in
      let fields_of current =
        if skip_arity then project walk_arity current [] project_mask
        else take arity current []
      in
      let unwrap_pair pair =
        if skip_tag then
          with_prim scope span C.PSndPair [ pair ] (fun fields -> fields_of fields)
        else
          with_prim scope span C.PFstPair [ pair ] (fun tag ->
              with_prim scope span C.PEq [ tag; Builder.int span index ]
                (fun tag_ok ->
                  let* yes =
                    with_prim scope span C.PSndPair [ pair ] (fun fields ->
                        fields_of fields)
                  in
                  Ok (Builder.if_ span tag_ok yes fail)))
      in
      let unwrap () =
        with_prim scope span C.PUnConstrData [ scrutinee ] unwrap_pair
      in
      if skip_kind then unwrap ()
      else
        expect_data_tag scope ~fault:true span mode scrutinee data_tag_constr
          unwrap_pair

(* A literal uses the field's resolved scalar. A kind or a byte width
   that the literal cannot have is a located refusal. A matching literal
   still decodes with that kind and width, then compares the value. *)
let literal_boundary (span : Syntax.span) ~got ~length resolution =
  match resolution with
  | None -> Ok (got, None)
  | Some Resolved_structural ->
      lower_error span
        "cannot lower: a literal pattern does not match a declared record"
  | Some (Resolved_scalar (rep, width)) ->
      if rep <> got then
        lower_error span
          (Printf.sprintf
             "cannot lower: this literal is %s and the field scalar is %s"
             (string_of_rep got) (string_of_rep rep))
      else
        match (width, length) with
        | Some declared, Some actual when declared <> actual ->
            lower_error span
              (Printf.sprintf
                 "cannot lower: this literal is %d bytes and the field scalar is bytes(%d)"
                 actual declared)
        | Some declared, None ->
            lower_error span
              (Printf.sprintf
                 "cannot lower: this literal is not bytes and the field scalar is bytes(%d)"
                 declared)
        | None, _ | Some _, Some _ -> Ok (rep, width)

(* A Plutus closure Bool is Constr 0 [] (open) or Constr 1 [] (closed).
   The kind test is a boolean [chooseData] and it runs before the one
   unwrap. The other of those two tags is an ordinary miss. Any other
   tag, a field, or a non-constructor is the script error. This is the
   validity-reader law; other semidet patterns keep [decode_constr]. *)
let closure_not_bool = "validity closure is not a Bool"

(* The closure Bool owned by schema [cardano_plutus_v3]: [opened] is
   index 0 and [closed] is index 1, both with no fields. The pattern's
   type name and its indices are not this test. A user sum named
   [closure], and [neg_inf] (index 0 of [extended] in the same schema),
   are ordinary constructors. *)
let library_validity_closure scope (pattern : T.pattern) =
  match pattern with
  | T.P_constr { ctor; index; fields = []; _ } when index = 0 || index = 1 ->
      List.exists
        (fun (file : Locked_schema.schema_file) ->
          String.equal file.module_name "cardano_plutus_v3"
          &&
          match Locked_schema.find_constructor_in file ctor 0 with
          | None -> false
          | Some decl ->
              decl.index = index && String.equal decl.type_head "closure")
        scope.env.modules
  | _ -> false

(* [lower_endpoint] and [upper_endpoint] are the only library readers
   whose closure miss is fatal. The flag is set by the inliner and the
   endpoint fold, from the relation name, and only for clauses taken
   from the imported library. *)
let owned_endpoint_reader name =
  String.equal name "lower_endpoint" || String.equal name "upper_endpoint"

let decode_closure_endpoint scope mode (span : Builder.span) ~scrutinee ~index k =
  let miss = fail_term mode span in
  let malformed = Builder.error span closure_not_bool in
  let other = if index = 0 then 1 else 0 in
  with_prim scope span C.PChooseData
    [
      scrutinee;
      Builder.bool span true;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
      Builder.bool span false;
    ]
    (fun is_constr ->
      let* yes =
        with_prim scope span C.PUnConstrData [ scrutinee ] (fun pair ->
            with_prim scope span C.PFstPair [ pair ] (fun tag ->
                with_prim scope span C.PSndPair [ pair ] (fun fields ->
                    with_prim scope span C.PNullList [ fields ] (fun is_null ->
                        let* classified =
                          with_prim scope span C.PEq [ tag; Builder.int span index ]
                            (fun this_ok ->
                              let* matched = k () in
                              with_prim scope span C.PEq
                                [ tag; Builder.int span other ] (fun other_ok ->
                                  Ok
                                    (Builder.if_ span this_ok matched
                                       (Builder.if_ span other_ok miss malformed))))
                        in
                        Ok (Builder.if_ span is_null classified malformed)))))
      in
      Ok (Builder.if_ span is_constr yes malformed))

(* A pattern whose value is datum or redeemer Data. A field projected
   from that value is user-chosen too, which the caller carries as
   [user_data] on the scrutinee. *)
let pattern_marks_user (pattern : T.pattern) =
  match pattern with
  | T.P_var { typ = Some (Locked_core.LNamed name); _ } ->
      String.equal name "datum" || String.equal name "redeemer"
  | T.P_constr { type_head; _ } ->
      String.equal type_head "datum" || String.equal type_head "redeemer"
  | T.P_var _ | T.P_ignore | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _
  | T.P_unresolved _ ->
      false

let rec lower_pattern scope ?(mode = Bool) ?(owned_reader = false)
    ?(user_data = false) ?resolution ?(head_tx_check = false)
    ?(head_si_check = false)
    (pattern : T.pattern) ~scrutinee bound k =
  match pattern with
  | T.P_ignore -> k bound
  | T.P_var { name = "_"; _ } -> k bound
  | T.P_var { name; typ = None; span } ->
      lower_error span
        (Printf.sprintf
           "cannot lower: variable `%s` has no type (it sits under a shape no resolved module declares)"
           name)
  | T.P_var { name; typ = Some typ; span } ->
      let loc = loc_of_span span in
      (* A constructor field carries the owning schema's scalar. A bare
         variable uses the unique declaration of its type name. *)
      let* rep, width =
        match resolution with
        | Some (Resolved_scalar pair) -> Ok pair
        | Some Resolved_structural -> Ok (RData, None)
        | None -> (
            match scalar_from_type scope.env typ with
            | Ok pair -> Ok pair
            | Error message -> lower_error span message)
      in
      let binding_user =
        user_data
        ||
        match typ with
        | Locked_core.LNamed name ->
            String.equal name "datum" || String.equal name "redeemer"
        | Locked_core.LInteger | Locked_core.LString | Locked_core.LList _
        | Locked_core.LMap _ ->
            false
      in
      decode_to scope ~mode ~user_data ?width loc rep scrutinee (fun value ->
          unify_var scope ~mode ~user_data:binding_user loc span bound name rep
            value k)
  | T.P_constr { index; span; _ } as pattern
    when owned_reader && library_validity_closure scope pattern ->
      let loc = loc_of_span span in
      decode_closure_endpoint scope mode loc ~scrutinee ~index (fun () -> k bound)
  | T.P_constr { ctor; index; type_head; fields; span } ->
      let loc = loc_of_span span in
      (* The matched library boundary is the schema that supplied this
         constructor, the same first-import resolution as the checker. *)
      let boundary, declared =
        match
          List.find_map
            (fun (file : Locked_schema.schema_file) ->
              match Locked_schema.find_constructor_in file ctor (List.length fields) with
              | None -> None
              | Some decl -> Some (file, decl.Locked_schema.field_types))
            scope.env.modules
        with
        | Some (file, types) -> (Some file, types)
        | None -> (None, [])
      in
      (* Trailing ignored fields bind nothing: the skip-arity walk
         stops at the last field the pattern reads instead of walking
         the full width for values nothing consumes. Positions that
         refuse ([P_atom], [P_unresolved]) still count as read so
         their located refusal survives. *)
      let needed_prefix =
        let rec go i last = function
          | [] -> last
          | T.P_ignore :: rest | T.P_var { name = "_"; _ } :: rest ->
              go (i + 1) last rest
          | _ :: rest -> go (i + 1) (i + 1) rest
        in
        go 0 0 fields
      in
      let rec take_fields n acc = function
        | [] -> List.rev acc
        | _ when n = 0 -> List.rev acc
        | x :: rest -> take_fields (n - 1) (x :: acc) rest
      in
      let prefix_fields = take_fields needed_prefix [] fields in
      let prefix_declared = take_fields needed_prefix [] declared in
      (* The prefix walk runs only on the skip-arity path (ledger
         shapes with ledger-context off); the arity-checking path
         still walks and binds the full width. *)
      let _, _, skip_arity_here =
        constr_skips scope mode (Some type_head)
      in
      let walk_arity_here =
        if skip_arity_here then needed_prefix else List.length fields
      in
      let use_fields = if skip_arity_here then prefix_fields else fields in
      let use_declared =
        if skip_arity_here then prefix_declared else declared
      in
      (* F5/F6 mask predicate: the pattern is the main reader
         ([P_ignore]/`_` never reference their term), but record
         checks ([Check_record]) and si-slot kind checks also read
         ignored positions, so they join the predicate. The mask
         applies to the skip-arity walk only (checks off there, so
         only the pattern decides); take/fold walks always bind.
         See [decode_constr]. *)
      let position_read field_pat field_ty =
        let pattern_read =
          match field_pat with
          | T.P_ignore | T.P_var { name = "_"; _ } -> false
          | _ -> true
        in
        if pattern_read then true
        else if not (checks_ledger scope) then false
        else
          let is_record =
            match boundary with
            | Some file -> (
                match
                  script_info_scalar_record scope.env ~boundary:file
                    ~type_head field_ty
                with
                | Check_record _ -> true
                | Skip_record | Refuse_record _ -> false)
            | None -> false
          in
          let is_si_slot =
            match field_ty with
            | Locked_schema.SNamed "script_info" ->
                String.equal type_head "script_context"
            | _ -> false
          in
          is_record || is_si_slot
      in
      let read_mask =
        try List.map2 position_read use_fields use_declared
        with Invalid_argument _ ->
          List.map
            (function
              | T.P_ignore | T.P_var { name = "_"; _ } -> false | _ -> true)
            use_fields
      in
      decode_constr scope ~mode ~user_data ~type_head loc ~scrutinee ~index
        ~arity:(List.length fields) ~walk_arity:walk_arity_here
        ~read_mask:(Some read_mask)
        (fun field_terms ->
          let rec nest bound pairs types =
            match pairs with
            | [] -> k bound
            | (field, field_term) :: rest ->
                let field_ty, types_rest =
                  match types with ty :: more -> (Some ty, more) | [] -> (None, [])
                in
                let continue bound' = nest bound' rest types_rest in
                let* resolution =
                  match (field_ty, boundary) with
                  | Some ty, Some file -> (
                      match field_boundary scope.env ~owner:file ty with
                      | Ok resolution -> Ok resolution
                      | Error message -> lower_error span message)
                  | _ -> Ok None
                in
                let lower () =
                  lower_pattern scope ~mode ~owned_reader
                    ~user_data:(user_data || pattern_marks_user field)
                    ~head_tx_check ~head_si_check ?resolution field
                    ~scrutinee:field_term bound continue
                in
                (* R2 (user decision 2026-11-12): the ScriptInfo position
                   of a script_context head binds Constr-kind-checked
                   when the pattern itself does not check it (a variable or
                   ignored field; never a purpose constructor, whose own walk
                   proves the kind). Tag, arity and payload stay raw. D2
                   is the check's own: at a terminal point the named
                   check drops to the guarded unwrap's fault at
                   default/O3 and stays at -O0/-O1; elsewhere the named
                   check stays. Ledger-context off keeps the MAIN raw
                   bind.
                   Dominance (lane 77r5, review r4 B1; narrowed lane
                   77r6, review r5 B1): the check is skipped on a match
                   whose value is already proven on every path to it —
                   Bool-mode lowering above checked this same value or
                   matched its ScriptInfo with a purpose constructor
                   ([si_proven]), or the value is the gate-proven entry
                   parameter or an alias the lowering established for
                   it (pre-marked by [Locked_lower.compile_program],
                   propagated by [unify_var]). The entry head
                   ([head_si_check], true only in [lower_entry_clause])
                   always checks: it is the outermost site. An inlined
                   library or helper re-match of a proven value skips:
                   a check there can never reject what the outer check
                   accepts (CU-125 lost headroom from exactly this
                   redundancy). The first check of a value on a path is
                   kept and marks the value, so later re-matches on that
                   path skip; sibling alternatives keep their own checks.
                   A Fold/Count check filters rows instead of rejecting,
                   so it never marks: only Bool mode establishes the
                   fact. *)
                let is_si_slot =
                  match field_ty with
                  | Some (Locked_schema.SNamed "script_info") ->
                      String.equal type_head "script_context"
                      && checks_ledger scope
                  | _ -> false
                in
                let lower_si () =
                  match field with
                  | T.P_constr _ -> (
                      match mode with
                      | Bool when is_si_slot ->
                          with_si_proven scope scrutinee (fun () -> lower ())
                      | _ -> lower ())
                  | _ when is_si_slot
                           && (head_si_check
                              || not (si_dominated scope scrutinee)) -> (
                      match mode with
                      | Bool ->
                          expect_data_tag scope ~fault:true loc mode
                            field_term data_tag_constr (fun _ ->
                              with_si_proven scope scrutinee (fun () ->
                                  lower ()))
                      | Fold _ | Count _ ->
                          expect_data_tag scope ~fault:true loc mode
                            field_term data_tag_constr (fun _ -> lower ()))
                  | _ -> lower ()
                in
                (* R2 TxInfo envelope (user decision 2026-11-12; ruling 18):
                   when the entry head leaves the transaction to a variable
                   (or ignores it) and no body read decodes it, the head
                   itself proves the TxInfo envelope (Constr tag 0 with
                   exactly 16 fields), as the named heads do through the
                   gate. A pattern that matches the envelope inline already
                   proves it, so it lowers untouched. The reader is the
                   same envelope decode a body read would use
                   (tag/arity from the family envelope law,
                   [Cabol_common.Purpose_payload]); a later body decode of
                   the same value reuses its fields through the decoded
                   cache. [head_tx_check] is false exactly when the lane-71
                   skip analysis proves a body read decodes the transaction
                   (then the body's own walk proves it and the two never
                   double-walk), and on every non-R2 head. D2 is the
                   reader's own: at a terminal point the named kind check
                   drops to the guarded unwrap's fault at default/O3 and
                   stays at -O0/-O1; elsewhere the named check stays.
                   Ledger-context off keeps the MAIN raw bind, so
                   --unchecked=ledger-context stays byte-identical. *)
                let lower_tx () =
                  match field, field_ty with
                  | T.P_constr _, _ -> lower ()
                  | _, Some (Locked_schema.SNamed "tx_info")
                    when String.equal type_head "script_context"
                         && checks_ledger scope && head_tx_check ->
                      decode_constr scope ~mode ~type_head:"tx_info" loc
                        ~scrutinee:field_term
                        ~index:Cabol_common.Purpose_payload.txinfo_tag
                        ~arity:Cabol_common.Purpose_payload.txinfo_arity
                        (fun _ -> lower ())
                  | _ -> lower_si ()
                in
                match
                  match (field_ty, boundary) with
                  | Some ty, Some file ->
                      script_info_scalar_record scope.env ~boundary:file ~type_head ty
                  | _ -> Skip_record
                with
                | Skip_record -> (
                    match field_ty with
                    | Some (Locked_schema.SNamed "tx_info") -> lower_tx ()
                    | _ -> lower_si ())
                | Refuse_record message -> lower_error span message
                | Check_record { tag = record_tag; kinds = record_kinds } ->
                    (* The spending reference is checked from its declared
                       record even when the pattern ignores the field.
                       The pattern then binds the Data; it does not unwrap
                       the record a second time unless it matches the
                       constructor itself. Ledger-context off skips the
                       record shape and binds the Data. *)
                    if checks_ledger scope then
                      expect_scalar_record scope loc mode ~scrutinee:field_term
                        ~tag:record_tag ~kinds:record_kinds lower
                    else lower ()
          in
          nest bound
            (List.combine use_fields field_terms)
            use_declared)
  | T.P_int { value; span } ->
      let loc = loc_of_span span in
      let* rep, width =
        literal_boundary span ~got:RInt ~length:None resolution
      in
      decode_to scope ~mode ~user_data ?width loc rep scrutinee (fun decoded ->
          let* then_ = k bound in
          if_eq scope loc rep decoded (Builder.integer loc value) ~then_
            ~else_:(fail_term mode loc))
  | T.P_string { value; span } ->
      let loc = loc_of_span span in
      let* rep, width =
        literal_boundary span ~got:RBytes ~length:(Some (String.length value)) resolution
      in
      decode_to scope ~mode ~user_data ?width loc rep scrutinee (fun decoded ->
          let* then_ = k bound in
          if_eq scope loc rep decoded
            (Builder.value loc (C.VByteString (Bytes.of_string value)))
            ~then_ ~else_:(fail_term mode loc))
  | T.P_atom { value; span } ->
      lower_error span
        (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
  | T.P_pkh { value; span } -> (
      match hex_to_bytes value with
      | None ->
          lower_error span
            (Printf.sprintf "cannot lower: `%s` is not a 56-hex key literal" value)
      | Some bytes ->
          let loc = loc_of_span span in
          let* rep, width =
            literal_boundary span ~got:RBytes ~length:(Some (Bytes.length bytes)) resolution
          in
          decode_to scope ~mode ~user_data ?width loc rep scrutinee (fun decoded ->
              let* then_ = k bound in
              if_eq scope loc rep decoded
                (Builder.value loc (C.VByteString bytes))
                ~then_ ~else_:(fail_term mode loc)))
  | T.P_unresolved { ctor; fields; span } ->
      ignore fields;
      lower_error span
        (Printf.sprintf
           "cannot lower: `%s` is not declared in the resolved schema modules" ctor)

(* {1 Goals} *)

(* A ground In argument as a term. The checker guarantees In arguments
   are bound or ground; atoms are the one shape with no meaning. *)
let arg_term _scope (span : Builder.span) (loc : Syntax.span) bound
    (argument : T.call_arg) : (rep * C.term, error) result =
  match argument with
  | T.A_var "_" ->
      lower_error loc "cannot lower: anonymous `_` is not a ground In argument"
  | T.A_var name -> (
      match resolve_binding bound name with
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` is not bound before this goal" name)
      | Some resolved -> Ok resolved)
  | T.A_int value -> Ok (RInt, Builder.integer span value)
  | T.A_string value -> Ok (RBytes, Builder.value span (C.VByteString (Bytes.of_string value)))
  | T.A_atom value ->
      lower_error loc
        (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
  | T.A_pkh value -> (
      match hex_to_bytes value with
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` is not a 56-hex key literal" value)
      | Some bytes -> Ok (RBytes, Builder.value span (C.VByteString bytes)))

(* Bind-or-test an Out argument against a decoded value. *)
let out_unify scope ?(mode = Bool) ?(user_data = false) (span : Builder.span)
    (loc : Syntax.span) bound (argument : T.call_arg) rep value k =
  match argument with
  | T.A_var "_" ->
      let wild = fresh_src scope "wild" in
      unify_var scope ~mode ~user_data span loc bound wild rep value k
  | T.A_var name ->
      unify_var scope ~mode ~user_data span loc bound name rep value k
  | T.A_int literal ->
      if rep <> RInt then
        lower_error loc "cannot lower: integer literal unified with non-integer"
      else
        let* then_ = k bound in
        if_eq scope span RInt value (Builder.integer span literal) ~then_
          ~else_:(fail_term mode span)
  | T.A_string literal ->
      if rep <> RBytes then
        lower_error loc "cannot lower: string literal unified with non-bytes"
      else
        let* then_ = k bound in
        if_eq scope span RBytes value
          (Builder.value span (C.VByteString (Bytes.of_string literal)))
          ~then_ ~else_:(fail_term mode span)
  | T.A_atom value ->
      lower_error loc
        (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
  | T.A_pkh literal -> (
      if rep <> RBytes then
        lower_error loc "cannot lower: key literal unified with non-bytes"
      else
        match hex_to_bytes literal with
        | None ->
            lower_error loc
              (Printf.sprintf "cannot lower: `%s` is not a 56-hex key literal" literal)
        | Some bytes ->
            let* then_ = k bound in
            if_eq scope span RBytes value
              (Builder.value span (C.VByteString bytes))
              ~then_ ~else_:(fail_term mode span))

(* The context parameter. Primitives that read the redeemer, the
   script info, or the transaction (rather than a head-bound variable)
   project it here. *)
let context_var = "ctx"

(* Pseudo-lambda recursion (as in the residual fragments): CPS passes
   recognize the fix/lambda binding syntax structurally, so the chain
   stays raw. Continuations do not self-reference. *)
let lambda name body = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar name; body ])

let fix_app (span : Builder.span) body =
  Builder.app span (Builder.value span (C.VBuiltin "fix")) [ body ]

(* A bounded walk over a Data-encoded list. The list Data converts
   to a real list first ([unListData]); [row] sees each element decoded
   to [elem_rep] and the recurse term; the walk is false past the end. *)
let bind_or_test_member scope ?(user_data = false) (span : Builder.span)
    (loc : Syntax.span) bound argument rep term ~fail k =
  match argument with
  | T.A_var "_" -> k bound
  | T.A_var name when resolve_binding bound name = None ->
      let x = fresh scope "m" in
      let bound' = bind_name ~user_data bound name (Builder.var span x) rep in
      let* rest = k bound' in
      Ok (Builder.let_ span x term rest)
  | _ ->
      let* arep, aterm = arg_term scope span loc bound argument in
      if arep <> rep then
        lower_error loc "cannot lower: member position has the wrong shape"
      else
        let* then_ = k bound in
        if_eq scope span rep term aterm ~then_ ~else_:fail

(* EP-F1 M3: the `list_member` builtin. The collection is Data; elements
   strict-decode to the declared element representation: membership when
   the element is bound, bounded search when it is not. *)
let lower_bytes_is_empty scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span)
    bound name args k =
  match args with
  | [ bytes_arg ] ->
      let* rep, term = arg_term scope span loc bound bytes_arg in
      if rep <> RBytes then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` tests a byte string" name)
      else
        with_prim scope span C.PEqualsByteString
          [ term; Builder.value span (C.VByteString Bytes.empty) ]
          (fun holds ->
            let* then_ = k bound in
            Ok (Builder.if_ span holds then_ (fail_term mode span)))
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: primitive `%s/1` takes one argument" name)

(* G5 (lane 91): the `sha256` builtin tests hash equality over byte
   strings, the FC06 hashlock on the locked route. Both sides are bound
   bytes — the older route's (`String,`In) x2 semidet — the preimage
   hashes with SHA-256 and the digest compares equal with the same
   core the typed route lowers (C.PSha256, then C.PEqualsByteString).
   A mismatch is the mode's ordinary failure (fail-closed); an unbound
   side, a non-bytes side, or any other shape is a located refusal of
   the same kind the older route reports. *)
let lower_sha256_eq scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let both_in_bytes =
    match signature.Locked_core.sargs with
    | [ (first, Locked_core.LIn); (second, Locked_core.LIn) ] ->
        List.for_all
          (fun typ -> rep_of_typ scope.env typ = RBytes)
          [ first; second ]
    | _ -> false
  in
  match args with
  | [ pre_arg; digest_arg ] when both_in_bytes ->
      let* pre_rep, pre_term = arg_term scope span loc bound pre_arg in
      if pre_rep <> RBytes then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` hashes a byte string" name)
      else
        let* digest_rep, digest_term =
          arg_term scope span loc bound digest_arg
        in
        if digest_rep <> RBytes then
          lower_error loc
            (Printf.sprintf
               "cannot lower: `%s` compares a byte string digest" name)
        else
          with_prim scope span C.PSha256 [ pre_term ] (fun computed ->
              let* then_ = k bound in
              if_eq scope span RBytes computed digest_term ~then_
                ~else_:(fail_term mode span))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (bytes in, bytes in)" name)

(* G1 (lane 91): the `redeemer_as_bytes` builtin unwraps a raw-bytes
   redeemer to its byte string, the FC02 hello message on the locked
   route. The redeemer is opaque Data; a Constr redeemer faults in the
   unwrap builtin — the same fault the older route's
   `redeemer_message_is` core raises (straight PUnBData, no kind probe),
   so verdicts agree at every level. Anything but (redeemer in,
   string out) is a located refusal of the same kind the older route
   reports. *)
let lower_redeemer_as_bytes scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let shape_ok =
    match signature.Locked_core.sargs with
    | [ (redeemer_typ, Locked_core.LIn); (bytes_typ, Locked_core.LOut) ] ->
        rep_of_typ scope.env redeemer_typ = RData
        && rep_of_typ scope.env bytes_typ = RBytes
    | _ -> false
  in
  match args with
  | [ redeemer_arg; bytes_arg ] when shape_ok ->
      let* rep, redeemer_term = arg_term scope span loc bound redeemer_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` unwraps a redeemer value" name)
      else
        with_prim scope span C.PUnBData [ redeemer_term ] (fun bytes ->
            out_unify scope ~mode span loc bound bytes_arg RBytes bytes k)
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (redeemer in, bytes out)" name)

(* R31 (review r30 B4): the `datum_as_bytes` builtin unwraps a
   raw-bytes datum to its byte string, mirroring `redeemer_as_bytes`
   (G1): the datum is opaque Data; a Constr datum faults in the unwrap
   builtin (straight PUnBData, no kind probe) — the same failure the
   original's FromData raises on a non-bytes datum. Anything but
   (datum in, bytes out) is a located refusal. *)
let lower_datum_as_bytes scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let shape_ok =
    match signature.Locked_core.sargs with
    | [ (datum_typ, Locked_core.LIn); (bytes_typ, Locked_core.LOut) ] ->
        rep_of_typ scope.env datum_typ = RData
        && rep_of_typ scope.env bytes_typ = RBytes
    | _ -> false
  in
  match args with
  | [ datum_arg; bytes_arg ] when shape_ok ->
      let* rep, datum_term = arg_term scope span loc bound datum_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` unwraps a datum value" name)
      else
        with_prim scope span C.PUnBData [ datum_term ] (fun bytes ->
            out_unify scope ~mode span loc bound bytes_arg RBytes bytes k)
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (datum in, bytes out)" name)

(* G4 (lane 91): the `input_authority_spent` builtin walks the inputs
   list and counts the inputs spent at an authority outref, succeeding
   iff exactly one matches — the FC04 one-shot mint on the locked route.
   The list unwraps bare and every projection faults on the wrong kind
   (ledger data, like the signatory path); a mismatch or a second match
   is the mode's ordinary failure (fail-closed). Anything but (inputs
   in, txid in, index in) is a located refusal of the same kind the
   older route reports. *)
let lower_input_authority_spent scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let shape_ok =
    match signature.Locked_core.sargs with
    | [ (ins_typ, Locked_core.LIn); (txid_typ, Locked_core.LIn);
        (idx_typ, Locked_core.LIn) ] ->
        rep_of_typ scope.env ins_typ = RData
        && rep_of_typ scope.env txid_typ = RBytes
        && rep_of_typ scope.env idx_typ = RInt
    | _ -> false
  in
  match args with
  | [ ins_arg; txid_arg; idx_arg ] when shape_ok ->
      let* ins_rep, ins_term = arg_term scope span loc bound ins_arg in
      if ins_rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` walks a Data inputs list" name)
      else
        let* txid_rep, txid_term = arg_term scope span loc bound txid_arg in
        if txid_rep <> RBytes then
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` compares a byte string txid" name)
        else
          let* idx_rep, idx_term = arg_term scope span loc bound idx_arg in
          if idx_rep <> RInt then
            lower_error loc
              (Printf.sprintf "cannot lower: `%s` compares an integer index" name)
          else
            let loop = fresh scope "auth_loop" in
            let self = fresh scope "auth_self" in
            let lst = fresh scope "auth_rows" in
            let count = fresh scope "auth_count" in
            let match_one head tail count_term =
              with_prim scope span C.PUnConstrData [ head ] (fun head_pair ->
                with_prim scope span C.PSndPair [ head_pair ] (fun head_fields ->
                  with_prim scope span C.PHeadList [ head_fields ] (fun ref_data ->
                    with_prim scope span C.PUnConstrData [ ref_data ] (fun ref_pair ->
                      with_prim scope span C.PSndPair [ ref_pair ] (fun ref_fields ->
                        with_prim scope span C.PHeadList [ ref_fields ] (fun txid_data ->
                          with_prim scope span C.PTailList [ ref_fields ] (fun ref_rest ->
                            with_prim scope span C.PHeadList [ ref_rest ] (fun idx_data ->
                              with_prim scope span C.PUnBData [ txid_data ] (fun txid ->
                                with_prim scope span C.PUnIData [ idx_data ] (fun idx ->
                                  with_prim scope span C.PEqualsByteString
                                    [ txid; txid_term ] (fun txid_ok ->
                                    with_prim scope span C.PEq [ idx; idx_term ] (fun idx_ok ->
                                      with_prim scope span C.PAdd
                                        [ count_term; Builder.int span 1 ] (fun incr ->
                                        let matched =
                                          Builder.app span (C.TVar self)
                                            [ tail; incr ]
                                        in
                                        let missed =
                                          Builder.app span (C.TVar self)
                                            [ tail; count_term ]
                                        in
                                        Ok
                                          (Builder.if_ span txid_ok
                                             (Builder.if_ span idx_ok matched missed)
                                             missed))))))))))))))
            in
            let* body =
              with_prim scope span C.PNullList [ Builder.var span lst ] (fun is_null ->
                let* nonempty =
                  with_prim scope span C.PHeadList [ Builder.var span lst ] (fun head ->
                    with_prim scope span C.PTailList [ Builder.var span lst ] (fun tail ->
                      match_one head tail (Builder.var span count)))
                in
                let* at_end =
                  let* then_ = k bound in
                  if_eq scope span RInt (Builder.var span count)
                    (Builder.int span 1) ~then_
                    ~else_:(fail_term mode span)
                in
                Ok (Builder.if_ span is_null at_end nonempty))
            in
            with_prim scope span C.PUnListData [ ins_term ] (fun converted ->
              Ok
                (Builder.let_ span loop
                   (fix_app span (lambda self (lambda lst (lambda count body))))
                   (Builder.app span (Builder.var span loop)
                      [ converted; Builder.int span 0 ])))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs (inputs in, txid in, index in)"
           name)

(* G8 (lane 91): the `mints_exactly_one` builtin checks the one-shot
   mint's mint leg on the locked route: the policy's own entry in the
   mint Value holds exactly one token name with quantity exactly one —
   the same property the older route's `minting_exactly_one_token`
   core enforces. Other policies' entries are skipped; a missing own
   entry fails; a second own entry, a second token name, or a quantity
   other than one is the mode's ordinary failure (fail-closed). The
   map unwraps bare and every projection faults on the wrong kind
   (ledger data, like the authority path). Anything but (policy in,
   mint in) is a located refusal (E3103, as in G4). *)
let lower_mints_exactly_one scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let shape_ok =
    match signature.Locked_core.sargs with
    | [ (policy_typ, Locked_core.LIn); (mint_typ, Locked_core.LIn) ] ->
        rep_of_typ scope.env policy_typ = RBytes
        && rep_of_typ scope.env mint_typ = RData
    | _ -> false
  in
  match args with
  | [ policy_arg; mint_arg ] when shape_ok ->
      let* policy_rep, policy_term = arg_term scope span loc bound policy_arg in
      if policy_rep <> RBytes then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` compares a byte string policy" name)
      else
        let* mint_rep, mint_term = arg_term scope span loc bound mint_arg in
        if mint_rep <> RData then
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` walks a Data mint map" name)
        else
          let loop = fresh scope "mint_loop" in
          let self = fresh scope "mint_self" in
          let rows = fresh scope "mint_rows" in
          let seen = fresh scope "mint_seen" in
          let fail = fail_term mode span in
          let match_one head tail seen_term =
            let recurse flag = Builder.app span (C.TVar self) [ tail; flag ] in
            (* A mint entry is a pair, not a constructor (like every map
               walk): the key is its first projection, the token map its
               second. *)
            with_prim scope span C.PFstPair [ head ] (fun key_data ->
              with_prim scope span C.PUnBData [ key_data ] (fun key_bytes ->
                with_prim scope span C.PEqualsByteString
                  [ key_bytes; policy_term ] (fun is_own ->
                  with_prim scope span C.PSndPair [ head ] (fun tokens_data ->
                    with_prim scope span C.PUnMapData [ tokens_data ] (fun tm_list ->
                      with_prim scope span C.PHeadList [ tm_list ] (fun tok_pair ->
                        with_prim scope span C.PTailList [ tm_list ] (fun tok_tail ->
                          with_prim scope span C.PNullList [ tok_tail ] (fun is_one ->
                            with_prim scope span C.PSndPair [ tok_pair ] (fun qty_data ->
                              with_prim scope span C.PUnIData [ qty_data ] (fun qty ->
                                with_prim scope span C.PEq
                                  [ qty; Builder.int span 1 ] (fun qty_ok ->
                                  let qty_match =
                                    Builder.if_ span qty_ok
                                      (recurse (true_term span))
                                      fail
                                  in
                                  let single_name =
                                    Builder.if_ span is_one qty_match fail
                                  in
                                  let inspect =
                                    Builder.if_ span seen_term fail single_name
                                  in
                                  Ok
                                    (Builder.if_ span is_own inspect
                                       (recurse seen_term)))))))))))))
          in
          let* body =
            with_prim scope span C.PNullList [ Builder.var span rows ] (fun is_null ->
              let* nonempty =
                with_prim scope span C.PHeadList [ Builder.var span rows ] (fun head ->
                  with_prim scope span C.PTailList [ Builder.var span rows ] (fun tail ->
                    match_one head tail (Builder.var span seen)))
              in
              let* at_end =
                let* then_ = k bound in
                Ok (Builder.if_ span (Builder.var span seen) then_ fail)
              in
              Ok (Builder.if_ span is_null at_end nonempty))
          in
          with_prim scope span C.PUnMapData [ mint_term ] (fun converted ->
            Ok
              (Builder.let_ span loop
                 (fix_app span (lambda self (lambda rows (lambda seen body))))
                 (Builder.app span (Builder.var span loop)
                    [ converted; false_term span ])))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (policy in, mint in)"
           name)

(* An integer operand: a bound integer variable or an integer literal.
   The checker pins comparison operands integer; anything else refuses. *)
let int_operand scope (span : Builder.span) (loc : Syntax.span) bound
    (operand : T.call_arg) : (C.term, error) result =
  let* rep, term = arg_term scope span loc bound operand in
  if rep <> RInt then
    lower_error loc "cannot lower: comparison operand is not an integer"
  else Ok term

(* EP-F1 M3: integer addition and subtraction. Operands are bound
   integers or integer literals; the result unifies as an integer. *)
let lower_int_add scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) op k =
  let integers =
    List.for_all
      (fun (typ, _mode) -> Locked_core.ltyp_equal typ Locked_core.LInteger)
      signature.Locked_core.sargs
  in
  match args with
  | [ left; right; result ] when integers ->
      let* left_term = int_operand scope span loc bound left in
      let* right_term = int_operand scope span loc bound right in
      with_prim scope span op [ left_term; right_term ] (fun total ->
          out_unify scope ~mode span loc bound result RInt total k)
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs (integer in, integer in, integer out)"
           name)

(* EP-F1 M3: the `current_context` builtin binds the validator's own
   ScriptContext argument. *)
let lower_current_context scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span)
    bound name args k =
  match args with
  | [ ctx_arg ] ->
      out_unify scope ~mode span loc bound ctx_arg RData
        (Builder.var span context_var) k
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: primitive `%s/1` takes one argument" name)

(* EP-F1 M3: the `data_constr_tag` builtin reads a Constr tag. The data
   argument is Data whose kind the program did not choose; a
   non-constructor fails the goal. The tag comes out of `unConstrData`
   an integer already; no second decode. *)
let lower_data_constr_tag scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span)
    bound name args (signature : Locked_core.signature) k =
  let tag_is_integer =
    match signature.Locked_core.sargs with
    | [ (_, Locked_core.LIn); (tag, Locked_core.LOut) ] ->
        Locked_core.ltyp_equal tag Locked_core.LInteger
    | _ -> false
  in
  match args with
  | [ data_arg; tag_arg ] when tag_is_integer ->
      let* rep, data_term = arg_term scope span loc bound data_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` reads a Data value" name)
      else
        expect_constructor scope span mode data_term (fun () ->
            with_prim scope span C.PUnConstrData [ data_term ] (fun pair ->
                with_prim scope span C.PFstPair [ pair ] (fun tag_term ->
                    out_unify scope ~mode span loc bound tag_arg RInt tag_term k)))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (data in, integer out)" name)

(* EP-F1 M3: the `bytes_identity` builtin retypes a byte string
   across the nominal bytes scalars (a minting policy is its own
   script hash). Both sides are bytes; anything else refuses. *)
let lower_bytes_identity scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let both_bytes =
    match signature.Locked_core.sargs with
    | [ (_, Locked_core.LIn); (_, Locked_core.LOut) ] ->
        List.for_all
          (fun (typ, _mode) -> rep_of_typ scope.env typ = RBytes)
          signature.Locked_core.sargs
    | _ -> false
  in
  match args with
  | [ in_arg; out_arg ] when both_bytes ->
      let* rep, term = arg_term scope span loc bound in_arg in
      if rep <> RBytes then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` retypes a byte string" name)
      else out_unify scope ~mode span loc bound out_arg RBytes term k
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (bytes in, bytes out)" name)

(* EP-F1 M3: validate a `map_lookup` call (the key is bound: a
   lookup, not an enumeration). Each spine walks the pairs with its
   own row; a missing key or a malformed pair fails closed. *)
let map_lookup_args scope (span : Builder.span) (loc : Syntax.span) bound name
    args (signature : Locked_core.signature) =
  match (args, signature.Locked_core.sargs) with
  | ( [ map_arg; key_arg; val_arg ],
      [ (_, Locked_core.LIn); (key_typ, Locked_core.LIn); (val_typ, Locked_core.LOut) ] )
    ->
      let* rep, map_term = arg_term scope span loc bound map_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` reads a Data map" name)
      else
        let key_rep = rep_of_typ scope.env key_typ in
        let val_rep = rep_of_typ scope.env val_typ in
        let* key_arep, key_term = arg_term scope span loc bound key_arg in
        if key_arep <> key_rep then
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` key has the wrong shape" name)
        else Ok (map_term, key_rep, key_term, val_rep, val_arg)
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs (map in, key in, value out)" name)

(* EP-F1 M3: the `data_constr_field` builtin reads the field at a
   bound index off a Constr Data value, decoding it to the declared
   value type. A non-constructor is a plain failure of the goal. A
   negative index or an index past the last field fails the same way.
   The selected field is user-chosen Data. A fold, a count, a sum, or
   a negation (which counts) tests that field's kind before the unwrap.
   The wrong kind is the mode's ordinary failure, not a builtin fault.
   A boolean goal already tests the kind in [decode_to]. *)
let lower_data_constr_field scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound name args
    (signature : Locked_core.signature) k =
  let shape_ok =
    match signature.Locked_core.sargs with
    | [ (_, Locked_core.LIn); (index_typ, Locked_core.LIn); (_, Locked_core.LOut) ]
      ->
        Locked_core.ltyp_equal index_typ Locked_core.LInteger
    | _ -> false
  in
  match args with
  | [ data_arg; index_arg; val_arg ] when shape_ok -> (
      let* rep, data_term = arg_term scope span loc bound data_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` reads a Data value" name)
      else
        let* index_rep, index_term = arg_term scope span loc bound index_arg in
        if index_rep <> RInt then
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` index is not an integer" name)
        else
          let val_typ =
            match signature.Locked_core.sargs with
            | [ _; _; (typ, _) ] -> typ
            | _ -> Locked_core.LInteger
          in
          let val_rep = rep_of_typ scope.env val_typ in
          let fail = fail_term mode span in
          let loop = fresh scope "loop" in
          let self = fresh scope "self" in
          let rest = fresh scope "rest" in
          let count = fresh scope "n" in
          let* body =
            with_prim scope span C.PNullList [ Builder.var span rest ] (fun is_null ->
                let* nonempty =
                  with_prim scope span C.PEq
                    [ Builder.var span count; Builder.integer span Z.zero ]
                    (fun is_zero ->
                      let* at_field =
                        with_prim scope span C.PHeadList [ Builder.var span rest ]
                          (fun field ->
                            let use value =
                              out_unify scope ~mode span loc bound val_arg
                                val_rep value k
                            in
                            match mode with
                            | Bool -> decode_to scope ~mode span val_rep field use
                            | Fold _ | Count _ -> (
                                match val_rep with
                                | RInt ->
                                    expect_data_tag scope span mode field
                                      data_tag_int (fun _ ->
                                        decode_unchecked scope span val_rep field
                                          use)
                                | RBytes ->
                                    expect_data_tag scope span mode field
                                      data_tag_bytes (fun _ ->
                                        decode_unchecked scope span val_rep field
                                          use)
                                | RData ->
                                    decode_unchecked scope span val_rep field use))
                      in
                      let* past_field =
                        with_prim scope span C.PLt
                          [ Builder.integer span Z.zero; Builder.var span count ]
                          (fun positive ->
                            let* recurse =
                              with_prim scope span C.PTailList
                                [ Builder.var span rest ] (fun tail ->
                                with_prim scope span C.PSub
                                  [ Builder.var span count;
                                    Builder.integer span Z.one ]
                                  (fun decremented ->
                                    Ok
                                      (Builder.app span (C.TVar self)
                                         [ tail; decremented ])))
                            in
                            Ok (Builder.if_ span positive recurse fail))
                      in
                      Ok (Builder.if_ span is_zero at_field past_field))
                in
                Ok (Builder.if_ span is_null fail nonempty))
          in
          expect_constructor scope span mode data_term (fun () ->
              with_prim scope span C.PUnConstrData [ data_term ] (fun pair ->
                  with_prim scope span C.PSndPair [ pair ] (fun fields ->
                      Ok
                        (Builder.let_ span loop
                           (fix_app span
                              (lambda self (lambda rest (lambda count body))))
                           (Builder.app span (Builder.var span loop)
                              [ fields; index_term ]))))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs (data in, integer in, value out)"
           name)

let lower_compare scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span) bound
    (left : T.call_arg) op (right : T.call_arg) k =
  let* left_term = int_operand scope span loc bound left in
  let* right_term = int_operand scope span loc bound right in
  (* PLte/PLt only: `>=` is right<=left, `>` is right<left. *)
  let op, args =
    match op with
    | `Ge -> (C.PLte, [ right_term; left_term ])
    | `Gt -> (C.PLt, [ right_term; left_term ])
    | `Le -> (C.PLte, [ left_term; right_term ])
  in
  with_prim scope span op args (fun holds ->
      let* then_ = k bound in
      Ok (Builder.if_ span holds then_ (fail_term mode span)))
(* EP-F1 M3: the redeemer and minting lowerings moved into library
   clauses; the M2 arms are deleted. (The M2 redeemer arm decoded the
   tag twice — `unIData` over the integer `unConstrData` already
   returns. It never evaluated, so the bug was dormant; the primitive
   does not repeat it.) *)

(* {1 Helpers} *)

(* A unification entity: a source variable or a ground literal. *)
type entity =
  | EVar of string
  | ELit of T.call_arg

let entity_of_actual (loc : Syntax.span) (actual : T.call_arg) :
    (entity, error) result =
  match actual with
  | T.A_var name -> Ok (EVar name)
  | T.A_int _ | T.A_string _ | T.A_pkh _ -> Ok (ELit actual)
  | T.A_atom value ->
      lower_error loc
        (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)

let term_of_literal _scope (span : Builder.span) (loc : Syntax.span)
    (literal : T.call_arg) : (rep * C.term, error) result =
  match literal with
  | T.A_int value -> Ok (RInt, Builder.integer span value)
  | T.A_string value ->
      Ok (RBytes, Builder.value span (C.VByteString (Bytes.of_string value)))
  | T.A_pkh value -> (
      match hex_to_bytes value with
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` is not a 56-hex key literal" value)
      | Some bytes -> Ok (RBytes, Builder.value span (C.VByteString bytes)))
  | T.A_var _ | T.A_atom _ ->
      lower_error loc "cannot lower: not a ground literal"

(* G6 (lane 91): the `Left = Right` equality goal. One side may be an
   unbound variable, which the goal binds (Out discipline, via
   [out_unify]); both sides bound test through the rep primop ([if_eq]
   picks PEq/PEqualsByteString). A Data side against a bytes side
   unwraps with unBData first — a non-bytes Data faults in the builtin
   fail-closed, the same fault the older route raises (G1: straight
   unBData, no kind probe). Atoms and impossible shapes were refused at
   check time (E3009/E3010) or defer here (E3103, as in G5). A pkh
   literal side lowers to its key bytes: a literal actual is a bound
   value, so `K = <key>` binds K to that key (r21 N4). *)
let lower_equal scope ?(mode = Bool) (span : Builder.span) (loc : Syntax.span) bound
    (left : T.call_arg) (right : T.call_arg) k =
  let atom arg =
    match arg with
    | T.A_atom value -> Some value
    | _ -> None
  in
  match (atom left, atom right) with
  | Some value, _ | _, Some value ->
      lower_error loc
        (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
  | None, None -> (
      let ground arg =
        match arg with
        | T.A_var name -> (
            match resolve_binding bound name with
            | Some resolved -> Ok resolved
            | None ->
                (* Lane 94 r22 (review r20 N3): print the source
                   spelling (e.g. the body local behind a freshened
                   name), never an internal name, at the `=` span. *)
                let shown, _ = display_var scope name loc in
                lower_error loc
                  (Printf.sprintf "cannot lower: `%s` is not bound before this goal" shown))
        | T.A_int _ | T.A_string _ | T.A_pkh _ -> term_of_literal scope span loc arg
        | T.A_atom value ->
            (* Unreachable: the atom arm above refuses atoms before
               [ground] runs. A located error keeps the shape
               crash-free under future callers (r21 N4). *)
            lower_error loc
              (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
      in
      let is_free arg =
        match arg with
        | T.A_var name -> (
            match resolve_binding bound name with None -> true | Some _ -> false)
        | _ -> false
      in
      (* F16 (lane 94 r16): a both-free `=` refuses here (r14 behaviour):
         `ground` fails located (`CLOG-E3103`, naming the unbound side)
         because neither side has a value yet. The r15 alias arm is gone:
         aliasing let an aggregate or negation run over a still-unbound
         variable and then read it back through the alias, assigning two
         goal orders of one clause different verdicts. Goal order stays
         declarative at check time (the F15 fixpoint in check_head_range
         admits `M = N, N = 5` whatever the order); at lowering the body
         runs left to right, so a both-free `=` needs a caller-bound
         side, and a free caller refuses located `CLOG-E3103` at the `=`
         (F17: the r16 positional check at the consumer is deleted; it
         refused bound callers that main compiles with correct values). *)
      match (is_free left, is_free right) with
      | true, _ -> (
          let* rep, term = ground right in
          out_unify scope ~mode span loc bound left rep term k)
      | _, true -> (
          let* rep, term = ground left in
          out_unify scope ~mode span loc bound right rep term k)
      | false, false -> (
          let* left_rep, left_term = ground left in
          let* right_rep, right_term = ground right in
          let test rep lterm rterm =
            let* then_ = k bound in
            if_eq scope span rep lterm rterm ~then_
              ~else_:(fail_term mode span)
          in
          match (left_rep, right_rep) with
          | (RBytes, RBytes) | (RInt, RInt) -> test left_rep left_term right_term
          | RData, RBytes ->
              with_prim scope span C.PUnBData [ left_term ] (fun raw ->
                  test RBytes raw right_term)
          | RBytes, RData ->
              with_prim scope span C.PUnBData [ right_term ] (fun raw ->
                  test RBytes left_term raw)
          | _ ->
              lower_error loc
                "cannot lower: equality needs one rep (the checker refuses cross-rep pairs)"))

(* R4-P1 (CLG-28, lane 91 r9): lower a deployment-fact call. The value
   is the program's leading binder for the parameter (Data); the
   declared `:- argument` type, if any, decodes it once here (integer
   via unIData, bytes via unBData — a wrong-shaped sidecar value faults
   fail-closed, like the readers' own decodes), and the single actual
   unifies against the decoded value (an unbound variable binds, a bound
   variable or ground literal tests). The parser's unary law keeps every
   param call single-argument. Mode-polymorphic: the Bool spine and the
   fold spine share this helper. *)
let lower_param_call scope ?(mode = Bool) (span : Builder.span)
    (loc : Syntax.span) bound (name : string) (binder : string)
    (value_type : Locked_core.ltyp option) (args : T.call_arg list)
    (k : bound -> (C.term, error) result) =
  let data_value = Builder.var span binder in
  let with_decoded (f : rep -> C.term -> (C.term, error) result) =
    match value_type with
    | None -> f RData data_value
    | Some typ -> (
        match rep_of_typ scope.env typ with
        | RData -> f RData data_value
        | RInt ->
            with_prim scope span C.PUnIData [ data_value ] (fun decoded -> f RInt decoded)
        | RBytes ->
            with_prim scope span C.PUnBData [ data_value ] (fun decoded -> f RBytes decoded))
  in
  let test_ground rep decoded datum =
    let* then_ = k bound in
    if_eq scope span rep decoded datum ~then_ ~else_:(fail_term mode span)
  in
  match args with
  | [ actual ] -> (
      match actual with
      | T.A_var _ ->
          with_decoded (fun rep decoded ->
              out_unify scope ~mode span loc bound actual rep decoded k)
      | T.A_int literal ->
          with_decoded (fun rep decoded ->
              match rep with
              | RInt -> test_ground RInt decoded (Builder.integer span literal)
              | RData ->
                  with_prim scope span C.PIData [ Builder.integer span literal ]
                    (fun datum -> test_ground RData decoded datum)
              | RBytes ->
                  lower_error loc
                    (Printf.sprintf
                       "cannot lower: integer literal against deployment fact `%s` of non-integer type"
                       name))
      | T.A_string literal ->
          with_decoded (fun rep decoded ->
              match rep with
              | RBytes ->
                  test_ground RBytes decoded
                    (Builder.value span (C.VByteString (Bytes.of_string literal)))
              | RData ->
                  with_prim scope span C.PBData
                    [ Builder.value span (C.VByteString (Bytes.of_string literal)) ]
                    (fun datum -> test_ground RData decoded datum)
              | RInt ->
                  lower_error loc
                    (Printf.sprintf
                       "cannot lower: string literal against deployment fact `%s` of non-bytes type"
                       name))
      | T.A_pkh literal -> (
          match hex_to_bytes literal with
          | None ->
              lower_error loc
                (Printf.sprintf
                   "cannot lower: `%s` is not a 56-hex key literal" literal)
          | Some bytes ->
              with_decoded (fun rep decoded ->
                  match rep with
                  | RBytes ->
                      test_ground RBytes decoded
                        (Builder.value span (C.VByteString bytes))
                  | RData ->
                      with_prim scope span C.PBData
                        [ Builder.value span (C.VByteString bytes) ]
                        (fun datum -> test_ground RData decoded datum)
                  | RInt ->
                      lower_error loc
                        (Printf.sprintf
                           "cannot lower: key literal against deployment fact `%s` of non-bytes type"
                           name)))
      | T.A_atom value ->
          lower_error loc
            (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: deployment fact `%s` takes exactly one argument" name)

(* All variable names read or written by these goals. *)
let vars_in_goals (goals : T.goal list) : string list =
  let seen = Hashtbl.create 16 in
  let add_arg = function
    | T.A_var name -> Hashtbl.replace seen name ()
    | T.A_int _ | T.A_string _ | T.A_atom _ | T.A_pkh _ -> ()
  in
  let rec add_goal = function
    | T.G_call { args; _ } -> List.iter add_arg args
    | T.G_compare { left; right; _ } ->
        add_arg left;
        add_arg right
    | T.G_equal { left; right; _ } ->
        add_arg left;
        add_arg right
    | T.G_aggregate { inner; value; result; _ } ->
        add_goal inner;
        (match value with Some value -> add_arg value | None -> ());
        Hashtbl.replace seen result ()
    | T.G_not { inner; _ } -> add_goal inner
  in
  List.iter add_goal goals;
  Hashtbl.fold (fun name () acc -> name :: acc) seen []

(* All variable names bound inside these head patterns. *)
let vars_in_pattern (pattern : T.pattern) : string list =
  let rec collect acc = function
    | T.P_var { name; _ } -> name :: acc
    | T.P_constr { fields; _ } | T.P_unresolved { fields; _ } ->
        List.fold_left collect acc fields
    | T.P_ignore | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _ -> acc
  in
  collect [] pattern

(* Rewrite a head pattern under the inline renaming: variables become
   their freshened names or actuals, literals stay. A variable the
   substitution maps to a literal becomes that literal pattern. *)
let rec rewrite_pattern (rename : T.call_arg StringMap.t) (pattern : T.pattern) :
    T.pattern =
  match pattern with
  | T.P_var { name; typ; span } -> (
      match StringMap.find_opt name rename with
      | None -> pattern
      | Some (T.A_var replacement) -> T.P_var { name = replacement; typ; span }
      | Some (T.A_int value) -> T.P_int { value; span }
      | Some (T.A_string value) -> T.P_string { value; span }
      | Some (T.A_pkh value) -> T.P_pkh { value; span }
      | Some (T.A_atom value) -> T.P_atom { value; span })
  | T.P_constr { ctor; index; type_head; fields; span } ->
      T.P_constr
        { ctor; index; type_head;
          fields = List.map (rewrite_pattern rename) fields;
          span;
        }
  | T.P_unresolved { ctor; fields; span } ->
      T.P_unresolved
        { ctor; fields = List.map (rewrite_pattern rename) fields; span }
  | T.P_ignore | T.P_int _ | T.P_string _ | T.P_atom _ | T.P_pkh _ -> pattern

let rewrite_arg (rename : T.call_arg StringMap.t) (argument : T.call_arg) :
    T.call_arg =
  match argument with
  | T.A_var name -> (
      match StringMap.find_opt name rename with
      | Some replacement -> replacement
      | None -> argument)
  | T.A_int _ | T.A_string _ | T.A_atom _ | T.A_pkh _ -> argument

(* Lane 94 r18 (ADDENDUM 11): rename the recorded variable-occurrence
   spans alongside the goal. A variable the rename maps to a literal
   (an aggregate result tested by suffix) drops out; anything unmapped
   keeps its name. *)
let rewrite_var_spans (rename : T.call_arg StringMap.t)
    (var_spans : T.var_span list) : T.var_span list =
  List.filter_map
    (fun (entry : T.var_span) ->
      match StringMap.find_opt entry.current rename with
      | None -> Some entry
      | Some (T.A_var renamed) -> Some { entry with current = renamed }
      | Some _ -> None)
    var_spans

let rec rewrite_goal (rename : T.call_arg StringMap.t) (goal : T.goal) : T.goal =
  match goal with
  | T.G_call call ->
      T.G_call { call with args = List.map (rewrite_arg rename) call.args }
  | T.G_compare comparison ->
      T.G_compare
        { comparison with
          left = rewrite_arg rename comparison.left;
          right = rewrite_arg rename comparison.right;
        }
  | T.G_equal equal ->
      T.G_equal
        { equal with
          left = rewrite_arg rename equal.left;
          right = rewrite_arg rename equal.right;
        }
  | T.G_aggregate aggregate -> (
      let inner = rewrite_goal rename aggregate.inner in
      let value = Option.map (rewrite_arg rename) aggregate.value in
      match StringMap.find_opt aggregate.result rename with
      | None -> T.G_aggregate { aggregate with inner; value; var_spans = rewrite_var_spans rename aggregate.var_spans }
      | Some (T.A_var name) -> T.G_aggregate { aggregate with inner; value; var_spans = rewrite_var_spans rename aggregate.var_spans; result = name }
      | Some _ ->
          (* A literal substitute for an aggregate result is handled by
             the caller with a suffix test; the rewrite keeps the name
             and the caller freshenes it first. *)
          T.G_aggregate { aggregate with inner; value; var_spans = rewrite_var_spans rename aggregate.var_spans })
  | T.G_not negation ->
      T.G_not
        {
          negation with
          inner = rewrite_goal rename negation.inner;
          var_spans = rewrite_var_spans rename negation.var_spans;
        }

(* Lane 94 r18 (ADDENDUM 11, user decision 2026-11-23; review r16 N1):
   an aggregate grouping variable or negation argument that is shared
   with the rest of the clause must already be bound at that goal. A
   variable bound only by a LATER goal is a located `CLOG-E3103`
   naming the variable, the aggregate/negation, and the later binding
   goal, with the fix suggestion.

   The check runs at lowering (not at check time) because it is
   caller-sensitive: a declared Out head variable counts as bound at
   check time, but a caller may pass an unbound actual, in which case
   the variable is genuinely unbound at the goal; a bound caller keeps
   compiling with the per-key value. Variables that occur only inside
   the aggregate/negation are local and unaffected, as are wildcards
   (each `_` occurrence is distinct). *)
type grouped_kind = [ `Count | `Sum | `Not ]

let arg_mentions name = function
  | T.A_var other -> String.equal name other
  | T.A_int _ | T.A_string _ | T.A_atom _ | T.A_pkh _ -> false

let rec goal_mentions goal name =
  match goal with
  | T.G_call { args; _ } -> List.exists (arg_mentions name) args
  | T.G_compare { left; right; _ } ->
      arg_mentions name left || arg_mentions name right
  | T.G_equal { left; right; _ } ->
      arg_mentions name left || arg_mentions name right
  | T.G_aggregate aggregate ->
      goal_mentions aggregate.inner name
      || (match aggregate.value with
         | Some value -> arg_mentions name value
         | None -> false)
      || String.equal aggregate.result name
  | T.G_not negation -> goal_mentions negation.inner name

(* A later goal that can bind the variable: a positive call with the
   variable at an Out position (declared/imported signatures;
   defined helpers and deployment facts bind every position), an
   equality mentioning it, or an aggregate producing it. Comparisons
   and negations bind nothing. *)
let binds name goal =
  match goal with
  | T.G_call { args; kind; _ } -> (
      if not (goal_mentions goal name) then false
      else
        match kind with
        | T.K_imported signature | T.K_declared signature -> (
            try
              List.exists2
                (fun arg (_, mode) ->
                  arg_mentions name arg && mode = Locked_core.LOut)
                args signature.Locked_core.sargs
            with Invalid_argument _ -> true)
        | T.K_defined | T.K_param _ -> true)
  | T.G_equal _ -> goal_mentions goal name
  | T.G_aggregate aggregate -> String.equal aggregate.result name
  | T.G_compare _ | T.G_not _ -> false

(* Lane 94 r20 (review r18 N2): only a goal that binds the variable is
   ever named as the later binder. A comparison or a negation never
   binds, so those arms are unreachable: [binds] is structurally false
   for them. *)
let render_binder = function
  | T.G_call { name; arity; _ } -> Printf.sprintf "%s/%d" name arity
  | T.G_equal _ -> "=/2"
  | T.G_aggregate aggregate ->
      aggregate.aggregate ^ if String.equal aggregate.aggregate "sum" then "/3" else "/2"
  | T.G_not _ | T.G_compare _ -> assert false

let check_grouping_bound bound ~(kind : grouped_kind) ~(inner : T.goal)
    ~(var_spans : T.var_span list) ~(rest : T.goal list) :
    (unit, error) result =
  let agg_name, noun =
    match kind with
    | `Count -> ("count/2", "the aggregate")
    | `Sum -> ("sum/3", "the aggregate")
    | `Not -> ("not/1", "the negation")
  in
  match inner with
  | T.G_call { args; span = inner_span; _ } ->
      let inputs =
        List.filter_map
          (function
            | T.A_var name when not (String.equal name "_") -> Some name
            | _ -> None)
          args
      in
      let seen = Hashtbl.create 8 in
      let rec loop = function
        | [] -> Ok ()
        | name :: names ->
            if Hashtbl.mem seen name then loop names
            else (
              Hashtbl.replace seen name ();
              if
                List.exists (fun goal -> goal_mentions goal name) rest
                && Option.is_none (resolve_binding bound name)
              then
                (* Lane 94 r20 (review r18 B2, controller ruling): a
                   variable shared with later goals but never bound by
                   any positive goal keeps main's behaviour (each
                   aggregate reads it as local to its inner goal, the
                   Prolog aggregate_all reading). Refuse only when a
                   later goal actually binds the variable; a diagnostic
                   must never name a goal that does not bind it. *)
                match List.find_opt (binds name) rest with
                | None -> loop names
                | Some goal -> (
                    let binder = render_binder goal in
                    let source, var_span =
                      match
                        List.find_opt
                          (fun (entry : T.var_span) ->
                            String.equal entry.current name)
                          var_spans
                      with
                      | Some entry -> (entry.source, entry.span)
                      | None -> (name, inner_span)
                    in
                    let message =
                      match kind with
                      | `Not ->
                          Printf.sprintf
                            "`%s` is used by negation `%s` here but bound only later by `%s`; \
                             move the binding goal before the negation"
                            source agg_name binder
                      | _ ->
                          Printf.sprintf
                            "`%s` is grouped by `%s` here but bound only later by `%s`; \
                             move the binding goal before %s"
                            source agg_name binder noun
                    in
                    lower_error var_span message)
              else loop names)
      in
      loop inputs
  | _ -> Ok ()

(* Lane 94 r20 (review r18 B1, ADDENDUM 11 + 12(1)): an In-declared (or
   undeclared) callee head variable that receives an actual which is
   unbound at that call in the caller must not compile silently. The
   inlined-body check ([check_grouping_bound]) cannot see the caller's
   later goals, so a call site needs its own check: when the callee
   reads the formal at an aggregate/negation input while the formal is
   still unbound in the callee, and the caller binds the actual only
   with a LATER goal, goal order silently changes the meaning and the
   call refuses with located `CLOG-E3103` naming the variable and the
   later binding goal, with the fix text.

   A formal "reads" an aggregate/negation input when it occurs in the
   inner goal's arguments (the same input notion as
   [check_grouping_bound]; an aggregate result binds instead) or when
   it flows, still unbound, into another callee's reading position
   (intermediate callers: the binder may live in an outer caller). A
   callee that binds the formal itself before the reading goal (a
   producer-first clause) is order-independent and stays silent. The
   walk below simulates each callee body from an empty binding set with
   the same [binds] discipline, so self-binding callees never seed or
   propagate. The analysis is entry-independent (a bound actual never
   fires; an unbound actual starts unbound) and pure: it allocates no
   fresh names and mutates no lowering state, so compiling programs
   lower to identical terms. *)

(* A clause's head formals: position -> variable name for [P_var]
   heads; anything else receives no readable variable. *)
let head_formals (clause : T.clause) : string option list =
  List.map
    (function
      | T.P_var { name; _ } -> Some name
      | _ -> None)
    clause.T.head

(* The reading positions of one goal: the named inner-goal arguments
   of [count]/[sum] and [not], with the consumer label. Anything else
   (including an unknown aggregate, which the lowerer refuses) reads
   nothing here. *)
let reading_inputs_of_goal (goal : T.goal) : (T.call_arg list * string) option =
  match goal with
  | T.G_aggregate { aggregate = "count"; inner = T.G_call { args; _ }; _ } ->
      Some (args, "count/2")
  | T.G_aggregate { aggregate = "sum"; inner = T.G_call { args; _ }; _ } ->
      Some (args, "sum/3")
  | T.G_not { inner = T.G_call { args; _ }; _ } -> Some (args, "not/1")
  | _ -> None

let compute_sensitivity
    (helpers : ((string * int) * T.clause list) list)
    (libraries : ((string * int) * T.clause list) list) : call_sensitivity =
  (* Keys are tagged by namespace so a user helper never shares a
     reading position with a same-named library relation. *)
  let direct = ref [] in
  let edges = ref [] in
  let repeat = ref [] in
  let alias_direct_tbl = ref [] in
  let note_direct key consumer binder owner formal =
    if not (List.exists (fun (known, _) -> known = key) !direct) then
      direct := !direct @ [ (key, (consumer, binder, owner, formal)) ]
  in
  let note_alias_direct key =
    if not (List.mem key !alias_direct_tbl) then
      alias_direct_tbl := !alias_direct_tbl @ [ key ]
  in
  let note_repeat key idxs =
    let prev =
      match List.assoc_opt key !repeat with Some prev -> prev | None -> []
    in
    let merged = List.sort_uniq compare (prev @ idxs) in
    repeat := (key, merged) :: List.filter (fun (known, _) -> known <> key) !repeat
  in
  (* The callee's own later binder for [var]: the first goal after
     [from_idx] that binds it, rendered (e.g. `=/2`), or [None] when
     no later goal binds it (the never-bound exception or a binder the
     caller supplies). *)
  let binder_after body var from_idx =
    let rec drop n goals =
      match goals with
      | [] -> []
      | _ :: rest when n > 0 -> drop (n - 1) rest
      | keep -> keep
    in
    match List.find_opt (binds var) (drop (from_idx + 1) body) with
    | None -> None
    | Some goal -> Some (render_binder goal)
  in
  let walk namespace (name, arity) (clause : T.clause) =
    let formals = head_formals clause in
    let formal_names = List.filter_map (fun formal -> formal) formals in
    let formal_idx var =
      let rec go idx = function
        | [] -> None
        | Some formal :: _ when String.equal formal var -> Some idx
        | _ :: rest -> go (idx + 1) rest
      in
      go 0 formals
    in
    (* Lane 94 r22 (review r20 N1): formal indexes whose head variable
       repeats in this head (e.g. `p2(K, K)`): actuals at those
       positions alias at entry, so the call binds them through one
       another. Unioned per predicate below. *)
    let repeat_idxs =
      List.filter_map
        (fun (idx, formal) ->
          match formal with
          | Some var
            when List.length
                   (List.filter
                      (function Some other -> String.equal other var | None -> false)
                      formals)
                 >= 2 ->
              Some idx
          | _ -> None)
        (List.mapi (fun idx formal -> (idx, formal)) formals)
    in
    (match repeat_idxs with
    | [] -> ()
    | _ -> note_repeat (namespace, name, arity) repeat_idxs);
    let bound = ref Locked_core.StringSet.empty in
    (* Lane 94 r24 (review r22 B1): a caller formal passed as an
       actual twice (or more) within one call goal aliases with
       itself one level down (e.g. `r(W) :- p6(W, W)`): an unbound
       actual at a call to this predicate is bound through that
       self-alias, so the outer call names the in-callee binder. *)
    let note_doubled_formals args =
      List.iter
        (function
          | T.A_var var when not (String.equal var "_") -> (
              let occurrences =
                List.filter
                  (function
                    | T.A_var other -> String.equal other var
                    | _ -> false)
                  args
              in
              if List.length occurrences >= 2 then
                match formal_idx var with
                | Some idx when not (Locked_core.StringSet.mem var !bound) ->
                    note_alias_direct (namespace, name, arity, idx)
                | _ -> ())
          | _ -> ())
        args
    in
    let use_var goal_idx consumer var =
      if not (String.equal var "_") then
        match formal_idx var with
        | Some idx when not (Locked_core.StringSet.mem var !bound) ->
            let binder = binder_after clause.T.body var goal_idx in
            let formal_name = List.nth_opt formals idx |> Option.join in
            note_direct
              (namespace, name, arity, idx)
              consumer binder (Some (name, arity)) formal_name
        | _ -> ()
    in
    List.iteri
      (fun goal_idx goal ->
        (match reading_inputs_of_goal goal with
        | None -> ()
        | Some (args, consumer) ->
            List.iter
              (function
                | T.A_var var -> use_var goal_idx consumer var
                | _ -> ())
              args);
        (match goal with
        | T.G_call { name = callee; arity = callee_arity; args; kind; _ } -> (
            note_doubled_formals args;
            let target =
              match kind with
              | T.K_declared _ | T.K_defined ->
                  (match List.assoc_opt (callee, callee_arity) helpers with
                  | Some _ -> Some `Helpers
                  | None -> None)
              | T.K_imported _ ->
                  (match List.assoc_opt (callee, callee_arity) libraries with
                  | Some _ -> Some `Libraries
                  | None -> None)
              | T.K_param _ -> None
            in
            (match target with
            | None -> ()
            | Some target_namespace ->
                List.iteri
                  (fun position actual ->
                    match actual with
                    | T.A_var var when not (String.equal var "_") -> (
                        match formal_idx var with
                        | Some idx when not (Locked_core.StringSet.mem var !bound) ->
                            edges :=
                              !edges
                              @ [ ( (namespace, name, arity, idx),
                                    (target_namespace, callee, callee_arity, position)
                                  ) ]
                        | _ -> ())
                    | _ -> ())
                  args))
        | _ -> ());
        List.iter
          (fun formal ->
            if binds formal goal then bound := Locked_core.StringSet.add formal !bound)
          formal_names)
      clause.T.body
  in
  List.iter
    (fun (pred, clauses) -> List.iter (walk `Helpers pred) clauses)
    helpers;
  List.iter
    (fun (pred, clauses) -> List.iter (walk `Libraries pred) clauses)
    libraries;
  (* Least fixpoint: a caller formal reading through a callee's
     reading position reads too, with the innermost consumer label
     (first wins; the walk and edge order are deterministic). Lane 94
     r24 (review r22 B1): the in-callee binder, its owner, the alias
     flag and the formal name ride the same edges, so an outer call
     through a helper chain names the true cause (the predicate whose
     body holds the later binder) instead of the caller's later goal.
     The alias flag only ever flips false-to-true and the key set only
     grows, so the loop terminates. *)
  let sens_alias = ref [] in
  let alias_of key =
    List.mem key !alias_direct_tbl
    ||
    (match List.assoc_opt key !sens_alias with Some flag -> flag | None -> false)
  in
  let sens = ref (List.map (fun (key, _) -> key) !direct) in
  List.iter
    (fun key -> sens_alias := (key, List.mem key !alias_direct_tbl) :: !sens_alias)
    !sens;
  let changed = ref true in
  while !changed do
    changed := false;
    List.iter
      (fun (caller, callee) ->
        if List.mem callee !sens then (
          (match List.assoc_opt callee !direct with
          | Some (consumer, binder, owner, formal) ->
              note_direct caller consumer binder owner formal
          | None -> ());
          let want = List.mem caller !alias_direct_tbl || alias_of callee in
          (match List.assoc_opt caller !sens_alias with
          | Some true -> ()
          | _ ->
              sens_alias :=
                (caller, want)
                :: List.filter (fun (known, _) -> known <> caller) !sens_alias;
              if want then changed := true);
          if not (List.mem caller !sens) then (
            sens := !sens @ [ caller ];
            changed := true)))
      !edges
  done;
  let group namespace =
    let grouped = ref [] in
    List.iter
      (fun (key_namespace, name, arity, idx) ->
        if key_namespace = namespace then
          let consumer, binder, owner, formal =
            match List.assoc_opt (namespace, name, arity, idx) !direct with
            | Some quad -> quad
            | None -> assert false
          in
          let key = (name, arity) in
          let positions =
            match List.assoc_opt key !grouped with
            | Some positions -> positions
            | None -> []
          in
          grouped :=
            (key,
             positions
             @ [ { pos = idx;
                   consumer;
                   binder;
                   owner;
                   alias = alias_of (namespace, name, arity, idx);
                   formal;
                 } ])
            :: List.filter (fun (known, _) -> known <> key) !grouped)
      !sens;
    !grouped
  in
  let group_repeat namespace =
    List.filter_map
      (fun ((key_namespace, name, arity), idxs) ->
        if key_namespace = namespace then Some ((name, arity), idxs) else None)
      !repeat
  in
  {
    helper_sens = group `Helpers;
    library_sens = group `Libraries;
    helper_repeat = group_repeat `Helpers;
    library_repeat = group_repeat `Libraries;
  }

(* The call-site half of the B1 check, run wherever the goals after a
   call are in scope (both lowering spines): a reading formal that
   receives an actual which is unbound at the call, while a later goal
   in this caller binds it, refuses with located `CLOG-E3103` naming
   the variable and the later binding goal.

   Lane 94 r22 (review r20 N1): when the same call binds the variable
   through another argument (the variable occurs twice in the call, or
   the callee head repeats the formal), the caller's later goal is not
   the true cause, so the diagnostic names it instead: an unbound
   actual into an `In` position names the `In` violation; otherwise the
   callee's own later binder (the clause-level ADDENDUM 11 rule), with
   a fix that compiles. Lane 94 r22 (review r20 N3): the printed name
   is the source spelling ([display_var]), never an internal fresh
   name. *)
let check_call_order (scope : scope) bound (goal : T.goal)
    (rest : T.goal list) : (unit, error) result =
  match goal with
  | T.G_call { name; arity; args; kind; span } -> (
      let sens_tables = scope.sens in
      let table, repeat =
        match kind with
        | T.K_declared _ | T.K_defined ->
            (sens_tables.helper_sens, sens_tables.helper_repeat)
        | T.K_imported _ -> (sens_tables.library_sens, sens_tables.library_repeat)
        | T.K_param _ -> ([], [])
      in
      let repeat_idxs =
        match List.assoc_opt (name, arity) repeat with
        | Some idxs -> idxs
        | None -> []
      in
      let mode_at idx =
        match kind with
        | T.K_declared signature | T.K_imported signature -> (
            match List.nth_opt signature.Locked_core.sargs idx with
            | Some (_, mode) -> Some mode
            | None -> None)
        | T.K_defined | T.K_param _ -> None
      in
      let indexed_args = List.mapi (fun idx arg -> (idx, arg)) args in
      let repeated_actual idx var =
        List.exists
          (fun (other_idx, arg) ->
            other_idx <> idx
            &&
            match arg with
            | T.A_var other -> String.equal other var
            | _ -> false)
          indexed_args
      in
      match List.assoc_opt (name, arity) table with
      | None -> Ok ()
      | Some positions ->
          let rec loop = function
            | [] -> Ok ()
            | entry :: more -> (
                let idx = entry.pos in
                let consumer = entry.consumer in
                match List.nth_opt args idx with
                | Some (T.A_var var)
                  when (not (String.equal var "_"))
                       && Option.is_none (resolve_binding bound var) -> (
                    match List.find_opt (binds var) rest with
                    | None -> loop more
                    | Some binder_goal ->
                        (* Lane 94 r24 (review r22 N2): a wildcard-derived
                           actual prints the callee formal at the
                           reporting goal span (the position where the
                           user acts) instead of `_` at the outer call
                           span. *)
                        let shown, shown_span =
                          match display_var scope var span with
                          | source, _ when String.equal source "_" -> (
                              ( Option.value entry.formal ~default:source,
                                span ))
                          | named -> named
                        in
                        let aliased =
                          repeated_actual idx var || List.mem idx repeat_idxs
                          || entry.alias
                        in
                        let in_position =
                          match mode_at idx with
                          | Some Locked_core.LIn -> true
                          | _ -> false
                        in
                        let message =
                          if aliased && in_position then
                            (* The decided rule this call breaks is the
                               In-mode rule (check time admits it only
                               through the declared-head
                               approximation): an `In` argument must be
                               bound before the call. *)
                            Printf.sprintf
                              "`%s` enters `%s/%d` at In position %d while unbound; \
                               an `In` argument must be bound before the call \
                               (bind `%s` with a positive goal before the call)"
                              shown name arity (idx + 1) shown
                          else if aliased then
                            match entry.binder with
                            | Some callee_binder ->
                                (* The decided rule this call breaks is
                                   the callee's own clause-level
                                   ADDENDUM 11 order: name it, with a
                                   fix that compiles (moving the
                                   caller's later goal would not
                                   help). Lane 94 r24 (review r22 B1):
                                   through a helper chain the binder
                                   lives in the owner predicate, so the
                                   owner is named instead of the called
                                   predicate (for a direct call the
                                   owner is the callee itself). *)
                                let owner_name, owner_arity =
                                  match entry.owner with
                                  | Some (owner_name, owner_arity) ->
                                      (owner_name, owner_arity)
                                  | None -> (name, arity)
                                in
                                if String.equal consumer "not/1" then
                                  Printf.sprintf
                                    "`%s` is used by negation `%s` in `%s/%d` here but \
                                     `%s/%d` binds it only later by `%s`; bind `%s` \
                                     before the negation in `%s/%d`"
                                    shown consumer name arity owner_name
                                    owner_arity callee_binder shown
                                    owner_name owner_arity
                                else
                                  Printf.sprintf
                                    "`%s` is grouped by `%s` in `%s/%d` here but \
                                     `%s/%d` binds it only later by `%s`; bind `%s` \
                                     before the aggregate in `%s/%d`"
                                    shown consumer name arity owner_name
                                    owner_arity callee_binder shown
                                    owner_name owner_arity
                            | None ->
                                let binder = render_binder binder_goal in
                                if String.equal consumer "not/1" then
                                  Printf.sprintf
                                    "`%s` is used by negation `%s` in `%s/%d` here but bound only later by `%s`; \
                                     move the binding goal before the call"
                                    shown consumer name arity binder
                                else
                                  Printf.sprintf
                                    "`%s` is grouped by `%s` in `%s/%d` here but bound only later by `%s`; \
                                     move the binding goal before the call"
                                    shown consumer name arity binder
                          else
                            let binder = render_binder binder_goal in
                            if String.equal consumer "not/1" then
                              Printf.sprintf
                                "`%s` is used by negation `%s` in `%s/%d` here but bound only later by `%s`; \
                                 move the binding goal before the call"
                                shown consumer name arity binder
                            else
                              Printf.sprintf
                                "`%s` is grouped by `%s` in `%s/%d` here but bound only later by `%s`; \
                                 move the binding goal before the call"
                                shown consumer name arity binder
                        in
                        lower_error shown_span message)
                | _ -> loop more)
          in
          loop positions)
  | _ -> Ok ()

(* Unify two entities, extending the bound map for unbound variables and
   collecting boolean test terms for the rest. [k] receives the extended
   map and the tests to guard the body with. *)
let unify_entities scope (span : Builder.span) (loc : Syntax.span) bound left
    right k =
  let resolve entity =
    match entity with
    | EVar "_" -> Ok (None, None)
    | EVar name -> (
        match resolve_binding bound name with
        | None -> Ok (Some (root_of bound name), None)
        | Some resolved -> Ok (None, Some resolved))
    | ELit literal ->
        let* rep, term = term_of_literal scope span loc literal in
        Ok (None, Some (rep, term))
  in
  let* left_name, left_term = resolve left in
  let* right_name, right_term = resolve right in
  match (left_name, left_term, right_name, right_term) with
  | None, None, _, _ | _, _, None, None ->
      (* A wildcard unifies with anything, binding nothing. *)
      k bound []
  | Some name, None, None, Some (rep, term)
  | None, Some (rep, term), Some name, None ->
      k (bind_name bound name term rep) []
  | Some left, None, Some right, None ->
      if String.equal left right then k bound []
      else
        (* Two unbound variables: alias the second at the first. The
           first Out occurrence grounds the shared slot. *)
        k (StringMap.add right (Alias left) bound) []
  | None, Some (left_rep, left_term), None, Some (right_rep, right_term) ->
      if left_rep <> right_rep then
        lower_error loc "cannot lower: cannot unify values of different shapes"
      else k bound [ (left_rep, left_term, right_term) ]
  | (Some _, None, Some _, Some _) | (Some _, Some _, _, _) | (_, _, Some _, Some _) ->
      (* [resolve] never returns both a name and a term. *)
      assert false

(* {1 Inline prefix} *)

(* ADDENDUM 13(2) (lane 94 r19, review r16 N3): a `_` actual is a fresh
   anonymous variable inside the callee (Datalog/Prolog reading). Freshen
   every `_` actual per call before unifying with the head, so the callee
   body joins on one real variable: without this the formal substitutes
   to literal `_` and each body occurrence freshens independently
   downstream ([out_unify] binds a fresh name per `_`), breaking the join
   (`p(M) :- tx_output(M, 5), tx_output(M, 6)` with `go :- p(_)` wrongly
   accepted wherever no key has both amounts). Each `_` occurrence gets
   its own fresh name, so `p(_, _)` means `p(W1, W2)`, exactly like a named
   fresh variable per position. The fold spine already freshened at its
   call sites ([freshen_wildcards] in locked_fold.ml, now this shared
   helper); the boolean spine ([inline_clause],
   [share_record_alternatives]) did not, which was the unsafe Accept.
   Freshening here, the single choke point for every callee inline
   (Bool, fold, and, through [rewrite_goal]'s [rename], calls under
   negation and aggregate bodies, recursive or not), gives every mode
   and inlining path the joined meaning. *)
let freshen_wildcards scope (loc : Syntax.span) (actuals : T.call_arg list) :
    T.call_arg list =
  List.map
    (function
      | T.A_var "_" ->
          (* Lane 94 r22 (review r20 N3): record the source spelling
             (`_`) with the call span, so a diagnostic over the
             freshened name prints `_` with its span. *)
          let fresh = fresh_src scope "wild" in
          record_src_name scope fresh "_" (Some loc);
          T.A_var fresh
      | actual -> actual)
    actuals

(* The head/actuals work shared by the boolean spine and the fold
   spine: freshening, substitution, the rewritten body, suffix tests
   for aggregate results that substituted to literals, pattern
   destructures, and prefix equality tests. *)
type inline_prefix = {
  rename : T.call_arg StringMap.t;
  renamed : T.goal list;
  suffix : (string * T.call_arg) list;
  patterns : (T.pattern * C.term * bool) list;
  prefix : (rep * C.term * C.term) list;
  bound : bound;
}

let inline_prefix scope (span : Builder.span) (loc : Syntax.span) bound
    (clause : T.clause) actuals : (inline_prefix, error) result =
  (* ADDENDUM 13(2): freshen `_` actuals per call before anything else,
     so every inlining path joins on a real variable. *)
  let actuals = freshen_wildcards scope loc actuals in
  (* Freshen every body and pattern variable that is not a formal. *)
  let formals =
    List.filter_map
      (function T.P_var { name; _ } -> Some name | _ -> None)
      clause.T.head
  in
  let freshen_names =
    vars_in_goals clause.T.body
    @ List.concat_map vars_in_pattern clause.T.head
  in
  let fresh_body =
    List.fold_left
      (fun rename name ->
        if List.mem name formals || String.equal name "_" then rename
        else (
          (* Lane 94 r22 (review r20 N3): record the source spelling
             of the inlined body local, so a diagnostic over the
             freshened name prints the original variable. No span: the
             reporting goal span already covers the occurrence. *)
          let fresh = fresh_src scope "h" in
          record_src_name scope fresh name None;
          StringMap.add name (T.A_var fresh) rename))
      StringMap.empty freshen_names
  in
  (* Unify the head with the actuals: formals substitute, literals
     test-or-bind, patterns destructure a bound scrutinee. *)
  let* subst, bound, prefix, suffix, patterns =
    List.fold_left
      (fun result (formal, actual) ->
        let* subst, bound, prefix, suffix, patterns = result in
        let* actual_entity = entity_of_actual loc actual in
        match formal with
        | T.P_ignore -> Ok (subst, bound, prefix, suffix, patterns)
        | T.P_var { name = formal; _ } -> (
            match StringMap.find_opt formal subst with
            | None ->
                Ok (StringMap.add formal actual_entity subst, bound, prefix, suffix, patterns)
            | Some earlier ->
                let* bound, tests =
                  unify_entities scope span loc bound earlier actual_entity (fun bound tests ->
                      Ok (bound, tests))
                in
                Ok (subst, bound, tests @ prefix, suffix, patterns))
        | T.P_int { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_int value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_string { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_string value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_pkh { value; span = formal_span } ->
            let* bound, tests =
              unify_entities scope span formal_span bound
                (ELit (T.A_pkh value))
                actual_entity
                (fun bound tests -> Ok (bound, tests))
            in
            Ok (subst, bound, tests @ prefix, suffix, patterns)
        | T.P_atom { value; span = formal_span } ->
            lower_error formal_span
              (Printf.sprintf "cannot lower: atom `%s` has no on-chain meaning" value)
        | T.P_constr { ctor; span = formal_span; _ } as formal -> (
            let* scrutinee, user_data =
              match actual_entity with
              | EVar name -> (
                  match resolve_binding bound name with
                  | None ->
                      lower_error formal_span
                        (Printf.sprintf
                           "cannot lower: the `%s` pattern matches `%s`, which the caller has not bound"
                           ctor name)
                  | Some (_rep, term) -> Ok (term, user_data_of bound name))
              | ELit literal ->
                  let* _rep, term = term_of_literal scope span loc literal in
                  Ok (term, false)
            in
            Ok
              ( subst, bound, prefix, suffix,
                (formal, scrutinee, user_data) :: patterns ))
        | T.P_unresolved { ctor; span = formal_span; _ } ->
            lower_error formal_span
              (Printf.sprintf
                 "cannot lower: `%s` is not declared in the resolved schema modules" ctor))
      (Ok (StringMap.empty, bound, [], [], []))
      (List.combine clause.T.head actuals)
  in
  (* Apply the substitution: formals become actuals, other body
     variables their freshened names. A literal substitute for an
     aggregate result becomes a suffix test instead. *)
  let rename =
    StringMap.fold
      (fun formal entity rename ->
        match entity with
        | EVar name -> StringMap.add formal (T.A_var name) rename
        | ELit literal -> StringMap.add formal literal rename)
      subst fresh_body
  in
  let renamed = List.map (rewrite_goal rename) clause.T.body in
  (* Suffix tests: aggregate results that substituted to a literal. *)
  let* renamed, suffix =
    List.fold_left
      (fun result goal ->
        let* goals, suffix = result in
        match goal with
        | T.G_aggregate aggregate -> (
            match StringMap.find_opt aggregate.result rename with
            | Some (T.A_var _) | None ->
                Ok (goal :: goals, suffix)
            | Some literal ->
                let wild = fresh_src scope "agg" in
                Ok
                  ( T.G_aggregate { aggregate with result = wild } :: goals,
                    (wild, literal) :: suffix ))
        | _ -> Ok (goal :: goals, suffix))
      (Ok ([], suffix)) renamed
  in
  Ok
    { rename;
      renamed = List.rev renamed;
      suffix;
      patterns = List.rev patterns;
      prefix;
      bound;
    }

(* Wrap a lowered body in the suffix tests, then the prefix tests. *)
let apply_suffix scope (span : Builder.span) (loc : Syntax.span) mode
    suffix (k : bound -> (C.term, error) result) bound' : (C.term, error) result =
  List.fold_left
    (fun result (name, literal) ->
      let* rest = result in
      let* rep, lit_term = term_of_literal scope span loc literal in
      match resolve_binding bound' name with
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: `%s` is not bound by the aggregate" name)
      | Some (binding_rep, binding_term) ->
          if binding_rep <> rep then
            lower_error loc "cannot lower: aggregate result has the wrong shape"
          else
            if_eq scope span rep binding_term lit_term ~then_:rest
              ~else_:(fail_term mode span))
    (k bound') suffix

let wrap_prefix scope (span : Builder.span) mode prefix body =
  List.fold_left
    (fun result (rep, left, right) ->
      let* rest = result in
      if_eq scope span rep left right ~then_:rest ~else_:(fail_term mode span))
    (Ok body) prefix

(* Lower one goal, then continue. *)
