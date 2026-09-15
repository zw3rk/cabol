type report = { constructors:(string * int) list; binders:(string * int) list; binder_sites:(string * int * int) list; applications:int }
val parse_and_count : path:string -> report
