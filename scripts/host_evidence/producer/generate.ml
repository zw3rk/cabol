let parse_file src =
  let full = Filename.concat (Sys.getenv_opt "HOST_EVIDENCE_SOURCE_ROOT" |> Option.value ~default:".") src.Wire.repo_path in
  let ic=open_in_bin full in let n=in_channel_length ic in let b=really_input_string ic n in close_in ic;
  let lex=Lexing.from_string b in Location.init lex src.repo_path;
  if Filename.check_suffix src.repo_path ".mli" then Syntax_index.index ~source:src None (Some(Parse.interface lex)) else Syntax_index.index ~source:src (Some(Parse.implementation lex)) None
let host src = let x=parse_file src in {Wire.schema="host-evidence-v1";source=src;host_id=Identity.host_id src;nodes=x.nodes;occurrences=x.occurrences;declarations=x.declarations;applications=x.applications;obligations=x.obligations}
let generate ~root ~paths ~out = Unix.putenv "HOST_EVIDENCE_SOURCE_ROOT" root; let refs=match Trusted_inputs.parse ~root paths with Ok x->x|Error e->failwith e in let hs=List.map host refs in let obj=`Assoc ["schema",`String "host-evidence-bundle-v1";"hosts",`List(List.map Wire.host_to_json hs)] in let oc=open_out_bin out in output_string oc (Yojson.Safe.pretty_to_string ~std:true obj);output_char oc '\n';close_out oc
