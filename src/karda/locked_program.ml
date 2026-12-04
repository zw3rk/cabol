(* Karda locked surface: the program entry (M4 split).

   Imports, the four-part module form, combinator resolution through the
   library declarations, policy checking, and export registration.
   Checking itself lives in Locked_check; resolution in Locked_resolve. *)
open Locked_ast
open Locked_resolve
open Locked_check
(* The entry applies the combinator's library lambda to the declared type
    and the policy; a projection result is then applied to the script's one
    argument (the raw context). Everything the script checks, reads and
    rejects comes from the library text, inlined by the ordinary M2/M4
    machinery; this function only wires the static arguments. *)
let check_via_library ~ctor_name ~ctor_fields ~noun ~(scope : scope)
    ~(prog : program) ~(policy : lambda) ~(comb_name : string)
    ~(comb_span : S.span) ~(declared : nominal option) :
    checked_stmt list * lexpr option =
  let lib = scope.lib in
  let policy = { policy with lrole = RolePolicy } in
  let lambdas =
    List.map
      (fun (l : lambda) -> if l.lname = policy.lname then policy else l)
      prog.plambdas
    @ lib.Locked_lib.llambdas
  in
  let entry =
    match
      List.find_opt (fun (l : lambda) -> l.lname = comb_name)
        lib.Locked_lib.llambdas
    with
    | Some l -> l
    | None ->
        refuse code_lib comb_span
          (Printf.sprintf "the PlutusV3 library defines no lambda `%s`"
             comb_name)
  in
  let prefix = ref [] in
  let statetbl = ref [] in
  (* Extension C: each policy check starts with no redeemer Constr variants,
     like the fresh inlining table beside it. *)
  reset_constr_decls ();
  let fixed =
    (match declared with
     | Some n -> [ AStatic (SType (n, n.nspelling)) ]
     | None -> [])
    @ [ AStatic (SLambda policy) ]
  in
  let call callee fixed args env =
    check_call ~ctor_name ~ctor_fields ~noun ~env ~lambdas ~scope
      ~stack:[] ~prefix ~statetbl ~callee ~fixed ~span:comb_span args
  in
  let rawctx_env =
    [
      {
        cname = rawctx_name;
        cty = TBytes;
        cexpr = LName rawctx_name;
        cintern = rawctx_name;
      };
    ]
  in
  let (lx, _, st) = call entry fixed [] rawctx_env in
  let final =
    match st with
    | SProj (apply, fixed) ->
        let (lx, _, _) =
          call apply fixed [ EName (rawctx_name, comb_span) ] rawctx_env
        in
        lx
    | _ -> lx
  in
  (List.rev !prefix, Some final)

(* ------------------------------------------------------------------ *)
(* R1 always-accept gate (ADDENDUM 13(6))                              *)
(* ------------------------------------------------------------------ *)

