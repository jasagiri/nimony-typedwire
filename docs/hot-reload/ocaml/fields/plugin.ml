let rec body note =
  note "fields";
  Thread.delay 0.01;
  body note

let rec again note =
  note "fields";
  Thread.delay 0.01;
  (Api.get ()).Api.again note

(* A counter that this plugin starts at 0. *)
let own = ref 0

let () =
  Api.register
    { Api.version = "fields";
      step = (fun count -> incr count; incr own; !own);
      new_cart = (fun () -> { Cart.price = 5; discount = 1 });
      show = (fun cart -> string_of_int cart.Cart.price);
      body;
      again }
