(* One 32-bit hexadecimal instruction per nonempty line. *)
let load path =
  let ic = open_in path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
    let rec read line_number words =
      match input_line ic with
      | line ->
        let word = String.trim line in
        if word = "" then read (line_number + 1) words
        else begin
          let is_hex = function
            | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
            | _ -> false
          in
          if String.length word <> 8 || not (String.for_all is_hex word) then
            invalid_arg (Printf.sprintf
              "%s:%d: expected an 8-digit hexadecimal instruction" path line_number);
          read (line_number + 1) (word :: words)
        end
      | exception End_of_file -> List.rev words
    in
    read 1 [])
