module P = Plutus_v3

type element =
  | Bytes
  | Integer
  | Data
  | PubKeyHash
  | CurrencySymbol
  | PosixTime
  | Lovelace
  | Address
  | Value

type ty =
  | Element of element
  | List_of of ty
  | Maybe_of of ty
  | Record of string
  | Sum of string

type field = {
  name : string;
  index : int;
  ty : ty;
}

type record_def = {
  record_name : string;
  constr_tag : int;
  fields : field list;
}

type variant_def = {
  variant_name : string;
  variant_tag : int;
  variant_fields : field list;
}

type map_shape =
  | Flat_map of ty * ty
  | Nested_map of ty * ty * ty

(* Indices come from Plutus_v3 rather than being written again here, so the
   description and the layout the backend walks cannot disagree. *)

let script_context =
  { record_name = "ScriptContext";
    constr_tag = P.ScriptContext.constr_tag;
    fields =
      [ { name = "tx"; index = P.ScriptContext.txinfo_idx; ty = Record "TxInfo" };
        { name = "redeemer"; index = P.ScriptContext.redeemer_idx;
          ty = Element Data };
        { name = "script"; index = P.ScriptContext.script_info_idx;
          ty = Sum "ScriptInfo" } ] }

let tx_info =
  let f name index ty = { name; index; ty } in
  { record_name = "TxInfo";
    constr_tag = P.TxInfo.constr_tag;
    fields =
      [ f "inputs" P.TxInfo.inputs (List_of (Record "TxInInfo"));
        f "reference_inputs" P.TxInfo.reference_inputs
          (List_of (Record "TxInInfo"));
        f "outputs" P.TxInfo.outputs (List_of (Record "TxOut"));
        f "fee" P.TxInfo.fee (Element Lovelace);
        f "mint" P.TxInfo.mint (Element Value);
        f "certificates" P.TxInfo.tx_certs (List_of (Element Data));
        f "withdrawals" P.TxInfo.wdrl (Element Data);
        f "validity" P.TxInfo.valid_range (Record "Interval");
        f "signatories" P.TxInfo.signatories (List_of (Element PubKeyHash));
        f "redeemers" P.TxInfo.redeemers (Element Data);
        f "datums" P.TxInfo.datums (Element Data);
        f "id" P.TxInfo.tx_id (Element Bytes);
        f "votes" P.TxInfo.votes (Element Data);
        f "proposals" P.TxInfo.proposal_procedures (List_of (Element Data));
        f "treasury" P.TxInfo.current_treasury_amount (Maybe_of (Element Lovelace));
        f "donation" P.TxInfo.treasury_donation (Maybe_of (Element Lovelace)) ] }

(* TxOutRef = Constr 0 [TxId; Integer] — the real Plutus V3 ledger shape,
   nested as field 0 of the two-field TxInInfo below. *)
let tx_out_ref =
  { record_name = "TxOutRef";
    constr_tag = 0;
    fields =
      [ { name = "id"; index = 0; ty = Element Bytes };
        { name = "index"; index = 1; ty = Element Integer } ] }

let interval =
  { record_name = "Interval";
    constr_tag = P.Interval.constr_tag;
    fields =
      [ { name = "from"; index = P.Interval.lower_bound_idx;
          ty = Record "Bound" };
        { name = "to"; index = P.Interval.upper_bound_idx;
          ty = Record "Bound" } ] }

let bound =
  { record_name = "Bound";
    constr_tag = P.Interval.Bound.constr_tag;
    fields =
      [ { name = "extended"; index = P.Interval.Bound.extended_idx;
          ty = Sum "Extended" };
        { name = "closure"; index = P.Interval.Bound.closure_idx;
          ty = Sum "Closure" } ] }

let tx_out =
  { record_name = "TxOut";
    constr_tag = 0;
    fields =
      [ { name = "address"; index = 0; ty = Element Address };
        { name = "value"; index = 1; ty = Element Value } ] }

let tx_in_info =
  { record_name = "TxInInfo";
    constr_tag = 0;
    fields =
      [ { name = "out_ref"; index = 0; ty = Record "TxOutRef" };
        { name = "resolved"; index = 1; ty = Record "TxOut" } ] }

let extended =
  [ { variant_name = "NegInf";
      variant_tag = P.Interval.Extended.neg_inf_tag;
      variant_fields = [] };
    { variant_name = "Finite";
      variant_tag = P.Interval.Extended.finite_tag;
      variant_fields =
        [ { name = "value"; index = P.Interval.Extended.finite_value_idx;
            ty = Element PosixTime } ] };
    { variant_name = "PosInf";
      variant_tag = P.Interval.Extended.pos_inf_tag;
      variant_fields = [] } ]

