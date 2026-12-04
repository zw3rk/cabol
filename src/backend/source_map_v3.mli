(** Deprecated compatibility view of {!Source_map_v3_reader}.

    New code must use [Cabol_backend.Source_map_v3_reader]. This module keeps
    the reader's complete type and value identity while the four frontend
    packages migrate from the former name. It will be removed only with the
    tracked frontend compatibility change. *)

include module type of Source_map_v3_reader
