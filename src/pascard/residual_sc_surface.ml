(** W8-001: PasCard residual SC surface forms → Residual_sc_pred compile.

    Recognizes residual-SC-only programs (not the full Pascal/line grammar):

      program Name
      require-tx-signed-by <pkh>
      require-tx-lower-bound <deadline>
      require-tx-value-paid-to <addr> <need>
      accept

    Any of the three requires may appear (order free). When multiple legs
    appear, compile uses the paid residual (strongest residual walk) as the
    product UPLC; multi-blob claim matrix is tested via Residual_sc.eval_vault_s3_claim.

    [~mode] defaults Residual ([RESIDUAL-SC]); use Fixture_residual for S2 demos. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int

let strip_q s =
  let n = String.length s in
  if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"') || (s.[0] = '\'' && s.[n - 1] = '\''))
  then String.sub s 1 (n - 2)
  else s

let is_comment s =
  let t = String.trim s in
  t = "" || (String.length t > 0 && t.[0] = '#')

let parse_legs (src : string) : leg list option =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s -> not (is_comment s))
  in
  let legs = ref [] in
  let residual_kw = ref false in
  List.iter
    (fun line ->
      let low = String.lowercase_ascii line in
      let toks =
        line |> String.split_on_char ' ' |> List.map String.trim
        |> List.filter (( <> ) "")
      in
      match toks with
      | "program" :: _ | "Program" :: _ -> ()
      | "params" :: _ | "purpose" :: _ -> ()
      | "accept" :: _ | "Accept" :: _ -> ()
      | a :: b :: [] when String.lowercase_ascii a = "require-tx-signed-by" ->
          residual_kw := true;
          legs := Signer (strip_q b) :: !legs
      | a :: b :: [] when String.lowercase_ascii a = "require-tx-lower-bound" -> (
          residual_kw := true;
          match int_of_string_opt b with
          | Some n -> legs := Valid n :: !legs
          | None -> ())
      | a :: b :: c :: []
        when String.lowercase_ascii a = "require-tx-value-paid-to" -> (
          residual_kw := true;
          match int_of_string_opt c with
          | Some n -> legs := Paid (strip_q b, n) :: !legs
          | None -> ())
      | _ when String.starts_with ~prefix:"require-tx-" low -> residual_kw := true
      | _ -> residual_kw := !residual_kw)
    lines;
  if !residual_kw && !legs <> [] then Some (List.rev !legs) else None

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
  (* Prefer paid residual (full outputs walk); else validity; else signer. *)
  let paid = List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  let signer = List.find_map (function Signer p -> Some p | _ -> None) legs in
  match (paid, valid, signer) with
  | Some (addr, need), _, _ ->
      R.compile_value_paid_to_ge ~residual_mode ~addr ~need ()
  | None, Some deadline, _ ->
      R.compile_validity_lower_ok ~residual_mode ~deadline ()
  | None, None, Some pkh -> R.compile_signer_member ~residual_mode ~pkh ()
  | None, None, None ->
      {
        artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error ~code:"PC-PARSE"
              ~message:"residual SC surface: no require-tx-* legs"
              ~language_id:"pascard" ~origin:Cabol_backend.Diagnostic.Parser ();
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

let mode_of_src (src : string) : Arts.residual_mode =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

(** [Some outcome] when [src] is a residual-SC surface program. *)
let try_compile ?residual_mode (src : string) :
    Cabol_backend.Compile.compile_outcome option =
  match parse_legs src with
  | None -> None
  | Some legs ->
      let residual_mode =
        match residual_mode with
        | Some m -> m
        | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
