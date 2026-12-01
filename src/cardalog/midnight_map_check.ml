module Map = Cabol_midnight.Map_input
module Checked = Cabol_midnight.Checked_input
module S = Midnight_map_syntax
module T = Midnight_syntax

exception Refusal of Checked.diagnostic
exception Refusals of Checked.diagnostic list

let to_map_span (at : S.span) : Map.span =
  {
    Map.filename = at.start_pos.filename;
    line_start = at.start_pos.line;
    col_start = max 0 (at.start_pos.column - 1);
    line_end = at.end_pos.line;
    col_end = max 0 (at.end_pos.column - 1);
  }

let to_checked_span (at : S.span) : Checked.span =
  {
    Checked.filename = at.start_pos.filename;
    line_start = at.start_pos.line;
    col_start = max 0 (at.start_pos.column - 1);
    line_end = at.end_pos.line;
    col_end = max 0 (at.end_pos.column - 1);
  }

let checked_of_map (d : Map.diagnostic) : Checked.diagnostic =
  let span = d.Map.span in
  {
    Checked.code = d.Map.code;
    message = d.Map.message;
    span =
      {
        Checked.filename = span.Map.filename;
        line_start = span.Map.line_start;
        col_start = span.Map.col_start;
        line_end = span.Map.line_end;
        col_end = span.Map.col_end;
      };
  }

let refuse (at : S.span) code message =
  raise
    (Refusal
       {
         Checked.code = code;
         Checked.message = message;
         Checked.span = to_checked_span at;
       })

let fallback_span filename : S.span =
  let pos : T.position = { filename; line = 1; column = 1 } in
  { start_pos = pos; end_pos = pos }

let claims_source = S.claims_source

let node (term : S.term S.located) = term.node

let lower_atom (term : S.term S.located) =
  match node term with
  | T.Atom name when T.is_lower_identifier name -> name
  | T.Atom _ ->
      refuse term.span "CARDALOG-MIDNIGHT-MAP-TERM"
        "Expected an atom using lowercase CardaLog identifier syntax"
  | _ ->
      refuse term.span "CARDALOG-MIDNIGHT-MAP-TERM"
        "Expected a lowercase atom"

let indicator (term : S.term S.located) =
  match node term with
  | T.Indicator (name, arity) -> name, arity
  | _ ->
      refuse term.span "CARDALOG-MIDNIGHT-MAP-PREDICATE"
        "Expected a predicate indicator such as read_balance/1"

let integer (term : S.term S.located) =
  match node term with
  | T.Integer value -> value
  | _ ->
      refuse term.span "CARDALOG-MIDNIGHT-MAP-TERM"
        "Expected an integer literal"

let expect_arity span name arguments count =
  if List.length arguments <> count then
    refuse span "CARDALOG-MIDNIGHT-MAP-ARITY"
      (Printf.sprintf "%s requires exactly %d argument%s" name count
         (if count = 1 then "" else "s"))

let expect_atom term expected what =
  let actual = lower_atom term in
  if not (String.equal actual expected) then
    refuse term.span "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
      (Printf.sprintf "%s must be %s" what expected)

let expect_type term expected what =
  let actual = lower_atom term in
  if not (String.equal actual expected) then
    refuse term.span "CARDALOG-MIDNIGHT-MAP-TYPE"
      (Printf.sprintf "%s must be %s" what expected)

(* A bare [argument(N)] reference: the only admitted key/value source.
   Positions are compared as [Z] and the Uint64 domain is never
   enumerated; no OCaml host integer carries a value. *)
let argument_reference (term : S.term S.located) =
  match node term with
  | T.Call ((name : string S.located), [ position ])
    when String.equal name.node "argument" ->
      integer position, position.span
  | _ ->
      refuse term.span "CARDALOG-MIDNIGHT-MAP-REFERENCE"
        "Map key and value sources must be bare argument(N) references"

let position_before (left : S.span) (right : S.span) =
  let open_pos (pos : T.position) = pos.line, pos.column in
  open_pos left.start_pos < open_pos right.start_pos

