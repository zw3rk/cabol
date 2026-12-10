(** Compile-time script-parameter application (R4-P0).

    See [apply_params.mli] for the sidecar contract and the design-review
    (i-a) seam: sidecar values substitute the declared LEADING binders
    pre-optimize; the applied instance is the only deployable artifact.
    Pure — no filesystem, no process. *)

open Cabol_uplc

type sidecar = {
  sc_path : string;
  sc_text : string;
  sc_entries : (string * Uplc_ast.data) list;
}

(* ------------------------------------------------------------------ *)
(* Small pure helpers                                                  *)
(* ------------------------------------------------------------------ *)

let lowercase_hex_of_bytes (b : bytes) : string =
  let len = Bytes.length b in
  let out = Bytes.create (2 * len) in
  let hex = "0123456789abcdef" in
  for i = 0 to len - 1 do
    let c = Bytes.get b i in
    Bytes.set out (2 * i) hex.[Char.code c lsr 4];
    Bytes.set out ((2 * i) + 1) hex.[Char.code c land 15]
  done;
  Bytes.to_string out

let canonical_data (d : Uplc_ast.data) : string =
  let open Uplc_ast in
  let rec go = function
    | I z -> Printf.sprintf "i(%s)" (Z.to_string z)
    | B b -> Printf.sprintf "b(%s)" (lowercase_hex_of_bytes b)
    | Constr (tag, fields) ->
        Printf.sprintf "con(%s;%s)" (Z.to_string tag)
          (String.concat "," (List.map go fields))
    | DataList ds -> "[" ^ String.concat "," (List.map go ds) ^ "]"
    | Map kvs ->
        let entries =
          List.map (fun (k, v) -> go k ^ "=" ^ go v) kvs
        in
        (* Canonical order: sort by rendering, so map entries that only
           differ in sidecar order digest identically. *)
        "{" ^ String.concat ";" (List.sort String.compare entries) ^ "}"
  in
  go d

(* ------------------------------------------------------------------ *)
(* Located sidecar diagnostics                                         *)
(* ------------------------------------------------------------------ *)

(* Sidecar positions: line is 1-based, column 0-based. Entry positions
   come from scanning the raw text for the entry's JSON-quoted name — the
   sidecar shape is pinned (unique names, declaration order), so the
   k-th textual occurrence of the quoted name is entry k. The "params"
   key is the anchor for file-level errors. *)

let line_col_of_offset (text : string) (offset : int) : int * int =
  let limit = min offset (String.length text) in
  let rec go i line col =
    if i >= limit then (line, col)
    else if text.[i] = '\n' then go (i + 1) (line + 1) 0
    else go (i + 1) line (col + 1)
  in
  go 0 1 0

let loc_at_offset path text offset =
  let line, col = line_col_of_offset text offset in
  { Diagnostic.filename = path; line_start = line; line_end = line;
    col_start = col; col_end = col }

(* First byte offset at/after [from_] where [needle] occurs. *)
let find_from (text : string) (needle : string) (from_ : int) : int option =
  let n = String.length text and m = String.length needle in
  if m = 0 then None
  else
    let rec go i =
      if i + m > n then None
      else if String.sub text i m = needle then Some i
      else go (i + 1)
    in
    go from_

(* The occurrence number [k] (1-based) of [needle] in [text]. *)
let find_nth (text : string) (needle : string) (k : int) : int option =
  let rec go i k =
    if k <= 0 then Some i
    else
      match find_from text needle i with
      | Some j -> go (j + String.length needle) (k - 1)
      | None -> None
  in
  go 0 k

