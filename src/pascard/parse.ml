(** Public PasCard Parse facade — program-only entry points.

    Detailed Menhir + type-meta capture lives in private [Parse_checked]. *)

let of_string src = Parse_checked.of_string ~filename:"<input>" src

let of_file = Parse_checked.of_file

let menhir_of_string src =
  Parse_checked.menhir_of_string ~filename:"<input>" src

let line_number_from_loc = Parse_checked.line_number_from_loc
let desugar_cardano_bools = Parse_checked.desugar_cardano_bools
