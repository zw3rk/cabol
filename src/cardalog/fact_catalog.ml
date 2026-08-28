(** Pure finite catalog of extensional, ground CardaLog facts. *)

module StringMap = Map.Make (String)
module StringSet = Set.Make (String)

type value =
  | Integer of Z.t
  | String of string
  | Named of {
      type_name : string;
      atom : string;
    }

type tuple = value list

type admitted_row = {
  id : string;
  predicate : string;
  values : tuple;
  span : Syntax.span;
}

type deduplication = {
  predicate : string;
  values : tuple;
  duplicate_span : Syntax.span;
  duplicate_row_id : string;
  retained_row_id : string;
}

type predicate_catalog = {
  predicate : string;
  multiplicity : Checked.multiplicity;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  admitted_rows : admitted_row list;
  deduplications : deduplication list;
}

type t = {
  predicates : predicate_catalog list;
}

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

let make_error code span message = { code; span; message }

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let string_of_error = format_error

let ( let* ) result f = match result with Ok value -> f value | Error _ as error -> error

let multiplicity_name = function
  | Checked.Set -> "Set"
  | Checked.Bag -> "Bag"

let hex_digit value =
  Char.escaped
    (if value < 10 then Char.chr (Char.code '0' + value)
     else Char.chr (Char.code 'a' + value - 10))

let hex_of_string value =
  let buffer = Buffer.create (String.length value * 2) in
  String.iter
    (fun character ->
      let code = Char.code character in
      Buffer.add_string buffer (hex_digit (code lsr 4));
      Buffer.add_string buffer (hex_digit (code land 0xf)))
    value;
  Buffer.contents buffer

let encoded_component value =
  Printf.sprintf "%d:%s" (String.length value) (hex_of_string value)

let string_of_value = function
  | Integer value -> Printf.sprintf "integer(%s)" (Z.to_string value)
  | String value -> Printf.sprintf "string(hex:%s)" (hex_of_string value)
  | Named { type_name; atom } ->
      Printf.sprintf "named(type_hex:%s,atom_hex:%s)"
        (hex_of_string type_name) (hex_of_string atom)

let string_of_tuple values =
  Printf.sprintf "(%s)" (String.concat ", " (List.map string_of_value values))

let value_equal left right =
  match (left, right) with
  | Integer left, Integer right -> Z.equal left right
  | String left, String right -> String.equal left right
  | Named left, Named right ->
      String.equal left.type_name right.type_name
      && String.equal left.atom right.atom
  | Integer _, String _
  | Integer _, Named _
  | String _, Integer _
  | String _, Named _
  | Named _, Integer _
  | Named _, String _ ->
      false

let rec tuple_equal left right =
  match (left, right) with
  | [], [] -> true
  | left :: left_rest, right :: right_rest ->
      value_equal left right && tuple_equal left_rest right_rest
  | [], _ :: _ | _ :: _, [] -> false

let syntax_term_equal left right =
  let rec equal left right =
    match (left, right) with
    | Syntax.Atom left, Syntax.Atom right -> String.equal left right
    | Syntax.Variable left, Syntax.Variable right -> String.equal left right
    | Syntax.Integer_literal left, Syntax.Integer_literal right ->
        Z.equal left right
    | Syntax.String_literal left, Syntax.String_literal right ->
        String.equal left right
    | Syntax.Compound left, Syntax.Compound right ->
        String.equal left.name.node right.name.node
        && List.length left.arguments = List.length right.arguments
        && List.for_all2
             (fun left right -> equal left.Syntax.node right.Syntax.node)
             left.arguments right.arguments
    | Syntax.Atom _, Syntax.Variable _
    | Syntax.Atom _, Syntax.Integer_literal _
    | Syntax.Atom _, Syntax.String_literal _
    | Syntax.Atom _, Syntax.Compound _
    | Syntax.Variable _, Syntax.Atom _
    | Syntax.Variable _, Syntax.Integer_literal _
    | Syntax.Variable _, Syntax.String_literal _
    | Syntax.Variable _, Syntax.Compound _
    | Syntax.Integer_literal _, Syntax.Atom _
    | Syntax.Integer_literal _, Syntax.Variable _
    | Syntax.Integer_literal _, Syntax.String_literal _
    | Syntax.Integer_literal _, Syntax.Compound _
    | Syntax.String_literal _, Syntax.Atom _
    | Syntax.String_literal _, Syntax.Variable _
    | Syntax.String_literal _, Syntax.Integer_literal _
    | Syntax.String_literal _, Syntax.Compound _
    | Syntax.Compound _, Syntax.Atom _
    | Syntax.Compound _, Syntax.Variable _
    | Syntax.Compound _, Syntax.Integer_literal _
    | Syntax.Compound _, Syntax.String_literal _ ->
        false
  in
  equal left right

