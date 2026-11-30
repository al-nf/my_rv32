open My_rv32

let default_program = "test/program.hex"

let generate path =
  let size = max 1 (List.length (Program.load path)) in
  let module Top = Top.Make(struct
    let isize = size
    let dsize = 128
    let program_file = path
  end) in
  let module Circuit = Hardcaml.Circuit.With_interface(Top.I)(Top.O) in
  let scope = Hardcaml.Scope.create ~flatten_design:true () in
  let circuit = Circuit.create_exn ~name:"top" (Top.create scope) in
  Hardcaml.Rtl.print Verilog circuit

let () =
  let path = ref None in
  let set_path value =
    match !path with
    | None -> path := Some value
    | Some _ -> raise (Arg.Bad "expected at most one program file")
  in
  Arg.parse [] set_path "Usage: my_rv32 [program.hex]";
  let path = Option.value !path ~default:default_program in
  try generate path with
  | Sys_error message | Invalid_argument message ->
    Printf.eprintf "my_rv32: %s\n" message;
    exit 1
