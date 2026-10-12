(* EP-F1 M2 — general lowering of locked modules to CPS.

   Every clause lowers to a boolean CPS term: a head pattern becomes
   decode-and-check (constructor indices from the declarations, a
   mismatch is false), a semidet goal a test, a goal over a bounded
   collection a membership test when its arguments are bound and a
   bounded search when they are not, and a helper call inlines (there is
   no recursion). Entry clauses disjoin; no entry clause is false
   (the CLG-17(b) reject-all posture).

   Goals the lowerer does not cover refuse with a located CLOG-E3103
   naming the first one; M3 covers the remaining relation families and
   M4 aggregates. *)

module Backend = Cabol_backend
module C = Cabol_cps.Cps_ast
module Builder = Backend.Cps_builder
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
    }
  | Alias of string

module StringMap = Map.Make (String)

type bound = binding StringMap.t

(* Chase aliases. Aliases only ever point at a name that was unbound
   when the alias was recorded, so the chase terminates. *)
let rec resolve_binding bound name =
  match StringMap.find_opt name bound with
  | None -> None
  | Some (Alias target) -> resolve_binding bound target
  | Some (Bound { term; rep }) -> Some (rep, term)

let rec root_of bound name =
  match StringMap.find_opt name bound with
  | Some (Alias target) -> root_of bound target
  | _ -> name

let bind_name bound name term rep =
  StringMap.add (root_of bound name) (Bound { term; rep }) bound

let rep_of_typ (env : Locked_schema.env) = function
  | Locked_core.LInteger -> RInt
  | Locked_core.LString -> RBytes
  (* EP-F1 M3: lists and maps are Data on chain. *)
  | Locked_core.LList _ | Locked_core.LMap _ -> RData
  | Locked_core.LNamed name -> (
      match Locked_schema.find_scalar env name with
      | Some Locked_schema.Scalar_bytes -> RBytes
      | Some Locked_schema.Scalar_integer -> RInt
      | None -> RData)

let string_of_rep = function RInt -> "integer" | RBytes -> "bytes" | RData -> "data"

type scope = {
  mutable counter : int;
  env : Locked_schema.env;
  helpers : ((string * int) * T.clause list) list;
  (* EP-F1 M3: checked library clauses. Imported goals inline from here;
     user helpers never consult it. *)
  libraries : ((string * int) * T.clause list) list;
  filename : string;
}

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
  scope.counter <- scope.counter + 1;
  Printf.sprintf "ll_%s_%d" (sanitize stem) scope.counter

let fresh_src scope stem =
  scope.counter <- scope.counter + 1;
  Printf.sprintf "_ll%s_%d" (sanitize stem) scope.counter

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

(* Decode a Data scrutinee to [rep]. Data that is not of the decoded
   shape fails the builtin and the validator rejects (fail-closed). *)
let decode_to scope (span : Builder.span) rep scrutinee f =
  match rep with
  | RData -> f scrutinee
  | RInt -> with_prim scope span C.PUnIData [ scrutinee ] f
  | RBytes -> with_prim scope span C.PUnBData [ scrutinee ] f

(* Check the scrutinee is [Constr index] with exactly [arity] fields and
   hand the field Datas to [k]; anything else is false. *)
let decode_constr scope (span : Builder.span) ~scrutinee ~index ~arity k =
  let false_ = Builder.bool span false in
  with_prim scope span C.PUnConstrData [ scrutinee ] (fun pair ->
      with_prim scope span C.PFstPair [ pair ] (fun tag ->
          with_prim scope span C.PEq [ tag; Builder.int span index ] (fun tag_ok ->
              let* yes =
                with_prim scope span C.PSndPair [ pair ] (fun fields ->
                    let rec walk n fields acc =
                      if n = 0 then
                        with_prim scope span C.PNullList [ fields ] (fun is_null ->
                            let* yes = k (List.rev acc) in
                            Ok (Builder.if_ span is_null yes false_))
                      else
                        with_prim scope span C.PHeadList [ fields ] (fun head ->
                            with_prim scope span C.PTailList [ fields ] (fun tail ->
                                walk (n - 1) tail (head :: acc)))
                    in
                    walk arity fields [])
              in
              Ok (Builder.if_ span tag_ok yes false_))))

