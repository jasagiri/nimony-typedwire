// The part of the program that is never replaced: the function that prints, and the first render.
import * as React from "react";
import { createRoot } from "react-dom/client";
import * as Counter from "/src/Counter.res.mjs";

window.report = (word, count, own, handed, old, fresh) => {
  console.log(
    `T word=${word} count=${count} own=${own} handed=${handed} loop=${window.loopWord} again=${window.againWord} ` +
      `price=${old.price} type=${typeof old.price} old=${Object.keys(old)} ` +
      `fresh=${Object.keys(fresh)} freshtype=${typeof fresh.price} page=${window.pageId}`,
  );
};
// A page that was loaded again has another id.
window.pageId = Math.random().toString(36).slice(2);

createRoot(document.getElementById("root")).render(React.createElement(Counter.make, {}));
