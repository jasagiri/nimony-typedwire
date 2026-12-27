// The part of the program that is never replaced.
import { store } from "./store.ts";
import { loop } from "./shop.ts";

store.cart = store.api!.make();
loop(store); // never returns
void store.api!.again(); // never returns either

setInterval(() => {
  store.count++;
  const fresh = store.api!.make();
  console.log(
    `T pid=${process.pid} word=${store.api!.word()} count=${store.count} own=${store.api!.own()} handed=${store.api!.handed()} loop=${store.loop} again=${store.again} ` +
      `price=${store.cart!.price} type=${typeof store.cart!.price} old=${Object.keys(store.cart!)} ` +
      `fresh=${Object.keys(fresh)} freshtype=${typeof fresh.price}`,
  );
}, 100);