let quoted_name (name : string) : string =
  Yojson.Safe.to_string (`String name)

let params_anchor (text : string) : int =
  match find_nth text "\"params\"" 1 with
  | Some off -> off
  | None -> 0

let param_error ?language_id ~code ~message ?primary () : Diagnostic.t =
  Diagnostic.error ~code ~message ?primary ~origin:Diagnostic.Backend
    ?language_id ()

(* The JSON parser's message may carry "line L, column C"; extract it
   defensively, else fall back to the file start. *)
let loc_of_json_error path text (message : string) : Diagnostic.loc =
  let index_of prefix =
    let m = String.length prefix and n = String.length message in
    let rec go i =
      if i + m > n then None
      else if String.sub message i m = prefix then Some (i + m)
      else go (i + 1)
    in
    go 0
  in
  let digits_from j =
    let rec go j acc =
      if j < String.length message && message.[j] >= '0'
         && message.[j] <= '9'
      then go (j + 1) ((acc * 10) + (Char.code message.[j] - 48))
      else if acc = 0 then None
      else Some acc
    in
    go j 0
  in
  let parsed =
    match (index_of "line ", index_of "column ") with
    | Some a, Some b -> (
        match (digits_from a, digits_from b) with
        | Some line, Some col when line >= 1 && col >= 0 ->
            Some (line, col)
        | _ -> None)
    | _ -> None
  in
  match parsed with
  | Some (line, col) ->
      let max_line = List.length (String.split_on_char '\n' text) in
      { Diagnostic.filename = path;
        line_start = min line max_line;
        line_end = min line max_line;
        col_start = col;
        col_end = col }
  | None -> loc_at_offset path text 0

(* ------------------------------------------------------------------ *)
(* Sidecar parsing                                                     *)
(* ------------------------------------------------------------------ *)

let strip_hex_prefix (s : string) : string =
  if String.length s >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X')
  then String.sub s 2 (String.length s - 2)
  else s

(* Strict entry reader: exactly {"name": string, "data": hex-string}. *)
let entry_of_json path text index (entry : Yojson.Safe.t) :
    (string * Uplc_ast.data, Diagnostic.t) result =
  let fail message =
    Error
      (param_error ?language_id:None ~code:"BE-PARAM-SIDECAR" ~message
         ~primary:(loc_at_offset path text (params_anchor text))
         ())
  in
  match entry with
  | `Assoc kv -> (
      let known = List.for_all (fun (k, _) -> k = "name" || k = "data") kv in
      if not known then
        fail
          (Printf.sprintf
             "sidecar parameter %d has unknown keys; an entry carries \
              exactly {\"name\", \"data\"}"
             index)
      else
        let name = Option.map snd (List.find_opt (fun (k, _) -> k = "name") kv)
        and data = Option.map snd (List.find_opt (fun (k, _) -> k = "data") kv)
        in
        match (name, data) with
        | Some (`String name), Some (`String hex) when name <> "" ->
            if String.length hex = 0 then
              fail
                (Printf.sprintf "sidecar parameter %d (%s): empty data" index
                   name)
            else
              (match
                 Cabol_kernel.Plutus_data_cbor.decode_hex
                   (strip_hex_prefix hex)
               with
               | Ok d -> Ok (name, d)
               | Error err ->
                   let off =
                     match find_nth text (quoted_name name) (index + 1) with
                     | Some off -> off
                     | None -> params_anchor text
                   in
                   Error
                     (param_error ?language_id:None ~code:"BE-PARAM-DATA"
                        ~message:
                          (Printf.sprintf
                             "sidecar parameter %d (%s) is not Plutus Data \
                              CBOR: %s"
                             index name
                             (Cabol_kernel.Plutus_data_cbor.error_to_string
                                err))
                        ~primary:(loc_at_offset path text off)
                        ()))
        | Some (`String _), Some (`String _) ->
            fail "sidecar parameter name must be a non-empty string"
        | _ ->
            fail
              (Printf.sprintf
                 "sidecar parameter %d carries {\"name\": <string>, \
                  \"data\": <cbor-hex string>}; both keys are required"
                 index))
  | _ ->
      fail
        (Printf.sprintf "sidecar parameter %d is not a JSON object" index)

let parse_sidecar ~(path : string) ~(text : string) :
    (sidecar, Diagnostic.t list) result =
  let parsed =
    try Ok (Yojson.Safe.from_string text) with
    | Yojson.Json_error message ->
        Error
          [
            param_error ?language_id:None ~code:"BE-PARAM-SIDECAR"
              ~message:("sidecar is not valid JSON: " ^ message)
              ~primary:(loc_of_json_error path text message)
              ();
          ]
  in
  match parsed with
  | Error diags -> Error diags
  | Ok json -> (
      match json with
      | `Assoc [ ("params", `List entries) ] -> (
          let results =
            List.mapi (fun i e -> entry_of_json path text i e) entries
          in
          let errors =
            List.filter_map
              (function Error d -> Some d | Ok _ -> None)
              results
          in
          if errors <> [] then Error errors
          else
            Ok
              {
                sc_path = path;
                sc_text = text;
                sc_entries =
                  List.map
                    (function
                      | Ok (name, d) -> (name, d)
                      | Error _ -> assert false (* errors filtered above *))
                    results;
              })
      | _ ->
          Error
            [
              param_error ?language_id:None ~code:"BE-PARAM-SIDECAR"
                ~message:
                  "sidecar must be a JSON object {\"params\": [ ... ]}"
                ~primary:(loc_at_offset path text (params_anchor text))
                ();
            ])

(* ------------------------------------------------------------------ *)
(* Binding a sidecar to a declaration                                  *)
(* ------------------------------------------------------------------ *)