(* EP-F1 M3: context projection moved into library clauses over the
   `current_context` primitive; the M2 field projector is deleted. *)

let false_term (span : Builder.span) = Builder.bool span false
let true_term (span : Builder.span) = Builder.bool span true

(* {1 Unification} *)

(* Bind-or-test a pattern variable against a decoded value: a first
   occurrence binds, a repeated one tests equality. *)
let unify_var scope (span : Builder.span) (loc : Syntax.span) bound name rep value k =
  match resolve_binding bound name with
  | None ->
      let x = fresh scope ("v_" ^ name) in
      let* body = k (bind_name bound name (Builder.var span x) rep) in
      Ok (Builder.let_ span x value body)
  | Some (previous_rep, previous_term) ->
      if previous_rep <> rep then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` holds %s and is unified with %s" name
             (string_of_rep previous_rep) (string_of_rep rep))
      else
        let* then_ = k bound in
        if_eq scope span rep value previous_term ~then_ ~else_:(false_term span)

(* {1 Patterns} *)

let hex_to_bytes = Locked_core.hex_to_bytes

let rec lower_pattern scope (pattern : T.pattern) ~scrutinee bound k =
  match pattern with
  | T.P_ignore -> k bound
  | T.P_var { name = "_"; _ } -> k bound
  | T.P_var { name; typ = None; span } ->
      lower_error span
        (Printf.sprintf
           "cannot lower: variable `%s` has no type (it sits under a shape no resolved module declares)"
           name)
  | T.P_var { name; typ = Some typ; span } ->
      let rep = rep_of_typ scope.env typ in
      let loc = loc_of_span span in
      decode_to scope loc rep scrutinee (fun value ->
          unify_var scope loc span bound name rep value k)
  | T.P_constr { index; fields; span; _ } ->
      let loc = loc_of_span span in
      decode_constr scope loc ~scrutinee ~index ~arity:(List.length fields)
        (fun field_terms ->
          let rec nest bound = function
            | [] -> k bound
            | (field, field_term) :: rest ->
                lower_pattern scope field ~scrutinee:field_term bound (fun bound' ->
                    nest bound' rest)
          in
          nest bound (List.combine fields field_terms))
  | T.P_int { value; span } ->
      let loc = loc_of_span span in
      decode_to scope loc RInt scrutinee (fun decoded ->
          let* then_ = k bound in
          if_eq scope loc RInt decoded (Builder.integer loc value) ~then_
            ~else_:(false_term loc))
  | T.P_string { value; span } ->
      let loc = loc_of_span span in
      decode_to scope loc RBytes scrutinee (fun decoded ->
          let* then_ = k bound in
          if_eq scope loc RBytes decoded
            (Builder.value loc (C.VByteString (Bytes.of_string value)))
            ~then_ ~else_:(false_term loc))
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
          decode_to scope loc RBytes scrutinee (fun decoded ->
              let* then_ = k bound in
              if_eq scope loc RBytes decoded
                (Builder.value loc (C.VByteString bytes))
                ~then_ ~else_:(false_term loc)))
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
let out_unify scope (span : Builder.span) (loc : Syntax.span) bound
    (argument : T.call_arg) rep value k =
  match argument with
  | T.A_var "_" ->
      let wild = fresh_src scope "wild" in
      unify_var scope span loc bound wild rep value k
  | T.A_var name -> unify_var scope span loc bound name rep value k
  | T.A_int literal ->
      if rep <> RInt then
        lower_error loc "cannot lower: integer literal unified with non-integer"
      else
        let* then_ = k bound in
        if_eq scope span RInt value (Builder.integer span literal) ~then_
          ~else_:(false_term span)
  | T.A_string literal ->
      if rep <> RBytes then
        lower_error loc "cannot lower: string literal unified with non-bytes"
      else
        let* then_ = k bound in
        if_eq scope span RBytes value
          (Builder.value span (C.VByteString (Bytes.of_string literal)))
          ~then_ ~else_:(false_term span)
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
              ~then_ ~else_:(false_term span))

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
let walk_list scope (span : Builder.span) elem_rep list_data row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let lst = fresh scope "rows" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span lst ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span lst ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span lst ] (fun tail ->
                  decode_to scope span elem_rep head (fun element ->
                      row element (Builder.app span (C.TVar self) [ tail ]))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  with_prim scope span C.PUnListData [ list_data ] (fun converted ->
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda lst body)))
           (Builder.app span (Builder.var span loop) [ converted ])))

(* Bind-or-test one member position inside a walk row: unbound
   variables bind, bound variables and literals test (a miss tries the
   next row), `_` skips. *)
let bind_or_test_member scope (span : Builder.span) (loc : Syntax.span) bound
    argument rep term ~fail k =
  match argument with
  | T.A_var "_" -> k bound
  | T.A_var name when resolve_binding bound name = None ->
      let x = fresh scope "m" in
      let bound' = bind_name bound name (Builder.var span x) rep in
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
let lower_list_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  match (args, signature.Locked_core.sargs) with
  | ( [ list_arg; elem_arg ],
      [ (_, Locked_core.LIn); (elem_typ, Locked_core.LOut) ] ) ->
      let* rep, list_term = arg_term scope span loc bound list_arg in
      if rep <> RData then
        lower_error loc
          (Printf.sprintf "cannot lower: `%s` walks a Data list" name)
      else
        let elem_rep = rep_of_typ scope.env elem_typ in
        walk_list scope span elem_rep list_term (fun element recurse ->
            bind_or_test_member scope span loc bound elem_arg elem_rep element
              ~fail:recurse (fun bound' ->
              let* rest = k bound' in
              Ok (Builder.if_ span rest (true_term span) recurse)))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs a (collection in, element out) signature"
           name)

(* A bounded walk over a Data-encoded map. The map Data converts to a
   real list of pairs first ([unMapData]); [row] sees each decoded
   key/value and the recurse term; the walk is false past the end. *)
let walk_map scope (span : Builder.span) key_rep val_rep map_data row =
  let loop = fresh scope "loop" in
  let self = fresh scope "self" in
  let pairs = fresh scope "pairs" in
  let* body =
    with_prim scope span C.PNullList [ Builder.var span pairs ] (fun is_null ->
        let* nonempty =
          with_prim scope span C.PHeadList [ Builder.var span pairs ] (fun head ->
              with_prim scope span C.PTailList [ Builder.var span pairs ] (fun tail ->
                  with_prim scope span C.PFstPair [ head ] (fun key_data ->
                      with_prim scope span C.PSndPair [ head ] (fun val_data ->
                          decode_to scope span key_rep key_data (fun key ->
                              decode_to scope span val_rep val_data (fun value ->
                                  row key value
                                    (Builder.app span (C.TVar self) [ tail ])))))))
        in
        Ok (Builder.if_ span is_null (false_term span) nonempty))
  in
  with_prim scope span C.PUnMapData [ map_data ] (fun converted ->
      Ok
        (Builder.let_ span loop
           (fix_app span (lambda self (lambda pairs body)))
           (Builder.app span (Builder.var span loop) [ converted ])))

(* EP-F1 M3: the `map_member` builtin enumerates key/value pairs,
   testing the positions the caller bound. *)
let lower_map_member scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
  match (args, signature.Locked_core.sargs) with
  | ( [ map_arg; key_arg; val_arg ],
      [ (_, Locked_core.LIn); (key_typ, Locked_core.LOut); (val_typ, Locked_core.LOut) ] )
    ->
      let* rep, map_term = arg_term scope span loc bound map_arg in
      if rep <> RData then
        lower_error loc (Printf.sprintf "cannot lower: `%s` walks a Data map" name)
      else
        let key_rep = rep_of_typ scope.env key_typ in
        let val_rep = rep_of_typ scope.env val_typ in
        walk_map scope span key_rep val_rep map_term (fun key_term val_term recurse ->
            bind_or_test_member scope span loc bound key_arg key_rep key_term
              ~fail:recurse (fun bound1 ->
              bind_or_test_member scope span loc bound1 val_arg val_rep val_term
                ~fail:recurse (fun bound2 ->
                let* rest = k bound2 in
                Ok (Builder.if_ span rest (true_term span) recurse))))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs a (map in, key out, value out) signature"
           name)

(* EP-F1 M3: the `bytes_is_empty` builtin succeeds on the empty byte
   string (the Ada currency symbol). *)
let lower_bytes_is_empty scope (span : Builder.span) (loc : Syntax.span) bound
    name args k =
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
            Ok (Builder.if_ span holds then_ (false_term span)))
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: primitive `%s/1` takes one argument" name)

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
let lower_int_add scope (span : Builder.span) (loc : Syntax.span) bound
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
          out_unify scope span loc bound result RInt total k)
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/3` needs (integer in, integer in, integer out)"
           name)

