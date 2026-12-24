(** Forthano privacy source admission over the shared typed
    {!Cabol_midnight.Privacy_input} boundary. *)

module S = Midnight_privacy_syntax
module P = Cabol_midnight.Privacy_input
type diagnostic = Cabol_midnight.Checked_input.diagnostic

let frontend = "forthano"
let prefix = "FORTHANO-MIDNIGHT-PRIVACY"

let diag code message (span : S.span) : diagnostic =
  { Cabol_midnight.Checked_input.code; message; span }

let normalize s = String.lowercase_ascii (String.trim s)

let bytes_width typ =
  let t = normalize typ in
  let rec digits i =
    i >= String.length t
    || (t.[i] >= '0' && t.[i] <= '9' && digits (i + 1)) in
  if String.length t > 5 && String.sub t 0 5 = "bytes" && digits 5 then
    (try Some (int_of_string (String.sub t 5 (String.length t - 5)))
     with Failure _ -> None)
  else None

let zeros n = String.make n '\000'

let zero_bytes_width name =
  let lower = String.lowercase_ascii name in
  let prefix = "zerobytes" in
  let plen = String.length prefix in
  if String.length lower > plen && String.sub lower 0 plen = prefix then
    (try Some (int_of_string (String.sub lower plen (String.length lower - plen)))
     with Failure _ -> None)
  else None

type resolved = RBool | RBytes of int

let resolve typ =
  match normalize typ with
  | "bool" | "boolean" -> Some RBool
  | _ -> (match bytes_width typ with Some w when w > 0 -> Some (RBytes w) | _ -> None)

let policy_of width = if width = 64 then P.Padded else P.Exact

let ps (s : S.span) : P.span =
  { filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end }