let bind ~(declared : string list) ~(sidecar : sidecar) :
    (Backend_config.script_param list, Diagnostic.t list) result =
  let path = sidecar.sc_path and text = sidecar.sc_text in
  let loc_of_entry index name =
    let off =
      match find_nth text (quoted_name name) (index + 1) with
      | Some off -> off
      | None -> params_anchor text
    in
    loc_at_offset path text off
  in
  let n_declared = List.length declared in
  let n_entries = List.length sidecar.sc_entries in
  if n_entries <> n_declared then
    Error
      [
        param_error ?language_id:None ~code:"BE-PARAM-ARITY"
          ~message:
            (Printf.sprintf
               "sidecar carries %d parameter value(s) but the artifact \
                declares %d: %s"
               n_entries n_declared
               (String.concat ", " declared))
          ~primary:(loc_at_offset path text (params_anchor text))
          ();
      ]
  else
    let rec go index declared entries acc =
      match (declared, entries) with
      | [], [] -> Ok (List.rev acc)
      | want :: dtail, (got, d) :: etail ->
          if want <> got then
            let in_declared = List.mem got declared in
            Error
              [
                param_error ?language_id:None ~code:"BE-PARAM-NAME"
                  ~message:
                    (if in_declared then
                       Printf.sprintf
                         "sidecar parameter %d is out of order: expected \
                          %s (declaration order), found %s"
                         index want got
                     else
                       Printf.sprintf
                         "sidecar parameter %d names unknown parameter %s; \
                          the artifact declares: %s"
                         index got (String.concat ", " declared))
                  ~primary:(loc_of_entry index got)
                  ();
              ]
          else
            go (index + 1) dtail etail
              ({ Backend_config.sp_name = want; sp_data = Some d } :: acc)
      | [], _ :: _ | _ :: _, [] ->
          assert false (* arity pre-checked above *)
    in
    go 0 declared sidecar.sc_entries []

let parse_and_bind ~declared ~path ~text =
  match parse_sidecar ~path ~text with
  | Error diags -> Error diags
  | Ok sidecar -> bind ~declared ~sidecar

(* ------------------------------------------------------------------ *)
(* Sidecar values against the declared types (ruling of 2026-10-13)    *)
(* ------------------------------------------------------------------ *)

type param_shape = Any_data | Integer_data | Bytes_data of int option

type param_expect = {
  pe_name : string;
  pe_shape : param_shape;
  pe_label : string;
}

let describe_data ~with_length (d : Uplc_ast.data) : string =
  match d with
  | Uplc_ast.B b when with_length ->
      Printf.sprintf "a byte string of %d bytes" (Bytes.length b)
  | Uplc_ast.B _ -> "a byte string"
  | Uplc_ast.I _ -> "an integer"
  | Uplc_ast.Constr _ -> "a constructor"
  | Uplc_ast.Map _ -> "a map"
  | Uplc_ast.DataList _ -> "a list"

let shape_fits (shape : param_shape) (d : Uplc_ast.data) : bool =
  match (shape, d) with
  | Any_data, _ -> true
  | Integer_data, Uplc_ast.I _ -> true
  | Bytes_data None, Uplc_ast.B _ -> true
  | Bytes_data (Some n), Uplc_ast.B b -> Bytes.length b = n
  | _ -> false

(* Sidecar location of a parameter: line and column (column from 0, as
   [BE-PARAM-NAME] prints it) of the first textual occurrence of the
   quoted name; sidecar names are unique. No match: the file start. *)
let entry_loc_first ~path ~text name =
  let off =
    match find_from text (quoted_name name) 0 with Some o -> o | None -> 0
  in
  loc_at_offset path text off

let check_types ?sidecar ~(expect : param_expect list)
    (params : Backend_config.script_param list) : Diagnostic.t list =
  (* Pair by name: for each bound parameter (in bound order), every
     [expect] entry with its name applies. A bound parameter without an
     entry is not checked; an entry without a bound parameter yields
     nothing. No dependence on length or order. *)
  List.concat_map
    (fun (sp : Backend_config.script_param) ->
      List.concat_map
        (fun pe ->
          if not (String.equal pe.pe_name sp.Backend_config.sp_name) then []
          else
      match sp.Backend_config.sp_data with
      | None -> []
      | Some d when shape_fits pe.pe_shape d -> []
      | Some d ->
          let with_length =
            match pe.pe_shape with Bytes_data (Some _) -> true | _ -> false
          in
          let primary =
            Option.map
              (fun (path, text) -> entry_loc_first ~path ~text pe.pe_name)
              sidecar
          in
          [
            param_error ?language_id:None ~code:"BE-PARAM-TYPE"
              ~message:
                (Printf.sprintf "parameter '%s' %s, but the sidecar value is %s"
                   pe.pe_name pe.pe_label (describe_data ~with_length d))
              ?primary ();
          ])
        expect)
    params

(* ------------------------------------------------------------------ *)
(* Declaration queries                                                 *)
(* ------------------------------------------------------------------ *)

