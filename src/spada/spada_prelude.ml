(** SPADA prelude: nominal core types bound to exact [Cardano_ir.ty]
    wire shapes, [SPADA.Ledger] abstract state atoms, and pure ledger
    query builtins with their ledger reads. *)
open Spada_ast
module IR = Cabol_backend.Cardano_ir

type type_kind =
  | Scalar
  | Enum
  | Record
  | Discriminated
  | Array_ty

type field_info = {
  fi_name : string;
  fi_lower : string;
  fi_ty_lower : string;
  fi_default : expr option;
}

type arm_info = {
  ai_name : string;
  ai_lower : string;
  ai_tag : int;
  ai_fields : field_info list;
}

type type_info = {
  ti_name : string;
  ti_lower : string;
  ti_kind : type_kind;
  ti_wire : IR.ty;
  ti_base_lower : string option;
  ti_lo : Z.t option;
  ti_hi : Z.t option;
  ti_fields : field_info list;
  ti_common : field_info list;
  ti_arms : arm_info list;
  ti_enum_lits : (string * string * int) list;
  ti_disc : (string * string) option;
  ti_elem_lower : string option;
  ti_index_lo : Z.t option;
  ti_index_hi : Z.t option;
  ti_derived : bool;
}

let mk_info ~name ~kind ~wire ~base ~lo ~hi =
  { ti_name = name; ti_lower = lower name; ti_kind = kind; ti_wire = wire;
    ti_base_lower = base; ti_lo = lo; ti_hi = hi; ti_fields = [];
    ti_common = []; ti_arms = []; ti_enum_lits = []; ti_disc = None;
    ti_elem_lower = None; ti_index_lo = None; ti_index_hi = None;
    ti_derived = false }

let lovelace_max = Z.of_string "45000000000000000"

let scalar name wire lo hi base =
  mk_info ~name ~kind:Scalar ~wire ~base ~lo ~hi

let field name ty_lower =
  { fi_name = name; fi_lower = lower name; fi_ty_lower = ty_lower; fi_default = None }

let field_d name ty_lower dflt =
  { fi_name = name; fi_lower = lower name; fi_ty_lower = ty_lower; fi_default = Some dflt }

let mint_entry_info =
  let fields =
    [ field "Policy" "policy_id"; field "Token" "asset_name";
      field "Quantity" "integer" ]
  in
  { (mk_info ~name:"Mint_Entry" ~kind:Record
      ~wire:(IR.TRecord { name = "Mint_Entry"; constr_tag = 0;
                          arity = IR.Exact_arity;
                          fields = [ ("Policy", IR.THash28); ("Token", IR.TAssetName); ("Quantity", IR.TInt) ] })
      ~base:None ~lo:None ~hi:None) with
    ti_fields = fields }

let tx_out_info =
  let fields =
    [ field "Payment_Pkh" "pub_key_hash"; field "Script_Hash" "script_hash";
      field "Lovelace" "lovelace"; field "Inline_Datum" "opaque_data" ]
  in
  { (mk_info ~name:"Tx_Out" ~kind:Record ~wire:IR.TOpaqueData
      ~base:None ~lo:None ~hi:None) with
    ti_fields = fields }

let validity_range_info =
  let fields = [ field "Lower" "posix_time"; field "Upper" "posix_time" ] in
  { (mk_info ~name:"Validity_Range" ~kind:Record
      ~wire:(IR.TRecord { name = "Validity_Range"; constr_tag = 0;
                          arity = IR.Exact_arity;
                          fields = [ ("Lower", IR.TPosixTime); ("Upper", IR.TPosixTime) ] })
      ~base:None ~lo:None ~hi:None) with
    ti_fields = fields }

let core_type_infos () =
  let lst name elem_lower elem_wire =
    { (scalar name IR.TOpaqueData None None None) with
      ti_kind = Array_ty; ti_wire = IR.TList elem_wire;
      ti_elem_lower = Some elem_lower }
  in
  [ scalar "Integer" IR.TInt None None None;
    scalar "Natural" IR.TInt (Some Z.zero) None (Some "integer");
    scalar "Positive" IR.TInt (Some Z.one) None (Some "integer");
    { (scalar "Boolean" IR.TBool None None None) with
      ti_kind = Enum;
      ti_enum_lits = [ ("true", "True", 1); ("false", "False", 0) ] };
    scalar "Byte_Array" IR.TBytes None None None;
    scalar "Lovelace" IR.TInt (Some Z.zero) (Some lovelace_max) (Some "integer");
    scalar "Basis_Points" IR.TInt (Some Z.zero) (Some (Z.of_string "10000"))
      (Some "integer");
    scalar "Posix_Time" IR.TPosixTime None None (Some "integer");
    scalar "Pub_Key_Hash" IR.THash28 None None None;
    scalar "Script_Hash" IR.THash28 None None None;
    scalar "Policy_Id" IR.THash28 None None None;
    scalar "Asset_Name" IR.TAssetName None None None;
    scalar "Tx_Id" IR.THash32 None None None;
    scalar "Opaque_Data" IR.TOpaqueData None None None;
    mint_entry_info;
    tx_out_info;
    validity_range_info;
    lst "Tx_Output_List" "tx_out" IR.TOpaqueData;
    lst "Mint_List" "mint_entry" mint_entry_info.ti_wire ]

