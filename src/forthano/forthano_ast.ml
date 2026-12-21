(** Forthano source tree. Spans use 1-based lines and 0-based columns
    ([Diagnostic.loc]); identifiers preserve original casing, lookups
    fold to lower case. *)

type span = Cabol_backend.Diagnostic.loc

exception Refuse of string * span * string

let lower = String.lowercase_ascii

let starts_with s p =
  let n = String.length p in
  String.length s >= n && String.sub s 0 n = p

(** Bijective ASCII-identifier mangler for UPLC variable/field names:
    [_] -> [__], [a-z0-9] kept, any other char -> [_xHH_]. *)
let mangle_id s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      if c = '_' then Buffer.add_string buf "__"
      else if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') then
        Buffer.add_char buf c
      else if c >= 'A' && c <= 'Z' then Buffer.add_char buf (Char.lowercase_ascii c)
      else Buffer.add_string buf (Printf.sprintf "_x%02X_" (Char.code c)))
    s;
  Buffer.contents buf

(** Nominal slot types as written in sources. [FNamed] is the lower-cased
    name of a user RECORD/VARIANT/ENUM (resolved by the checker). *)
type fty =
  | FInt
  | FLov
  | FBps
  | FPosix
  | FBool
  | FBytes
  | FPkh
  | FPolicy
  | FAsset
  | FHash32
  | FScriptHash (** 28-byte script hash ([THash28]), never 32 bytes. *)
  | FData
  | FUnit
  | FList of fty
  | FMap of fty * fty
  | FNamed of string

type field_decl = {
  fd_name : string;
  fd_lower : string;
  fd_ty_name : string; (** As written; checker resolves to [fty]. *)
  fd_span : span;
}

type arm_decl = {
  ad_name : string;
  ad_lower : string;
  ad_tag : int;
  ad_fields : field_decl list;
  ad_span : span;
}

type decl_kind = Record_kind | Variant_kind | Enum_kind

type type_decl = {
  td_name : string;
  td_lower : string;
  td_kind : decl_kind;
  td_tag : int; (** RECORD constr tag (0 for variants/enums). *)
  td_fields : field_decl list; (** RECORD fields. *)
  td_arms : arm_decl list; (** VARIANT/ENUM arms. *)
  td_span : span;
}

type param_decl = {
  pd_name : string;
  pd_lower : string;
  pd_ty_name : string;
  pd_span : span;
}

(** One stack-effect slot as written: (text, span). *)
type slot_spec = string * span

type stack_effect = { eff_in : slot_spec list; eff_out : slot_spec list }

type limit_src = Lit_limit of Z.t | Param_limit of string * span

type fold_kind = Fold_tx_outputs | Fold_tx_mint | Fold_tx_inputs | Fold_list

type stmt = { s_node : stmt_node; s_span : span }

and stmt_node =
  | S_int of Z.t
  | S_bool of bool
  | S_bytes of bytes
  | S_word of string
  | S_if of { then_body : stmt list; else_body : stmt list }
  | S_case of {
      arms : (string * stmt list * span) list;
      default_body : stmt list option;
    }
  | S_do_loop of { limit : limit_src; body : stmt list }
  | S_fold of { kind : fold_kind; body : stmt list }

type word_def = {
  wd_name : string;
  wd_lower : string;
  wd_effect : stack_effect;
  wd_body : stmt list;
  wd_span : span;
  (* Wave P1: span of the closing [;] so word-exit errors anchor
      there with [~related] back to the [:] signature line. *)
  wd_end_span : span;
}

type purpose =
  | Spending
  | Minting
  | Certifying
  | Rewarding
  | Voting
  | Proposing

type invariant_decl = {
  inv_name : string option;
  inv_tokens : string list;
  inv_span : span;
}

type program = {
  prog_types : type_decl list;
  prog_params : param_decl list;
  prog_words : word_def list;
  prog_entry : (purpose * string * span) option;
  prog_invariants : invariant_decl list;
  prog_span : span;
}

let string_of_purpose = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Certifying -> "Certifying"
  | Rewarding -> "Rewarding"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

let purpose_of_string = function
  | "spending" -> Some Spending
  | "minting" -> Some Minting
  | "certifying" -> Some Certifying
  | "rewarding" -> Some Rewarding
  | "voting" -> Some Voting
  | "proposing" -> Some Proposing
  | _ -> None
