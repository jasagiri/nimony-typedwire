// The first version stores its value in import.meta.hot.data, and each later one takes that instead of
// its own.
export const keep = (fresh) => {
  if (!import.meta.hot) return fresh;
  return (import.meta.hot.data.saved ??= fresh);
};
