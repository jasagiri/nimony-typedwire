// The module that is replaced. It accepts its own updates.
import { store } from "./store.ts";

class Cart {
  price: string = "five";
  discount: number = 7;
}

// Two counters that this module starts at 0: one with a plain let, and one that each version hands
// to the next in import.meta.hot.data.
let calls: number = 0;
const handed: { calls?: number } = import.meta.hot?.data ?? {};
handed.calls ??= 0;

// Never returns, and is not told of a change.
export async function loop(state: { loop: string }): Promise<never> {
  for (;;) {
    state.loop = "new";
    await new Promise<void>((done) => setTimeout(done, 20));
  }
}

// Never returns either, but each round starts the next one by looking itself up again.
async function again(): Promise<void> {
  store.again = "new";
  await new Promise<void>((done) => setTimeout(done, 20));
  void store.api!.again();
}

store.api = {
  again,
  make: (): Cart => new Cart(),
  word: () => "misfit",
  own: () => ++calls,
  handed: () => ++handed.calls!,
};

if (import.meta.hot) import.meta.hot.accept();
