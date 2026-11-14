(* Karda locked surface: library-driven resolution (M4 split).

   The PlutusV3 adapter library cell plus the reads through its
   declarations: nominal types, the ScriptContext shape, and TxInfo views.
   The checker cluster (Locked_check) and the program entry
   (Locked_program) share this module. *)
open Locked_ast
(* The checking scope of one program: how imported datum modules resolve,
   the PlutusV3 adapter library the program checks against (the sibling
   file, else the embedded library — always loaded; nominal types, context
   keys, views and combinators resolve through its declarations), and the
   counter of fresh inlining names ([statetbl] keys and [$aN] argument
   bindings). One scope per [check_program] call. *)
type scope = {
  find_module : string -> FD.schema option;
  lib : Locked_lib.library;
  lib_trusted : bool;
      (* The adapter is the embedded library text. A sibling PlutusV3.karda
         shadowing it is user code: its checks are the program's own and
         never drop under an unchecked class. *)
  mutable next_id : int;
}

let fresh_static (scope : scope) (prefix : string) : string =
  scope.next_id <- scope.next_id + 1;
  Printf.sprintf "$%s%d" prefix scope.next_id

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
      | Locked_lib.FScalar ft -> field_of_ftype ft
      | Locked_lib.FData -> NFRaw
      | Locked_lib.FOpaque _ -> NFOpaque
      | Locked_lib.FShape kind -> NFShape kind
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
              | Some tag, Some arity -> NFTx (tag, arity)
              | None, _ -> NFOpaque))
    in
    (fname, meaning)
  in
  match td.Locked_lib.ttag with
  | None -> assert false (* opaque: the caller refuses first *)
  | Some tag ->
      { nspelling = "PlutusV3." ^ td.Locked_lib.tname;
        ntag = tag;
        nnoun = None;
        nfields = List.map field td.Locked_lib.tfields }

(** A cast target with a checked-TxInfo field (the ScriptContext) also
    checks that field and makes it the ambient transaction. *)
let ctx_shape_of (n : nominal) : ctx_shape option =
  let rec find pred i = function
    | [] -> None
    | (_, f) :: rest -> (
        match pred f with Some v -> Some (i, v) | None -> find pred (i + 1) rest)
  in
  match find (function NFTx (t, a) -> Some (t, a) | _ -> None) 0 n.nfields with
  | None -> None
  | Some (tx_idx, (tx_tag, tx_arity)) ->
      Some
        { tx_idx; tx_tag; tx_arity;
          si_idx =
            Option.map fst
              (find (function NFOpaque -> Some () | _ -> None) 0 n.nfields) }

(** The inlining stack names library lambdas with a leading marker byte:
    calls inside a library body may pass the checked transaction on to the
    program's policy; calls in program code may not (KRD-06). *)
let stack_name (l : lambda) : string =
  if l.lrole = RoleLibrary then "\001" ^ l.lname else l.lname

let in_library_body (stack : string list) : bool =
  match stack with n :: _ -> n <> "" && n.[0] = '\001' | [] -> false

(** The library's explicit-field types as static type values: the names a
    library body may spell in [cast[T; x]] position. *)
let library_statics (lib : Locked_lib.library) : (string * static) list =
  List.filter_map
        (fun (td : Locked_lib.typedef) ->
          match td.Locked_lib.ttag, td.Locked_lib.tarity_only with
          | Some _, None ->
              Some
                ( td.Locked_lib.tname,
                  SType
                    ( nominal_of_typedef ~lib ~stack:[] td,
                      "PlutusV3." ^ td.Locked_lib.tname ) )
          | _ -> None)
        lib.Locked_lib.ltypes

(** Order of the lambda list threaded into an inlined body.

    A library body threads library lambdas first; a program body threads
    its own first. Order is not the scope. [resolve_in_scope] drops
    program lambdas while the stack is inside a library body, so a
    program helper cannot capture a call the library wrote. The program
    lambdas stay in this list: the body of a callback the library
    applies is program code and still sees them. *)
let lambdas_for (callee : lambda) (lambdas : lambda list) : lambda list =
  let lib, user = List.partition (fun (l : lambda) -> l.lrole = RoleLibrary) lambdas in
  if callee.lrole = RoleLibrary then lib @ user else user @ lib

(** Resolve [name] in the scope of the body now being checked.

    A call written in the shipped library resolves in the library's own
    scope: library lambdas, then (when this returns [SNone]) the
    primitive table. A program lambda is not part of that scope, so an
    unused helper cannot capture [cast], [constrTag], [constrFields],
    [count], [first], or any other name the library writes. A callback
    the program passed is a parameter of the library lambda. It lives in
    the inlining table and is found before this search.

    A call written in program code keeps the threaded order from
    [lambdas_for]: the program's lambdas come first, so a program lambda
    still shadows a primitive for a call the program itself wrote
    (KRD-06). Entering that callback leaves the library frame, and the
    program order applies again. *)
let resolve_in_scope ~(stack : string list) ~(lambdas : lambda list)
    ~(statetbl : (string * static) list ref) (name : string) : static =
  let visible =
    if in_library_body stack then
      List.filter (fun (l : lambda) -> l.lrole = RoleLibrary) lambdas
    else lambdas
  in
  resolve_static ~lambdas:visible ~statetbl name

(** M4: resolve a TxInfo view path through the library's view declarations
    (never source text): the path must match a declared [TxInfo.*] view,
    and the view's prim must resolve through the primitive table.
    [code] is the caller's diagnostic code (E2827 under [tx], E2902 under
    [ctx]); [spelling] renders the path as written. *)
let tx_view ~(lib : Locked_lib.library) ~(code : string) ~(span : S.span)
    ~(spelling : string) (keys : string list) : lexpr * ty =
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
      | Some Locked_prim.V_signatories -> (LTxSignatories, TBytesList BEHash28)
      | Some Locked_prim.V_validity_from -> (LValidityFrom, TPosix)
      | Some Locked_prim.V_validity_to -> (LValidityTo, TPosix)
      | Some Locked_prim.V_mint_asset ->
          refuse code span
            (Printf.sprintf
               "the view `%s` takes the token name argument, as in \
                tx[`mint;`asset(`script;\"<token-name>\")]" spelling)
      | Some Locked_prim.V_mint_count_at ->
          refuse code span
            (Printf.sprintf
               "the view `%s` takes the policy slot, as in \
                tx[`mint;`count_at(`script)]" spelling)
      | Some Locked_prim.V_mint_count ->
          refuse code span
            (Printf.sprintf
               "the view `%s` reads the whole mint map, as in \
                tx[`mint;`count]" spelling)
      | Some Locked_prim.V_paid_to ->
          refuse code span
            (Printf.sprintf
               "the view `%s` takes the filter key, as in \
                tx[`outputs;`paid_to(KEY)]" spelling)
      | Some Locked_prim.V_inputs_txid -> (LInputsTxid, TBytesList BERow)
      | Some Locked_prim.V_inputs_index -> (LInputsIndex, TIntList)
      | Some Locked_prim.V_mint_policy -> (LMintPolicy, TBytesList BERow)
      | Some Locked_prim.V_mint_quantity -> (LMintQuantity, TIntList)
      | None ->
          refuse code span
            (Printf.sprintf
               "the view `%s` is declared but the primitive table implements \
                no such view" spelling))
