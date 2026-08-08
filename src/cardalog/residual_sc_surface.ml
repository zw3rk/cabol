(** W8-001: CardaLog residual SC surface → Residual_sc_pred.

      tx_signed_by(ben).
      tx_lower_bound(1000).
      tx_paid_to(ben, 40).
      :- residual_sc.

    Or single-leg residual SC facts without THRESHOLD/FACT keywords. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let parse_legs (src : string) : leg list option =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s ->
           s <> "" && not (String.length s > 0 && s.[0] = '%'))
  in
  let legs = ref [] in
  let hit = ref false in
  let has_residual_sc_goal = ref false in
  List.iter
    (fun line ->
      let low = String.lowercase_ascii line in
      (* strip trailing . *)
      let line =
        if String.length line > 0 && line.[String.length line - 1] = '.' then
          String.sub line 0 (String.length line - 1)
        else line
      in
      if String.starts_with ~prefix:":- residual_sc" low
         || String.starts_with ~prefix:":-residual_sc" low
      then has_residual_sc_goal := true;
      (* tx_signed_by(pkh) *)
      (try
         if String.starts_with ~prefix:"tx_signed_by(" low then (
           hit := true;
           let i = String.index line '(' in
           let j = String.rindex line ')' in
           let pkh = strip_q (String.trim (String.sub line (i + 1) (j - i - 1))) in
           legs := Signer pkh :: !legs)
       with _ -> ());
      (try
         if String.starts_with ~prefix:"tx_lower_bound(" low then (
           hit := true;
           let i = String.index line '(' in
           let j = String.rindex line ')' in
           let n = String.trim (String.sub line (i + 1) (j - i - 1)) in
           match int_of_string_opt n with
           | Some d -> legs := Valid d :: !legs
           | None -> ())
       with _ -> ());
      (try
         if String.starts_with ~prefix:"tx_paid_to(" low then (
           hit := true;
           let i = String.index line '(' in
           let j = String.rindex line ')' in
           let inner = String.sub line (i + 1) (j - i - 1) in
           match String.split_on_char ',' inner with
           | [ a; n ] -> (
               match int_of_string_opt (String.trim n) with
               | Some need ->
                   legs := Paid (strip_q (String.trim a), need) :: !legs
               | None -> ())
           | _ -> ())
       with _ -> ()))
    lines;
  (* residual SC surface if residual-sc facts present (goal optional). *)
  if !hit && !legs <> [] then Some (List.rev !legs) else None

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  let paid = List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  let signer = List.find_map (function Signer p -> Some p | _ -> None) legs in
  match (paid, valid, signer) with
  | Some (addr, need), _, _ ->
      R.compile_value_paid_to_ge ~residual_mode ~addr ~need ()
  | None, Some deadline, _ ->
      R.compile_validity_lower_ok ~residual_mode ~deadline ()
  | None, None, Some pkh -> R.compile_signer_member ~residual_mode ~pkh ()
  | _ ->
      {
        artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error ~code:"CLOG-PARSE"
              ~message:"residual SC surface: no tx_signed_by/tx_lower_bound/tx_paid_to"
              ~language_id:"cardalog" ~origin:Cabol_backend.Diagnostic.Parser ();
          ];
      }

let contains_ci hay needle =
  let h = String.lowercase_ascii hay and n = String.lowercase_ascii needle in
  let nh = String.length h and nn = String.length n in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub h i nn = n then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let mode_of_src src =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

let try_compile ?residual_mode (src : string) =
  match parse_legs src with
  | None -> None
  | Some legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