(* EP-F1 M3: the `current_context` builtin binds the validator's own
   ScriptContext argument. *)
let lower_current_context scope (span : Builder.span) (loc : Syntax.span) bound
    name args k =
  match args with
  | [ ctx_arg ] ->
      out_unify scope span loc bound ctx_arg RData
        (Builder.var span context_var) k
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: primitive `%s/1` takes one argument" name)

(* EP-F1 M3: the `data_constr_tag` builtin reads a Constr tag. The data
   argument is Data; the tag unifies as an integer. (The tag comes out
   of `unConstrData` an integer already; no second decode.) *)
let lower_data_constr_tag scope (span : Builder.span) (loc : Syntax.span) bound
    name args (signature : Locked_core.signature) k =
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
        with_prim scope span C.PUnConstrData [ data_term ] (fun pair ->
            with_prim scope span C.PFstPair [ pair ] (fun tag_term ->
                out_unify scope span loc bound tag_arg RInt tag_term k))
  | _ ->
      lower_error loc
        (Printf.sprintf
           "cannot lower: primitive `%s/2` needs (data in, integer out)" name)

let lower_primitive scope (span : Builder.span) (loc : Syntax.span) bound
    (builtin : Locked_primitive.builtin) name arity args
    (signature : Locked_core.signature) k =
  match builtin with
  | Locked_primitive.List_member when arity = 2 ->
      lower_list_member scope span loc bound name args signature k
  | Locked_primitive.Int_add when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PAdd k
  | Locked_primitive.Int_sub when arity = 3 ->
      lower_int_add scope span loc bound name args signature C.PSub k
  | Locked_primitive.Current_context when arity = 1 ->
      lower_current_context scope span loc bound name args k
  | Locked_primitive.Data_constr_tag when arity = 2 ->
      lower_data_constr_tag scope span loc bound name args signature k
  | Locked_primitive.Map_member when arity = 3 ->
      lower_map_member scope span loc bound name args signature k
  | Locked_primitive.Bytes_is_empty when arity = 1 ->
      lower_bytes_is_empty scope span loc bound name args k
  | _ ->
      lower_error loc
        (Printf.sprintf "cannot lower: builtin `%s` lowers with its M3 family"
           (Locked_primitive.to_string builtin))

