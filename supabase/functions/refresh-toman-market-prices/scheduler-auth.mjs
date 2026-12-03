const encoder = new TextEncoder();

export async function isTomanRefreshSchedulerAuthorized(provided, configured) {
  if (typeof configured !== "string" || configured.length < 32) return false;
  if (typeof provided !== "string" || provided.length === 0) return false;

  // Hash both inputs to fixed-size digests before comparison so the comparison
  // itself does not reveal the supplied token length.
  const [expectedDigest, providedDigest] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(configured)),
    crypto.subtle.digest("SHA-256", encoder.encode(provided)),
  ]);
  const expected = new Uint8Array(expectedDigest);
  const actual = new Uint8Array(providedDigest);
  let difference = 0;
  for (let index = 0; index < expected.length; index += 1) {
    difference |= expected[index] ^ actual[index];
  }
  return difference === 0;
}
