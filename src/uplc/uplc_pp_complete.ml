(** Complete UPLC pretty printer with all source mapping features *)

open Span_final_complete

let pp_term_complete ~loc_map term =
  let (code, enhanced_mappings) = generate_complete ~loc_map term in
  let mappings = enhanced_to_source_map enhanced_mappings in
  (code, mappings)