(** ADDENDUM 13(6) (user decision 2026-11-23): an R1 script — no purpose
    declared, no context read — compiles to [(lam ctx (con unit ()))] and
    accepts every transaction. Every such compile and check carries one
    located warning [KARD-W001] at the validator header; the artifact is
    unchanged (exit 0).

    The gate below decides, from the USER policy (before library
    inlining), whether the nullary R1 policy unconditionally accepts.
    R1 bodies are closed (a nullary policy binds no context; every name
    resolves to a binding, a helper, or a literal), so the policy
    denotes a closed computation that accepts, rejects, or faults. The
    folder evaluates exactly the total closed forms the lowering keeps
    total, mirroring lowering semantics:

    - [EAnd]/[EOr] short-circuit like the emitter (a false left makes
      [EAnd] false without touching the right; a true left makes [EOr]
      true);
    - integer comparison/arithmetic is unbounded [Z] (like
      [addInteger]/[multiplyInteger]);
    - byte equality is bytewise (width mismatch is false, like
      [equalsData]);
    - [bytes[`len/`concat]] are total; [`at] faults out of bounds (like
      [indexByteString]); [`slice] clamps (like [sliceByteString]:
      [start] into [[0,len]], [to] into [[start,len]]);
    - [bytes[`int]] is the big-endian decode; [sha256] is SHA-256,
      [sha3_256] is SHA3-256 (FIPS-202, lane 90 r37: the htlc hash leg);
    - scalar [in] over a literal list is bytewise membership;
      list-left [in] is per-needle presence; [+/] counts trues (the
      fused count fold), [&/] tests all-present (the all-match fold);
      [count] is the list length; [first] is the head ([headList]
      faults on empty);
    - helper calls inline (arguments evaluate once, strictly); a
      [require] must hold [true]; a bare statement must be total (a
      faulting bare expression rejects at runtime);
    - [SOn] dispatch, casts, key/index/mint/paid-to reads, projections
      over unknown shapes and anything unlisted stay silent: dispatch
      over a closed value cannot match (the scrutinee is never a
      Constr, so [other: reject] runs), context reads have no closed
      spelling, and the rest is unreachable in a checked nullary
      policy. Silence is never a false positive; every accept-everything
      shape the surface spells folds to [true] (probed at default,
      [-O1] and [--no-optimize] with pluc). *)

let r1_warning_message =
  "this script accepts every transaction (no purpose declared)"

type r1_value =
  | RBool of bool
  | RInt of Z.t
  | RBytes of string
  | RVec of bool list
  | RList of r1_value list
  | RClosure of
      string
      * (string * r1_value) list
      * string list
      * (stmt * S.span) list
      * (expr * S.span) option
  | RType
  | RUnknown
      (** Lane 90 r35 (nonblocking N1): a context-dependent value the
          closed folder cannot see. Every operation on it folds to
          [None] — the value only flows through bindings. The fold
          stays silent unless the final is a literal [RBool true] with
          every require holding, exactly the unconditional-accept
          shape, decided by artifact semantics (the emitter drops an
          unused read, so a read-then-accept body accepts every
          well-formed context, like the bare accept). *)

let r1_find_lambda (prog : program) (name : string) : lambda option =
  List.find_opt (fun (l : lambda) -> String.equal l.lname name) prog.plambdas

let r1_slice (s : string) (from_ : Z.t) (to_ : Z.t) : string option =
  (* Lane 90 r35 (review r33 B1), lane 90 r37 (review r36 B1), lane 90
     r38 (review r37 B1): the fold is the ONE checker definition
     [Locked_check.slice_result_len] — analysis and folder agree by
     construction. A negative start drops nothing and a negative take
     length takes nothing, exactly as pluc evaluates [sliceByteString
     from (to-from) s]. A start or take length outside the builtin's
     64-bit integer range is a FAULT (pluc rejects): the fold is silent
     ([None]), so no [KARD-W001] is printed for a reject-all script —
     exactly as pluc evaluates it. *)
  let open Z in
  let min64 = of_string "-9223372036854775808" in
  let max64 = of_string "9223372036854775807" in
  let take_len = sub to_ from_ in
  if not (leq min64 from_ && leq from_ max64) then None
  else if not (leq min64 take_len && leq take_len max64) then None
  else
    let slen = String.length s in
    let drop =
      if lt from_ zero then 0
      else if gt from_ (of_int slen) then slen
      else to_int from_
    in
    (* Clamp to the remaining room before the [int] conversion:
       [take_z <= room <= slen], so the conversion is total (no
       [Z.Overflow]) and absurd-but-fitting bounds stay total. *)
    let room = Stdlib.( - ) slen drop in
    let take_z = min take_len (of_int room) in
    let take = if lt take_z zero then 0 else to_int take_z in
    Some (String.sub s drop take)

let r1_byteint (s : string) : Z.t =
  let acc = ref Z.zero in
  String.iter
    (fun c -> acc := Z.(add (mul !acc (of_int 256)) (of_int (Char.code c))))
    s;
  !acc

let r1_sha256 (s : string) : string =
  Bytes.to_string (Cabol_common.Sha256.sha256_bytes (Bytes.of_string s))

let r1_sha3_256 (s : string) : string =
  (* Lane 90 r37 (review r36 B4, CU-022): the closed fold of the
     sha3_256 byte view — digestif FIPS-202, the same digest pluc's
     sha3_256 builtin reduces. *)
  Bytes.to_string (Cabol_common.Sha256.sha3_256_bytes (Bytes.of_string s))

let rec r1_eval (prog : program) (env : (string * r1_value) list)
    (ip : string list) (e : expr) : r1_value option =
  match e with
  | EBool (b, _) -> Some (RBool b)
  | EInt (n, _) -> Some (RInt n)
  | EStr (s, _) -> Some (RBytes s)
  | EHash (b, _) -> Some (RBytes (Bytes.to_string b))
  | ETypeRef _ -> Some RType
  | EName (n, _) -> (
      match List.assoc_opt n env with
      | Some v -> Some v
      | None -> (
          match r1_find_lambda prog n with
          | None -> None
          | Some lam ->
              Some (RClosure (lam.lname, [], lam.lparams, lam.lbody, lam.lfinal))))
  | EList (es, _) -> (
      let rec loop acc = function
        | [] -> Some (RList (List.rev acc))
        | h :: t -> (
            match r1_eval prog env ip h with
            | None -> None
            | Some v -> loop (v :: acc) t)
      in
      loop [] es)
  | EIn (l, r, _) -> (
      match (r1_eval prog env ip l, r1_eval prog env ip r) with
      | Some (RBytes needle), Some (RList hs) -> (
          let rec bytes acc = function
            | [] -> Some acc
            | RBytes h :: t -> bytes (h :: acc) t
            | _ -> None
          in
          match bytes [] hs with
          | None -> None
          | Some hbytes -> Some (RBool (List.mem needle hbytes)))
      | Some (RList ns), Some (RList hs) -> (
          let rec bytes acc = function
            | [] -> Some acc
            | RBytes h :: t -> bytes (h :: acc) t
            | _ -> None
          in
          match (bytes [] ns, bytes [] hs) with
          | Some nbytes, Some hbytes ->
              Some (RVec (List.map (fun n -> List.mem n hbytes) nbytes))
          | _ -> None)
      | _ -> None)
  | ECmp (op, l, r, _) -> (
      match (op, r1_eval prog env ip l, r1_eval prog env ip r) with
      | (Eq, Some (RBool a), Some (RBool b)) -> Some (RBool (a = b))
      | (Ne, Some (RBool a), Some (RBool b)) -> Some (RBool (a <> b))
      | (Eq, Some (RInt a), Some (RInt b)) -> Some (RBool (Z.equal a b))
      | (Ne, Some (RInt a), Some (RInt b)) -> Some (RBool (not (Z.equal a b)))
      | (Eq, Some (RBytes a), Some (RBytes b)) ->
          Some (RBool (String.equal a b))
      | (Ne, Some (RBytes a), Some (RBytes b)) ->
          Some (RBool (not (String.equal a b)))
      | (Ge, Some (RInt a), Some (RInt b)) -> Some (RBool (Z.geq a b))
      | (Gt, Some (RInt a), Some (RInt b)) -> Some (RBool (Z.gt a b))
      | (Le, Some (RInt a), Some (RInt b)) -> Some (RBool (Z.leq a b))
      | (Lt, Some (RInt a), Some (RInt b)) -> Some (RBool (Z.lt a b))
      | _ -> None)
  | EAnd (l, r, _) -> (
      match r1_eval prog env ip l with
      | Some (RBool false) -> Some (RBool false)
      | Some (RBool true) -> (
          match r1_eval prog env ip r with
          | Some (RBool b) -> Some (RBool b)
          | _ -> None)
      | _ -> None)
  | EOr (l, r, _) -> (
      match r1_eval prog env ip l with
      | Some (RBool true) -> Some (RBool true)
      | Some (RBool false) -> (
          match r1_eval prog env ip r with
          | Some (RBool b) -> Some (RBool b)
          | _ -> None)
      | _ -> None)
  | EAdd (l, r, _) -> (
      match (r1_eval prog env ip l, r1_eval prog env ip r) with
      | Some (RInt a), Some (RInt b) -> Some (RInt (Z.add a b))
      | _ -> None)
  | EMul (l, r, _) -> (
      match (r1_eval prog env ip l, r1_eval prog env ip r) with
      | Some (RInt a), Some (RInt b) -> Some (RInt (Z.mul a b))
      | _ -> None)
  | EReduce (op, arg, _) -> (
      match (op, r1_eval prog env ip arg) with
      | RSum, Some (RVec bs) ->
          Some
            (RInt
               (Z.of_int
                  (List.fold_left
                     (fun acc b -> if b then acc + 1 else acc)
                     0 bs)))
      | RAll, Some (RVec bs) -> Some (RBool (List.for_all Fun.id bs))
      | RSum, Some (RList vs) -> (
          let rec ints acc = function
            | [] -> Some acc
            | RInt n :: t -> ints (Z.add acc n) t
            | _ -> None
          in
          match ints Z.zero vs with
          | None -> None
          | Some total -> Some (RInt total))
      | RAll, Some (RList vs) -> (
          let rec nonzero acc = function
            | [] -> Some acc
            | RInt n :: t -> nonzero (acc && not (Z.equal n Z.zero)) t
            | _ -> None
          in
          match nonzero true vs with
          | None -> None
          | Some ok -> Some (RBool ok))
      | _ -> None)
  | EByteView (key, args, _) -> (
      match (key, args) with
      | "len", [ a ] -> (
          match r1_eval prog env ip a with
          | Some (RBytes s) -> Some (RInt (Z.of_int (String.length s)))
          | _ -> None)
      | "concat", [ a; b ] -> (
          match (r1_eval prog env ip a, r1_eval prog env ip b) with
          | Some (RBytes x), Some (RBytes y) -> Some (RBytes (x ^ y))
          | _ -> None)
      | "slice", [ s; f; t ] -> (
          match
            (r1_eval prog env ip s, r1_eval prog env ip f, r1_eval prog env ip t)
          with
          | Some (RBytes bs), Some (RInt from_), Some (RInt to_) -> (
              match r1_slice bs from_ to_ with
              | Some out -> Some (RBytes out)
              | None -> None)
          | _ -> None)
      | "at", [ s; i ] -> (
          match (r1_eval prog env ip s, r1_eval prog env ip i) with
          | Some (RBytes bs), Some (RInt n) ->
              if Z.geq n Z.zero && Z.lt n (Z.of_int (String.length bs)) then
                Some (RInt (Z.of_int (Char.code bs.[Z.to_int n])))
              else None
          | _ -> None)
      | "int", [ a ] -> (
          match r1_eval prog env ip a with
          | Some (RBytes s) -> Some (RInt (r1_byteint s))
          | _ -> None)
      | _ -> None)
  | ECall (fname, args, _) -> (
      (* Lane 90 r38 (review r37 B1): program lambdas resolve BEFORE
         primitives, as the checker does (KRD-06: a program lambda
         shadows a primitive of the same name). A value binding shadows
         every lambda — checked programs never carry one into the fold
         (the checker refuses M2), so a non-closure binding is silent.
         Only when no program lambda of that name exists does the
         primitive apply. *)
      match List.assoc_opt fname env with
      | Some (RClosure (defname, bound, params, body, final)) ->
          r1_apply prog env ip defname bound params body final args
      | Some _ -> None
      | None -> (
          match r1_find_lambda prog fname with
          | Some lam ->
              r1_apply prog env ip lam.lname [] lam.lparams lam.lbody
                lam.lfinal args
          | None -> (
              match fname with
              | "sha256" -> (
          match args with
          | [ a ] -> (
              match r1_eval prog env ip a with
              | Some (RBytes s) -> Some (RBytes (r1_sha256 s))
              | _ -> None)
          | _ -> None)
      | "sha3_256" -> (
          match args with
          | [ a ] -> (
              match r1_eval prog env ip a with
              | Some (RBytes s) -> Some (RBytes (r1_sha3_256 s))
              | _ -> None)
          | _ -> None)
      | "int" -> (
          match args with
          | [ a ] -> (
              match r1_eval prog env ip a with
              | Some (RVec bs) -> Some (RVec bs)
              | _ -> None)
          | _ -> None)
      | "count" -> (
          match args with
          | [ a ] -> (
              match r1_eval prog env ip a with
              | Some (RList vs) ->
                  Some (RInt (Z.of_int (List.length vs)))
              | _ -> None)
          | _ -> None)
      | "first" -> (
          match args with
          | [ a ] -> (
              match r1_eval prog env ip a with
              | Some (RList (v :: _)) -> Some v
              | _ -> None)
          | _ -> None)
      | _ -> None)))
  | EProj (fname, args, _) -> (
      let target =
        match List.assoc_opt fname env with
        | Some (RClosure (defname, bound, params, _, _)) ->
            Some (defname, bound, params)
        | Some _ -> None
        | None -> (
            match r1_find_lambda prog fname with
            | None -> None
            | Some lam -> Some (lam.lname, [], lam.lparams))
      in
      match target with
      | None -> None
      | Some (defname, bound, params) ->
          if List.length args >= List.length params then None
          else
            let taken, rest =
              let rec split n acc xs =
                if n = 0 then (List.rev acc, xs)
                else
                  match xs with
                  | [] -> (List.rev acc, [])
                  | h :: t -> split (n - 1) (h :: acc) t
              in
              split (List.length args) [] params
            in
            (match r1_eval_args prog env ip args with
            | None -> None
            | Some vals ->
                let bound =
                  bound @ List.combine taken vals
                in
                (match r1_find_lambda prog defname with
                | None -> None
                | Some lam ->
                    Some (RClosure (defname, bound, rest, lam.lbody, lam.lfinal)))))
  | EKey _ | EIndex _ | EMintAsset _ | EMintCountAt _ | EMintCount _
  | EPaidTo _ | EWhere _ | ECast _ ->
      None

and r1_eval_args prog env ip args =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | h :: t -> (
        match r1_eval prog env ip h with
        | None -> None
        | Some v -> loop (v :: acc) t)
  in
  loop [] args

and r1_apply prog env ip defname bound params body final args =
  if List.length args <> List.length params then None
  else if List.mem defname ip then None
  else
    match r1_eval_args prog env ip args with
    | None -> None
    | Some vals ->
        let callenv = List.combine params vals @ bound in
        r1_body prog callenv (defname :: ip) body final

(** Lane 90 r35 (nonblocking N1): whether a bound expression is a pure
    projection read — names and symbol-key/index/projection views over
    them. Such a read is total on every well-formed context: it never
    rejects, so dropping an unused one (as the emitter does) changes no
    verdict. Narrows and casts, calls, head/byte-index reads and every
    other computation can fail on well-formed inputs and stay
    conditional. *)
and bind_is_total_read : expr -> bool = function
  | EName _ -> true
  | EKey (sub, _, _) -> bind_is_total_read sub
  | EIndex (sub, _, _) -> bind_is_total_read sub
  | EProj (_, args, _) -> List.for_all bind_is_total_read args
  | _ -> false

and r1_fold_stmts prog env ip last = function
  | [] -> Some (env, last)
  | (SRequire (_, cond, _), _) :: rest -> (
      match r1_eval prog env ip cond with
      | Some (RBool true) -> r1_fold_stmts prog env ip last rest
      | _ -> None)
  | (SBind (n, v, _), _) :: rest -> (
      match r1_eval prog env ip v with
      | None ->
          (* Lane 90 r35 (nonblocking N1): a pure projection read whose
             value the folder cannot see does not decide the body — the
             read is total on well-formed contexts and the emitter drops
             an unused read, so the fold binds unknown and continues,
             deciding by artifact semantics. Anything that can fail on a
             well-formed input — a narrow or cast, a call, a head or
             byte-index read, any other computation — keeps the old
             abort: its check may reject, so the body stays conditional.
             Any later use of the bound name still folds to [None], so
             conditional bodies stay silent. *)
          if bind_is_total_read v then
            r1_fold_stmts prog ((n, RUnknown) :: env) ip (Some RUnknown)
              rest
          else None
      | Some vv ->
          r1_fold_stmts prog ((n, vv) :: env) ip (Some vv) rest)
  | (SExpr (v, _), _) :: rest -> (
      match r1_eval prog env ip v with
      | None -> None
      | Some _ -> r1_fold_stmts prog env ip last rest)
  | (SConstrDecl _, _) :: rest -> r1_fold_stmts prog env ip last rest
  | (SOn _, _) :: _ -> None

and r1_body prog env ip body final =
  match r1_fold_stmts prog env ip None body with
  | None -> None
  | Some (env', last) -> (
      match final with
      | Some (e, _) -> r1_eval prog env' ip e
      | None -> last)

(** Whether the nullary R1 policy unconditionally accepts. *)
let r1_unconditional_accept (prog : program) (policy : lambda) : bool =
  if policy.lparams <> [] then false
  else
    match r1_body prog [] [ policy.lname ] policy.lbody policy.lfinal with
    | Some (RBool true) -> true
    | _ -> false

(** CONTROLLER RULING under ADDENDUM 15 (2026-11-24): a purpose-agnostic
    [anyValidator] policy takes exactly [ctx]. Lane 90 r35 (nonblocking
    N1): a context read binds [RUnknown] and the fold continues — the
    emitter's dead-binding elimination drops an unused read, so a body
    that only reads the context and accepts folds to [RBool true]
    exactly when its artifact accepts every well-formed context.
    Conditional bodies (a [require] over the context, a narrow, a use
    of the read value) fold to [None] and stay silent; purposeful
    validators never reach this gate. *)
let r2_unconditional_accept (prog : program) (policy : lambda) : bool =
  if List.length policy.lparams <> 1 then false
  else
    match r1_body prog [] [ policy.lname ] policy.lbody policy.lfinal with
    | Some (RBool true) -> true
    | _ -> false

(** The located KARD-W001 warning at the validator header. *)
let r1_warning_at ~(path : string) (span : S.span) : Cabol_backend.Diagnostic.t
    =
  Cabol_backend.Diagnostic.warning ~code:code_r1_warning
    ~message:r1_warning_message
    ~primary:
      {
        Cabol_backend.Diagnostic.filename = path;
        line_start = span.S.start_pos.S.line;
        line_end = span.S.end_pos.S.line;
        col_start = span.S.start_pos.S.column;
        col_end = span.S.end_pos.S.column;
      }
    ~origin:Cabol_backend.Diagnostic.Typing ~language_id:"karda" ()

(* Check the whole program; raise a located refusal on the first law
   violation.  Returns the exported policy's checked shape. *)
let check_program ~(dir : string) (prog : program) : checked_program =
  (* 0. The PlutusV3 adapter library is always loaded (the sibling file,
     else the embedded library): nominal types, context keys, views and
     combinators resolve through its declarations. Only the embedded text
     is trusted for check suppression. *)
  let lib, lib_trusted =
    match Locked_lib.load_full_trusted ~dir "PlutusV3" with
    | Some pair -> pair
    | None ->
        refuse code_lib
          (point_span ~line:1 ~col:1)
          "the PlutusV3 adapter library is missing from the binary"
  in
  (* 1. Imports resolve front to back (M3): the sibling file, the embedded
     library, the installed module set (see Locked_lib.load). *)
  let modules =
    List.filter_map
      (fun (name, span) ->
        if name = "PlutusV3" then None
        else
          match Locked_lib.load ~dir name with
          | Some schema -> Some (FD.normalize name, schema)
          | None ->
              refuse code_import span
                (Printf.sprintf
                   "unknown datum module `%s: no %s.karda beside the \
                    importing file, no embedded library, and the installed \
                    module set does not declare it; datum types come from \
                    imported modules, never inline declarations (KRD-14)"
                   name name))
      prog.pimports
  in
  let find_module name = List.assoc_opt (FD.normalize name) modules in
  let scope = { find_module; lib; lib_trusted; next_id = 0 } in
  (* 2. The locked four-part module form (KRD-03). *)
  if prog.plambdas = [] then
    refuse code_module_form eof_span
      "the locked module form needs a policy lambda: \
       name:{[tx;datum] require[\"msg\"; condition]; ...; 1b }; (KRD-03)";
  (* M4: the combinator resolves through the library's declarations. *)
  let decl_names () =
    List.map
      (fun (d : Locked_lib.combinator_decl) -> d.Locked_lib.cname)
      lib.Locked_lib.lcombinators
  in
  (match prog.pcombinators with
   | [] ->
       let forms =
         List.map
           (fun (d : Locked_lib.combinator_decl) ->
             if d.Locked_lib.cpurpose = "none" then
               Printf.sprintf "name:PlutusV3.%s[policy]" d.Locked_lib.cname
             else
               Printf.sprintf "name:PlutusV3.%s[Module.Type; policy]"
                 d.Locked_lib.cname)
           lib.Locked_lib.lcombinators
       in
       refuse code_module_form eof_span
         (Printf.sprintf
            "the locked module form applies a purpose combinator (KRD-03): \
             %s; — this artifact applies none"
            (String.concat "; or " forms))
   | [ _ ] -> ()
   | first :: second :: _ ->
       refuse code_export second.cspan
         (Printf.sprintf
            "exactly one entry is selected: this artifact applies a purpose \
             combinator more than once (%s and %s) (KRD-05)"
            (fst first.ccomb) (fst second.ccomb)));
  let combinator = List.hd prog.pcombinators in
  let (comb_name, comb_span) = combinator.ccomb in
  let decl =
    (
        match
          List.find_opt
            (fun (d : Locked_lib.combinator_decl) ->
              d.Locked_lib.cname = comb_name)
            lib.Locked_lib.lcombinators
        with
        | None ->
            refuse code_combinator comb_span
              (Printf.sprintf
                 "`%s` is not declared by the PlutusV3 adapter library: the \
                  declared combinators are %s"
                 comb_name (String.concat ", " (decl_names ())))
        | Some d -> d)
  in
  let kind =
    match decl.Locked_lib.cpurpose, decl.Locked_lib.carity with
    | "spending", 2 -> KSpending
    | "rewarding", 2 -> KRewarding
    | "minting", 2 -> KMinting
    | "certifying", 2 -> KCertifying
    | "voting", 2 -> KVoting
    | "proposing", 2 -> KProposing
    | "none", 0 -> KNoPurpose
    | "none", 1 -> KAnyPurpose
    | _ -> assert false (* the lib parser validates purpose+arity shapes *)
  in
  let noun = decl.Locked_lib.cnoun in
  let combinator_name = comb_name in
  (* R1/R2 declare no datum type; the named combinators resolve theirs
     through the imported module (KRD-14). *)
  let (ctor_fields, ctor_name, cp_tag, cp_declared) =
    match kind with
    | KNoPurpose | KAnyPurpose -> (
        match (combinator.cmodule, combinator.ctype) with
        | None, None -> ([], "", 0, "")
        | _ ->
            refuse code_combinator combinator.cspan
              (Printf.sprintf
                 "`%s` takes the policy alone (no datum type): PlutusV3.%s[policy]"
                 comb_name comb_name))
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
        let ((module_name, module_span), (type_name, type_span)) =
          match (combinator.cmodule, combinator.ctype) with
          | Some m, Some t -> (m, t)
          | _ ->
              refuse code_combinator combinator.cspan
                (Printf.sprintf
                   "`%s` takes the declared datum type and the policy: \
                    PlutusV3.%s[Module.Type; policy]" comb_name comb_name)
        in
        let schema =
          match find_module module_name with
          | Some schema -> schema
          | None ->
              refuse code_import module_span
                (Printf.sprintf
                   "%s's datum module %s is not imported by this \
                    artifact's imports: line (KRD-03: import the datum \
                    module; KRD-14: datum types come from imported modules)"
                   combinator_name module_name)
        in
        let ctor =
          match
            List.find_opt
              (fun (c : FD.constructor) -> c.FD.cname = type_name)
              schema.FD.constructors
          with
          | Some ctor -> ctor
          | None ->
              refuse code_combinator type_span
                (Printf.sprintf
                   "type %s is not declared by the imported module %s (%s): \
                    the module's constrType records declare %s (KRD-14)"
                   type_name module_name schema.FD.module_name
                   (match schema.FD.constructors with
                    | [] ->
                        "no recorded shape (the module is name-resolvable, \
                         shape-unrecorded)"
                    | cs ->
                        String.concat ", "
                          (List.map
                             (fun (c : FD.constructor) -> c.FD.cname)
                             cs)))
        in
        ( ctor.FD.cfields,
          ctor.FD.cname,
          ctor.FD.ctag,
          Printf.sprintf "%s.%s" module_name type_name )
  in
  (* 3. The policy lambda. *)
  let (policy_name, policy_span) = combinator.cpolicy in
  let policy =
    match
      List.find_opt (fun (l : lambda) -> l.lname = policy_name) prog.plambdas
    with
    | Some lambda -> lambda
    | None ->
        refuse code_combinator policy_span
          (Printf.sprintf
             "%s's policy `%s` is not a lambda defined in \
              this artifact (KRD-03: a named pure policy lambda)"
             combinator_name policy_name)
  in
  (* R1 takes no parameters; R2 takes exactly [ctx]; the named
     combinators take exactly [tx;subject]. *)
  (match kind with
   | KNoPurpose ->
       if policy.lparams <> [] then
         refuse code_r1_arity policy.lspan
           (Printf.sprintf
              "the validator policy takes no parameters — [] -> Bool (R1: \
               the program cannot read the transaction); this lambda takes \
               %d parameters" (List.length policy.lparams))
   | KAnyPurpose ->
       if List.length policy.lparams <> 1 then
         refuse code_r2_arity policy.lspan
           (Printf.sprintf
              "the anyValidator policy takes exactly [ctx] — [Context] -> \
               Bool (R2: the raw context with tx, redeemer and scriptInfo); \
               this lambda takes %d parameters"
              (List.length policy.lparams))
   | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing ->
       if List.length policy.lparams <> 2 then
         refuse code_combinator policy.lspan
           (Printf.sprintf
              "the policy lambda takes exactly [tx;%s] — [TxInfo; %s] -> Bool \
               (KRD-03/KRD-04); this lambda takes %d parameters"
              (match kind with
               | KSpending -> "datum"
               | KRewarding -> "cred"
               | KMinting -> "policy"
               | KCertifying -> "cert"
               | KVoting -> "voter"
               | KProposing -> "proposal"
               | KNoPurpose | KAnyPurpose -> assert false)
              ctor_name (List.length policy.lparams)));
  (* Helper lambdas: structural records (closed names), no type discipline. *)
  List.iter
    (fun (l : lambda) ->
      if l.lname <> policy_name then check_names ~params:l.lparams l)
    prog.plambdas;
  let (stmts, final) =
    check_via_library ~ctor_name ~ctor_fields ~noun ~scope ~prog ~policy
      ~comb_name ~comb_span
      ~declared:
        (match kind with
         | KNoPurpose | KAnyPurpose -> None
         | _ -> Some (nominal_of_fields ~tag:cp_tag ctor_fields cp_declared))
  in
  (* 5. The export registration (KRD-05). *)
  (match prog.pexports with
   | [] ->
       refuse code_module_form eof_span
         "the locked module form registers its entry explicitly (KRD-03): \
          PlutusV3.exportValidator[`name; value]; — this artifact registers \
          no entry (a no-export posture records the gap in LIMITATIONS, it \
          does not check green)"
   | [ _ ] -> ()
   | _ :: second :: _ ->
       refuse code_export second.espan
         "exactly one entry is selected (KRD-05): this artifact registers \
          more than one exportValidator entry");
  let export = List.hd prog.pexports in
  let (sym_name, sym_span) = export.esym in
  let (value_name, _value_span) = export.evalue in
  if value_name <> combinator.cbind then
    refuse code_export export.espan
      (Printf.sprintf
         "the registered value must be the %s binding `%s` \
          (KRD-05: entry selection is explicit); this registration names `%s`"
         combinator_name combinator.cbind value_name);
  let sym_resolves =
    List.exists (fun (l : lambda) -> l.lname = sym_name) prog.plambdas
    || sym_name = combinator.cbind
  in
  if not sym_resolves then
    refuse code_export sym_span
      (Printf.sprintf
         "the export symbol `%s` names no binding in this artifact (KRD-05)"
         sym_name);
  { cp_kind = kind;
    cp_combinator = comb_name;
    cp_declared;
    cp_stmts = stmts;
    cp_final = final;
    cp_policy_span = policy.lspan;
    cp_r1_warn =
      (kind = KNoPurpose && r1_unconditional_accept prog policy)
      || (kind = KAnyPurpose && r2_unconditional_accept prog policy);
    cp_combinator_span = comb_span }
