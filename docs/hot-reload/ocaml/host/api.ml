(* What the host and the plugins share. Dynlink compares the interfaces of the
   host's modules with the ones a plugin was built against. *)
type plugin = {
  version : string;
  (* Counts in the host's counter and in the plugin's own one, which it returns. *)
  step : int ref -> int;
  new_cart : unit -> Cart.t;
  show : Cart.t -> string;
  body : (string -> unit) -> unit;  (* a loop that never returns, in the plugin *)
  (* The same loop written to move on: its last call goes through the table. *)
  again : (string -> unit) -> unit;
}

(* The table through which the host calls the plugin. *)
let current : plugin option ref = ref None
let register p = current := Some p
let get () = Option.get !current
