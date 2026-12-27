// Never replaced: what has to stay is kept here.
export interface Cart {
  price: number;
}
export interface Api {
  make: () => Cart;
  word: () => string;
  own: () => number;
  handed: () => number;
  again: () => Promise<void>;
}
export const store: { count: number; loop: string; again: string; cart: Cart | null; api: Api | null } = {
  count: 0,
  loop: "-",
  again: "-",
  cart: null,
  api: null,
};
