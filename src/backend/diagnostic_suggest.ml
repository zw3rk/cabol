(** Shared "did you mean" suggestion helper (Wave P0). *)

let levenshtein s1 s2 =
  let len1 = String.length s1 in
  let len2 = String.length s2 in
  let matrix = Array.make_matrix (len1 + 1) (len2 + 1) 0 in
  for i = 0 to len1 do
    matrix.(i).(0) <- i
  done;
  for j = 0 to len2 do
    matrix.(0).(j) <- j
  done;
  for i = 1 to len1 do
    for j = 1 to len2 do
      let cost = if s1.[i - 1] = s2.[j - 1] then 0 else 1 in
      matrix.(i).(j) <-
        min
          (min (matrix.(i - 1).(j) + 1) (matrix.(i).(j - 1) + 1))
          (matrix.(i - 1).(j - 1) + cost)
    done
  done;
  matrix.(len1).(len2)

let did_you_mean ?(case_insensitive = false) ?(max_dist = 2) name
    candidates =
  let normalize s =
    if case_insensitive then String.lowercase_ascii s else s
  in
  let target = normalize name in
  let best = ref None in
  List.iter
    (fun cand ->
      let c = normalize cand in
      if c <> target then
        let dist = levenshtein target c in
        if dist <= max_dist then
          match !best with
          | Some (_, best_dist) when best_dist <= dist -> ()
          | _ -> best := Some (cand, dist))
    candidates;
  match !best with Some (cand, _) -> Some cand | None -> None

let format_unknown ?case_insensitive ?max_dist ?(max_candidates = 8)
    ~kind ~name candidates =
  let message =
    let base = Printf.sprintf "unknown %s '%s'" kind name in
    match
      did_you_mean ?case_insensitive ?max_dist name candidates
    with
    | Some suggestion ->
        Printf.sprintf "%s; did you mean '%s'?" base suggestion
    | None -> base
  in
  let seen = Hashtbl.create 16 in
  let cleaned =
    List.filter
      (fun c ->
        let key = String.lowercase_ascii c in
        if c = "" || Hashtbl.mem seen key then false
        else (
          Hashtbl.add seen key ();
          true))
      candidates
  in
  let help =
    match cleaned with
    | [] -> None
    | _ ->
        let total = List.length cleaned in
        let shown =
          if max_candidates <= 0 then []
          else List.filteri (fun i _ -> i < max_candidates) cleaned
        in
        let extra = total - List.length shown in
        let listing =
          if extra > 0 then
            String.concat ", " shown
            ^ Printf.sprintf ", ... (%d more)" extra
          else String.concat ", " shown
        in
        Some ("Available: " ^ listing)
  in
  (message, help)
