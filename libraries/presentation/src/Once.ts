/** Runs a function once for every key, a number or another value that a map compares by value, and keeps what it gives. */
export const once = <Key, Value extends object>(
  run: (key: Key) => Value,
): ((key: Key) => Value) => {
  const known = new Map<Key, Value>();
  return (key) => {
    let value = known.get(key);
    if (value === undefined) {
      value = run(key);
      known.set(key, value);
    }
    return value;
  };
};
