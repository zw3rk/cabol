(** EP-ADABASIC M3: the shipped AdaBasic library, embedded in the binary.

    Each entry is its [src/adabasic/lib/*.abas] file, embedded by a dune
    rule in [src/adabasic/dune] (generated [Basic_embedded_lib_text]; the
    files are the single source, there is no hand copy). USES resolution
    tries the embedded library after the sibling file and before the
    mined Family_datums set. [Basic_plutus_v3] reads the PlutusV3 entry
    for the TARGET import. *)

let libraries =
  [ ("VestingDatumV1", Basic_embedded_lib_text.vesting_datum_v1);
    ("PlutusV3", Basic_embedded_lib_text.plutus_v3) ]

let key = String.lowercase_ascii

let find name =
  match
    List.find_opt
      (fun (lib, _) -> String.equal (key lib) (key name))
      libraries
  with
  | Some (_, content) -> Some content
  | None -> None
