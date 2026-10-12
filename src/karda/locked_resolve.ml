(* Karda locked surface: library-driven resolution (M4 split).

   The PlutusV3 adapter library cell plus the reads through its
   declarations: nominal types, the ScriptContext shape, and TxInfo views.
   The checker cluster (Locked_check) and the program entry
   (Locked_program) share this module. *)
open Locked_ast
(* M4: the PlutusV3 adapter library the program checks against (the
   sibling file, else the embedded library — always loaded, whether or
   not the program imports PlutusV3). Set by [check_program]; the reads
   below it resolve nominal types, context keys, views and combinators
   through the library's own declarations. Single-threaded checking
   makes a module cell safe (the [fresh_id] precedent). *)
let current_lib : Locked_lib.library option ref = ref None

(** A library typedef as a checker nominal (explicit fields only — the
    caller refuses arity-only and opaque targets first). Nested nominal
    fields resolve recursively; a reference cycle is a library shape
    error. A field of arity-only type reads as the checked TxInfo: such
    values have no fields and read only through declared views. *)
let rec nominal_of_typedef ~(lib : Locked_lib.library) ~(stack : string list)
    (td : Locked_lib.typedef) : nominal =
  if List.mem td.Locked_lib.tname stack then
    refuse code_lib td.Locked_lib.tspan
      (Printf.sprintf "cyclic nominal field type `%s` in the PlutusV3 library"
         td.Locked_lib.tname);
  let stack = td.Locked_lib.tname :: stack in
  let field (fname, ftype) =
    let meaning =
      match ftype with
      | Locked_lib.FScalar ft -> NFChecked (ty_of_ftype ft)
      | Locked_lib.FData -> NFRaw
      | Locked_lib.FOpaque _ -> NFOpaque
      | Locked_lib.FNominal name -> (
          match
            List.find_opt
              (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = name)
              lib.Locked_lib.ltypes
          with
          | None -> assert false (* the lib parser resolves every field type *)
          | Some target -> (
              match target.Locked_lib.ttag, target.Locked_lib.tarity_only with
              | Some _, None ->
                  NFNominal (nominal_of_typedef ~lib ~stack target)
              | Some _, Some _ -> NFChecked TTx
              | None, _ -> NFOpaque))
    in
    (fname, meaning)
  in
  match td.Locked_lib.ttag with
  | None -> assert false (* opaque: the caller refuses first *)
  | Some tag ->
      { nspelling = "PlutusV3." ^ td.Locked_lib.tname;
        ntag = tag;
        nfields = List.map field td.Locked_lib.tfields }

(** The ScriptContext nominal the R2 context keys resolve through. *)
let script_context_nominal ~(span : S.span) : nominal =
  match !current_lib with
  | None -> assert false (* check_program always loads the library *)
  | Some lib -> (
      match
        List.find_opt
          (fun (t : Locked_lib.typedef) -> t.Locked_lib.tname = "ScriptContext")
          lib.Locked_lib.ltypes
      with
      | None ->
          refuse code_lib span
            "the PlutusV3 library declares no ScriptContext: the raw context \
             shape is missing, so anyValidator policies cannot check"
      | Some td -> (
          match td.Locked_lib.ttag, td.Locked_lib.tarity_only with
          | Some _, None -> nominal_of_typedef ~lib ~stack:[] td
          | _ ->
              refuse code_lib td.Locked_lib.tspan
                "the PlutusV3 ScriptContext must declare explicit fields (tx, \
                 redeemer, scriptInfo)"))

(** M4: resolve a TxInfo view path through the library's view declarations
    (never source text): the path must match a declared [TxInfo.*] view,
    and the view's prim must resolve through the primitive table.
    [code] is the caller's diagnostic code (E2827 under [tx], E2902 under
    [ctx]); [spelling] renders the path as written. *)
let tx_view ~(code : string) ~(span : S.span) ~(spelling : string)
    (keys : string list) : lexpr * ty =
  let lib =
    match !current_lib with
    | None -> assert false (* check_program always loads the library *)
    | Some lib -> lib
  in
  let declared =
    List.filter_map
      (fun (v : Locked_lib.view_decl) ->
        if v.Locked_lib.vtype = "TxInfo" then
          Some ("TxInfo." ^ String.concat "." v.Locked_lib.vpath)
        else None)
      lib.Locked_lib.lviews
  in
  let listing =
    if declared = [] then "the PlutusV3 library declares no TxInfo views"
    else "the declared TxInfo views are " ^ String.concat ", " declared
  in
  match
    List.find_opt
      (fun (v : Locked_lib.view_decl) ->
        v.Locked_lib.vtype = "TxInfo" && v.Locked_lib.vpath = keys)
      lib.Locked_lib.lviews
  with
  | None ->
      refuse code span
        (Printf.sprintf "unknown TxInfo view `%s`: %s; unknown keys fail \
                        checking and there is no fallback to a global name \
                        (KRD-06)" spelling listing)
  | Some v -> (
      match Locked_prim.view_prim_of_name v.Locked_lib.vprim with
      | Some Locked_prim.V_signatories -> (LTxSignatories, TBytesList)
      | Some Locked_prim.V_validity_from -> (LValidityFrom, TPosix)
      | Some Locked_prim.V_validity_to -> (LValidityTo, TPosix)
      | Some Locked_prim.V_mint_asset ->
          refuse code span
            (Printf.sprintf
               "the view `%s` takes the token name argument, as in \
                tx[`mint;`asset(`script;\"<token-name>\")]" spelling)
      | None ->
          refuse code span
            (Printf.sprintf
               "the view `%s` is declared but the primitive table implements \
                no such view" spelling))