let lower_compare scope (span : Builder.span) (loc : Syntax.span) bound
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
      Ok (Builder.if_ span holds then_ (false_term span)))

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
    | T.G_aggregate { inner; value; result; _ } ->
        add_goal inner;
        (match value with Some value -> add_arg value | None -> ());
        Hashtbl.replace seen result ()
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
  | T.G_aggregate aggregate -> (
      let inner = rewrite_goal rename aggregate.inner in
      let value = Option.map (rewrite_arg rename) aggregate.value in
      match StringMap.find_opt aggregate.result rename with
      | None -> T.G_aggregate { aggregate with inner; value }
      | Some (T.A_var name) -> T.G_aggregate { aggregate with inner; value; result = name }
      | Some _ ->
          (* A literal substitute for an aggregate result is handled by
             the caller with a suffix test; the rewrite keeps the name
             and the caller freshenes it first. *)
          T.G_aggregate { aggregate with inner; value })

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

(* Lower one goal, then continue. *)
let rec lower_goals scope (goals : T.goal list) bound k =
  match goals with
  | [] -> k bound
  | goal :: rest ->
      lower_goal scope goal bound (fun bound' -> lower_goals scope rest bound' k)

and lower_goal scope (goal : T.goal) bound k =
  match goal with
  | T.G_compare { left; op; right; span } ->
      lower_compare scope (loc_of_span span) span bound left op right k
  | T.G_aggregate { aggregate; span; _ } ->
      lower_error span
        (Printf.sprintf
           "cannot lower: `%s` aggregates lower as folds in milestone M4" aggregate)
  | T.G_call { name; arity; args; kind; span } -> (
      let loc = loc_of_span span in
      match kind with
      | T.K_imported signature ->
          lower_imported scope loc span bound name arity args signature k
      | T.K_declared _ | T.K_defined -> inline_call scope loc span bound name arity args k)

