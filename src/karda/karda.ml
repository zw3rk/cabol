(** Karda frontend package: pure Arthur Whitney K3/K4 vector and dictionary
    algebra over [Cardano_ir]. The OCaml library is internal and
    unsupported; use the [karda] executable. *)

let language_id = Karda_lower.language_id
let language_version = "wave2d-1"

module Ast = Karda_ast
module Lex = Karda_lex
module Parse = Karda_parse
module Check = Karda_check
module Lower = Karda_lower

let program_of_source = Karda_lower.program_of_source
let compile_source = Karda_lower.compile_source
let check_source = Karda_lower.check_source