let declared_names (params : Backend_config.script_param list) : string list
    =
  List.map (fun p -> p.Backend_config.sp_name) params

let all_valued (params : Backend_config.script_param list) : bool =
  List.for_all (fun p -> p.Backend_config.sp_data <> None) params

let unvalued_names (params : Backend_config.script_param list) : string list
    =
  List.filter_map
    (fun p ->
      match p.Backend_config.sp_data with
      | None -> Some p.Backend_config.sp_name
      | Some _ -> None)
    params

(* ------------------------------------------------------------------ *)
(* Canonical rendering + digest                                        *)
(* ------------------------------------------------------------------ *)

let json_string (s : string) : string = Yojson.Safe.to_string (`String s)

let canonical_rendering (params : Backend_config.script_param list) : string
    =
  let entry p =
    match p.Backend_config.sp_data with
    | Some d ->
        Printf.sprintf "{\"name\":%s,\"data\":\"%s\"}"
          (json_string p.Backend_config.sp_name)
          (canonical_data d)
    | None ->
        Printf.sprintf "{\"name\":%s}" (json_string p.Backend_config.sp_name)
  in
  Printf.sprintf "{\"params\":[%s]}"
    (String.concat "," (List.map entry params))

let digest (params : Backend_config.script_param list) : string =
  Cabol_common.Sha256.hex_string (canonical_rendering params)

(* ------------------------------------------------------------------ *)
(* Binder-order law                                                    *)
(* ------------------------------------------------------------------ *)

let check_declared_binders ?language_id
    ~(declared : Backend_config.script_param list)
    ~(entry_binders : string list) () : Diagnostic.t list =
  let n_binders = List.length entry_binders in
  let rec go index = function
    | [] -> []
    | p :: tail ->
        let name = p.Backend_config.sp_name in
        let diag =
          match List.nth_opt entry_binders index with
          | None ->
              Some
                (param_error ?language_id ~code:"BE-PARAM-BINDER"
                   ~message:
                     (Printf.sprintf
                        "declared parameter %d (%s) has no matching entry \
                         binder: the program declares only %d entry \
                         binder(s) [%s]"
                        index name n_binders
                        (String.concat ", " entry_binders))
                   ())
          | Some binder when binder <> name ->
              Some
                (param_error ?language_id ~code:"BE-PARAM-BINDER"
                   ~message:
                     (Printf.sprintf
                        "declared parameter %d (%s) does not match the \
                         program's leading binder %d (%s); parameter \
                         binders are leading and apply in declaration \
                         order"
                        index name index binder)
                   ())
          | Some _ -> None
        in
        match diag with Some d -> d :: go (index + 1) tail | None -> go (index + 1) tail
  in
  go 0 declared

(* ------------------------------------------------------------------ *)
(* The substitution pass                                               *)
(* ------------------------------------------------------------------ *)

(* Substitute a CLOSED constant for every occurrence of [name]. Replacing
   a variable with a closed constant cannot capture, so plain structural
   descent is correct; descent stops at a lambda that rebinds the same
   name (shadowing), which fresh per-binder uniques make unreachable in
   codegen output but is kept as the principled bound. *)
let subst_constant (name : Uplc_ast.name) (c : Uplc_ast.constant)
    (t : Uplc_ast.term) : Uplc_ast.term =
  let open Uplc_ast in
  let rec go t =
    match t with
    | Var n when n = name -> Constant c
    | Var _ as t -> t
    | TLocated (loc, body) -> TLocated (loc, go body)
    | Lambda (m, body) when m = name -> Lambda (m, body)
    | Lambda (m, body) -> Lambda (m, go body)
    | Apply (f, a) -> Apply (go f, go a)
    | Delay b -> Delay (go b)
    | Force b -> Force (go b)
    | Constr (tag, fs) -> Constr (tag, List.map go fs)
    | Case (c, bs) -> Case (go c, List.map go bs)
    | (Constant _ | Builtin _ | Error) as t -> t
  in
  go t

let apply_leading (program : Uplc_ast.program)
    ~(values : Uplc_ast.data list) : (Uplc_ast.program, string) result =
  let open Uplc_ast in
  let rec go term = function
    | [] -> Ok term
    | d :: rest -> (
        match term with
        | Lambda (n, body) -> go (subst_constant n (Data d) body) rest
        | TLocated (loc, Lambda (n, body)) ->
            go (TLocated (loc, subst_constant n (Data d) body)) rest
        | TLocated (_, body) -> go body (d :: rest)
        | _ ->
            let remaining = List.length (d :: rest) in
            Error
              (Printf.sprintf
                 "parameter application arity mismatch: %d value(s) left \
                  but the term has no leading lambda to apply"
                 remaining))
  in
  match go program.term values with
  | Ok term -> Ok { program with term }
  | Error message -> Error message
