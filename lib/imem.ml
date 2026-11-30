open Hardcaml
open Signal

module Make (Config: sig
  val size: int
  val program_file: string
end) = struct
  open Config
  module I = struct
    type 'a t = {
      clk: 'a [@bits 1];
      address: 'a [@bits 32];
    } [@@deriving hardcaml]
  end

  module O = struct
    type 'a t = {
      data_out: 'a [@bits 32];
    } [@@deriving hardcaml]
  end

  let load_program () =
    if size <= 0 then invalid_arg "Imem: size must be positive";
    let words = Program.load program_file in
    if List.length words > size then
      invalid_arg "Imem: program exceeds configured memory size";
    let nop = "00000013" in
    let padded =
      if List.length words >= size then words
      else words @ List.init (size - List.length words) (fun _ -> nop)
    in
    Array.of_list (List.map (fun w -> Hardcaml.Signal.of_string ("32'h" ^ w)) padded)

  let create _scope (i: _ I.t) =
    let program = load_program () in
    let word_address = select i.address 31 2 in
    let data =
      match Array.to_list program with
      | [word] -> word
      | words -> mux word_address words
    in
    let in_range = word_address <: of_int ~width:30 size in
    { O.data_out = mux2 in_range
        data (of_string "32'h00000013") }
end
