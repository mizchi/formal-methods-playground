// monet's quantiles, copied verbatim in behaviour from
// src/ci/contracts.ts:107-110 at HEAD 37b12a3 (types stripped only).
// `need` there throws on a false condition; the message is not modelled.
function need(cond) {
  if (!cond) throw new Error("need failed");
}

export function quantiles(values) {
  need(values.length > 0); const sorted = [...values].sort((a,b) => a-b);
  return { p50: sorted[Math.ceil(sorted.length * 0.5)-1], p90: sorted[Math.ceil(sorted.length * 0.9)-1] };
}
