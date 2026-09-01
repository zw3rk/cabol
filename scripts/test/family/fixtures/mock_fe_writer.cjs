const fs = require("fs");

const mode = process.env.MOCK_FE_WRITER_MODE || "ok";
const marker = process.env.MOCK_FE_WRITER_MARKER;

if (mode === "hold") {
  if (!marker) {
    process.stderr.write("mock FE writer requires MOCK_FE_WRITER_MARKER\n");
    process.exit(2);
  }
  fs.writeFileSync(marker, String(process.pid));
  setTimeout(() => process.exit(0), 30000);
} else {
  process.stdout.write("mock FE writer: ok\n");
}
