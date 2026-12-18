-- Library root. The per-fixture CTF modules are built individually
-- (`lake build CabolBlasterSafety.Ctf.CtfNN...`); they are not imported
-- here because each declares its own top-level `Accepts`/`Safe`/
-- `exampleCtx`, which would collide in a single environment.
import CabolBlasterSafety.Common
