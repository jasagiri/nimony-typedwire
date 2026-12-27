import { store } from "../../store.js";

export const unit = undefined;
export const newCell = (n) => ({ n });
export const bump = (cell) => ++cell.n;
export const later = (next) => {
  setTimeout(() => next(undefined), 20);
};
export const setLoop = (word) => {
  store.loop = word;
};
