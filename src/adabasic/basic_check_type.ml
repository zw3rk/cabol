let key name = String.lowercase_ascii name

let rec same_type left right =
  match left, right with
  | Basic_core.Integer, Basic_core.Integer
  | Basic_core.Boolean, Basic_core.Boolean
  | Basic_core.ByteString, Basic_core.ByteString
  | Basic_core.PosixTime, Basic_core.PosixTime
  | Basic_core.Lovelace, Basic_core.Lovelace
  | Basic_core.PaymentKeyHash, Basic_core.PaymentKeyHash
  | Basic_core.TxId, Basic_core.TxId
  | Basic_core.Credential, Basic_core.Credential
  | Basic_core.TxOutput, Basic_core.TxOutput
  | Basic_core.ScriptContext, Basic_core.ScriptContext -> true
  | Basic_core.Enum left, Basic_core.Enum right
  | Basic_core.Record left, Basic_core.Record right
  | Basic_core.Constr left, Basic_core.Constr right ->
      String.equal (key left.name) (key right.name)
  | Basic_core.List (left_ref, left_element, left_max),
    Basic_core.List (right_ref, right_element, right_max) ->
      String.equal (key left_ref.name) (key right_ref.name)
      && Z.equal left_max right_max && same_type left_element right_element
  | _ -> false

let declared_list_type resolver typ =
  match typ with
  | Basic_core.List (reference, _, _) ->
      (match
         Basic_type_check.resolve_type resolver
           { Syntax_ast.spelling = reference.name; span = reference.span }
       with
       | Ok declared ->
           (match declared with
            | Basic_core.List _ -> same_type declared typ
            | _ -> false)
       | Error _ -> false)
  | _ -> false
