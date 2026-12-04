(** Type expansion for blockchain usage types *)

open Ast

(** Expand blockchain usage type to equivalent PIC clause *)
let expand_blockchain_type = function
  | PKH -> ("X", 56, None)
  | PolicyId -> ("X", 56, None)
  | TxHash -> ("X", 64, None)
  | ScriptHash -> ("X", 56, None)
  | AssetName -> ("X", 64, None)
  | DatumHash -> ("X", 64, None)
  | Lovelace -> ("S9", 18, Some Comp5)
  | TokenAmount -> ("S9", 18, Some Comp5)
  | Timestamp -> ("S9", 18, Some Comp5)
  | Slot -> ("9", 10, Some Comp5)
  | Epoch -> ("9", 5, Some Comp5)
  | Bps -> ("S9", 18, Some Comp5)
  | StakeCredential -> ("X", 56, None)
  | RewardAddress -> ("X", 57, None)

(** Convert blockchain usage to picture string and usage *)
let blockchain_to_picture_and_usage blockchain_type =
  let (pic_char, size, usage_opt) = expand_blockchain_type blockchain_type in
  let picture = Printf.sprintf "%s(%d)" pic_char size in
  (picture, usage_opt)

(** Expand data description with blockchain usage *)
let expand_data_description desc =
  match desc.usage with
  | Some (Blockchain bt) ->
      let (picture, usage_opt) = blockchain_to_picture_and_usage bt in
      { desc with
        picture = Some picture;
        usage = usage_opt
      }
  | _ -> desc

(** Expand all blockchain types in a data entry. DEF-C-11: recurse into
    subordinates — a nested "05 X USAGE PKH …" used to keep its
    blockchain usage unexpanded, so downstream PIC-width/VALUE checks
    that only run on expanded entries silently skipped it. *)
let rec expand_data_entry entry =
  match entry.node with
  | DataDescription desc ->
      let desc = expand_data_description desc in
      { entry with
        node =
          DataDescription
            { desc with subordinates = List.map expand_data_entry desc.subordinates }
      }
  | ConditionName _ -> entry

(** Expand blockchain types in working storage *)
let expand_working_storage entries =
  List.map expand_data_entry entries

(** Expand blockchain types in linkage records *)
let expand_linkage_records records =
  List.map (fun (name, loc, entries) ->
    (name, loc, List.map expand_data_entry entries)
  ) records

(** Expand all blockchain types in a program *)
let expand_program program =
  let data_div = program.data.node in
  let expanded_data = {
    working_storage = expand_working_storage data_div.working_storage;
    ledger_storage = expand_working_storage data_div.ledger_storage;
    witness_storage = expand_working_storage data_div.witness_storage;
    linkage_records = expand_linkage_records data_div.linkage_records;
  } in
  { program with data = { program.data with node = expanded_data } }