(* Plutus Data Bool: False = Constr 0 [], True = Constr 1 []. *)
let closure =
  [ { variant_name = "False"; variant_tag = 0; variant_fields = [] };
    { variant_name = "True"; variant_tag = 1; variant_fields = [] } ]

(* The datum is Maybe: a spending script can be invoked without one. A surface
   that declares a datum shape is narrowing this, and the narrowing is what
   rejects the absent case. *)
let script_info =
  [ { variant_name = "Minting"; variant_tag = P.ScriptInfo.minting_tag;
      variant_fields =
        [ { name = "policy"; index = P.ScriptInfo.Minting.currency_symbol_idx;
            ty = Element CurrencySymbol } ] };
    { variant_name = "Spending"; variant_tag = P.ScriptInfo.spending_tag;
      variant_fields =
        [ { name = "ref"; index = P.ScriptInfo.Spending.tx_out_ref_idx;
            ty = Record "TxOutRef" };
          { name = "datum"; index = P.ScriptInfo.Spending.maybe_datum_idx;
            ty = Maybe_of (Element Data) } ] };
    { variant_name = "Rewarding"; variant_tag = P.ScriptInfo.rewarding_tag;
      variant_fields =
        [ { name = "credential"; index = P.ScriptInfo.Rewarding.credential_idx;
            ty = Element Data } ] };
    { variant_name = "Certifying"; variant_tag = P.ScriptInfo.certifying_tag;
      variant_fields =
        [ { name = "index"; index = P.ScriptInfo.Certifying.index_idx;
            ty = Element Integer };
          { name = "certificate";
            index = P.ScriptInfo.Certifying.certificate_idx;
            ty = Element Data } ] };
    { variant_name = "Voting"; variant_tag = P.ScriptInfo.voting_tag;
      variant_fields =
        [ { name = "voter"; index = P.ScriptInfo.Voting.voter_idx;
            ty = Element Data } ] };
    { variant_name = "Proposing"; variant_tag = P.ScriptInfo.proposing_tag;
      variant_fields =
        [ { name = "index"; index = P.ScriptInfo.Proposing.index_idx;
            ty = Element Integer };
          { name = "procedure"; index = P.ScriptInfo.Proposing.procedure_idx;
            ty = Element Data } ] } ]

let records =
  [ script_context; tx_info; tx_out_ref; interval; bound; tx_out; tx_in_info ]

let variants_of = function
  | "ScriptInfo" -> Some script_info
  | "Extended" -> Some extended
  | "Closure" -> Some closure
  | _ -> None

let map_shape_of_field record field =
  if not (String.equal record.record_name tx_info.record_name) then None
  else if field.index = P.TxInfo.mint then
    Some
      (Nested_map (Element CurrencySymbol, Element Bytes, Element Integer))
  else if field.index = P.TxInfo.wdrl then
    Some (Flat_map (Element Data, Element Lovelace))
  else if field.index = P.TxInfo.redeemers || field.index = P.TxInfo.datums then
    Some (Flat_map (Element Data, Element Data))
  else if field.index = P.TxInfo.votes then
    Some (Nested_map (Element Data, Element Data, Element Data))
  else None

let record name =
  List.find_opt (fun r -> String.equal r.record_name name) records

let variant name =
  List.find_opt (fun v -> String.equal v.variant_name name) script_info

let field_of def name =
  List.find_opt (fun f -> String.equal f.name name) def.fields

let variant_field_of def name =
  List.find_opt (fun f -> String.equal f.name name) def.variant_fields

let ci a b = String.equal (String.lowercase_ascii a) (String.lowercase_ascii b)

let record_names () = List.map (fun r -> r.record_name) records
let variant_names () = List.map (fun v -> v.variant_name) script_info

let record_ci name =
  List.find_opt (fun r -> ci r.record_name name) records

let variant_ci name =
  List.find_opt (fun v -> ci v.variant_name name) script_info

let field_ci def name = List.find_opt (fun f -> ci f.name name) def.fields

let variant_field_ci def name =
  List.find_opt (fun f -> ci f.name name) def.variant_fields

let is_ledger_type name =
  record_ci name <> None || variant_ci name <> None
  || List.exists
       (fun sum_name -> ci sum_name name)
       [ "ScriptInfo"; "Extended"; "Closure" ]

let element_name = function
  | Bytes -> "Bytes"
  | Integer -> "Integer"
  | Data -> "Data"
  | PubKeyHash -> "PubKeyHash"
  | CurrencySymbol -> "CurrencySymbol"
  | PosixTime -> "PosixTime"
  | Lovelace -> "Lovelace"
  | Address -> "Address"
  | Value -> "Value"

let rec string_of_ty = function
  | Element e -> element_name e
  | List_of t -> "[" ^ string_of_ty t ^ "]"
  | Maybe_of t -> "Maybe " ^ string_of_ty t
  | Record name -> name
  | Sum name -> name
