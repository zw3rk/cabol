let read path = let ic=open_in_bin path in let b=really_input_string ic (in_channel_length ic) in close_in ic;b
let shell_quote s = "'"^String.concat "'\\''" (String.split_on_char '\'' s)^"'"
let command_one cmd = try let ic=Unix.open_process_in cmd in let line=try input_line ic with End_of_file->"" in ignore(Unix.close_process_in ic);String.trim line with _->""
let source_ref ~root ~path = let full=if Filename.is_relative path then Filename.concat root path else path in let bytes=read full in let rel=if Filename.is_relative path then path else (match String.sub full 0 (min (String.length root) (String.length full))=root with true->String.sub full (String.length root) (String.length full-String.length root)|false->full) in let rel=if String.length rel>0&&rel.[0]='/' then String.sub rel 1 (String.length rel-1) else rel in let sha=Identity.sha256 bytes in let oid=command_one("git -C "^shell_quote root^" hash-object -- "^shell_quote rel) in
  (* DEF-G-07: reject untracked sources at generation. The decoders
     (wire.ml source_of_json, contract.py) require a 40-hex git_oid, so the
     previous "untracked:"^sha fallback produced evidence no decoder would
     accept — and evidence over an untracked tree is not anchorable anyway. *)
  if oid="" then raise (Invalid_argument ("source_ref: "^rel^": git hash-object failed (root is not a git checkout or git is unavailable); host evidence requires a git-anchored source")) else {Wire.repo_path=rel;git_mode="100644";git_oid=oid;sha256=sha;bytes=String.length bytes}
let parse ~root paths = try Ok(List.map(fun p->source_ref ~root ~path:p)paths) with Sys_error s->Error s | Invalid_argument s->Error s
