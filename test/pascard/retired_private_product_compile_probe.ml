(* Negative installed-tree client (lane 88 r26). Even with the installed
   [.private] directory on [-I], the retired host-IR entry must not link:
   [Product_compile] stays (it hosts the locked dispatch) but
   [compile_program_with_source_located] left it with the retired surface. *)

let () =
  ignore Cabol_pascard__Product_compile.compile_program_with_source_located;
  ignore Cabol_pascard__Product_compile.compile_program;
  ignore Cabol_pascard__Product_compile.compile_cardano_plan;
  print_endline "private-product-compile-ok"