and lower_imported scope (span : Builder.span) (loc : Syntax.span) bound name arity
    args signature k =
  (* EP-F1 M3: an imported goal inlines the library's clauses when the
     relation has them, lowers a declared primitive, and otherwise falls
     back to the per-family arms below while the families move over. *)
  match List.assoc_opt (name, arity) scope.libraries with
  | Some clauses -> inline_clauses scope span loc bound clauses args k
  | None -> (
      match Locked_schema.find_primitive scope.env name with
      | Some builtin -> lower_primitive scope span loc bound builtin name arity args signature k
      | None ->
          lower_error loc
            (Printf.sprintf "cannot lower: goal `%s/%d` lowers with its M3 family"
               name arity))

(* Inline a helper call: freshen the clause, unify the head with the
   actuals, lower the body, and disjoin over the helper's clauses.
   A helper with no clauses has no solutions (false). *)
and inline_call scope (span : Builder.span) (loc : Syntax.span) bound name arity
    actuals k =
  match List.assoc_opt (name, arity) scope.helpers with
  | None -> Ok (false_term span)
  | Some [] -> Ok (false_term span)
  | Some clauses -> inline_clauses scope span loc bound clauses actuals k

and inline_clauses scope (span : Builder.span) (loc : Syntax.span) bound
    (clauses : T.clause list) actuals k =
  let* disjuncts =
    List.fold_left
      (fun result clause ->
        let* collected = result in
        let* disjunct = inline_clause scope span loc bound clause actuals k in
        Ok (disjunct :: collected))
      (Ok []) clauses
  in
  Ok
    (List.fold_left
       (fun otherwise disjunct ->
         Builder.if_ span disjunct (true_term span) otherwise)
       (false_term span) (List.rev disjuncts))

