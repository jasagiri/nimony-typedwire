let rec body note =
  note "misfit";
  Thread.delay 0.01;
  body note

let rec again note =
  note "misfit";
  Thread.delay 0.01;
  (Api.get ()).Api.again note

(* A counter that this plugin starts at 0. *)
let own = ref 0

let () =
  Api.register
    { Api.version = "misfit";
      step = (fun count -> incr count; incr own; !own);
      new_cart = (fun () -> { Cart.price = "5 EUR" });
      show = (fun cart -> cart.Cart.price);
      body;
      again }