let invalid_term span message =
  Error (make_error "CLOG-E2401" span message)

let is_hex_digit = function
  | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
  | _ -> false

let decode_exact_56_hex hex =
  let n = String.length hex in
  if n <> 56 || not (String.for_all is_hex_digit hex) then None
  else
    try
      Some
        (Bytes.init 28 (fun i ->
             Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))
    with _ -> None

let value_for_term expected source (term : Checked.term) =
  if not (syntax_term_equal source term.source) then
    invalid_term term.span
      "checked fact term source does not match its checked term"
  else
    match (expected, term.typ, source) with
    | Checked.Integer, Checked.Integer, Syntax.Integer_literal value ->
        Ok (Integer value)
    | Checked.String, Checked.String, Syntax.String_literal value ->
        Ok (String value)
    | Checked.Named type_name, Checked.Named actual, Syntax.Atom atom
      when String.equal type_name actual ->
        Ok (Named { type_name; atom })
    | Checked.Named type_name, Checked.Named actual, Syntax.String_literal hex
      when String.equal type_name actual -> (
        match decode_exact_56_hex hex with
        | Some bytes ->
            Ok (Named { type_name; atom = Bytes.to_string bytes })
        | None ->
            invalid_term term.span
              "quoted nominal fact must be exactly 56 hexadecimal characters \
               (28 bytes)")
    | _ ->
        invalid_term term.span
          "checked fact term has a mismatched source or nominal type"

let values_for_fact (declaration : Checked.declaration) (atom : Checked.atom) =
  if
    not (String.equal atom.source.predicate.node atom.predicate)
    || List.length atom.source.arguments <> List.length atom.arguments
  then
    invalid_term atom.span
      "checked fact atom source does not match its checked atom"
  else if List.length declaration.arguments <> List.length atom.arguments then
    invalid_term atom.span
      (Printf.sprintf
         "checked fact predicate `%s` has an arity different from its declaration"
         atom.predicate)
  else
    let rec loop arguments sources terms checked =
      match (arguments, sources, terms) with
      | [], [], [] -> Ok (List.rev checked)
      | (declaration_argument : Checked.declaration_argument) :: arguments,
        (source : Syntax.term Syntax.located) :: sources,
        (term : Checked.term) :: terms ->
          let* value =
            value_for_term declaration_argument.Checked.typ source.Syntax.node term
          in
          loop arguments sources terms (value :: checked)
      | _ ->
          invalid_term atom.span
            "checked fact argument lists are internally inconsistent"
    in
    loop declaration.arguments atom.source.arguments atom.arguments []

let span_component span =
  let position position =
    Printf.sprintf "%d:%d" position.Syntax.line position.column
  in
  Printf.sprintf "file=%d:%s:start=%s:end=%s"
    (String.length span.Syntax.start_pos.filename)
    span.Syntax.start_pos.filename
    (position span.Syntax.start_pos) (position span.Syntax.end_pos)

let row_id predicate values span =
  Printf.sprintf "row:%s:tuple=%s:span=%s" (encoded_component predicate)
    (encoded_component (string_of_tuple values)) (span_component span)

type accumulator = {
  declaration : Checked.declaration;
  predicate : string;
  multiplicity : Checked.multiplicity;
  source_occurrence_count : Z.t;
  admitted_rows_rev : admitted_row list;
  deduplications_rev : deduplication list;
}

