(** STRING/UNSTRING shape rules (CBL-63/64/65) and the MOVE
    literal-width rule (CBL-68), extracted from the legacy CPS
    lowering ([Transform] lane 31, [Transform_expr] CBL-68) as
    source-only checks, keeping the legacy diagnostics and
    precedence exactly. Like [Source_checks], the picture helpers
    are copied so the retired perf module is not depended on. *)

open Cabol_common.Ast

module Error = Transform_error

let same_ident a b = String.uppercase_ascii a = String.uppercase_ascii b
let up = String.uppercase_ascii

(** Picture helpers copied verbatim from the retired perf module
    (pure string arithmetic), as in [Source_checks]. *)
let pic_expand_repeats s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '(' && i > 0 then
      match String.index_from_opt s (i + 1) ')' with
      | None ->
          Buffer.add_char buf s.[i];
          go (i + 1)
      | Some close ->
          (* R2 PIC overflow guard: clamp expansion repeats (Z-decoded)
             so a huge [(n)] cannot loop/OOM into an unbounded buffer. *)
          let reps =
            match (try Some (Z.of_string (String.sub s (i + 1) (close - i - 1))) with _ -> None) with
            | Some z when z > Z.zero ->
                if z > Z.of_int 10000 then 10000 else Z.to_int z
            | _ -> 1
          in
          for _ = 2 to reps do
            Buffer.add_char buf s.[i - 1]
          done;
          go (close + 1)
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

let pic_float_digits intpart =
  let n = String.length intpart in
  let is_float = function '$' | '-' | '+' -> true | _ -> false in
  let is_float_insertion = function ',' | 'B' | '0' | '/' -> true | _ -> false in
  let rec go i acc =
    if i >= n then acc
    else if not (is_float intpart.[i]) then go (i + 1) acc
    else
      let c = intpart.[i] in
      let floats = ref 1 in
      let rec run j =
        if j < n && (intpart.[j] = c || is_float_insertion intpart.[j]) then begin
          if intpart.[j] = c then incr floats;
          run (j + 1)
        end
        else j
      in
      let j = run (i + 1) in
      go j (acc + max 0 (!floats - 1))
  in
  go 0 0

let pic_has_digit_positions pic =
  let upper = String.uppercase_ascii pic in
  let n = String.length upper in
  let rec has_digit i =
    if i >= n then false
    else
      let c = upper.[i] in
      (c = '9' || c = 'Z' || c = '*') || has_digit (i + 1)
  in
  if has_digit 0 then true
  else pic_float_digits (pic_expand_repeats upper) > 0

let pic_is_numeric_storage pic =
  let has c = String.contains pic c in
  (not (has 'X' || has 'x' || has 'A' || has 'a'))
  && pic_has_digit_positions pic

(** True iff [desc]'s initial binding is a UPLC integer — the exact
    mirror of the lowering's [ws_desc_binds_integer]: a present VALUE
    binds by kind (integer/boolean/other identifiers bind integers;
    literals and LOW-VALUE(S) bind bytes); with no VALUE,
    Binary/Data usage binds empty bytes, a numeric-storage picture
    binds integer zero, anything else empty bytes. *)
let ws_desc_binds_integer (desc : data_description) =
  match desc.value with
  | Some (OpLiteral _) -> false
  | Some (OpIdentifier id) -> (
      match up id with
      | "LOW-VALUE" | "LOW-VALUES" -> false
      | _ -> true)
  | Some _ -> true
  | None -> (
      match desc.usage with
      | Some (Binary | Data) -> false
      | _ -> (
          match desc.picture with
          | Some pic when pic_is_numeric_storage pic -> true
          | _ -> false))

(** True iff [desc] has subordinate DATA items — a level-88
    condition-name child never makes an item a group. (The CBL-68
    scalar gate; CBL-63/64/65 keep the legacy raw [subordinates]
    test instead.) *)
let has_data_children (desc : data_description) =
  List.exists
    (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d -> d.level <> Level88
      | ConditionName _ -> false)
    desc.subordinates

(** Declared PIC width in bytes (CBL-68; shared with the VALUE-width
    rule in [Source_checks]). *)