let is_hash_ty = function "pub_key_hash" | "script_hash" | "policy_id" -> true | _ -> false

let hash_len lower_name =
  if is_hash_ty lower_name then Some 28
  else if lower_name = "tx_id" then Some 32
  else None (* asset_name is at most 32 bytes, not exactly 32 *)

(** Ledger atoms: (lower name, original name, element/value type lower). *)
let ledger_atoms =
  [ ("tx_inputs", "Tx_Inputs", "tx_in");
    ("tx_ref_inputs", "Tx_Ref_Inputs", "tx_in");
    ("tx_outputs", "Tx_Outputs", "tx_out");
    ("tx_signatories", "Tx_Signatories", "pub_key_hash");
    ("tx_mint", "Tx_Mint", "mint_entry");
    ("tx_withdrawals", "Tx_Withdrawals", "opaque_data");
    ("tx_certs", "Tx_Certs", "opaque_data");
    ("tx_votes", "Tx_Votes", "opaque_data");
    ("tx_proposals", "Tx_Proposals", "opaque_data");
    ("tx_redeemers", "Tx_Redeemers", "opaque_data");
    ("tx_datums", "Tx_Datums", "opaque_data") ]

let ledger_scalars =
  [ ("tx_fee", "Tx_Fee", "lovelace");
    ("tx_validity_range", "Tx_Validity_Range", "validity_range");
    ("tx_id", "Tx_Id", "tx_id");
    ("own_input", "Own_Input", "opaque_data");
    ("own_policy", "Own_Policy", "policy_id");
    ("own_script_hash", "Own_Script_Hash", "script_hash");
    ("script_subject", "Script_Subject", "opaque_data") ]

let atom_type_lower name =
  match List.find_opt (fun (n, _, _) -> n = name) ledger_atoms with
  | Some (_, _, elem) -> Some elem
  | None ->
      (match List.find_opt (fun (n, _, _) -> n = name) ledger_scalars with
       | Some (_, _, ty) -> Some ty
       | None -> None)

let is_atom name =
  List.exists (fun (n, _, _) -> n = name) ledger_atoms
  || List.exists (fun (n, _, _) -> n = name) ledger_scalars

type builtin = {
  b_name : string;
  b_lower : string;
  b_params : (string * string) list;
  b_return : string;
  b_reads : string list;
}

let builtin name params ret reads =
  { b_name = name; b_lower = lower name; b_params = params; b_return = ret;
    b_reads = reads }

(** Pure ledger query builtins. [Tx_Signatories] readers also cover
    signed-by checks; validity fences read [Tx_Validity_Range]. *)
let builtins =
  [ builtin "Signed_By" [ ("Who", "pub_key_hash") ] "boolean" [ "tx_signatories" ];
    builtin "Starts_After" [ ("T", "posix_time") ] "boolean" [ "tx_validity_range" ];
    builtin "Starts_At_Or_After" [ ("T", "posix_time") ] "boolean" [ "tx_validity_range" ];
    builtin "Ends_Before" [ ("T", "posix_time") ] "boolean" [ "tx_validity_range" ];
    builtin "Ends_At_Or_Before" [ ("T", "posix_time") ] "boolean" [ "tx_validity_range" ];
    builtin "Paid_To" [ ("Who", "pub_key_hash") ] "lovelace" [ "tx_outputs" ];
    builtin "Paid_To_Script" [ ("Who", "script_hash") ] "lovelace" [ "tx_outputs" ];
    builtin "Value_Of" [ ("Pol", "policy_id"); ("Tok", "asset_name") ] "integer" [ "tx_mint" ];
    builtin "Mint_Count" [ ("Pol", "policy_id") ] "integer" [ "tx_mint" ];
    builtin "Paid_Asset" [ ("Who", "pub_key_hash"); ("Pol", "policy_id"); ("Tok", "asset_name") ] "integer" [ "tx_outputs" ];
    builtin "Output_Asset" [ ("Out", "tx_out"); ("Pol", "policy_id"); ("Tok", "asset_name") ] "integer" [ "tx_outputs" ];
    builtin "Output_Pays_Script" [ ("Out", "tx_out"); ("Who", "script_hash") ] "boolean" [ "tx_outputs" ];
    builtin "Tx_Fee_Amount" [] "lovelace" [ "tx_fee" ] ]

let find_builtin ln = List.find_opt (fun b -> b.b_lower = ln) builtins

let tx_in_info =
  let fields = [ field "Out" "tx_out"; field "Ref" "opaque_data" ] in
  { (mk_info ~name:"Tx_In" ~kind:Record ~wire:IR.TOpaqueData ~base:None
      ~lo:None ~hi:None) with
    ti_fields = fields }

let all_type_infos () = tx_in_info :: core_type_infos ()