type entry_shape = { name : string; arity : int; span : S.span }
type transfer_spec =
  | Same_cell_transfer of S.directive * S.directive * S.directive * S.directive
  | Cross_cell_transfer of S.directive * S.directive * S.directive

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Error (error : S.parse_error) ->
      Error
        [
          {
            Checked.code = "CARDALOG-MIDNIGHT-MAP-SYNTAX";
            message = error.message;
            span = to_checked_span error.span;
          };
        ]
  | Ok program -> (
      try
        let default_span =
          match program with
          | (statement : S.statement S.located) :: _ -> statement.span
          | [] -> fallback_span filename
        in
        let statements =
          List.map
            (fun (located : S.statement S.located) -> located.node)
            program
        in
        let directives, clauses =
          List.fold_left
            (fun (directives, clauses) -> function
              | T.Directive directive -> directive :: directives, clauses
              | T.Clause clause -> directives, clause :: clauses
              | T.Query (_, span) ->
                  refuse span "CARDALOG-MIDNIGHT-MAP-QUERY"
                    "Queries are not entries in a Midnight map contract")
            ([], []) statements
        in
        let directives = List.rev directives and clauses = List.rev clauses in
        let allowed =
          [
            "module"; "use_module"; "target"; "new_ledger"; "predicate";
            "argument"; "determinism"; "public_input"; "write_after_success";
            "read_after_success"; "require_after_success"; "entry";
          ]
        in
        List.iter
          (fun (directive : S.directive) ->
            if not (List.mem directive.name.node allowed) then
              refuse directive.span "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                ("Unsupported Midnight map directive "
               ^ directive.name.node))
          directives;
        let by_name name =
          List.filter
            (fun (directive : S.directive) ->
              String.equal directive.name.node name)
            directives
        in
        let one name =
          match by_name name with
          | [ (directive : S.directive) ] -> directive
          | [] ->
              refuse default_span "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                ("Missing required directive " ^ name)
          | (directive : S.directive) :: _ ->
              refuse directive.span "CARDALOG-MIDNIGHT-MAP-DUPLICATE"
                ("Directive " ^ name ^ " must occur exactly once")
        in
        let require_single_call name arity =
          let directive = one name in
          expect_arity directive.span name directive.arguments arity;
          directive.arguments
        in
        let module_directive = one "module" in
        expect_arity module_directive.span "module" module_directive.arguments
          2;
        let contract_name =
          lower_atom (List.nth module_directive.arguments 0)
        in
        let export_term = List.nth module_directive.arguments 1 in
        let export_terms =
          match node export_term with
          | T.List exports -> exports
          | _ ->
              refuse export_term.span "CARDALOG-MIDNIGHT-MAP-EXPORT"
                "Module exports must be a nonempty list of map entries"
        in
        if export_terms = [] then
          refuse export_term.span "CARDALOG-MIDNIGHT-MAP-EXPORT"
            "The map contract exports at least one entry";
        let entries =
          List.map
            (fun term ->
              let name, arity = indicator term in
              let width =
                if Z.equal arity Z.one then 1
                else if Z.equal arity (Z.of_int 2) then 2
                else if Z.equal arity (Z.of_int 3) then 3
                else refuse term.span "CARDALOG-MIDNIGHT-MAP-ARITY"
                    "Map entries use arity 1, 2, or 3"
              in
              { name; arity = width; span = term.span })
            export_terms
        in
        let seen_entries = ref [] in
        List.iter
          (fun entry ->
            let key = entry.name, entry.arity in
            if List.mem key !seen_entries then
              refuse entry.span "CARDALOG-MIDNIGHT-MAP-DUPLICATE"
                ("Entry " ^ entry.name ^ " is exported twice");
            seen_entries := key :: !seen_entries)
          entries;
        let use_module = require_single_call "use_module" 1 |> List.hd in
        expect_atom use_module "midnight_zkir_v1" "use_module/1";
        let target = require_single_call "target" 1 |> List.hd in
        expect_atom target "midnight_zkir_v1" "target/1";
        let ledgers = by_name "new_ledger" in
        if List.length ledgers < 1 || List.length ledgers > 2 then
          refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-CELL"
            "CardaLog map contracts declare one or two public map cells";
        List.iter (fun (ledger : S.directive) -> expect_arity ledger.span "new_ledger/3" ledger.arguments 3) ledgers;
        let validate_ledger (ledger : S.directive) =
        let ledger_name = lower_atom (List.nth ledger.arguments 0) in
        let value_is_field = ref false in
        (match node (List.nth ledger.arguments 1) with
        | T.Call ((map_name : string S.located), [ key_type; value_type ])
          when String.equal map_name.node "map" -> (
            (match node key_type with
            | T.Atom "bytes32" -> ()
            | _ ->
                refuse key_type.span "CARDALOG-MIDNIGHT-MAP-TYPE"
                  "The map key type is bytes32");
            match node value_type with
            | T.Atom "uint64" -> ()
            | T.Atom "field" -> value_is_field := true
            | _ ->
                refuse value_type.span "CARDALOG-MIDNIGHT-MAP-TYPE"
                  "The map value type is uint64 or field")
        | _ ->
            refuse (List.nth ledger.arguments 1).span
              "CARDALOG-MIDNIGHT-MAP-TYPE"
              "The ledger type is map(bytes32, uint64) or map(bytes32, field)");
        expect_atom (List.nth ledger.arguments 2) "empty_map"
          "new_ledger/3 initial";
        (ledger_name, !value_is_field) in
        let ledger_names_and_fields = List.map validate_ledger ledgers in
        let ledger_names = List.map fst ledger_names_and_fields in
        let is_field_ledger = match ledger_names_and_fields with
          | (_, true) :: _ -> true | _ -> false in
        if List.length (List.sort_uniq String.compare ledger_names) <> List.length ledger_names then
          refuse (List.hd ledgers).span "CARDALOG-MIDNIGHT-MAP-CELL"
            "Map cell names are unique";
        let ledger_name = List.hd ledger_names in
        (* Entry-scoped directives name an exported entry before any
           per-entry filtering, so a misspelled guard, write or read can
           never be silently dropped. *)
        let scoped_names =
          [
            "predicate"; "argument"; "determinism"; "public_input";
            "write_after_success"; "read_after_success"; "require_after_success"; "entry";
          ]
        in
        let indicator_of (directive : S.directive) =
          match directive.arguments with
          | first :: _ -> (
              match node first with
              | T.Indicator _ -> indicator first
              | _ ->
                  refuse first.span "CARDALOG-MIDNIGHT-MAP-PREDICATE"
                    ("The first argument of " ^ directive.name.node
                   ^ " must be an entry indicator"))
          | [] ->
              refuse directive.span "CARDALOG-MIDNIGHT-MAP-ARITY"
                ("Directive " ^ directive.name.node
               ^ " requires an entry indicator")
        in
        List.iter
          (fun (directive : S.directive) ->
            if List.mem directive.name.node scoped_names then
              let name, arity = indicator_of directive in
              let width =
                if Z.equal arity Z.one then 1
                else if Z.equal arity (Z.of_int 2) then 2
                else if Z.equal arity (Z.of_int 3) then 3
                else
                  refuse directive.span "CARDALOG-MIDNIGHT-MAP-ENTRY"
                    "Entry indicators use arity 1, 2, or 3"
              in
              if not (List.exists
                        (fun entry ->
                          String.equal entry.name name
                          && entry.arity = width)
                        entries)
              then
                refuse directive.span "CARDALOG-MIDNIGHT-MAP-ENTRY"
                  ("Directive " ^ directive.name.node ^ " names " ^ name
                 ^ ", which is not an exported map entry"))
          directives;
        let for_entry entry =
          List.filter
            (fun (directive : S.directive) ->
              match directive.arguments with
              | first :: _ -> (
                  match node first with
                  | T.Indicator (name, arity) ->
                      String.equal name entry.name
                      && Z.equal arity (Z.of_int entry.arity)
                  | _ -> false)
              | [] -> false)
            directives
        in
        let check_entry entry =
          let scoped = for_entry entry in
          let find name =
            List.filter
              (fun (directive : S.directive) ->
                String.equal directive.name.node name)
              scoped
          in
          let exactly_once name what =
            match find name with
            | [ directive ] -> directive
            | [] ->
                refuse module_directive.span
                  "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                  ("Entry " ^ entry.name ^ " is missing " ^ what)
            | directive :: _ ->
                refuse directive.span "CARDALOG-MIDNIGHT-MAP-DUPLICATE"
                  ("Entry " ^ entry.name ^ " declares " ^ what
                 ^ " more than once")
          in
          let predicate_directive =
            exactly_once "predicate" "predicate/1"
          in
          expect_arity predicate_directive.span "predicate/1"
            predicate_directive.arguments 1;
          let argument_directives = find "argument" in
          let expected_positions =
            List.init entry.arity (fun position -> position + 1)
          in
          List.iter
            (fun (directive : S.directive) ->
              expect_arity directive.span "argument/4" directive.arguments 4;
              let position =
                integer (List.nth directive.arguments 1)
              in
              let position_number =
                try Z.to_int position with _ -> -1
              in
              if not (List.mem position_number expected_positions) then
                refuse (List.nth directive.arguments 1).span
                  "CARDALOG-MIDNIGHT-MAP-ARGUMENT"
                  ("Entry " ^ entry.name ^ " takes argument positions "
                  ^ String.concat " and "
                      (List.map string_of_int expected_positions));
              let expected_type =
                if is_field_ledger && entry.arity = 2 then
                  (if position_number = 1 then "bytes32" else "field")
                else if position_number = 1 || (entry.arity = 3 && position_number = 2)
                then "bytes32" else "uint64"
              in
              expect_type (List.nth directive.arguments 2) expected_type
                "argument type";
              expect_atom (List.nth directive.arguments 3) "in"
                "argument mode")
            argument_directives;
          let positions =
            List.map
              (fun (directive : S.directive) ->
                integer (List.nth directive.arguments 1))
              argument_directives
          in
          List.iter
            (fun expected ->
              let count =
                List.length
                  (List.filter
                     (fun position -> Z.equal position (Z.of_int expected))
                     positions)
              in
              if count <> 1 then
                refuse module_directive.span
                  "CARDALOG-MIDNIGHT-MAP-ARGUMENT"
                  ("Entry " ^ entry.name ^ " declares argument " ^ string_of_int
                     expected ^ " exactly once"))
            expected_positions;
          let determinism = exactly_once "determinism" "determinism/2" in
          expect_arity determinism.span "determinism/2" determinism.arguments
            2;
          expect_atom (List.nth determinism.arguments 1) "det"
            "determinism/2";
          let public_inputs = find "public_input" in
          List.iter
            (fun (directive : S.directive) ->
              expect_arity directive.span "public_input/4"
                directive.arguments 4;
              let position =
                integer (List.nth directive.arguments 1)
              in
              let position_number =
                try Z.to_int position with _ -> -1
              in
              if not (List.mem position_number expected_positions) then
                refuse (List.nth directive.arguments 1).span
                  "CARDALOG-MIDNIGHT-MAP-PUBLIC-INPUT"
                  ("Entry " ^ entry.name ^ " binds public inputs at its own \
                    argument positions");
              let expected_type =
                if is_field_ledger && entry.arity = 2 then
                  (if position_number = 1 then "bytes32" else "field")
                else if position_number = 1 || (entry.arity = 3 && position_number = 2)
                then "bytes32" else "uint64"
              in
              expect_type (List.nth directive.arguments 3) expected_type
                "public_input/4 type";
              let alias = lower_atom (List.nth directive.arguments 2) in
              if String.equal alias ledger_name then
                refuse (List.nth directive.arguments 2).span
                  "CARDALOG-MIDNIGHT-MAP-ALIAS"
                  ("Public input alias " ^ alias
                 ^ " shadows the ledger map cell"))
            public_inputs;
          let input_positions =
            List.map
              (fun (directive : S.directive) ->
                integer (List.nth directive.arguments 1))
              public_inputs
          in
          List.iter
            (fun expected ->
              let count =
                List.length
                  (List.filter
                     (fun position -> Z.equal position (Z.of_int expected))
                     input_positions)
              in
              if count <> 1 then
                refuse module_directive.span
                  "CARDALOG-MIDNIGHT-MAP-PUBLIC-INPUT"
                  ("Entry " ^ entry.name ^ " binds public input "
                  ^ string_of_int expected ^ " exactly once"))
            expected_positions;
          let aliases =
            List.map
              (fun (directive : S.directive) ->
                lower_atom (List.nth directive.arguments 2))
              public_inputs
          in
          if
            List.length (List.sort_uniq String.compare aliases)
            <> List.length aliases
          then
            refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-ALIAS"
              ("Entry " ^ entry.name
             ^ " reuses a public input alias within its own scope");
          let alias_at position =
            let directive =
              List.find
                (fun (directive : S.directive) ->
                  Z.equal
                    (integer (List.nth directive.arguments 1))
                    (Z.of_int position))
                public_inputs
            in
            ( lower_atom (List.nth directive.arguments 2),
              (List.nth directive.arguments 2).span )
          in
        let check_write (directive : S.directive) =
            expect_arity directive.span "write_after_success/5"
              directive.arguments 5;
            let cell_name = lower_atom (List.nth directive.arguments 1) in
            if not (List.mem cell_name ledger_names) then
              refuse (List.nth directive.arguments 1).span "CARDALOG-MIDNIGHT-MAP-CELL"
                "write_after_success/5 names a declared map cell";
            let operation = match node (List.nth directive.arguments 2) with
            | T.Call ((write_name : string S.located), [ key_term; value_term ])
              when String.equal write_name.node "insert" ->
                let key_position, _ = argument_reference key_term in
                let value_position, _ = argument_reference value_term in
                if not (Z.equal key_position Z.one) then
                  refuse key_term.span "CARDALOG-MIDNIGHT-MAP-KEY"
                    "The write key is argument(1)";
                if not (Z.equal value_position (Z.of_int 2)) then
                  refuse value_term.span "CARDALOG-MIDNIGHT-MAP-VALUE"
                    "The inserted value is argument(2)";
                None
            | T.Call ((write_name : string S.located), [ key_term; amount_term ])
              when String.equal write_name.node "add"
                   || String.equal write_name.node "subtract" ->
                let key_position, _ = argument_reference key_term in
                let amount_position, _ = argument_reference amount_term in
                if not (Z.equal key_position Z.one) then
                  refuse key_term.span "CARDALOG-MIDNIGHT-MAP-KEY"
                    "The adjustment key is argument(1)";
                if not (Z.equal amount_position (Z.of_int 2)) then
                  refuse amount_term.span "CARDALOG-MIDNIGHT-MAP-AMOUNT"
                    "The adjustment amount is argument(2)";
                Some (if String.equal write_name.node "add" then Map.Credit else Map.Debit)
            | _ ->
                refuse (List.nth directive.arguments 2).span
                  "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                  "The write source is insert/add/subtract(argument(1), argument(2))" in
            expect_atom (List.nth directive.arguments 3) "once"
              "write_after_success/5 multiplicity";
            expect_atom (List.nth directive.arguments 4) "disclosed"
              "write_after_success/5 disclosure";
            operation
          in
          let writes = find "write_after_success" in
          let write_identity (directive : S.directive) =
            expect_arity directive.span "write_after_success/5" directive.arguments 5;
            let cell = lower_atom (List.nth directive.arguments 1) in
            if not (List.mem cell ledger_names) then
              refuse (List.nth directive.arguments 1).span "CARDALOG-MIDNIGHT-MAP-CELL"
                "write_after_success/5 names a declared map cell";
            let operation, key_term, value_term = match (List.nth directive.arguments 2).node with
              | T.Call (name, [key; value]) when name.node = "insert" -> "insert", key, value
              | T.Call (name, [key; value]) when name.node = "add" -> "add", key, value
              | T.Call (name, [key; value]) when name.node = "subtract" -> "subtract", key, value
              | _ -> refuse (List.nth directive.arguments 2).span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                  "The write source is insert/add/subtract(argument(Key), argument(Value))" in
            let key, _ = argument_reference key_term and value, _ = argument_reference value_term in
            expect_atom (List.nth directive.arguments 3) "once" "write multiplicity";
            expect_atom (List.nth directive.arguments 4) "disclosed" "write disclosure";
            cell, operation, key, value
          in
          let same_write_identity (cell_a, op_a, key_a, value_a) (cell_b, op_b, key_b, value_b) =
            cell_a = cell_b && op_a = op_b && Z.equal key_a key_b && Z.equal value_a value_b
          in
          let writes = List.fold_left (fun unique directive ->
            let identity = write_identity directive in
            if List.exists (fun existing -> same_write_identity (write_identity existing) identity) unique
            then unique else unique @ [directive]) [] writes in
          let transfer_candidate = entry.arity = 3
            || (List.length ledger_names = 2 && entry.arity = 2 && List.length writes = 2) in
          let entry_directive = exactly_once "entry" "entry/2" in
          expect_arity entry_directive.span "entry/2"
            entry_directive.arguments 2;
          if is_field_ledger && entry.arity = 1 then
            expect_atom (List.nth entry_directive.arguments 1) "field"
              "entry/2 result"
          else if is_field_ledger && entry.arity = 2 then begin
            let actual = lower_atom (List.nth entry_directive.arguments 1) in
            if actual <> "unit" && actual <> "field" then
              refuse (List.nth entry_directive.arguments 1).span
                "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                "entry/2 result must be unit or field"
          end
          else if (not is_field_ledger) && entry.arity = 2 && not transfer_candidate
                  && String.equal (lower_atom (List.nth entry_directive.arguments 1)) "unit" then
            expect_atom (List.nth entry_directive.arguments 1) "unit"
              "entry/2 result"
          else
            expect_atom (List.nth entry_directive.arguments 1) "uint64"
              "entry/2 result";
          let check_read (directive : S.directive) ~cell ~key_position =
            expect_arity directive.span "read_after_success/4"
              directive.arguments 4;
            expect_atom (List.nth directive.arguments 1) cell
              "read_after_success/4 cell";
            (match node (List.nth directive.arguments 2) with
            | T.Call ((key_name : string S.located), [ key_term ])
              when String.equal key_name.node "key" ->
                let actual_key_position, _ = argument_reference key_term in
                if not (Z.equal actual_key_position (Z.of_int key_position)) then
                  refuse key_term.span "CARDALOG-MIDNIGHT-MAP-KEY"
                    "The read key uses the required public key argument"
            | _ ->
                refuse (List.nth directive.arguments 2).span
                  "CARDALOG-MIDNIGHT-MAP-READ-SOURCE"
                  "The read source is key(argument(1))");
            expect_atom (List.nth directive.arguments 3) "once"
              "read_after_success/4 multiplicity"
          in
          let reads = find "read_after_success" in
          let transfer, write, read =
            if transfer_candidate then (
              let write_cell (directive : S.directive) =
                expect_arity directive.span "write_after_success/5" directive.arguments 5;
                let cell = lower_atom (List.nth directive.arguments 1) in
                if not (List.mem cell ledger_names) then
                  refuse (List.nth directive.arguments 1).span "CARDALOG-MIDNIGHT-MAP-CELL"
                    "Transfer writes name declared map cells";
                expect_atom (List.nth directive.arguments 3) "once" "write multiplicity";
                expect_atom (List.nth directive.arguments 4) "disclosed" "write disclosure";
                cell in
              let adjustment directive expected_cell expected_op expected_key expected_amount =
                let cell = write_cell directive in
                if cell <> expected_cell then refuse directive.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE"
                  ("Transfer write must target " ^ expected_cell);
                let operation, key_term, amount_term = match (List.nth directive.arguments 2).node with
                  | T.Call (name, [key_term; amount_term]) when name.node = "add" -> "add", key_term, amount_term
                  | T.Call (name, [key_term; amount_term]) when name.node = "subtract" -> "subtract", key_term, amount_term
                  | _ -> refuse (List.nth directive.arguments 2).span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE"
                      "Transfer writes use add/subtract(argument(Key), argument(Amount))" in
                if operation <> expected_op then refuse directive.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE"
                  ("Transfer operation must be " ^ expected_op);
                let key, _ = argument_reference key_term and amount, _ = argument_reference amount_term in
                if not (Z.equal key expected_key && Z.equal amount expected_amount) then
                  refuse (List.nth directive.arguments 2).span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE"
                    "Transfer writes must use the declared public key and same public amount";
                directive in
              let guard_directives = find "require_after_success" in
              if entry.arity = 3 then (
                if List.length ledger_names <> 1 || List.length writes <> 2 || reads = []
                   || List.length guard_directives <> 1 then
                  refuse entry.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE"
                    "C4 requires one guard, two disclosed writes, and one target read";
                let guard = List.hd guard_directives in
                expect_arity guard.span "require_after_success/3" guard.arguments 3;
                let guard_name, guard_arity = indicator (List.hd guard.arguments) in
                if guard_name <> entry.name || not (Z.equal guard_arity (Z.of_int 3)) then
                  refuse guard.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-GUARD" "Guard belongs to the C4 transfer entry";
                let left, right = match (List.nth guard.arguments 1).node with
                  | T.Call (name, [left; right]) when name.node = "not_equal" -> left, right
                  | _ -> refuse (List.nth guard.arguments 1).span "CARDALOG-MIDNIGHT-MAP-TRANSFER-GUARD"
                      "C4 guard is not_equal(argument(1), argument(2))" in
                let left_pos, _ = argument_reference left and right_pos, _ = argument_reference right in
                if not (Z.equal left_pos Z.one && Z.equal right_pos (Z.of_int 2)) then
                  refuse (List.nth guard.arguments 1).span "CARDALOG-MIDNIGHT-MAP-TRANSFER-GUARD"
                    "C4 guard compares the actual source and target key arguments";
                (match (List.nth guard.arguments 2).node with
                 | T.String message when message <> "" -> ()
                 | _ -> refuse guard.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-GUARD" "Guard has a rejection message");
                let source = List.find_opt (fun (d : S.directive) -> match (List.nth d.arguments 2).node with
                  | T.Call (name, _) -> name.node = "subtract" | _ -> false) writes
                and target = List.find_opt (fun (d : S.directive) -> match (List.nth d.arguments 2).node with
                  | T.Call (name, _) -> name.node = "add" | _ -> false) writes in
                let source = match source with Some d -> adjustment d ledger_name "subtract" Z.one (Z.of_int 3)
                  | None -> refuse entry.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE" "Missing source debit" in
                let target = match target with Some d -> adjustment d ledger_name "add" (Z.of_int 2) (Z.of_int 3)
                  | None -> refuse entry.span "CARDALOG-MIDNIGHT-MAP-TRANSFER-SHAPE" "Missing target credit" in
              List.iter (fun (read : S.directive) -> check_read read ~cell:ledger_name ~key_position:2) reads;
              let read = List.hd reads in
                (Some (Same_cell_transfer (guard, source, target, read)), None, Some read))
              else (
                if List.length ledger_names <> 2 || List.length writes <> 2 || reads = []
                   || guard_directives <> [] then
                  refuse entry.span "CARDALOG-MIDNIGHT-MAP-CROSS-CELL-SHAPE"
                    "C5 requires two ordered map writes and one target read";
                let source_cell = List.nth ledger_names 0 and target_cell = List.nth ledger_names 1 in
                let source = List.find_opt (fun (d : S.directive) -> lower_atom (List.nth d.arguments 1) = source_cell) writes
                and target = List.find_opt (fun (d : S.directive) -> lower_atom (List.nth d.arguments 1) = target_cell) writes in
                let source = match source with Some d -> d | None -> refuse entry.span "CARDALOG-MIDNIGHT-MAP-CROSS-CELL-SHAPE" "Missing source debit"
                and target = match target with Some d -> d | None -> refuse entry.span "CARDALOG-MIDNIGHT-MAP-CROSS-CELL-SHAPE" "Missing target credit" in
                ignore (adjustment source source_cell "subtract" Z.one (Z.of_int 2));
                ignore (adjustment target target_cell "add" Z.one (Z.of_int 2));
                List.iter (fun (read : S.directive) -> check_read read ~cell:target_cell ~key_position:1) reads;
                let read = List.hd reads in
                (Some (Cross_cell_transfer (source, target, read)), None, Some read))
            ) else if is_field_ledger && entry.arity = 2 then (
              (match find "require_after_success" with
               | guard :: _ -> refuse guard.span "CARDALOG-MIDNIGHT-MAP-GUARD"
                   "A successful map guard is admitted only as the typed C4 key-inequality transfer guard"
               | [] -> ());
              List.iter (fun directive -> ignore (check_write directive)) writes;
              let write = match writes with
                | [] -> refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                    ("Entry " ^ entry.name ^ " stages one disclosed Field insert")
                | [ single ] ->
                    let op = check_write single in
                    (match op with
                     | None -> Some (single, None)
                     | Some _ -> refuse single.span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                         "Field stores use insert(argument(1), argument(2))")
                | first :: _ ->
                    let identity = write_identity first in
                    if List.exists (fun directive ->
                        not (same_write_identity (write_identity directive) identity)) writes then
                      refuse first.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                        "An entry's repeated writes must name the same cell and exact key, value, and operation";
                    let op = check_write first in
                    (match op with
                     | None -> Some (first, None)
                     | Some _ -> refuse first.span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                         "Field stores use insert(argument(1), argument(2))") in
              let write_directive = match write with
                | Some (directive, None) -> directive
                | _ -> refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                    ("Entry " ^ entry.name ^ " stages one disclosed Field insert") in
              let result_atom = lower_atom (List.nth entry_directive.arguments 1) in
              (match reads with
               | [] ->
                   if result_atom <> "unit" then
                     refuse (List.nth entry_directive.arguments 1).span
                       "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                       "A standalone Field insert returns unit";
                   (None, write, None)
               | _ ->
                   if result_atom <> "field" then
                     refuse (List.nth entry_directive.arguments 1).span
                       "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
                       "A Field insert with a result read returns field";
                   let write_cell = lower_atom (List.nth write_directive.arguments 1) in
                   List.iter (fun (read : S.directive) ->
                     check_read read ~cell:write_cell ~key_position:1) reads;
                   let read = List.hd reads in
                   (None, write, Some read)))
            else if is_field_ledger && entry.arity = 1 then (
              (match find "require_after_success" with
               | guard :: _ -> refuse guard.span "CARDALOG-MIDNIGHT-MAP-GUARD"
                   "A successful map guard is admitted only as the typed C4 key-inequality transfer guard"
               | [] -> ());
              (match writes with
               | write :: _ -> refuse write.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                   ("Entry " ^ entry.name ^ " is a read-only Field lookup and stages no insert")
               | [] -> ());
              if reads = [] then refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-READ"
                ("Entry " ^ entry.name ^ " stages exactly one present Field read");
              let read = List.hd reads in
              List.iter (fun (candidate : S.directive) ->
                check_read candidate ~cell:ledger_name ~key_position:1) reads;
              (None, None, Some read))
            else if (not is_field_ledger) && entry.arity = 2 && not transfer_candidate
                    && String.equal (lower_atom (List.nth entry_directive.arguments 1)) "unit" then (
              (match find "require_after_success" with
               | guard :: _ -> refuse guard.span "CARDALOG-MIDNIGHT-MAP-GUARD"
                   "A successful map guard is admitted only as the typed C4 key-inequality transfer guard"
               | [] -> ());
              List.iter (fun directive -> ignore (check_write directive)) writes;
              let write = match writes with
                | [] -> refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                    ("Entry " ^ entry.name ^ " stages one disclosed insert")
                | [ single ] ->
                    let op = check_write single in
                    (match op with
                     | None -> (single, None)
                     | Some _ -> refuse single.span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                         "Standalone inserts use insert(argument(1), argument(2))")
                | first :: _ ->
                    let identity = write_identity first in
                    if List.exists (fun directive ->
                        not (same_write_identity (write_identity directive) identity)) writes then
                      refuse first.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                        "An entry's repeated writes must name the same cell and exact key, value, and operation";
                    let op = check_write first in
                    (match op with
                     | None -> (first, None)
                     | Some _ -> refuse first.span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                         "Standalone inserts use insert(argument(1), argument(2))") in
              if reads <> [] then refuse (List.hd reads).span "CARDALOG-MIDNIGHT-MAP-READ"
                ("Entry " ^ entry.name ^ " is a standalone insert with no read");
              (None, Some write, None))
            else (
              (match find "require_after_success" with
               | guard :: _ -> refuse guard.span "CARDALOG-MIDNIGHT-MAP-GUARD"
                   "A successful map guard is admitted only as the typed C4 key-inequality transfer guard"
               | [] -> ());
              List.iter (fun directive -> ignore (check_write directive)) writes;
              let write = match entry.arity, writes with
                | 1, _ :: _ -> refuse (List.hd writes).span "CARDALOG-MIDNIGHT-MAP-WRITE"
                    ("Entry " ^ entry.name ^ " is a read-only lookup and stages no insert")
                | 1, [] -> None
                | _, [] -> refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                    ("Entry " ^ entry.name ^ " stages one disclosed insert or adjustment before its read")
                | _, [ single ] -> Some (single, check_write single)
                | _, first :: _ ->
                    let identity = write_identity first in
                    if List.exists (fun directive ->
                        not (same_write_identity (write_identity directive) identity)) writes then
                      refuse first.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                        "An entry's repeated writes must name the same cell and exact key, value, and operation";
                    Some (first, check_write first) in
              List.iter (fun (read : S.directive) ->
                expect_arity read.span "read_after_success/4" read.arguments 4)
                reads;
              if reads = [] then refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-READ"
                ("Entry " ^ entry.name ^ " stages exactly one present read");
              let read = List.hd reads in
              let read_cell = lower_atom (List.nth read.arguments 1) in
              List.iter (fun (candidate : S.directive) ->
                check_read candidate ~cell:read_cell ~key_position:1) reads;
              (match writes with
               | write :: _ when lower_atom (List.nth write.arguments 1) <> read_cell ->
                   refuse write.span "CARDALOG-MIDNIGHT-MAP-CELL"
                     "A same-cell map write and result read use one declared map"
               | _ -> ());
              (None, write, Some read))
          in
          (match transfer, write, read with
           | None, Some (insert, _), Some read when not (position_before insert.span read.span) ->
               refuse insert.span "CARDALOG-MIDNIGHT-MAP-ORDER"
                 ("Entry " ^ entry.name ^ " stages its disclosed write before its same-key read")
           | _ -> ());
          (* Universal Horn facts, specialized at validated ground entry
             calls: exactly one alpha-equivalence class of empty-body facts
             with distinct named variables covering every [in] position.
             Alpha-renamed duplicates collapse; constants, repeated
             variables, bodies and missing facts refuse. The generic finite
             planner is not consulted and the Uint64 domain is never
             enumerated. *)
          let entry_facts =
            List.filter_map
              (fun (clause : S.clause) ->
                match node clause.head with
                | T.Call ((head_name : string S.located), head_arguments)
                  when String.equal head_name.node entry.name ->
                    if List.length head_arguments <> entry.arity then
                      refuse clause.span "CARDALOG-MIDNIGHT-MAP-CLAUSE"
                        ("Entry " ^ entry.name ^ " takes " ^ string_of_int
                           entry.arity ^ " head positions");
                    if clause.body <> [] then
                      refuse clause.span "CARDALOG-MIDNIGHT-MAP-RULE-BODY"
                        ("Entry " ^ entry.name
                       ^ " is a universal fact with an empty body");
                    let variables =
                      List.map
                        (fun argument ->
                          match node argument with
                          | T.Variable name ->
                              if String.equal name "_" then
                                refuse argument.span
                                  "CARDALOG-MIDNIGHT-MAP-FACT"
                                  ("Entry " ^ entry.name
                                 ^ " binds every head position to a distinct \
                                    named variable");
                              name
                          | _ ->
                              refuse argument.span
                                "CARDALOG-MIDNIGHT-MAP-FACT"
                                ("Entry " ^ entry.name
                               ^ " binds every head position to a distinct \
                                  named variable"))
                        head_arguments
                    in
                    if
                      List.length (List.sort_uniq String.compare variables)
                      <> List.length variables
                    then
                      refuse clause.span "CARDALOG-MIDNIGHT-MAP-FACT"
                        ("Entry " ^ entry.name
                       ^ " repeats a head variable");
                    Some clause.span
                | _ -> None)
              clauses
          in
          List.iter
            (fun (clause : S.clause) ->
              match node clause.head with
              | T.Call ((head_name : string S.located), _) ->
                  if
                    not
                      (List.exists
                         (fun exported ->
                           String.equal exported.name head_name.node)
                         entries)
                  then
                    refuse clause.span "CARDALOG-MIDNIGHT-MAP-CLAUSE"
                      ("Clause " ^ head_name.node
                     ^ " is not an exported map entry")
              | _ ->
                  refuse clause.span "CARDALOG-MIDNIGHT-MAP-CLAUSE"
                    "Map clauses are universal entry facts")
            clauses;
          if entry_facts = [] then
            refuse module_directive.span "CARDALOG-MIDNIGHT-MAP-FACT"
              ("Entry " ^ entry.name
             ^ " needs its universal ground-call fact");
          (entry, write, read, entry_directive, alias_at, transfer)
        in
        let resolved = List.map check_entry entries in
        let id ordinal : Map.declaration_id =
          { Map.frontend = "cardalog"; ordinal }
        in
        let map_ids = List.mapi (fun ordinal _ -> id ordinal) ledgers in
        let map_id = List.hd map_ids in
        let map_id_for name =
          match List.find_index (String.equal name) ledger_names with
          | Some ordinal -> List.nth map_ids ordinal
          | None -> refuse (List.hd ledgers).span "CARDALOG-MIDNIGHT-MAP-CELL"
              ("Unknown map cell " ^ name)
        in
        let next_ordinal = ref (List.length ledgers) in
        let fresh () =
          let ordinal = !next_ordinal in
          incr next_ordinal;
          id ordinal
        in
        let ledger_declarations : Map.declaration list = List.mapi
          (fun index (ledger : S.directive) ->
            let name = List.nth ledger_names index and map_id = List.nth map_ids index in
            let (_, is_field) = List.nth ledger_names_and_fields index in
            { Map.id = map_id; name;
              value_type = (if is_field then Map.Map_bytes32_field else Map.Map_bytes32_uint64);
              storage = Map.Public_ledger; initial_value = Map.Empty_map;
              source_metadata = None; span = to_map_span ledger.span })
          ledgers in
        let declarations = ref [] in
        let lowered_entries =
          List.map
            (fun
                ( (entry : entry_shape),
                (write : (S.directive * Map.adjustment option) option),
                (read : S.directive option),
                (entry_directive : S.directive),
                alias_at,
                (transfer : transfer_spec option) )
              ->
              let entry_is_field = is_field_ledger in
              let argument_ids = List.init entry.arity (fun zero_index ->
                let position = zero_index + 1 in
                let name, argument_span = alias_at position in
                let value_type =
                  if entry_is_field then
                    (if position = 1 then Map.Bytes32 else Map.Field)
                  else if position = 1 || (entry.arity = 3 && position = 2)
                  then Map.Bytes32 else Map.Uint64 in
                let argument_id = fresh () in
                declarations := { Map.id = argument_id; name; value_type;
                  storage = Map.Public_argument; initial_value = Map.No_initial_value;
                  source_metadata = None; span = to_map_span argument_span } :: !declarations;
                argument_id) in
              let argument_id position = List.nth argument_ids (position - 1) in
              let entry_id = fresh () in
              if entry_is_field then (
                let reference position term =
                  let span = match node term with T.Call (_, [position]) -> position.span | _ -> term.span in
                  Map.Reference (argument_id position, to_map_span span) in
                let insert_effect (write : S.directive) =
                  let source = List.nth write.arguments 2 in
                  let key_term, value_term = match node source with T.Call (_, [k;v]) -> k,v | _ -> source,source in
                  let key_position, _ = argument_reference key_term in
                  let value_position, _ = argument_reference value_term in
                  let key = reference (Z.to_int key_position) key_term
                  and value = reference (Z.to_int value_position) value_term in
                  let cell_id = map_id_for (lower_atom (List.nth write.arguments 1)) in
                  Map.Insert_disclosed { map = cell_id; key; value; span = to_map_span write.span } in
                let read_effect (read : S.directive) =
                  let read_key_span =
                    let read_key = List.nth read.arguments 2 in
                    match node read_key with
                    | T.Call (_, [ key_term ]) -> (
                        match node key_term with
                        | T.Call (_, [ position ]) -> position.span
                        | _ -> read_key.span)
                    | _ -> read_key.span
                  in
                  let read_cell = lower_atom (List.nth read.arguments 1) in
                  let read_key_position = match node (List.nth read.arguments 2) with
                    | T.Call (_, [ key_term ]) -> (match node key_term with
                        | T.Call (_, [ position ]) -> Z.to_int (integer position)
                        | _ -> 1)
                    | _ -> 1 in
                  Map.Return_field
                    { value = Map.Map_read
                      { map = map_id_for read_cell;
                        key = Map.Reference (argument_id read_key_position, to_map_span read_key_span);
                        span = to_map_span read.span };
                      span = to_map_span entry_directive.span } in
                let effects, result_type = match transfer, write, read with
                  | None, Some (write, None), None ->
                      ([insert_effect write], Map.Unit)
                  | None, Some (write, None), Some read ->
                      ([insert_effect write; read_effect read], Map.Field)
                  | None, None, Some read ->
                      ([read_effect read], Map.Field)
                  | None, Some (write, Some _), _ ->
                      refuse write.span "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE"
                        "Field stores use insert(argument(1), argument(2))"
                  | _ ->
                      refuse entry_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                        "Field store stages one disclosed insert" in
                {
                  Map.id = entry_id;
                  name = entry.name;
                  arguments = argument_ids;
                  effects;
                  result_type;
                  span = to_map_span entry_directive.span;
                })
              else if read = None then (
                let reference position term =
                  let span = match node term with T.Call (_, [position]) -> position.span | _ -> term.span in
                  Map.Reference (argument_id position, to_map_span span) in
                let write_directive = match write with
                  | Some (directive, None) -> directive
                  | _ -> refuse entry_directive.span "CARDALOG-MIDNIGHT-MAP-WRITE"
                      ("Entry " ^ entry.name ^ " stages one disclosed insert") in
                let source = List.nth write_directive.arguments 2 in
                let key_term, value_term = match node source with
                  | T.Call (_, [k; v]) -> k, v | _ -> source, source in
                let key_position, _ = argument_reference key_term in
                let value_position, _ = argument_reference value_term in
                let key = reference (Z.to_int key_position) key_term
                and value = reference (Z.to_int value_position) value_term in
                let cell_id = map_id_for (lower_atom (List.nth write_directive.arguments 1)) in
                {
                  Map.id = entry_id;
                  name = entry.name;
                  arguments = argument_ids;
                  effects = [Map.Insert_disclosed { map = cell_id; key; value;
                    span = to_map_span write_directive.span }];
                  result_type = Map.Unit;
                  span = to_map_span entry_directive.span;
                })
              else (
              let read = match read with Some r -> r | None -> assert false in
              let read_key_span =
                let read_key = List.nth read.arguments 2 in
                match node read_key with
                | T.Call (_, [ key_term ]) -> (
                    match node key_term with
                    | T.Call (_, [ position ]) -> position.span
                    | _ -> read_key.span)
                | _ -> read_key.span
              in
              let read_cell = lower_atom (List.nth read.arguments 1) in
              let read_key_position = match node (List.nth read.arguments 2) with
                | T.Call (_, [ key_term ]) -> (match node key_term with
                    | T.Call (_, [ position ]) -> Z.to_int (integer position)
                    | _ -> 1)
                | _ -> 1 in
              let map_read : Map.expression =
                Map.Map_read
                  {
                    map = map_id_for read_cell;
                    key = Map.Reference (argument_id read_key_position, to_map_span read_key_span);
                    span = to_map_span read.span;
                  }
              in
              let effect_span = to_map_span entry_directive.span in
              let effects =
                let returned = Map.Return_uint64 { value = map_read; span = effect_span } in
                let reference position term =
                  let span = match node term with T.Call (_, [position]) -> position.span | _ -> term.span in
                  Map.Reference (argument_id position, to_map_span span) in
                let ref_arg position = Map.Reference (argument_id position, to_map_span entry_directive.span) in
                match transfer, write with
                | Some (Same_cell_transfer (guard, source, target, _)), _ ->
                    let rejection_message = match (List.nth guard.arguments 2).node with T.String s -> s | _ -> assert false in
                    let source_key = reference 1 (List.nth (match (List.nth source.arguments 2).node with T.Call (_, xs) -> xs | _ -> []) 0) in
                    let target_key = reference 2 (List.nth (match (List.nth target.arguments 2).node with T.Call (_, xs) -> xs | _ -> []) 0) in
                    let amount_term = List.nth (match (List.nth source.arguments 2).node with T.Call (_, xs) -> xs | _ -> []) 1 in
                    [Map.Transfer_disclosed { map = map_id; source_key; target_key; amount = reference 3 amount_term;
                      same_key_rejection = { Map.code = "CARDALOG-TRANSFER-SAME-KEY"; message = rejection_message; span = to_map_span guard.span };
                      span = to_map_span source.span }; returned]
                | Some (Cross_cell_transfer (source, target, _)), _ ->
                    let amount_term = List.nth (match (List.nth source.arguments 2).node with T.Call (_, xs) -> xs | _ -> []) 1 in
                    [Map.Cross_cell_transfer_disclosed { source_map = map_id_for ledger_name;
                      target_map = map_id_for (lower_atom (List.nth target.arguments 1));
                      key = ref_arg 1; amount = reference 2 amount_term; span = to_map_span source.span }; returned]
                | None, None -> [returned]
                | None, Some (write, operation) ->
                    let source = List.nth write.arguments 2 in
                    let key_term, value_term = match node source with T.Call (_, [k;v]) -> k,v | _ -> source,source in
                    let key_position, _ = argument_reference key_term in
                    let value_position, _ = argument_reference value_term in
                    let key = reference (Z.to_int key_position) key_term
                    and value = reference (Z.to_int value_position) value_term in
                    let cell_id = map_id_for (lower_atom (List.nth write.arguments 1)) in
                    let action = match operation with
                      | None -> Map.Insert_disclosed { map = cell_id; key; value; span = to_map_span write.span }
                      | Some operation -> Map.Adjust_disclosed { map = cell_id; key; amount = value; operation; span = to_map_span write.span } in
                    [action; returned]
              in
              {
                Map.id = entry_id;
                name = entry.name;
                arguments = argument_ids;
                effects;
                result_type = Map.Uint64;
                span = to_map_span entry_directive.span;
              }))
            resolved
        in
        let contract : Map.contract =
          {
            Map.frontend = "cardalog";
            name = contract_name;
            target = Map.Midnight_zkir_v1;
            map = map_id;
            additional_maps = (match map_ids with _ :: rest -> rest | [] -> []);
            declarations = ledger_declarations @ List.rev !declarations;
            entries = lowered_entries;
            span = to_map_span module_directive.span;
          }
        in
        (match Map.check contract with
        | Ok checked -> Ok checked
        | Error diagnostics ->
            raise (Refusals (List.map checked_of_map diagnostics)))
      with
      | Refusal diagnostic -> Error [ diagnostic ]
      | Refusals diagnostics -> Error diagnostics)

