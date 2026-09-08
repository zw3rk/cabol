(** Private bounded FC05 residual CPS.

    Host preparation supplies only tagged rows and nominal integer encodings.
    This module performs the list walks, tag comparisons, payment addition,
    lower-bound comparisons, Boolean short-circuiting, and CLAIM/CANCEL
    dispatch in the residual program itself. *)

module Cps_builder = Cabol_backend.Cps_builder
module Cps_ast = Cabol_cps.Cps_ast

let max_rows = Array_core.max_bulk_residual_n

let program ~name ~output_pairs ~signer_pairs ~action_tag ~amount ~deadline
    ~validity_from ~reject_message =
  let span = Cps_builder.synthetic_span ~filename:("karda:fc05:" ^ name) () in
  match Fc01_cps.Fc05.program ~span_of:(fun _ -> span) ~name ~output_pairs
    ~signer_pairs ~action_tag ~amount ~deadline ~validity_from ~reject_message with
  | Error _ as error -> error
  | Ok program -> Ok {program with body = Cps_ast.strip_locations program.body}
