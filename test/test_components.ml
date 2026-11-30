open Hardcaml
open My_rv32

let scope () = Scope.create ()
let set port width value = port := Bits.of_int ~width value
let check label port expected =
  let actual = Bits.to_int !port in
  if actual <> expected then
    failwith (Printf.sprintf "%s: got %d, expected %d" label actual expected)

let with_program contents f =
  let path = Filename.temp_file "my_rv32" ".hex" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let oc = open_out path in
    Fun.protect ~finally:(fun () -> close_out_noerr oc)
      (fun () -> output_string oc contents);
    f path)

let expect_invalid label f =
  match f () with
  | _ -> failwith (label ^ ": expected Invalid_argument")
  | exception Invalid_argument _ -> ()

let test_program () =
  with_program "\n  00000013\r\nABCDef01\n" (fun path ->
    assert (Program.load path = ["00000013"; "ABCDef01"]));
  List.iter (fun contents ->
    with_program contents (fun path ->
      expect_invalid "invalid program" (fun () -> Program.load path)))
    ["123\n"; "0000000g\n"; "0000001300000013\n"]

let test_imem () =
  with_program "00500093\n00700113\n" (fun path ->
    let module M = Imem.Make(struct let size = 3 let program_file = path end) in
    let module S = Cyclesim.With_interface(M.I)(M.O) in
    let sim = S.create (M.create (scope ())) in
    let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
    List.iter (fun (address, expected) ->
      set i.address 32 address;
      Cyclesim.cycle sim;
      check "instruction fetch" o.data_out expected)
      [0, 0x00500093; 4, 0x00700113; 8, 0x13; 12, 0x13; 4096, 0x13];
    let module Small = Imem.Make(struct let size = 1 let program_file = path end) in
    expect_invalid "program too large" Small.load_program;
    let module Empty = Imem.Make(struct let size = 0 let program_file = path end) in
    expect_invalid "zero instruction memory" Empty.load_program)

let test_small_memories () =
  List.iter (fun (contents, expected) ->
    with_program contents (fun path ->
      let module M = Imem.Make(struct let size = 1 let program_file = path end) in
      let module S = Cyclesim.With_interface(M.I)(M.O) in
      let sim = S.create (M.create (scope ())) in
      let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
      Cyclesim.cycle sim;
      check "single instruction" o.data_out expected;
      set i.address 32 4;
      Cyclesim.cycle sim;
      check "single instruction bounds" o.data_out 0x13))
    ["00500093", 0x00500093; "", 0x13];
  let module M = Dmem.Make(struct let size = 1 end) in
  let module S = Cyclesim.With_interface(M.I)(M.O) in
  let sim = S.create (M.create (scope ())) in
  let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
  set i.mem_wr 1 1;
  set i.data_in 32 42;
  Cyclesim.cycle sim;
  set i.mem_wr 1 0;
  set i.mem_rd 1 1;
  Cyclesim.cycle sim;
  check "single data word" o.data_out 42;
  set i.address 32 4;
  Cyclesim.cycle sim;
  check "single data word bounds" o.data_out 0

let test_dmem () =
  let module M = Dmem.Make(struct let size = 1025 end) in
  let module S = Cyclesim.With_interface(M.I)(M.O) in
  let sim = S.create (M.create (scope ())) in
  let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
  let write address value =
    set i.mem_wr 1 1;
    set i.address 32 address;
    set i.data_in 32 value;
    Cyclesim.cycle sim
  in
  let read address expected =
    set i.mem_wr 1 0;
    set i.mem_rd 1 1;
    set i.address 32 address;
    Cyclesim.cycle sim;
    check "data read" o.data_out expected
  in
  write 0 11;
  write 4096 22;
  read 0 11;
  read 4096 22;
  write 8192 99;
  read 0 11;
  read 8192 0;
  read 4100 0;
  set i.mem_rd 1 0;
  set i.address 32 0;
  Cyclesim.cycle sim;
  check "disabled read" o.data_out 0

let test_hdu () =
  let module M = Hdu.Make in
  let module S = Cyclesim.With_interface(M.I)(M.O) in
  let sim = S.create (M.create (scope ())) in
  let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
  set i.id_ex_mem_rd 1 1;
  set i.id_ex_rd 5 0;
  set i.if_id_rs1 5 0;
  set i.if_id_rs2 5 0;
  Cyclesim.cycle sim;
  check "load to x0 does not stall" o.stall 0;
  set i.id_ex_rd 5 7;
  set i.if_id_rs2 5 7;
  Cyclesim.cycle sim;
  check "load use stalls" o.stall 1;
  set i.id_ex_mem_rd 1 0;
  Cyclesim.cycle sim;
  check "ALU does not stall" o.stall 0

let test_decode () =
  let module M = Id.Make in
  let module S = Cyclesim.With_interface(M.I)(M.O) in
  let sim = S.create (M.create (scope ())) in
  let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
  List.iter (fun (instruction, rs1, rs2) ->
    set i.instr 32 instruction;
    Cyclesim.cycle sim;
    check "decoded rs1" o.rs1 rs1;
    check "decoded rs2" o.rs2 rs2)
    [0x00708113, 1, 0; (* ADDI: immediate bits are not rs2. *)
     0x123450b7, 0, 0; (* LUI has no register sources. *)
     0x12345097, 0, 0; (* AUIPC has no register sources. *)
     0x008000ef, 0, 0; (* JAL has no register sources. *)
     0x00708167, 1, 0; (* JALR uses only rs1. *)
     0x002081b3, 1, 2;
     0x0020a023, 1, 2;
     0x00208463, 1, 2]

let test_rf () =
  let module M = Rf.Make in
  let module S = Cyclesim.With_interface(M.I)(M.O) in
  let sim = S.create (M.create (scope ())) in
  let i = Cyclesim.inputs sim and o = Cyclesim.outputs sim in
  set i.reg_wr 1 1;
  set i.rd 5 0;
  set i.data_in 32 99;
  Cyclesim.cycle sim;
  check "x0 ignores writes" o.data_out1 0;
  set i.rd 5 5;
  set i.rs1 5 5;
  Cyclesim.cycle sim;
  check "register write and bypass" o.data_out1 99;
  check "x0 stays zero" o.data_out2 0;
  set i.reg_wr 1 0;
  Cyclesim.cycle sim;
  check "stored register" o.data_out1 99

let () =
  test_program ();
  test_imem ();
  test_small_memories ();
  test_dmem ();
  test_hdu ();
  test_decode ();
  test_rf ();
  print_endline "[components] PASS"