let claims_composition_source ~filename ~source =
  match Syntax.lex_tokens ~filename source with
      | Error _ -> false
      | Ok tokens ->
          let rec scan at_statement_start saw_map saw_read saw_privacy = function
            | [] -> (saw_map || saw_read) && saw_privacy
            | token :: rest ->
                (match token.Syntax.kind, at_statement_start, rest with
                 | Syntax.Dot, _, _ -> scan true saw_map saw_read saw_privacy rest
                 | Syntax.Neck, true, name :: opening :: _
                   when opening.Syntax.kind = Syntax.Left_paren ->
                     let read, privacy = match name.Syntax.kind with
                       | Syntax.Ident "read_after_success" -> true, false
                       | Syntax.Ident ("host_callback" | "entry_local") -> false, true
                       | _ -> false, false in
                     (* A standalone guarded insert-unit stages no read, so its
                        map ledger declaration also selects the map checker. A
                        generic map write is never a route marker on its own:
                        the privacy markers below still gate the route, so
                        scalar and Boolean privacy contracts stay unclaimed. *)
                     let map_here = match name.Syntax.kind with
                       | Syntax.Ident ("new_ledger" | "ledger_state") ->
                           let rec has_map = function
                             | [] -> false
                             | token :: tokens ->
                                 (match token.Syntax.kind with
                                  | Syntax.Dot -> false
                                  | Syntax.Ident "map" | Syntax.Ident "empty_map" -> true
                                  | _ -> has_map tokens) in
                           has_map rest
                       | _ -> false in
                     scan false (saw_map || map_here) (saw_read || read) (saw_privacy || privacy) rest
                 | _ -> scan false saw_map saw_read saw_privacy rest)
          in
          scan true false false false tokens

