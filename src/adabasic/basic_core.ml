[@@@warning "-30"]

type typ =
  | Integer
  | Boolean
  | ByteString
  | PosixTime
  | PaymentKeyHash
  | Credential

type ty = typ

type purpose =
  | Spending
  | Minting
  | Certifying
  | Rewarding
  | Voting
  | Proposing

type target = PlutusV3

type binding_kind =
  | Parameter
  | Dim
  | Let
  | Const

type binding = {
  declared_name : string;
  typ : typ;
  kind : binding_kind;
  span : Syntax.span;
}

type unary_operator =
  | Negate
  | Positive

type binary_operator =
  | Multiply
  | Divide
  | Add
  | Subtract
  | Equal
  | Not_equal
  | Less
  | Less_equal
  | Greater
  | Greater_equal

type expr = {
  node : expr_node;
  typ : typ;
  span : Syntax.span;
}

and expr_node =
  | Int of Z.t
  | Bool of bool
  | Name of binding
  | Parenthesized of expr
  | Unary of unary_operator * expr
  | Binary of binary_operator * expr * expr

type statement = {
  id : int;
  span : Syntax.span;
  node : statement_node;
}

and statement_node =
  | Declare of binding
  | Assign of binding * expr
  | Bind of binding * expr
  | If of expr * statement list * statement list
  | Select of expr * case list * statement list option
  | Require of expr
  | Accept
  | Reject of string

and case = {
  pattern : expr;
  body : statement list;
  span : Syntax.span;
}

type validator = {
  name : string;
  purpose : purpose;
  parameters : binding list;
  body : statement list;
  span : Syntax.span;
}

type contract = {
  name : string;
  target : target;
  validators : validator list;
  span : Syntax.span;
}

let typ_name = function
  | Integer -> "Integer"
  | Boolean -> "Boolean"
  | ByteString -> "ByteString"
  | PosixTime -> "PosixTime"
  | PaymentKeyHash -> "PaymentKeyHash"
  | Credential -> "Credential"

let purpose_name = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let binding_name binding = binding.declared_name