let pic_display_width name pic loc =
  (* Canonical width via [Redefines_utils.pic_length] (all display
     positions, count-includes-symbol repeats); the former X/9/A-only
     count miscounted edited PICs (Z/*/$/B/0/-/+). The CU-130
     out-of-range repetition guard is preserved above the delegate. *)
  let n = String.length pic in
  let rec check_repeats i =
    if i >= n then ()
    else if pic.[i] = '(' then
      match String.index_from_opt pic (i + 1) ')' with
      | None -> check_repeats (i + 1)
      | Some close ->
          let digits = String.sub pic (i + 1) (close - i - 1) in
          if digits <> "" && int_of_string_opt digits = None then
            Error.raise_located (Some loc)
              (Printf.sprintf
                 "%s declared as PIC %s: picture repetition count is out \
                  of range (integer literals are bounded by \
                  +/- (2^62-1) = 4611686018427387903 on the 63-bit \
                  integer path); use a count inside that range"
                 name pic)
          else check_repeats (close + 1)
    else check_repeats (i + 1)
  in
  check_repeats 0;
  Redefines_utils.pic_length pic

type env = {
  prog : program;
  ws_entries : data_entry node list;
  linkage_records : (string * loc * data_entry node list) list;
  shadow : string list; (* uppercase binder names shadowing decls *)
}

let select_name = function
  | SelectScript (n, _) | SelectKeyHash (n, _) | SelectData (n, _)
  | SelectUtxo (n, _) | SelectReferenceInput (n, _, _) | SelectBytes (n, _, _)
  | SelectAddress (n, _, _) ->
      n

let indexed_by_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            let acc =
              match d.occurs with
              | Some (_, Some idx) -> idx :: acc
              | _ -> acc
            in
            walk acc d.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  walk [] entries

let make_env prog =
  let selects =
    List.map select_name
      (prog.environment.node.reference_inputs
      @ prog.environment.node.reference_scripts)
  in
  let script_params = List.map fst prog.script_parameters in
  let proc = prog.procedure.node in
  let using =
    (match proc.procedure_using with Some n -> [ n ] | None -> [])
    @ List.concat_map (fun (ep : entry_point node) -> ep.node.entry_using)
        proc.entry_points
  in
  let indexed =
    indexed_by_names prog.data.node.working_storage
    @ List.concat_map (fun (_, _, e) -> indexed_by_names e)
        prog.data.node.linkage_records
  in
  {
    prog;
    ws_entries = prog.data.node.working_storage;
    linkage_records = prog.data.node.linkage_records;
    shadow = List.map up (selects @ script_params @ using @ indexed);
  }

let bind env names = { env with shadow = List.map up names @ env.shadow }
let is_shadow env name = List.mem (up name) env.shadow

(** First declaration named [name] (case-insensitive), WORKING-STORAGE
    first then LINKAGE records in order, depth-first — the legacy
    [find_data_desc] judgement CBL-63/64/65 keep. *)
let find_data_desc env name =
  let rec scan entries =
    List.find_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | DataDescription d when same_ident d.name name -> Some d
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan env.ws_entries with
  | Some _ as found -> found
  | None -> List.find_map (fun (_, _, entries) -> scan entries) env.linkage_records

(** WORKING-STORAGE-only first match (CBL-68 judges WS storage; a
    LINKAGE destination is CBL-57's, already refused before this
    pass, and linkage-only names resolve to no description). *)
let find_ws_desc env name =
  let rec scan entries =
    List.find_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | DataDescription d when same_ident d.name name -> Some d
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  scan env.ws_entries

(** The WORKING-STORAGE declaration named [field] whose ancestor
    chain contains [records] (written nearest-first) in order — the
    COBOL qualification the legacy qualified-chain resolution uses. *)
let find_qualified_desc env field records =
  let rec subseq needle hay =
    match needle, hay with
    | [], _ -> true
    | _, [] -> false
    | r :: rs, h :: hs ->
        if same_ident r h then subseq rs hs else subseq needle hs
  in
  (* [ancestors] is nearest-first (immediate parent at the head): the
     written qualifiers must appear in it in order. *)
  let rec scan ancestors entries =
    List.find_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> None
        | DataDescription d ->
            if same_ident d.name field && subseq records ancestors then Some d
            else scan (d.name :: ancestors) d.subordinates)
      entries
  in
  scan [] env.ws_entries

(** The [target]-th written-operand location of [stmt], by physical
    identity into [write_span_stmts]; the statement location when
    the parser recorded no entry (the legacy fallback). *)
let write_loc env stmt target =
  match List.find_opt (fun (n, _) -> n == stmt) env.prog.write_span_stmts with
  | Some (_, locs) -> (
      match List.nth_opt locs target with Some l -> l | None -> stmt.loc)
  | None -> stmt.loc

(** True iff [pic] denotes an alphanumeric slot (PIC X/A,
    case-insensitive). *)
let pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

(** CBL-63: [name] (written at [loc]) must be an elementary
    alphanumeric byte slot. [role] is ["STRING INTO target"] or
    ["UNSTRING receiver"]. Undeclared names keep the legacy
    leniency for unknown names. *)
let check_string_target env loc name role =
  match find_data_desc env name with
  | None -> ()
  | Some d ->
      let reason =
        if d.subordinates <> [] then Some "it is a group item"
        else if d.occurs <> None then Some "it is an OCCURS table"
        else if d.occurs_dynamic then Some "it is an OCCURS DYNAMIC list"
        else if d.redefines <> None then Some "it is a REDEFINES alias"
        else if d.map_of <> None then Some "it is a MAP-OF item"
        else if d.optional_item then Some "it is an OPTIONAL item"
        else (
          match d.usage with
          | Some Data -> Some "it holds raw Data (USAGE DATA), not bytes"
          | Some (Comp5 | Binary | Blockchain _ | OctetVector | ComputationalX) ->
              Some "it is not a display-alphanumeric item"
          | Some Display | None -> (
              match d.picture with
              | None -> None
              | Some pic ->
                  if pic_is_alpha pic then None
                  else Some ("it is declared as PIC " ^ pic)))
      in
      (match reason with
      | None -> ()
      | Some why ->
          Error.raise
            (Error.StringRule
               ( loc,
                 "CBL-63",
                 Printf.sprintf
                   "%s %s must be an elementary alphanumeric (PIC X) \
                    item: %s."
                   role name why)))

(** [None] when the item is known to hold an integer, [Some why]
    when the compiler binds it to bytes instead (the no-VALUE leg of
    the legacy integer-binding decision). *)
let integer_binding_error d =
  match d.value with
  | Some (OpInteger _) | Some (OpBool _) -> None
  | Some (OpLiteral s) ->
      Some (Printf.sprintf "its VALUE %S binds bytes, not an integer" s)
  | Some (OpIdentifier id) ->
      Some (Printf.sprintf "its VALUE %s binds bytes, not an integer" id)
  | Some _ -> Some "its VALUE binds bytes, not an integer"
  | None -> (
      match d.picture with
      | Some pic when pic_is_numeric_storage pic -> None
      | _ ->
          Some
            "it has no VALUE clause and no numeric PIC, so it holds an \
             empty bytestring, not an integer")

(** Classify [name] as an integer slot for CBL-64/65: [Ok pic]
    ([pic] is [None] for a PIC-less item with an integer VALUE, whose
    size cannot be checked statically) or [Error why]. Undeclared
    names are [Ok None] (legacy leniency). *)
let integer_slot env name =
  match find_data_desc env name with
  | None -> Ok None
  | Some d ->
      if d.subordinates <> [] then Error "it is a group item"
      else if d.occurs <> None then Error "it is an OCCURS table"
      else if d.occurs_dynamic then Error "it is an OCCURS DYNAMIC list"
      else if d.redefines <> None then Error "it is a REDEFINES alias"
      else if d.map_of <> None then Error "it is a MAP-OF item"
      else if d.optional_item then Error "it is an OPTIONAL item"
      else (
        match d.picture with
        | Some pic when pic_is_alpha pic ->
            Error ("it is declared as PIC " ^ pic)
        | _ -> (
            match d.value with
            | Some _ when ws_desc_binds_integer d -> Ok d.picture
            | Some (OpLiteral s) ->
                Error
                  (Printf.sprintf
                     "its VALUE %S binds bytes, not an integer" s)
            | Some (OpIdentifier id) ->
                Error
                  (Printf.sprintf
                     "its VALUE %s binds bytes, not an integer" id)
            | Some _ -> Error "its VALUE binds bytes, not an integer"
            | None -> (
                match d.usage with
                | Some Data -> Error "it holds raw Data (USAGE DATA)"
                | Some Binary ->
                    Error
                      "it is declared USAGE BINARY, which the compiler \
                       initializes to an empty bytestring, not an integer"
                | _ -> (
                    match integer_binding_error d with
                    | None -> Ok d.picture
                    | Some why -> Error why))))

(** Integer-part display width of a picture: [pic_length] of the
    part before any [V] ([S] is skipped by [pic_length]). *)
let int_capacity pic =
  let upper = up pic in
  let intpart =
    match String.index_opt upper 'V' with
    | None -> upper
    | Some i -> String.sub upper 0 i
  in
  Redefines_utils.pic_length intpart

(** CBL-64: [name] (written at [loc]) must be an integer item large
    enough to hold [need] ([size_name] size [n] + 1); [need] is
    [None] when no static size is known, skipping the size half. *)
let check_string_pointer env loc name ~need ~size_name ~n what =
  match integer_slot env name with
  | Error why ->
      let hold =
        match need with
        | None -> "large enough to hold the size + 1"
        | Some bound ->
            Printf.sprintf "large enough to hold %d (%s size %d + 1)" bound
              size_name n
      in
      Error.raise
        (Error.StringRule
           ( loc,
             "CBL-64",
             Printf.sprintf "%s pointer %s must be an integer item %s: %s."
               what name hold why))
  | Ok pic -> (
      match (pic, need) with
      | Some p, Some bound ->
          let cap = int_capacity p in
          let digits = String.length (string_of_int bound) in
          if cap < digits then
            Error.raise
              (Error.StringRule
                 ( loc,
                   "CBL-64",
                   Printf.sprintf
                     "%s pointer %s (PIC %s) holds at most %s but must \
                      hold %d (%s size %d + 1): use PIC 9(%d) or larger."
                     what name p (String.make cap '9') bound size_name n
                     digits))
      | _ -> ())

(** CBL-65: [name] (written at [loc]) must be an integer item. *)
let check_string_tally env loc name =
  match integer_slot env name with
  | Ok _ -> ()
  | Error why ->
      Error.raise
        (Error.StringRule
           ( loc,
             "CBL-65",
             Printf.sprintf
               "UNSTRING TALLYING IN counter %s must be an integer \
                item: %s."
               name why))

(** Declared byte width of a STRING target: the PIC width, or [None]
    for a PIC-less/unresolved item. *)
let string_target_size env name =
  match find_data_desc env name with
  | Some { picture = Some pic; _ } -> Some (Redefines_utils.pic_length pic)
  | _ -> None

(** Declared byte width of an UNSTRING source operand: the PIC
    width for identifiers, the literal byte length for literals,
    [None] when only the runtime length is known. *)
let unstring_source_size env = function
  | OpIdentifier id -> (
      match find_data_desc env id with
      | Some { picture = Some pic; _ } -> Some (Redefines_utils.pic_length pic)
      | _ -> None)
  | OpLiteral s -> Some (String.length s)
  | _ -> None

(** CBL-68 scalar gate for a plain (non-REDEFINES) resolution:
    elementary, no OCCURS of its own. *)
let own_scalar d =
  (not (has_data_children d)) && d.occurs = None && not d.occurs_dynamic

(** Bare-name MOVE destination resolution: [(desc, scalar)] for the
    WORKING-STORAGE declaration the write denotes, or [None] when a
    binder shadows the name or no WS declaration exists. A REDEFINES
    alias is judged by the alias picture and is scalar iff the
    alias carries no OCCURS of its own (the legacy synthesized
    alias record). *)
let bare_dest env name =
  if is_shadow env name then None
  else
    match find_ws_desc env name with
    | None -> None
    | Some d when d.redefines <> None ->
        Some (d, d.occurs = None && not d.occurs_dynamic)
    | Some d -> Some (d, own_scalar d)

(** Qualified MOVE destination: the qualified WS declaration when
    the chain resolves, else the legacy bare-name fallback. *)
let qualified_dest env field records =
  match find_qualified_desc env field records with
  | Some d -> Some (d, own_scalar d)
  | None -> bare_dest env field

(** True iff [d] may describe one OCCURS element: no DATA children,
    no MAP-OF, not optional, DISPLAY usage (an OCCURS of its own is
    allowed — one occurrence is the scalar element). *)
let element_shape d =
  (not (has_data_children d))
  && d.map_of = None && not d.optional_item
  && (match d.usage with None | Some Display -> true | _ -> false)

(** Subscripted MOVE destination element declaration, or [None]
    (shadowed, REDEFINES-aliased, or non-element shape). *)
let element_dest env arr =
  if is_shadow env arr then None
  else
    match find_ws_desc env arr with
    | Some d when d.redefines = None && element_shape d -> Some d
    | _ -> None

(** CBL-68: a MOVE literal whose length differs from the
    destination's declared PIC X/A width is a compile error on the
    Cardano target. Mirrors the VALUE-width exemptions (an empty
    literal — SPACES parses to it — passes; hex literals count
    decoded bytes). Only alphanumeric destinations are checked (a
    numeric destination with an alphanumeric literal is refused by
    the semantic check), and only the destination shapes the legacy
    rule judged: bare, qualified, and single-subscript destinations
    (a multi-dimensional subscript and a qualified-array destination
    resolve to no description and stay silent). Located at the MOVE
    literal's span. *)
let check_move_literal_width env src dest =
  match (src.node, dest) with
  | OpLiteral s, destop when String.length s > 0 ->
      let resolved =
        match destop with
        | OpIdentifier name ->
            Option.map (fun (d, sc) -> (d, sc, name)) (bare_dest env name)
        | OpQualified (field, record) ->
            Option.map
              (fun (d, sc) -> (d, sc, field))
              (qualified_dest env field [ record ])
        | OpQualifiedMulti (field, records) ->
            Option.map
              (fun (d, sc) -> (d, sc, field))
              (qualified_dest env field records)
        | OpArrayAccess (arr, [ _ ]) ->
            Option.map (fun d -> (d, true, arr)) (element_dest env arr)
        | OpArrayAccess _ | OpQualifiedArray _ -> None
        | _ -> None
      in
      (match resolved with
      | Some (d, true, name) -> (
          match d.picture with
          | Some pic when pic_is_alpha pic ->
              let w = pic_display_width name pic src.loc in
              let n = String.length s in
              if w <> n then
                Error.raise
                  (Error.StringRule
                     ( src.loc,
                       "CBL-68",
                       Printf.sprintf
                         "literal is %d bytes but %s is PIC %s; use a \
                          %d-byte literal or PIC X(%d)"
                         n name pic w n ))
          | _ -> ())
      | _ -> ())
  | _ -> ()

(** Every statement of the paragraphs and entry points, in source
    order, recursing into nested bodies in lowering order — the
    first refusal wins, as in the legacy lowering. Written-operand
    indices (STRING: [target; pointer?]; UNSTRING: [targets...;
    pointer?; tallying?]; MOVE: [dest]) mirror the parser's
    write-span recording. *)
let rec stmts env ss = List.iter (stmt env) ss

and stmt env st =
  let wloc i = write_loc env st i in
  let opt_stmts = Option.iter (stmts env) in
  match st.node with
  | IfStmt { then_stmts; else_stmts; _ } ->
      stmts env then_stmts;
      opt_stmts else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter (fun (_, s) -> stmts env s) when_clauses;
      opt_stmts when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm -> stmts (bind env arm.arm_binds) arm.arm_stmts)
        arms;
      opt_stmts when_other
  | PerformStmt p -> perform env p
  | MoveStmt (src, dest) -> check_move_literal_width env src dest
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      stmts env at_end;
      List.iter (fun (_, s) -> stmts env s) when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, s); _ }) ->
      stmts env at_end;
      stmts env s
  | StringStmt s ->
      check_string_target env (wloc 0) s.target "STRING INTO target";
      let target_size = string_target_size env s.target in
      let pointer_need = Option.map (fun n -> n + 1) target_size in
      let target_n = Option.value ~default:0 target_size in
      Option.iter
        (fun p ->
          check_string_pointer env (wloc 1) p ~need:pointer_need
            ~size_name:"target" ~n:target_n "STRING")
        s.string_pointer
  | UnstringStmt u ->
      List.iteri
        (fun i t ->
          check_string_target env (wloc i) t "UNSTRING receiver")
        u.targets;
      let src_size = unstring_source_size env u.source in
      let pointer_need = Option.map (fun n -> n + 1) src_size in
      let src_n = Option.value ~default:0 src_size in
      let n_targets = List.length u.targets in
      (match u.unstring_pointer with
      | None -> ()
      | Some p ->
          check_string_pointer env (wloc n_targets) p ~need:pointer_need
            ~size_name:"source" ~n:src_n "UNSTRING");
      let after_pointer =
        match u.unstring_pointer with None -> n_targets | Some _ -> n_targets + 1
      in
      Option.iter
        (fun t -> check_string_tally env (wloc after_pointer) t)
        u.tallying
  | MoveDisclosureStmt _ | MoveCorresponding _ | InspectStmt _
  | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt | DisplayStmt _
  | SetStmt _ | CallStmt _ | ExitCircuitStmt | ExitPerformStmt
  | ExitPerformCycleStmt | ContinueStmt ->
      ()

and perform env = function
  | PerformVarying { body; _ } -> stmts env body
  | PerformUntil { body; _ } | PerformTimes { body; _ } -> stmts env body
  | PerformVaryingMap { body; key_var; value_var; _ } ->
      stmts (bind env [ key_var; value_var ]) body
  | PerformTestAfter inner -> perform env inner
  | PerformParagraph _ | PerformThru _ -> ()

let validate (prog : program) =
  if prog.environment.node.compiler_target = CardanoUplcV3 then (
    let env = make_env prog in
    let proc = prog.procedure.node in
    List.iter
      (fun (p : paragraph node) -> List.iter (stmts env) p.node.sentences)
      proc.paragraphs;
    List.iter
      (fun (ep : entry_point node) ->
        List.iter (stmts env) ep.node.entry_sentences)
      proc.entry_points)
