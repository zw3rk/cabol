(* Karda locked surface: the program entry (M4 split).

   Imports, the four-part module form, combinator resolution through the
   library declarations, policy checking, and export registration.
   Checking itself lives in Locked_check; resolution in Locked_resolve. *)
open Locked_ast
open Locked_resolve
open Locked_check
(* Check the whole program; raise a located refusal on the first law
   violation.  Returns the exported policy's checked shape. *)
let check_program ~(dir : string) (prog : program) : checked_program =
  (* 0. The PlutusV3 adapter library is always loaded (the sibling file,
     else the embedded library): nominal types, context keys, views and
     combinators resolve through its declarations. *)
  current_lib :=
    Some
      (match Locked_lib.load_full ~dir "PlutusV3" with
       | Some lib -> lib
       | None ->
           refuse code_lib
             (point_span ~line:1 ~col:1)
             "the PlutusV3 adapter library is missing from the binary");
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
  (* 2. The locked four-part module form (KRD-03). *)
  if prog.plambdas = [] then
    refuse code_module_form eof_span
      "the locked module form needs a policy lambda: \
       name:{[tx;datum] require[\"msg\"; condition]; ...; 1b }; (KRD-03)";
  (* M4: the combinator resolves through the library's declarations. *)
  let decl_names () =
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib ->
        List.map
          (fun (d : Locked_lib.combinator_decl) -> d.Locked_lib.cname)
          lib.Locked_lib.lcombinators
  in
  (match prog.pcombinators with
   | [] ->
       let forms =
         match !current_lib with
         | None -> assert false
         | Some lib ->
             List.map
               (fun (d : Locked_lib.combinator_decl) ->
                 if d.Locked_lib.cpurpose = "none" then
                   Printf.sprintf "name:PlutusV3.%s[policy]"
                     d.Locked_lib.cname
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
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib -> (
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
  (* M4: the SI shape and subject rule come from the declaration's subject
     clause (the lib parser validated both against nominal types). *)
  let (cp_si_tag, cp_si_arity, cp_subject) =
    match kind with
    | KNoPurpose | KAnyPurpose -> (0, 0, SSelf)
    | KSpending | KRewarding | KMinting | KCertifying | KVoting | KProposing -> (
        match decl.Locked_lib.csubject with
        | None -> assert false (* subjects are required for named purposes *)
        | Some Locked_lib.SSelf -> (0, 0, SSelf)
        | Some (Locked_lib.SField { sitype; sifield; just }) -> (
            match !current_lib with
            | None -> assert false
            | Some lib -> (
                match
                  List.find_opt
                    (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = sitype)
                    lib.Locked_lib.ltypes
                with
                | None -> assert false
                | Some td -> (
                    match td.Locked_lib.ttag with
                    | None -> assert false
                    | Some tag ->
                        let rec index_of i = function
                          | [] -> assert false
                          | (fname, _) :: rest ->
                              if fname = sifield then i
                              else index_of (i + 1) rest
                        in
                        let idx = index_of 0 td.Locked_lib.tfields in
                        ( tag,
                          List.length td.Locked_lib.tfields,
                          (if just then SJustField idx else SField idx) )))))
  in
  (* R1/R2 declare no datum type; the named combinators resolve theirs
     through the imported module (KRD-14). *)
  let (ctor_fields, ctor_name, cp_tag, cp_arity, cp_declared) =
    match kind with
    | KNoPurpose | KAnyPurpose -> (
        match (combinator.cmodule, combinator.ctype) with
        | None, None -> ([], "", 0, 0, "")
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
          List.length ctor.FD.cfields,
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
  (* The checked second parameter's rendering in type-naming refusals. *)
  let subject_tyname ty =
    if ty = TDatum && noun <> "datum" then "the " ^ noun else ty_name ty
  in
  let base_env =
    match kind, policy.lparams with
    | KNoPurpose, [] -> []
    | KAnyPurpose, [ ctx_param ] -> [ (ctx_param, TCtx, LName ctx_param) ]
    | ( (KSpending | KRewarding | KMinting | KCertifying | KVoting
        | KProposing),
        [ tx_param; datum_param ] ) ->
        [ (tx_param, TTx, LName tx_param);
          (datum_param, TDatum, LName datum_param) ]
    | _ -> assert false (* the arity checks above fix every shape *)
  in
  (* The policy body: statements in order; the environment grows with each
     binding (q's sequential scope). Calls inline into [prefix] (M2). *)
  fresh_id := 0;
  let prefix = ref [] in
  let statetbl = ref [] in
  let stack = [ policy.lname ] in
  let (body_env, _) =
    check_body ~ctor_name ~ctor_fields ~noun ~lambdas:prog.plambdas
      ~find_module ~stack ~prefix ~statetbl base_env policy.lbody
  in
  let stmts = List.rev !prefix in
  (* 4. The policy's result must be one scalar Boolean (KRD-04). *)
  let final =
    match policy.lfinal with
    | Some (final_expr, final_span) ->
        let (fe, fty) =
          check_expr ~ctor_name ~ctor_fields ~noun ~env:body_env
            ~lambdas:prog.plambdas ~find_module ~stack ~prefix ~statetbl
            final_expr
        in
        (match fty with
         | TBool -> ()
         | TBoolVec ->
             refuse code_bool_result final_span
               "the policy's result is a Boolean vector: reduce it first \
                (KRD-04: the adapter statically rejects a policy function \
                with a non-Boolean result; KRD-08 for the reduction)"
         | other ->
             refuse code_bool_result final_span
               (Printf.sprintf
                  "the policy's result must be a scalar Boolean (KRD-04: \
                   the adapter statically rejects a policy function with a \
                   non-Boolean result); this result is %s"
                  (subject_tyname other)));
        Some fe
    | None -> (
        (* A trailing binding is the value (q's statement-value rule). *)
        match List.rev stmts with
        | CBind (_, ve, vty) :: _ ->
            (match vty with
             | TBool -> ()
             | TBoolVec ->
                 refuse code_bool_result policy.lspan
                   "the policy's trailing binding is a Boolean vector: \
                    reduce it first (KRD-04, KRD-08)"
             | other ->
                 refuse code_bool_result policy.lspan
                   (Printf.sprintf
                      "the policy's trailing binding must be a scalar \
                       Boolean (KRD-04); this binding is %s"
                      (subject_tyname other)));
            Some ve
        | _ ->
            refuse code_bool_result policy.lspan
              "the policy lambda must end with a Boolean value: a require \
               sequence followed by 1b/0b, a name, or a comparison (KRD-03, \
               KRD-07")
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
    cp_noun = noun;
    cp_declared;
    cp_tag;
    cp_arity;
    cp_si_tag;
    cp_si_arity;
    cp_subject;
    cp_stmts = stmts;
    cp_final = final;
    cp_policy_span = policy.lspan;
    cp_mentions_mint = body_mentions_mint stmts final }