let check_composition_source ~filename ~source =
  let module PI = Cabol_midnight.Privacy_input in
  let module MPI = Cabol_midnight.Map_privacy_input in
  let module MI = Cabol_midnight.Map_input in
  let module CI = Cabol_midnight.Checked_input in
  let pspan (s : S.span) : PI.span = {
    PI.filename = s.Syntax.start_pos.filename;
    line_start = s.Syntax.start_pos.line; col_start = max 0 (s.Syntax.start_pos.column - 1);
    line_end = s.Syntax.end_pos.line; col_end = max 0 (s.Syntax.end_pos.column - 1) } in
  let cspan (s : S.span) : CI.span = {
    CI.filename = s.Syntax.start_pos.filename;
    line_start = s.Syntax.start_pos.line; col_start = max 0 (s.Syntax.start_pos.column - 1);
    line_end = s.Syntax.end_pos.line; col_end = max 0 (s.Syntax.end_pos.column - 1) } in
  let bad span code message = raise (Refusal { CI.code; message; span = cspan span }) in
  let atom (term : S.term S.located) = match term.node with
    | T.Atom name -> name | _ -> bad term.span "CARDALOG-C3-TERM" "Expected an atom" in
  let integer (term : S.term S.located) = match term.node with
    | T.Integer value -> value | _ -> bad term.span "CARDALOG-C3-TERM" "Expected an integer" in
  let call (term : S.term S.located) name = match term.node with
    | T.Call (fn, args) when fn.node = name -> args
    | _ -> bad term.span "CARDALOG-C3-SHAPE" ("Expected " ^ name ^ "(...)") in
  let indicator (directive : S.directive) = match directive.arguments with
    | first :: _ -> (match first.node with T.Indicator (name, arity) -> name, arity
      | _ -> bad first.span "CARDALOG-C3-ENTRY" "Expected an entry indicator")
    | [] -> bad directive.span "CARDALOG-C3-ENTRY" "Missing entry indicator" in
  let offset source (p : Syntax.position) =
    let line = ref 1 and index = ref 0 in
    while !line < p.line && !index < String.length source do
      if source.[!index] = '\n' then incr line;
      incr index
    done;
    !index + max 0 (p.column - 1)
  in
  let mask_directives source (nodes : S.directive list) =
    let bytes = Bytes.of_string source in
    List.iter (fun (d : S.directive) ->
      let first = max 0 (offset source d.span.Syntax.start_pos)
      and last = min (Bytes.length bytes) (offset source d.span.Syntax.end_pos) in
      for i = first to last - 1 do if Bytes.get bytes i <> '\n' then Bytes.set bytes i ' ' done
    ) nodes;
    Bytes.to_string bytes
  in
  match S.parse ~filename source with
  | Error e -> Error [{ CI.code = "CARDALOG-C3-SYNTAX"; message = e.message; span = cspan e.span }]
  | Ok program ->
    let directives = List.filter_map (fun (s : S.statement S.located) -> match s.node with T.Directive d -> Some d | _ -> None) program in
    (* Keep public map guards such as the C4 distinct-key requirement in the
       source passed to [check_source]. Only the equality over an enrolled
       local belongs to the private ownership prelude. *)
    let is_private_guard (d : S.directive) =
      if d.name.node <> "require_after_success" then false
      else match d.arguments with
        | _entry :: condition :: _ ->
            (match condition.node with
             | T.Call (fn, [left; _]) when fn.node = "equal" ->
                 (match left.node with
                  | T.Call (local, _) -> local.node = "local"
                  | _ -> false)
             | _ -> false)
        | _ -> false in
    let private_directives = List.filter (fun (d : S.directive) ->
      List.mem d.name.node ["host_callback"; "entry_local"] || is_private_guard d)
      directives in
    try
      (* Validate every privacy directive and its ownership before masking
         those exact located nodes for the existing map checker. Clauses and
         all ordinary map directives remain byte-for-byte intact. *)
      let pre_host = match private_directives |> List.filter (fun (d : S.directive) -> d.name.node="host_callback") with
        | [d] -> d | d::_ -> bad d.span "CARDALOG-C3-CALLBACK" "Only one host callback is admitted"
        | [] -> bad (match program with s::_ -> s.span | [] -> fallback_span filename) "CARDALOG-C3-CALLBACK" "Missing GET-LOCAL-WITNESS callback" in
      (match pre_host.arguments with
       | [{node=T.Atom "GET-LOCAL-WITNESS";_}; arity; {node=T.Atom "bytes32";_}] when Z.equal (integer arity) Z.zero -> ()
       | _ -> bad pre_host.span "CARDALOG-C3-CALLBACK" "C3 requires zero-argument bytes32 GET-LOCAL-WITNESS");
      let pre_locals = List.filter (fun (d : S.directive) -> d.name.node="entry_local") private_directives in
      let pre_guard = match private_directives |> List.filter (fun (d : S.directive) -> d.name.node="require_after_success") with
        | [d] -> d | d::_ -> bad d.span "CARDALOG-C3-GUARD" "Only one account key guard is admitted"
        | [] -> bad pre_host.span "CARDALOG-C3-GUARD" "The debit requires one account key guard" in
      let pre_entry, pre_arity = indicator pre_guard in
      (* A guarded Field present-read takes only its key, so arity 1 is
         admitted here; the post-mask check below pins the admitted arity
         per ledger once the checked map is known. *)
      if not (Z.equal pre_arity Z.one || Z.equal pre_arity (Z.of_int 2) || Z.equal pre_arity (Z.of_int 3)) then
        bad pre_guard.span "CARDALOG-C3-ENTRY" "The protected entry has a public key as its first argument";
      (match pre_guard.arguments with
       | [_; _; {node=T.String _;_}] -> ()
       | _ -> bad pre_guard.span "CARDALOG-C3-GUARD" "Guard requires one equality and a rejection message");
      if List.length pre_locals <> 2 || List.length private_directives <> 4 then
        bad pre_guard.span "CARDALOG-C3-LOCALS" "C3 admits exactly a witness, derived local, key guard, and enrolled callback";
      List.iter (fun (d : S.directive) -> let name, arity = indicator d in
        if name <> pre_entry || not (Z.equal arity pre_arity) || List.length d.arguments <> 4 then
          bad d.span "CARDALOG-C3-LOCALS" "Privacy locals belong only to the protected entry and have a type and initializer") pre_locals;
      let pre_witness, pre_derived = match pre_locals with [w;h] -> w,h | _ -> assert false in
      let pre_witness_name = atom (List.nth pre_witness.arguments 1) in
      let pre_derived_name = atom (List.nth pre_derived.arguments 1) in
      if atom (List.nth pre_witness.arguments 2) <> "bytes32" || atom (List.nth pre_derived.arguments 2) <> "bytes32" then
        bad pre_witness.span "CARDALOG-C3-TYPE" "Witness and derived locals must be bytes32";
      (match call (List.nth pre_witness.arguments 3) "witness" with
       | [{node=T.Atom "GET-LOCAL-WITNESS";_}] -> ()
       | _ -> bad pre_witness.span "CARDALOG-C3-CALLBACK" "Witness local must use GET-LOCAL-WITNESS");
      let pre_hash = match call (List.nth pre_derived.arguments 3) "derived" with [x] -> x | _ -> bad pre_derived.span "CARDALOG-C3-HASH" "Derived local contains one hash" in
      let pre_domain, pre_secret = match call pre_hash "persistent_hash" with [d;s] -> d,s | _ -> bad pre_derived.span "CARDALOG-C3-HASH" "Persistent hash takes the domain and witness" in
      (match pre_domain.node with T.String "bboard:pk:" -> () | _ -> bad pre_domain.span "CARDALOG-C3-DOMAIN" "Domain separator is bboard:pk:");
      if atom pre_secret <> pre_witness_name then bad pre_secret.span "CARDALOG-C3-HASH" "Hash must consume the fetched witness local";
      let pre_left, pre_right = match (List.nth pre_guard.arguments 1).node with
        | T.Call (fn,[l;r]) when fn.node="equal" -> l,r
        | _ -> bad pre_guard.span "CARDALOG-C3-GUARD" "Guard is equal(local(derived), argument(1))" in
      (match call pre_left "local" with [x] when atom x = pre_derived_name -> () | _ -> bad pre_left.span "CARDALOG-C3-GUARD" "Guard must compare the derived local");
      (match call pre_right "argument" with [x] when Z.equal (integer x) Z.one -> () | _ -> bad pre_right.span "CARDALOG-C3-GUARD" "Guard must compare against argument(1)");
      let map_checked = match check_source ~filename ~source:(mask_directives source private_directives) with
        | Ok checked -> checked | Error (d :: _) -> raise (Refusal d)
        | Error [] -> bad (match program with s::_ -> s.span | [] -> fallback_span filename) "CARDALOG-C3-MAP" "Map check failed" in
      let map = MI.contract map_checked in
      let primary_decl = List.find (fun (d : MI.declaration) -> d.MI.id = map.MI.map) map.MI.declarations in
      let is_field_map = primary_decl.MI.value_type = MI.Map_bytes32_field && map.MI.additional_maps = [] in
      let globals = List.filter (fun (d : S.directive) -> d.name.node = "host_callback") private_directives in
      let host = match globals with [d] -> d | d::_ -> bad d.span "CARDALOG-C3-CALLBACK" "Only one host callback is admitted" | [] -> bad (match program with s::_ -> s.span | [] -> fallback_span filename) "CARDALOG-C3-CALLBACK" "Missing GET-LOCAL-WITNESS callback" in
      (match host.arguments with
       | [{node = T.Atom "GET-LOCAL-WITNESS"; _}; arity; {node = T.Atom "bytes32"; _}] when Z.equal (integer arity) Z.zero -> ()
       | _ -> bad host.span "CARDALOG-C3-CALLBACK" "C3 requires zero-argument bytes32 GET-LOCAL-WITNESS");
      let locals = List.filter (fun (d : S.directive) -> d.name.node = "entry_local") private_directives in
      let guards = List.filter (fun (d : S.directive) -> d.name.node = "require_after_success") private_directives in
      let guard = match guards with [d] -> d | d::_ -> bad d.span "CARDALOG-C3-GUARD" "Only one account key guard is admitted" | [] -> bad host.span "CARDALOG-C3-GUARD" "The debit requires one account key guard" in
      let entry_name, arity = indicator guard in
      if is_field_map then begin
        (* A guarded Field present-read takes only its key; both Field
           inserts take a key and a Field value. Arity 3 stays rejected. *)
        if not (Z.equal arity Z.one || Z.equal arity (Z.of_int 2)) then
          bad guard.span "CARDALOG-C3-ENTRY" "The protected Field entry takes a key and an optional Field value"
      end else if not (Z.equal arity (Z.of_int 2) || Z.equal arity (Z.of_int 3)) then
        bad guard.span "CARDALOG-C3-ENTRY" "The protected entry has a public key as its first argument";
      let entry = match List.find_opt (fun (e : MI.entry) -> e.MI.name = entry_name) map.entries with Some e -> e | None -> bad guard.span "CARDALOG-C3-ENTRY" "Guard must name a checked map entry" in
      if is_field_map then begin
        (* Unguarded Field helpers in the same contract share the same
           disclosed insert and read shapes, so the guard resolves through
           its own named entry instead of filtering every map entry. *)
        (match entry.MI.effects with
         | [MI.Insert_disclosed _] when Z.equal arity (Z.of_int 2) && entry.MI.result_type = MI.Unit -> ()
         | [MI.Return_field { value = MI.Map_read _; _ }] when Z.equal arity Z.one && entry.MI.result_type = MI.Field -> ()
         | [MI.Insert_disclosed _; MI.Return_field { value = MI.Map_read _; _ }] when Z.equal arity (Z.of_int 2) && entry.MI.result_type = MI.Field -> ()
         | _ -> bad guard.span "CARDALOG-C3-MAP-EFFECT" "The guarded Field entry inserts and/or reads the Field map");
        let field_key_id = match entry.MI.arguments with id :: _ -> id | [] -> bad guard.span "CARDALOG-C3-KEY" "Guarded Field entry needs a public key" in
        let field_key = match List.find_opt (fun (d : MI.declaration) -> d.MI.id = field_key_id) map.MI.declarations with
          | Some declaration -> declaration
          | None -> bad guard.span "CARDALOG-C3-KEY" "Guarded Field entry key declaration is missing" in
        if field_key.MI.value_type <> MI.Bytes32 then
          bad guard.span "CARDALOG-C3-KEY" "Guarded Field entry key must be Bytes32"
      end else begin
        let is_guardable (e : MI.entry) = match e.MI.effects with
          | [MI.Adjust_disclosed {operation=MI.Debit;_}; MI.Return_uint64 _] -> true
          | [MI.Transfer_disclosed _; MI.Return_uint64 _] -> true
          | [MI.Cross_cell_transfer_disclosed _; MI.Return_uint64 _] -> true
          | _ -> false in
        let guarded_entries = List.filter is_guardable map.entries in
        (match guarded_entries with [e] when e.MI.name = entry_name -> ()
         | _ -> bad guard.span "CARDALOG-C3-ENTRY" "Exactly one same-named debit or transfer entry is protected")
      end;
      if List.length locals <> 2 then bad guard.span "CARDALOG-C3-LOCALS" "The protected entry has exactly a witness and derived key local";
      List.iter (fun d -> let n,a = indicator d in if n <> entry_name || not (Z.equal a arity) then bad d.span "CARDALOG-C3-LOCALS" "Privacy locals belong only to the protected entry") locals;
      let witness, derived = match locals with [a;b] -> a,b | _ -> assert false in
      let witness_name = atom (List.nth witness.arguments 1) and derived_name = atom (List.nth derived.arguments 1) in
      if atom (List.nth witness.arguments 2) <> "bytes32" || atom (List.nth derived.arguments 2) <> "bytes32" then bad witness.span "CARDALOG-C3-TYPE" "Witness and hash locals must be bytes32";
      (match call (List.nth witness.arguments 3) "witness" with [{node=T.Atom "GET-LOCAL-WITNESS";_}] -> () | _ -> bad witness.span "CARDALOG-C3-CALLBACK" "Witness local must use GET-LOCAL-WITNESS");
      let hash = match call (List.nth derived.arguments 3) "derived" with [x] -> x | _ -> bad derived.span "CARDALOG-C3-HASH" "Derived local has one hash expression" in
      let domain, secret = match call hash "persistent_hash" with [a;b] -> a,b | _ -> bad derived.span "CARDALOG-C3-HASH" "Hash takes domain and witness" in
      (match domain.node with T.String "bboard:pk:" -> () | _ -> bad domain.span "CARDALOG-C3-DOMAIN" "Domain is the fixed bboard:pk: bytes10 value");
      if atom secret <> witness_name then bad secret.span "CARDALOG-C3-HASH" "Hash must consume the declared witness local";
      let left,right = match (List.nth guard.arguments 1).node with
        | T.Call (name,[l;r]) when name.node="equal" -> l,r
        | _ -> bad guard.span "CARDALOG-C3-GUARD" "Guard is equal(local(derived), argument(1))" in
      (match call left "local" with [x] when atom x = derived_name -> () | _ -> bad left.span "CARDALOG-C3-GUARD" "Guard must compare the derived local");
      (match call right "argument" with [x] when Z.equal (integer x) Z.one -> () | _ -> bad right.span "CARDALOG-C3-GUARD" "Guard compares against argument(1)");
      let directives_for name = List.filter (fun (d : S.directive) -> d.name.node=name && (try let n,a=indicator d in n=entry_name && Z.equal a arity with _->false)) directives in
      if is_field_map then begin
        (match directives_for "write_after_success", directives_for "read_after_success" with
         | [_w], [] when Z.equal arity (Z.of_int 2) && entry.MI.result_type = MI.Unit -> ()
         | [_w], [_r] when Z.equal arity (Z.of_int 2) && entry.MI.result_type = MI.Field -> ()
         | [], [_r] when Z.equal arity Z.one && entry.MI.result_type = MI.Field -> ()
         | _ -> bad guard.span "CARDALOG-C3-MAP-EFFECT" "The guarded Field entry stages its disclosed insert and result read")
      end else begin
        (match directives_for "write_after_success", directives_for "read_after_success" with
         | [_w],[_r] -> ()
         | [_w1; _w2],[_r] when Z.equal arity (Z.of_int 3) -> ()
         | [_w1; _w2],[_r] when (match entry.MI.effects with
             | [MI.Cross_cell_transfer_disclosed _; MI.Return_uint64 _] -> true
             | _ -> false) -> ()
         | _ -> bad guard.span "CARDALOG-C3-MAP-EFFECT" "The guarded entry has one disclosed debit or two atomic transfer writes and its result read")
      end;
      let maxid = List.fold_left (fun n (d : MI.declaration) -> max n d.MI.id.MI.ordinal) (-1) map.declarations in
      let maxid = List.fold_left (fun n (e : MI.entry) -> max n e.MI.id.MI.ordinal) maxid map.entries in
      let id n : PI.declaration_id = { frontend="cardalog"; ordinal=maxid+n } in
      let domain_id=id 1 and witness_id=id 2 and derived_id=id 3 and guard_id=id 4 in
      let key_id = match entry.MI.arguments with x::_ -> ({ frontend=x.MI.frontend; ordinal=x.MI.ordinal } : PI.declaration_id) | [] -> bad guard.span "CARDALOG-C3-KEY" "Debit needs key argument" in
      let key_map_id = List.hd entry.MI.arguments in
      let key_map = List.find (fun (d : MI.declaration) -> d.MI.id=key_map_id) map.declarations in
      let bytes32 = PI.Bytes {width=32;policy=PI.Exact} in
      let key_decl : PI.declaration = {id=key_id; name=key_map.MI.name; value_type=bytes32; storage=PI.Public_argument; initial_value=PI.Absent;
        span={PI.filename=key_map.MI.span.MI.filename;line_start=key_map.MI.span.MI.line_start;col_start=key_map.MI.span.MI.col_start;line_end=key_map.MI.span.MI.line_end;col_end=key_map.MI.span.MI.col_end}} in
      let domain_decl_name = "c3_domain_" ^ entry_name in
      let declarations : PI.declaration list = [
        {id=domain_id;name=domain_decl_name;value_type=PI.Bytes {width=10;policy=PI.Exact};storage=PI.Local;initial_value=PI.Bytes_lit "bboard:pk:";span=pspan domain.span};
        {id=witness_id;name=witness_name;value_type=bytes32;storage=PI.Witness;initial_value=PI.Absent;span=pspan witness.span};
        {id=derived_id;name=derived_name;value_type=bytes32;storage=PI.Local;initial_value=PI.Absent;span=pspan derived.span}; key_decl] in
      let ref id span = PI.Reference (id, pspan span) in
      let contract_name = match directives with
        | d::_ -> (match d.arguments with {node=T.Atom name;_}::_ -> name | _ -> "cardalog_contract")
        | [] -> "cardalog_contract" in
      let privacy : PI.contract = { frontend="cardalog";name=contract_name;target=PI.Midnight_zkir_v1;declarations;
        entries=[{id=guard_id;name=entry_name;arguments=[key_id];result_type=PI.Unit;span=pspan guard.span;effects=[
          PI.Fetch_witness {callback="GET-LOCAL-WITNESS";target=witness_id;span=pspan witness.span};
          PI.Assign_local {target=derived_id;value=PI.Hash {args=[ref domain_id domain.span;ref witness_id secret.span];span=pspan hash.span};span=pspan derived.span};
          PI.If {condition=PI.Not (PI.Equal(ref derived_id left.span,ref key_id right.span,pspan guard.span),pspan guard.span);then_body=[PI.Reject {code="CARDALOG-C3-AUTH";message="Account key does not match witness";span=pspan guard.span}];else_body=[];span=pspan guard.span}
        ]}];span=(match program with s::_ -> pspan s.span | [] -> pspan (fallback_span filename))} in
      (match MPI.check {privacy; map} with
       | Ok checked -> Ok checked
       | Error ds -> Error (List.map (fun (d : MPI.diagnostic) -> {CI.code=d.MPI.code;message=d.MPI.message;span={CI.filename=d.MPI.span.PI.filename;line_start=d.MPI.span.PI.line_start;col_start=d.MPI.span.PI.col_start;line_end=d.MPI.span.PI.line_end;col_end=d.MPI.span.PI.col_end}}) ds))
    with Refusal d -> Error [d]
