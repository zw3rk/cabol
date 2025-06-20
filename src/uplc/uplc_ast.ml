(** UPLC (Untyped Plutus Core) AST
    
    This module defines the AST for Untyped Plutus Core,
    the target language for CABOL compilation. *)

(** DeBruijn index for variables *)
type debruijn_index = int

(** Unique identifier for names *)
type unique = int

(** Names can be either DeBruijn indexed or unique names *)
type name =
  | DeBruijn of debruijn_index
  | Name of string * unique

(** Built-in types *)
type builtin_type =
  | TyInteger
  | TyByteString
  | TyString
  | TyUnit
  | TyBool
  | TyList of builtin_type
  | TyPair of builtin_type * builtin_type
  | TyData

(** Constants *)
type constant =
  | Integer of Z.t                    (* Arbitrary precision integers *)
  | ByteString of bytes
  | String of string
  | Unit
  | Bool of bool
  | Data of data
  | List of builtin_type * constant list
  | Pair of builtin_type * builtin_type * constant * constant

and data =
  | Constr of Z.t * data list         (* Constructor with tag and fields *)
  | Map of (data * data) list         (* Associative map *)
  | DataList of data list             (* List of data *)
  | I of Z.t                          (* Integer data *)
  | B of bytes                        (* ByteString data *)

(** Default built-in functions *)
type default_fun =
  (* Integer arithmetic *)
  | AddInteger                        (* Integer -> Integer -> Integer *)
  | SubtractInteger                   (* Integer -> Integer -> Integer *)
  | MultiplyInteger                   (* Integer -> Integer -> Integer *)
  | DivideInteger                     (* Integer -> Integer -> Integer *)
  | QuotientInteger                   (* Integer -> Integer -> Integer *)
  | RemainderInteger                  (* Integer -> Integer -> Integer *)
  | ModInteger                        (* Integer -> Integer -> Integer *)
  | EqualsInteger                     (* Integer -> Integer -> Bool *)
  | LessThanInteger                   (* Integer -> Integer -> Bool *)
  | LessThanEqualsInteger            (* Integer -> Integer -> Bool *)
  
  (* ByteString operations *)
  | AppendByteString                  (* ByteString -> ByteString -> ByteString *)
  | ConsByteString                    (* Integer -> ByteString -> ByteString *)
  | SliceByteString                   (* Integer -> Integer -> ByteString -> ByteString *)
  | LengthOfByteString               (* ByteString -> Integer *)
  | IndexByteString                   (* ByteString -> Integer -> Integer *)
  | EqualsByteString                  (* ByteString -> ByteString -> Bool *)
  | LessThanByteString               (* ByteString -> ByteString -> Bool *)
  | LessThanEqualsByteString         (* ByteString -> ByteString -> Bool *)
  
  (* Cryptographic *)
  | Sha2_256                          (* ByteString -> ByteString *)
  | Sha3_256                          (* ByteString -> ByteString *)
  | Blake2b_256                       (* ByteString -> ByteString *)
  | VerifyEd25519Signature           (* ByteString -> ByteString -> ByteString -> Bool *)
  | VerifyEcdsaSecp256k1Signature    (* ByteString -> ByteString -> ByteString -> Bool *)
  | VerifySchnorrSecp256k1Signature  (* ByteString -> ByteString -> ByteString -> Bool *)
  
  (* String operations *)
  | AppendString                      (* String -> String -> String *)
  | EqualsString                      (* String -> String -> Bool *)
  | EncodeUtf8                        (* String -> ByteString *)
  | DecodeUtf8                        (* ByteString -> String *)
  
  (* Bool operations *)
  | IfThenElse                        (* ∀a. Bool -> a -> a -> a *)
  
  (* Unit *)
  | ChooseUnit                        (* ∀a. Unit -> a -> a *)
  
  (* Tracing *)
  | Trace                             (* ∀a. String -> a -> a *)
  
  (* Pairs *)
  | FstPair                           (* ∀a b. Pair a b -> a *)
  | SndPair                           (* ∀a b. Pair a b -> b *)
  
  (* Lists *)
  | ChooseList                        (* ∀a b. List a -> b -> b -> b *)
  | MkCons                            (* ∀a. a -> List a -> List a *)
  | HeadList                          (* ∀a. List a -> a *)
  | TailList                          (* ∀a. List a -> List a *)
  | NullList                          (* ∀a. List a -> Bool *)
  
  (* Data *)
  | ChooseData                        (* ∀a. Data -> a -> a -> a -> a -> a -> a *)
  | ConstrData                        (* Integer -> List Data -> Data *)
  | MapData                           (* List (Pair Data Data) -> Data *)
  | ListData                          (* List Data -> Data *)
  | IData                             (* Integer -> Data *)
  | BData                             (* ByteString -> Data *)
  | UnConstrData                      (* Data -> Pair Integer (List Data) *)
  | UnMapData                         (* Data -> List (Pair Data Data) *)
  | UnListData                        (* Data -> List Data *)
  | UnIData                           (* Data -> Integer *)
  | UnBData                           (* Data -> ByteString *)
  | EqualsData                        (* Data -> Data -> Bool *)
  | SerialiseData                     (* Data -> ByteString *)
  
  (* Misc *)
  | MkPairData                        (* Data -> Data -> Pair Data Data *)
  | MkNilData                         (* Unit -> List Data *)
  | MkNilPairData                     (* Unit -> List (Pair Data Data) *)

