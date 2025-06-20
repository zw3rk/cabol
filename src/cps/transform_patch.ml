(** Patch for transform.ml to handle parameterless scripts *)

(** Check if data division has any linkage section entries *)
let has_linkage_section data_div =
  let has_entries entries = List.length entries > 0 in
  has_entries data_div.node.datum_record ||
  has_entries data_div.node.redeemer_record ||
  has_entries data_div.node.script_context_record

(** Modified transform_program that handles parameterless scripts *)
let transform_program_with_params (prog : Cabol_common.Ast.program) : Cps_ast.program =
  (* Reset fresh name generation *)
  Transform.reset_fresh_vars ();
  Transform.reset_fresh_conts ();
  
  (* Build initial context from data division *)
  let ctx = Transform.transform_data_division prog.data in
  
  (* Transform procedure division *)
  let body = Transform.transform_procedure ctx prog.procedure in
  
  (* Check if we have linkage section *)
  if has_linkage_section prog.data then
    (* Original behavior - wrap in datum/redeemer/context extraction *)
    let wrapped_body =
      TLet ("datum", TPrimApp (PGetDatum, [], Transform.fresh_cont "datum"),
        TLet ("redeemer", TPrimApp (PGetRedeemer, [], Transform.fresh_cont "redeemer"),
          TLet ("scriptContext", TPrimApp (PGetScriptContext, [], Transform.fresh_cont "ctx"),
            body)))
    in
    {
      name = prog.identification.node.contract_id;
      params = ["datum"; "redeemer"; "scriptContext"];
      body = wrapped_body;
    }
  else
    (* No parameters - just the body *)
    {
      name = prog.identification.node.contract_id;
      params = [];
      body = body;
    }