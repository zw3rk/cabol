(* Negative installed-API probe: Pascard.Ast must not be type-equal to
   Cabol_pascard.Ast. [module Ast = Ast] in pascard.mli would make this
   file compile against install. The copied signature from 62e52606b
   must keep the types distinct, so this probe must fail to compile. *)

let coerce (program : Cabol_pascard.Ast.program) :
    Cabol_pascard.Pascard.Ast.program =
  program

let () = ignore coerce
