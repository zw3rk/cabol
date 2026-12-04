let die s=prerr_endline("host-evidence: "^s);exit 2
let () = match Array.to_list Sys.argv with
 | _::"generate"::root::out::paths -> Host_evidence.Generate.generate ~root ~paths ~out
 | _::"check"::root::report::path::_ -> Unix.putenv "HOST_EVIDENCE_SOURCE_ROOT" root;let src=Host_evidence.Trusted_inputs.source_ref ~root ~path in (match Host_evidence.Source_bindings.check ~source:src ~report:(Yojson.Safe.from_file report) with Ok ()->print_endline "ok"|Error e->die e)
 | _ -> die "usage: host-evidence generate ROOT OUT PATH... | check ROOT REPORT PATH"
