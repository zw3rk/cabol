(** Enhanced transform that handles parameterless scripts *)

open Cabol_common.Ast
open Cps_ast

(** Check if data division has any linkage section entries *)
let has_linkage_section data_div =
  let has_entries entries = List.length entries > 0 in
  has_entries data_div.node.datum_record ||
  has_entries data_div.node.redeemer_record ||
  has_entries data_div.node.script_context_record

(** Generate appropriate parameters based on linkage section *)
let generate_params data_div =
  if has_linkage_section data_div then
    ["datum"; "redeemer"; "scriptContext"]
  else
    []

(** Generate body with or without parameter extraction *)
let generate_body has_params body =
  if has_params then
    (* Original behavior - wrap with parameter extraction *)
    TLet ("datum", TPrimApp (PGetDatum, [], Transform.fresh_cont "datum"),
      TLet ("redeemer", TPrimApp (PGetRedeemer, [], Transform.fresh_cont "redeemer"),
        TLet ("scriptContext", TPrimApp (PGetScriptContext, [], Transform.fresh_cont "ctx"),
          body)))
  else
    (* No parameters - just return the body *)
    body