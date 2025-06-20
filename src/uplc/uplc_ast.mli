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
val mk_var : name -> term
val mk_delay : term -> term
val mk_lambda : name -> term -> term
val mk_apply : term -> term -> term
val mk_constant : constant -> term
val mk_force : term -> term
val mk_error : term
val mk_builtin : default_fun -> term

(** Create a program *)
val mk_program : ?version:(int * int * int) -> term -> program

(** Integer operations helpers *)
val mk_integer : int -> term
val mk_integer_z : Z.t -> term

(** String helpers *)
val mk_string : string -> term
val mk_bytestring : bytes -> term

(** Boolean helpers *)
val mk_bool : bool -> term
val mk_true : term
val mk_false : term

(** Unit helper *)
val mk_unit : term

(** Data helpers *)
val mk_data_integer : int -> term
val mk_data_bytestring : bytes -> term
val mk_data_constr : int -> data list -> term
val mk_data_list : data list -> term
val mk_data_map : (data * data) list -> term

(** Apply a builtin to arguments *)
val apply_builtin : default_fun -> term list -> term

(** Fresh name generation *)
val fresh_name : string -> name
val reset_names : unit -> unit

(** Convert name to string for debugging *)
val string_of_name : name -> string

(** Convert builtin to string *)
val string_of_builtin : default_fun -> string