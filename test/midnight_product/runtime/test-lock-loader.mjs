// Test-only alternate location for the real fs-ext native addon. Production
// resolves the pinned installed dependency and has no environment import hook.
import { registerHooks } from "node:module";
import { isAbsolute } from "node:path";
import { pathToFileURL } from "node:url";
const modulePath = process.env.CABOL_TEST_LOCK_MODULE;
if (modulePath) {
  if (!isAbsolute(modulePath))
    throw Error("Test lock module must be an absolute path");
  registerHooks({
    resolve(specifier, context, nextResolve) {
      return nextResolve(
        specifier === "fs-ext" ? pathToFileURL(modulePath).href : specifier,
        context,
      );
    },
  });
}