(** UPLC Terms *)
type term =
  | Var of name
  | Delay of term                     (* Delay evaluation *)
  | Lambda of name * term             (* Lambda abstraction *)
  | Apply of term * term              (* Application *)
  | Constant of constant              (* Constants *)
  | Force of term                     (* Force delayed computation *)
  | Error                             (* Error term *)
  | Builtin of default_fun            (* Built-in function *)

(** UPLC Program *)
type program = {
  version : int * int * int;          (* Major, minor, patch *)
  term : term;
}

(** Smart constructors *)
let mk_var name = Var name
let mk_delay t = Delay t
let mk_lambda name body = Lambda (name, body)
let mk_apply f x = Apply (f, x)
let mk_constant c = Constant c
let mk_force t = Force t
let mk_error = Error
let mk_builtin b = Builtin b

(** Create a program *)
let mk_program ?(version=(1,0,0)) term = { version; term }

(** Integer operations helpers *)
let mk_integer n = Constant (Integer (Z.of_int n))
let mk_integer_z n = Constant (Integer n)

(** String helpers *)
let mk_string s = Constant (String s)
let mk_bytestring b = Constant (ByteString b)

(** Boolean helpers *)
let mk_bool b = Constant (Bool b)
let mk_true = mk_bool true
let mk_false = mk_bool false

(** Unit helper *)
let mk_unit = Constant Unit

(** Data helpers *)
let mk_data_integer n = Constant (Data (I (Z.of_int n)))
let mk_data_bytestring b = Constant (Data (B b))
let mk_data_constr tag fields = Constant (Data (Constr (Z.of_int tag, fields)))
let mk_data_list ds = Constant (Data (DataList ds))
let mk_data_map pairs = Constant (Data (Map pairs))

(** Apply a builtin to arguments *)
let apply_builtin builtin args =
  List.fold_left mk_apply (mk_builtin builtin) args

(** Fresh name generation *)
let name_counter = ref 0

let fresh_name prefix =
  let n = !name_counter in
  incr name_counter;
  Name (prefix, n)

let reset_names () =
  name_counter := 0

(** Convert name to string for debugging *)
let string_of_name = function
  | DeBruijn i -> Printf.sprintf "_%d" i
  | Name (s, u) -> Printf.sprintf "%s_%d" s u

(** Convert builtin to string *)
let string_of_builtin = function
  | AddInteger -> "addInteger"
  | SubtractInteger -> "subtractInteger"
  | MultiplyInteger -> "multiplyInteger"
  | DivideInteger -> "divideInteger"
  | QuotientInteger -> "quotientInteger"
  | RemainderInteger -> "remainderInteger"
  | ModInteger -> "modInteger"
  | EqualsInteger -> "equalsInteger"
  | LessThanInteger -> "lessThanInteger"
  | LessThanEqualsInteger -> "lessThanEqualsInteger"
  | AppendByteString -> "appendByteString"
  | ConsByteString -> "consByteString"
  | SliceByteString -> "sliceByteString"
  | LengthOfByteString -> "lengthOfByteString"
  | IndexByteString -> "indexByteString"
  | EqualsByteString -> "equalsByteString"
  | LessThanByteString -> "lessThanByteString"
  | LessThanEqualsByteString -> "lessThanEqualsByteString"
  | Sha2_256 -> "sha2_256"
  | Sha3_256 -> "sha3_256"
  | Blake2b_256 -> "blake2b_256"
  | VerifyEd25519Signature -> "verifyEd25519Signature"
  | VerifyEcdsaSecp256k1Signature -> "verifyEcdsaSecp256k1Signature"
  | VerifySchnorrSecp256k1Signature -> "verifySchnorrSecp256k1Signature"
  | AppendString -> "appendString"
  | EqualsString -> "equalsString"
  | EncodeUtf8 -> "encodeUtf8"
  | DecodeUtf8 -> "decodeUtf8"
  | IfThenElse -> "ifThenElse"
  | ChooseUnit -> "chooseUnit"
  | Trace -> "trace"
  | FstPair -> "fstPair"
  | SndPair -> "sndPair"
  | ChooseList -> "chooseList"
  | MkCons -> "mkCons"
  | HeadList -> "headList"
  | TailList -> "tailList"
  | NullList -> "nullList"
  | ChooseData -> "chooseData"
  | ConstrData -> "constrData"
  | MapData -> "mapData"
  | ListData -> "listData"
  | IData -> "iData"
  | BData -> "bData"
  | UnConstrData -> "unConstrData"
  | UnMapData -> "unMapData"
  | UnListData -> "unListData"
  | UnIData -> "unIData"
  | UnBData -> "unBData"
  | EqualsData -> "equalsData"
  | SerialiseData -> "serialiseData"
  | MkPairData -> "mkPairData"
  | MkNilData -> "mkNilData"
  | MkNilPairData -> "mkNilPairData"