let check (program : S.program) =
  let errors = ref [] in
  let fail code message span = errors := diag code message span :: !errors in
  let ordinal = ref 0 in
  let fresh () = let id = { P.frontend; ordinal = !ordinal } in incr ordinal; id in
  let target =
    let norm =
      let b = Buffer.create 16 in
      String.iter (fun c ->
        if c <> '-' && c <> '_' && c <> '#' && c <> ' ' then Buffer.add_char b c) program.S.target;
      String.uppercase_ascii (Buffer.contents b)
    in
    if norm = "MIDNIGHTZKIRV1" then P.Midnight_zkir_v1
    else (fail (prefix ^ "-TARGET") "Forthano Midnight privacy source requires a Midnight ZKIR V1 target" program.S.span;
          P.Unsupported_target program.S.target)
  in
  let declarations = ref [] in
  let globals : (string, P.declaration_id * resolved) Hashtbl.t = Hashtbl.create 16 in
  let add_global span name id resolved =
    let key = String.lowercase_ascii name in
    if Hashtbl.mem globals key then
      fail (prefix ^ "-DUPLICATE") ("Duplicate declaration " ^ name) span
    else Hashtbl.replace globals key (id, resolved)
  in
  let push decl = declarations := decl :: !declarations in
  List.iter (fun (c : S.decl) ->
    match c.S.init with
    | S.IStr (text, _) ->
        (match bytes_width c.S.typ with
         | Some width when width > 0 ->
             if String.length text <> width then
               fail (prefix ^ "-CONST-WIDTH")
                 (Printf.sprintf "Constant %s declares Bytes%d but its literal has %d bytes"
                    c.S.name width (String.length text)) c.S.span;
             let id = fresh () in
             push { P.id; name = c.S.name;
                    value_type = P.Bytes { width; policy = P.Exact };
                    storage = P.Local; initial_value = P.Bytes_lit text; span = ps c.S.span };
             add_global c.S.span c.S.name id (RBytes width)
         | _ -> fail (prefix ^ "-CONST") "Constants declare a fixed-bytes type Bytes<N> with a string initializer" c.S.span)
    | _ -> fail (prefix ^ "-CONST") "Constants carry a string initializer" c.S.span) program.S.consts;
  List.iter (fun (d : S.decl) ->
    (match resolve d.S.typ with
     | Some RBool ->
         (match d.S.init with
          | S.IBool (v, _) ->
              let id = fresh () in
              push { P.id; name = d.S.name; value_type = P.Boolean;
                     storage = P.Public_ledger; initial_value = P.Bool v; span = ps d.S.span };
              add_global d.S.span d.S.name id RBool
          | _ -> fail (prefix ^ "-INITIALIZER") "Boolean ledger cells require a Boolean initializer" d.S.span)
     | Some (RBytes width) ->
         (match d.S.init with
          | S.IZero (n, _) when n = width ->
              let id = fresh () in
              push { P.id; name = d.S.name;
                     value_type = P.Bytes { width; policy = policy_of width };
                     storage = P.Public_ledger; initial_value = P.Bytes_lit (zeros width);
                     span = ps d.S.span };
              add_global d.S.span d.S.name id (RBytes width)
          | _ -> fail (prefix ^ "-INITIALIZER") "Fixed-bytes ledger cells require a matching ZeroBytes initializer" d.S.span)
     | None -> fail (prefix ^ "-TYPE") "Privacy ledger cells are Boolean or Bytes<N>" d.S.span)) program.S.ledgers;
  List.iter (fun (d : S.decl) ->
    if bytes_width d.S.typ = Some 32 then begin
      let id = fresh () in
      push { P.id; name = d.S.name;
             value_type = P.Bytes { width = 32; policy = P.Exact };
             storage = P.Witness; initial_value = P.Absent; span = ps d.S.span };
      add_global d.S.span d.S.name id (RBytes 32)
    end else fail (prefix ^ "-TYPE") "Witness declarations are Bytes32" d.S.span) program.S.witnesses;
  let lookup env name span =
    let key = String.lowercase_ascii name in
    match List.assoc_opt key env with
    | Some (id, _) -> Some id
    | None -> (match Hashtbl.find_opt globals key with
               | Some (id, _) -> Some id
               | None -> fail (prefix ^ "-UNKNOWN-REFERENCE") ("Unknown reference " ^ name) span; None)
  in
  let rec translate env (e : S.expression) : P.expression =
    match e with
    | S.Boolean (v, span) -> P.Bool_lit (v, ps span)
    | S.Integer (_, span) ->
        fail (prefix ^ "-EXPRESSION") "Integer literals are outside the privacy subset" span;
        P.Bool_lit (false, ps span)
    | S.Reference (name, span) ->
        (match zero_bytes_width name with
         | Some width -> P.Bytes_lit (zeros width, ps span)
         | None ->
             (match lookup env name span with
              | Some id -> P.Reference (id, ps span)
              | None -> P.Bool_lit (false, ps span)))
    | S.Zero_bytes (width, span) -> P.Bytes_lit (zeros width, ps span)
    | S.Not (v, span) -> P.Not (translate env v, ps span)
    | S.And (a, b, span) -> P.And (translate env a, translate env b, ps span)
    | S.Or (a, b, span) -> P.Or (translate env a, translate env b, ps span)
    | S.Equal (a, b, span) -> P.Equal (translate env a, translate env b, ps span)
    | S.Not_equal (a, b, span) -> P.Not (P.Equal (translate env a, translate env b, ps span), ps span)
    | S.Other span ->
        fail (prefix ^ "-EXPRESSION") "This expression is outside the privacy subset" span;
        P.Bool_lit (false, ps span)
  in
  let entries =
    List.map (fun (circuit : S.circuit) ->
      let env = ref [] in
      let arguments =
        List.map (fun (d : S.decl) ->
          let id = fresh () in
          (match resolve d.S.typ with
           | Some RBool ->
               push { P.id; name = d.S.name; value_type = P.Boolean;
                      storage = P.Public_argument; initial_value = P.Absent; span = ps d.S.span };
               env := (String.lowercase_ascii d.S.name, (id, RBool)) :: !env
           | Some (RBytes width) ->
               push { P.id; name = d.S.name;
                      value_type = P.Bytes { width; policy = policy_of width };
                      storage = P.Public_argument; initial_value = P.Absent; span = ps d.S.span };
               env := (String.lowercase_ascii d.S.name, (id, RBytes width)) :: !env
           | None ->
               fail (prefix ^ "-TYPE") "Privacy parameters are Boolean or Bytes<N>" d.S.span;
               env := (String.lowercase_ascii d.S.name, (id, RBool)) :: !env);
          id) circuit.S.params
      in
      List.iter (fun (d : S.decl) ->
        let id = fresh () in
        (match resolve d.S.typ with
         | Some RBool ->
             push { P.id; name = d.S.name; value_type = P.Boolean;
                    storage = P.Local; initial_value = P.Absent; span = ps d.S.span };
             env := (String.lowercase_ascii d.S.name, (id, RBool)) :: !env
         | Some (RBytes width) ->
             push { P.id; name = d.S.name;
                    value_type = P.Bytes { width; policy = policy_of width };
                    storage = P.Local; initial_value = P.Absent; span = ps d.S.span };
             env := (String.lowercase_ascii d.S.name, (id, RBytes width)) :: !env
         | None ->
             fail (prefix ^ "-TYPE") "Privacy locals are Boolean or Bytes<N>" d.S.span;
             env := (String.lowercase_ascii d.S.name, (id, RBytes 32)) :: !env)) circuit.S.locals;
      let env = !env in
      let target_id name span =
        match lookup env name span with
        | Some id -> id
        | None -> { P.frontend; ordinal = -1 }
      in
      let effects =
        List.map (fun stmt ->
          match stmt with
          | S.Require (cond, span) ->
              P.Require { condition = translate env cond;
                          code = prefix ^ "-REQUIRE";
                          message = "Forthano requirement failed"; span = ps span }
          | S.Fetch fetch ->
              P.Fetch_witness { callback = "GET-LOCAL-WITNESS";
                                target = target_id fetch.S.target fetch.S.span;
                                span = ps fetch.S.span }
          | S.Hash_assign h ->
              P.Assign_local { target = target_id h.S.target h.S.span;
                               value = P.Hash { args = List.map (translate env) h.S.args; span = ps h.S.span };
                               span = ps h.S.span }
          | S.Assign a ->
              P.Assign_local { target = target_id a.S.target a.S.span;
                               value = translate env a.S.value; span = ps a.S.span }
          | S.Write_disc w ->
              P.Write_public { target = target_id w.S.target w.S.span;
                               value = translate env w.S.value; span = ps w.S.span }
          | S.Return_unit span -> P.Return_unit (ps span)) circuit.S.body
      in
      { P.id = fresh (); name = circuit.S.name; arguments;
        effects; result_type = P.Unit; span = ps circuit.S.span }) program.S.circuits
  in
  if !errors <> [] then Error (List.rev !errors)
  else
    let contract =
      { P.frontend; name = program.S.name; target;
        declarations = List.rev !declarations; entries; span = ps program.S.span }
    in
    (match P.check contract with
     | Ok checked -> Ok checked
     | Error ds ->
         Error (List.map (fun (d : P.diagnostic) ->
           { Cabol_midnight.Checked_input.code = d.code; Cabol_midnight.Checked_input.message = d.message;
             span = { filename = d.span.filename; line_start = d.span.line_start;
                      col_start = d.span.col_start; line_end = d.span.line_end;
                      col_end = d.span.col_end } }) ds))

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Ok program -> check program
  | Error ds -> Error ds

let claims_source ~filename ~source = S.claims_source ~filename ~source