let declaration_map (program : Checked.program) =
  let rec loop map names = function
    | [] -> Ok (map, List.rev names)
    | ({ Checked.form = Checked.Predicate declaration; _ } as statement) :: rest ->
        if StringMap.mem declaration.name map then
          Error
            (make_error "CLOG-E2402" statement.span
               (Printf.sprintf "duplicate checked predicate declaration `%s`"
                  declaration.name))
        else
          let accumulator =
            {
              declaration;
              predicate = declaration.name;
              multiplicity = declaration.multiplicity;
              source_occurrence_count = Z.zero;
              admitted_rows_rev = [];
              deduplications_rev = [];
            }
          in
          loop (StringMap.add declaration.name accumulator map)
            (declaration.name :: names) rest
    | _ :: rest -> loop map names rest
  in
  loop StringMap.empty [] program

let declaration_for map predicate span =
  match StringMap.find_opt predicate map with
  | Some declaration -> Ok declaration
  | None ->
      Error
        (make_error "CLOG-E2402" span
           (Printf.sprintf "extensional fact refers to undeclared predicate `%s`"
              predicate))

let process_fact declarations used_ids (statement : Checked.statement)
    (atom : Checked.atom) =
  let* accumulator =
    declaration_for declarations atom.Checked.predicate atom.span
  in
  let* values = values_for_fact accumulator.declaration atom
  in
  let id = row_id atom.predicate values statement.Checked.span in
  if StringSet.mem id used_ids then
    Error
      (make_error "CLOG-E2403" statement.span
         (Printf.sprintf "fact row ID collision for `%s`" id))
  else
    let row =
      { id; predicate = atom.predicate; values; span = statement.span }
    in
    let accumulator =
      {
        accumulator with
        source_occurrence_count =
          Z.add accumulator.source_occurrence_count Z.one;
      }
    in
    let accumulator =
      match accumulator.multiplicity with
      | Checked.Bag ->
          {
            accumulator with
            admitted_rows_rev = row :: accumulator.admitted_rows_rev;
          }
      | Checked.Set -> (
          match
            List.find_opt
              (fun (retained : admitted_row) -> tuple_equal retained.values values)
              accumulator.admitted_rows_rev
          with
          | None ->
              {
                accumulator with
                admitted_rows_rev = row :: accumulator.admitted_rows_rev;
              }
          | Some retained ->
              {
                accumulator with
                deduplications_rev =
                  {
                    predicate = atom.predicate;
                    values;
                    duplicate_span = statement.span;
                    duplicate_row_id = id;
                    retained_row_id = retained.id;
                  }
                  :: accumulator.deduplications_rev;
              })
    in
    Ok (StringMap.add atom.predicate accumulator declarations, StringSet.add id used_ids)

let finalize accumulator =
  {
    predicate = accumulator.predicate;
    multiplicity = accumulator.multiplicity;
    source_occurrence_count = accumulator.source_occurrence_count;
    admitted_count =
      List.fold_left (fun count _ -> Z.add count Z.one) Z.zero
        accumulator.admitted_rows_rev;
    admitted_rows = List.rev accumulator.admitted_rows_rev;
    deduplications = List.rev accumulator.deduplications_rev;
  }

let build (program : Checked.program) =
  let* declarations, names = declaration_map program in
  let rec facts declarations used_ids = function
    | [] -> Ok (declarations, used_ids)
    | ({ Checked.form = Checked.Fact atom; _ } as statement) :: rest ->
        let* declarations, used_ids =
          process_fact declarations used_ids statement atom
        in
        facts declarations used_ids rest
    | _ :: rest -> facts declarations used_ids rest
  in
  let* declarations, _used_ids = facts declarations StringSet.empty program in
  let rec catalogs acc = function
    | [] -> Ok { predicates = List.rev acc }
    | name :: rest -> (
        match StringMap.find_opt name declarations with
        | Some declaration -> catalogs (finalize declaration :: acc) rest
        | None ->
            Error
              (make_error "CLOG-E2402"
                 {
                   Syntax.start_pos =
                     { filename = "<catalog>"; line = 1; column = 1 };
                   end_pos =
                     { filename = "<catalog>"; line = 1; column = 1 };
                 }
                 (Printf.sprintf "missing catalog declaration `%s`" name)))
  in
  catalogs [] names
