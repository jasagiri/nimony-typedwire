(* One process for all questions. Dynlink loads a plugin that registers itself.
   With NOSWAP=1 nothing is loaded after the first one: the test has to fail then. *)
let say key answer saw = Printf.printf "%s\t%s\t%s\n%!" key answer saw

let die what = prerr_endline what; exit 1

let load name = Dynlink.loadfile_private ("build/" ^ name ^ "/plugin.cmxs")

(* [Ok] if the plugin is in, [Error] with what Dynlink says if it refuses. *)
let try_load name =
  if Sys.getenv_opt "NOSWAP" = Some "1" then Ok ()
  else
    match load name with
    | () -> Ok ()
    | exception Dynlink.Error e -> Error (Dynlink.error_message e)

let version () = (Api.get ()).version

let swap name expected =
  (match try_load name with Ok () -> () | Error e -> die e);
  if version () <> expected then
    die ("the new code did not arrive: " ^ name ^ ", running " ^ version ())

(* What a loop wrote in the last 0.3 s. *)
let recent (seen : string list ref) =
  seen := [];
  Thread.delay 0.3;
  match List.sort_uniq compare !seen with
  | [] -> die "a loop stopped"
  | tags -> String.concat ", " tags

let () =
  let process = Unix.getpid () in
  load "v1";
  let count = ref 0 and in_plugin = ref [] and in_again = ref [] in
  let note seen tag = seen := tag :: !seen in
  let body = (Api.get ()).body and again = (Api.get ()).again in
  ignore (Thread.create (fun () -> body (note in_plugin)) ());
  ignore (Thread.create (fun () -> again (note in_again)) ());
  let cart = (Api.get ()).new_cart () in
  let step () = (Api.get ()).step count in
  ignore (step ());
  let own_before = step () in

  let before = !count in
  swap "v2" "new";
  let own_after = step () in
  let price = (Api.get ()).show cart in
  say "keeps-state"
    (if not (Unix.getpid () = process && !count = before + 1 && price = "5") then "no"
     else if own_after = own_before + 1 then "yes"
     else "partly")
    (Printf.sprintf
       "only the counter of the host goes on, from %d to %d; the counter that the plugin starts \
        at 0 went from %d to %d; the cart has price %s"
       before !count own_before own_after price);

  let from_plugin = recent in_plugin and from_again = recent in_again in
  say "loop-moves-on"
    (if from_plugin = "new" then "yes" else if from_again = "new" then "partly" else "no")
    (Printf.sprintf
       "only a loop whose last call goes through the table of the host: that one runs [%s], a \
        plain recursive loop still runs [%s]"
       from_again from_plugin);

  let after = !count in
  (match try_load "fields" with
  | Ok () ->
    if version () <> "fields" then die "the plugin with the new field did not arrive";
    say "new-fields" "yes" ((Api.get ()).show cart)
  | Error e ->
    ignore (step ());
    if version () <> "new" || !count <> after + 1 then die "the refusal broke the program";
    say "new-fields" "no" ("a plugin with a new field in the type is refused: " ^ e));

  (match try_load "misfit" with
  | Ok () ->
    if version () <> "misfit" then die "the misfit did not arrive";
    say "refuses-misfit" "no" "loaded"
  | Error e ->
    let n = !count in
    ignore (step ());
    if version () <> "new" || !count <> n + 1 || (Api.get ()).show cart <> "5" then
      die "the refusal broke the program";
    say "refuses-misfit" "yes"
      ("refused, and the program went on as before: " ^ e));

  (* No rollback in Dynlink: the old file is loaded once more. *)
  let n = !count in
  if Sys.getenv_opt "NOSWAP" <> Some "1" then load "v1";
  let own_back = step () in
  if version () <> "old" || !count <> n + 1 || (Api.get ()).show cart <> "5" then
    die "the old plugin did not run again";
  say "way-back" "partly"
    (Printf.sprintf
       "no rollback command: loadfile_private of the old plugin file registered the old code again, \
        with the host's counter at %d and price 5; the plugin's own counter is at %d"
       !count own_back);
  exit 0
