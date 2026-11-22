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
    cp_combinator_span = comb_span }
