(** [cabol-dap] entry point: stdio Debug Adapter Protocol server. *)

let () =
  if List.mem "--help" (Array.to_list Sys.argv) then begin
    print_endline "cabol-dap — CABOL-family Debug Adapter Protocol server";
    print_endline "Usage: cabol-dap (speaks DAP Content-Length JSON over stdio)";
    exit 0
  end;
  Cabol_dap.Dap_server.run ~stdin:stdin ~stdout:stdout
