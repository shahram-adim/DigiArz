/**
 * Compare a dedicated scheduler secret without content-dependent early exits.
 * Missing configuration or a missing request header always fails closed.
 */
export function isCronSecretAuthorized(provided: string | null, expected: string): boolean {
  if (provided === null) return false;
  const encoder = new TextEncoder();
  const left = encoder.encode(provided);
  const right = encoder.encode(expected);
  // Require high-entropy secret configuration, not merely a non-empty value.
  if (left.length < 32 || right.length < 32) return false;
  const length = Math.max(left.length, right.length);
  let difference = left.length ^ right.length;
  for (let i = 0; i < length; i++) {
    difference |= (left[i] ?? 0) ^ (right[i] ?? 0);
  }
  return difference === 0;
}