and inline_clause scope (span : Builder.span) (loc : Syntax.span) bound
    (clause : T.clause) actuals k =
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
        else StringMap.add name (T.A_var (fresh_src scope "h")) rename)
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
            let* scrutinee =
              match actual_entity with
              | EVar name -> (
                  match resolve_binding bound name with
                  | None ->
                      lower_error formal_span
                        (Printf.sprintf
                           "cannot lower: the `%s` pattern matches `%s`, which the caller has not bound"
                           ctor name)
                  | Some (_rep, term) -> Ok term)
              | ELit literal ->
                  let* _rep, term = term_of_literal scope span loc literal in
                  Ok term
            in
            Ok (subst, bound, prefix, suffix, (formal, scrutinee) :: patterns))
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
  let renamed = List.rev renamed in
  let k' bound' =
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
                ~else_:(false_term span))
      (k bound') suffix
  in
  (* Destructure the pattern formals outside-in; the body runs with
     every pattern variable bound. *)
  let rec wrap bound = function
    | [] -> lower_goals scope renamed bound k'
    | (formal, scrutinee) :: rest ->
        lower_pattern scope (rewrite_pattern rename formal) ~scrutinee bound
          (fun bound' -> wrap bound' rest)
  in
  let* body = wrap bound (List.rev patterns) in
  List.fold_left
    (fun result (rep, left, right) ->
      let* rest = result in
      if_eq scope span rep left right ~then_:rest ~else_:(false_term span))
    (Ok body) prefix

(* {1 Assembly} *)

(* Lower one entry clause to a boolean term over the context. *)
let lower_entry_clause scope (clause : T.clause) =
  let span = loc_of_span clause.T.span in
  match clause.T.head with
  | [ pattern ] ->
      lower_pattern scope pattern ~scrutinee:(Builder.var span context_var)
        StringMap.empty (fun bound -> lower_goals scope clause.T.body bound (fun _ ->
            Ok (true_term span)))
  | _ -> lower_error clause.T.span "cannot lower: the entry takes one argument"

let backend_purpose (program : T.program) =
  let purposes =
    List.filter_map (fun (clause : T.clause) -> clause.T.purpose) program.T.entry_clauses
  in
  match purposes with
  | [] -> None
  | first :: rest
    when List.for_all
           (fun purpose -> Locked_schema.purpose_equal purpose first)
           rest -> (
      match first with
      | Locked_schema.Purpose_named "minting_script" ->
          Some Cabol_kernel.Script_context.Minting
      | Locked_schema.Purpose_named "spending_script" ->
          Some Cabol_kernel.Script_context.Spending
      | Locked_schema.Purpose_named "rewarding_script" ->
          Some Cabol_kernel.Script_context.Rewarding
      | Locked_schema.Purpose_named "certifying_script" ->
          Some Cabol_kernel.Script_context.Certifying
      | Locked_schema.Purpose_named "voting_script" ->
          Some Cabol_kernel.Script_context.Voting
      | Locked_schema.Purpose_named "proposing_script" ->
          Some Cabol_kernel.Script_context.Proposing
      | Locked_schema.Purpose_named _ | Locked_schema.Purpose_none | Locked_schema.Purpose_any ->
          None)
  | _ -> None

let compile_program ~filename (program : T.program) =
  match program.T.missing_imports with
  | (name, span) :: _ ->
      Error
        { code = "CLOG-E3102";
          span;
          message =
            Printf.sprintf
              "cannot compile: import `%s` resolves to no file (`check` accepts it by inference, but `compile` needs its declarations)"
              name;
        }
  | [] -> (
      let* schema_env =
        match
          Locked_schema.load_env ~importing_file:filename program.T.imports
        with
        | Ok env -> Ok env
        | Error error ->
            Error
              { code = error.Locked_schema.code;
                span = error.Locked_schema.span;
                message = error.Locked_schema.message;
              }
      in
      let scope =
        { counter = 0;
          env = schema_env;
          helpers = program.T.helpers;
          libraries = program.T.libraries;
          filename;
        }
      in
      let* clauses =
        List.fold_left
          (fun result clause ->
            let* collected = result in
            let* lowered = lower_entry_clause scope clause in
            Ok (lowered :: collected))
          (Ok []) program.T.entry_clauses
      in
      let span = Builder.synthetic_span ~filename () in
      let body =
        List.fold_left
          (fun otherwise clause_term ->
            Builder.if_ span clause_term
              (Builder.halt span (Builder.value span C.VUnit))
              otherwise)
          (Builder.error span "rejected")
          (List.rev clauses)
      in
      Ok (Builder.program ~name:program.T.module_name ~params:[ context_var ] ~body ()))

type compiled = {
  program : C.program;
  outcome : Backend.Compile.compile_outcome;
}

let compile ~filename (source : string) =
  let* typed =
    match Locked_surface.check_program_typed ~filename source with
    | Ok typed -> Ok typed
    | Error error ->
        Error
          { code = error.Locked_core.code;
            span = error.Locked_core.span;
            message = error.Locked_core.message;
          }
  in
  let* program = compile_program ~filename typed in
  let open Backend in
  let config =
    { (Backend_config.default ()) with
      language_id = "cardalog";
      language_version = "0.0.0";
      compiler_version = "cardalog-locked-epf1";
      deterministic_seed = "cardalog-locked-epf1-v1";
      emit_source_map = true;
      residual_mode = Some Backend_artifacts.Residual;
    }
  in
  let input : Backend_input.t =
    { program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Backend_input.No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = backend_purpose typed;
      source_map_locs = None;
    }
  in
  let outcome = Compile.compile_from_cps config input in
  match outcome with
  | { Compile.artifacts = Some _; _ } -> Ok { program; outcome }
  | { Compile.artifacts = None; diagnostics } ->
      let message =
        match diagnostics with
        | diagnostic :: _ ->
            Printf.sprintf "backend: %s" (Diagnostic.to_string diagnostic)
        | [] -> "backend rejected the lowered program"
      in
      let span =
        { Syntax.start_pos = { filename; line = 1; column = 1 };
          end_pos = { filename; line = 1; column = 1 };
        }
      in
      Error { code = "CLOG-E3104"; span; message }
