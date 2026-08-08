(** W8/W11: CardaLog residual SC surface → Residual_sc_pred.

      tx_signed_by(ben).
      tx_lower_bound(1000).
      tx_paid_to(ben, 40).
      :- residual_sc.

    Wave 11 (D012): residual SC route requires [:- residual_sc.] goal.
    Multi tx_signed_by → residual And. Unknown non-comment lines → error. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int

type signer_count = {
  threshold : int;
  authorized : string list;
}

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_count of signer_count
  | Residual_error of string

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let starts_with_ci line prefix =
  String.starts_with ~prefix (String.lowercase_ascii line)

let is_count_candidate line = starts_with_ci line "tx_signer_count"

let is_residual_goal line =
  let s = String.trim line in
  let n = String.length s in
  if n = 0 || s.[n - 1] <> '.' then false
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let body = String.lowercase_ascii body in
    body = ":- residual_sc" || body = ":-residual_sc"

let duplicate_strings xs =
  List.length xs <> List.length (List.sort_uniq String.compare xs)

let parse_signer_count_fact line =
  let prefix = "tx_signer_count" in
  let s = String.trim line in
  let n = String.length s in
  let malformed msg = Error ("residual SC surface: " ^ msg) in
  if n = 0 || s.[n - 1] <> '.' then
    malformed "tx_signer_count statement must end with '.'"
  else
    let body = String.trim (String.sub s 0 (n - 1)) in
    let lower_body = String.lowercase_ascii body in
    let prefix_len = String.length prefix in
    if
      String.length lower_body < prefix_len
      || String.sub lower_body 0 prefix_len <> prefix
    then malformed "malformed tx_signer_count predicate"
    else
      let suffix =
        String.trim
          (String.sub body prefix_len (String.length body - prefix_len))
      in
      let suffix_len = String.length suffix in
      if
        suffix_len < 2
        || suffix.[0] <> '('
        || suffix.[suffix_len - 1] <> ')'
      then
        malformed
          "malformed tx_signer_count (expected tx_signer_count(N,A,...))"
      else
        let inner = String.sub suffix 1 (suffix_len - 2) in
        if String.contains inner '(' || String.contains inner ')' then
          malformed "malformed tx_signer_count parentheses"
        else
          match String.split_on_char ',' inner with
          | [] -> malformed "tx_signer_count requires a threshold and signers"
          | threshold_s :: authorized_s ->
              let threshold_s = String.trim threshold_s in
              (match int_of_string_opt threshold_s with
              | None ->
                  malformed
                    (Printf.sprintf
                       "tx_signer_count threshold must be an integer, found %S"
                       threshold_s)
              | Some threshold when threshold <= 0 ->
                  malformed
                    (Printf.sprintf
                       "tx_signer_count threshold must be positive, found %d"
                       threshold)
              | Some threshold ->
                  let authorized =
                    List.map
                      (fun signer -> strip_q (String.trim signer))
                      authorized_s
                  in
                  if authorized = [] then
                    malformed
                      "tx_signer_count requires at least one authorized signer"
                  else if List.exists (String.equal "") authorized then
                    malformed
                      "tx_signer_count authorized signer CSV contains an empty position"
                  else if duplicate_strings authorized then
                    malformed
                      "tx_signer_count authorized signer CSV contains duplicates"
                  else if threshold > List.length authorized then
                    malformed
                      (Printf.sprintf
                         "tx_signer_count threshold %d exceeds authorized signer count %d"
                         threshold (List.length authorized))
                  else Ok { threshold; authorized })

let parse_signer_count_surface lines =
  let count = ref None in
  let has_goal = ref false in
  let err = ref None in
  List.iter
    (fun line ->
      if !err = None then
        if is_count_candidate line then
          (match parse_signer_count_fact line with
          | Error msg -> err := Some msg
          | Ok fact ->
              if !count = None then count := Some fact
              else
                err :=
                  Some
                    "residual SC surface: multiple tx_signer_count facts are not allowed")
        else if is_residual_goal line then has_goal := true
        else if
          starts_with_ci line "tx_signed_by("
          || starts_with_ci line "tx_lower_bound("
          || starts_with_ci line "tx_paid_to("
        then
          err :=
            Some
              "residual SC surface: tx_signer_count cannot be mixed with \
               tx_signed_by, tx_lower_bound, or tx_paid_to"
        else
          err :=
            Some
              (Printf.sprintf
                 "residual SC surface: unexpected line in tx_signer_count \
                  program: %S"
                 line))
    lines;
  match (!err, !count, !has_goal) with
  | Some msg, _, _ -> Residual_error msg
  | None, None, _ ->
      Residual_error "residual SC surface: missing tx_signer_count fact"
  | None, Some _, false ->
      Residual_error "residual SC surface: tx_signer_count requires :- residual_sc."
  | None, Some fact, true -> Residual_count fact

let parse_legs (src : string) : parse_result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s ->
           s <> "" && not (String.length s > 0 && s.[0] = '%'))
  in
  if List.exists is_count_candidate lines then parse_signer_count_surface lines
  else
  let legs = ref [] in
  let hit = ref false in
  let has_residual_sc_goal = ref false in
  let err = ref None in
  List.iter
    (fun line ->
      if !err = None then
        let low = String.lowercase_ascii line in
        let line_s =
          if String.length line > 0 && line.[String.length line - 1] = '.' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        let low_s = String.lowercase_ascii line_s in
        if is_residual_goal line
        then has_residual_sc_goal := true
        else if String.starts_with ~prefix:"tx_signed_by(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let pkh =
              strip_q (String.trim (String.sub line_s (i + 1) (j - i - 1)))
            in
            legs := Signer pkh :: !legs
          with _ ->
            err := Some "residual SC surface: malformed tx_signed_by")
        else if String.starts_with ~prefix:"tx_lower_bound(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let n = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
            match int_of_string_opt n with
            | Some d -> legs := Valid d :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid tx_lower_bound %S" n)
          with _ ->
            err := Some "residual SC surface: malformed tx_lower_bound")
        else if String.starts_with ~prefix:"tx_paid_to(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let inner = String.sub line_s (i + 1) (j - i - 1) in
            match String.split_on_char ',' inner with
            | [ a; n ] -> (
                match int_of_string_opt (String.trim n) with
                | Some need ->
                    legs := Paid (strip_q (String.trim a), need) :: !legs
                | None ->
                    err :=
                      Some
                        (Printf.sprintf
                           "residual SC surface: invalid tx_paid_to need %S" n))
            | _ -> err := Some "residual SC surface: malformed tx_paid_to"
          with _ -> err := Some "residual SC surface: malformed tx_paid_to")
        else if !hit || !has_residual_sc_goal then
          (* FACT/RULE/THRESHOLD mixed with residual SC → refuse residual route. *)
          if
            String.starts_with ~prefix:"fact " low
            || String.starts_with ~prefix:"rule " low
            || String.starts_with ~prefix:"threshold" low
            || String.starts_with ~prefix:"forbid" low
            || String.starts_with ~prefix:"predicate" low
            || String.starts_with ~prefix:"column" low
          then
            err :=
              Some
                "residual SC surface: FACT/RULE/THRESHOLD not allowed on \
                 residual_sc route (use normal CardaLog path)"
          else if not (String.starts_with ~prefix:":-" low_s) then
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line))
    lines;
  match !err with
  | Some msg -> Residual_error msg
  | None ->
      (* D012: require residual_sc goal for residual SC product route. *)
      if !hit && !legs <> [] && !has_residual_sc_goal then
        Residual (List.rev !legs)
      else if !hit && !legs <> [] then
        (* Fall through to normal CardaLog surface (Not residual special route). *)
        Not_residual
      else if !has_residual_sc_goal && !legs = [] then
        Residual_error "residual SC surface: :- residual_sc. but no tx_* facts"
      else Not_residual

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  let signers =
    List.filter_map (function Signer p -> Some p | _ -> None) legs
  in
  let paid =
    List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
  in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  R.compile_residual_sc_legs ~residual_mode ~signers ?deadline:valid ?paid ()

let compile_signer_count ?(residual_mode = Arts.Residual)
    ({ threshold; authorized } : signer_count) =
  R.compile_signer_count_ge ~residual_mode ~authorized ~threshold ()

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

let error_outcome msg =
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"CLOG-RESIDUAL-SC" ~message:msg
          ~language_id:"cardalog" ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

let try_compile ?residual_mode (src : string) =
  match parse_legs src with
  | Not_residual -> None
  | Residual_error msg -> Some (error_outcome msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
  | Residual_count fact ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_signer_count ~residual_mode fact)
