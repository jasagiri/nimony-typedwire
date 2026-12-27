// The host: it takes each new version of the module that Vite HMR hands to it.
import * as first from "./output/Shop/index.js";
import { store } from "./store.js";

let shop = first;
if (import.meta.hot) import.meta.hot.accept("./output/Shop/index.js", (next) => (shop = next));

store.cart = shop.newCart();
shop.loop(); // never returns

setInterval(() => {
  store.count++;
  const fresh = shop.newCart();
  console.log(
    `T pid=${process.pid} word=${shop.word()} count=${store.count} own=${shop.own()} kept=${shop.kept()} loop=${store.loop} ` +
      `price=${store.cart.price} type=${typeof store.cart.price} old=${Object.keys(store.cart)} ` +
      `fresh=${Object.keys(fresh)} freshtype=${typeof fresh.price}`,
  );
}, 100);
