/** Constant-time comparison for the dedicated server-to-server Cron token. */
export function isValidSchedulerToken(provided, configured) {
  if (typeof provided !== "string" || typeof configured !== "string") return false;
  if (provided.length === 0 || configured.length === 0 || provided.length !== configured.length) return false;
  let difference = 0;
  for (let index = 0; index < configured.length; index += 1) {
    difference |= provided.charCodeAt(index) ^ configured.charCodeAt(index);
  }
  return difference === 0;
}
