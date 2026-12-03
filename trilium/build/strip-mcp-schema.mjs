// Remove the JSON Schema `dependencies` block from triliumnext-mcp's
// manage_attributes tool. HA's MCP client rejects that keyword. The block only
// enforced attribute counts per operation; the server still validates them.
import { readFileSync, writeFileSync } from "node:fs";
import { execSync } from "node:child_process";

const root = execSync("npm root -g").toString().trim();
const file = `${root}/triliumnext-mcp/build/modules/toolDefinitions.js`;
const src = readFileSync(file, "utf8");
const re = /,\s*dependencies:\s*\{\s*operation:\s*\{\s*oneOf:\s*\[[\s\S]*?\]\s*\}\s*\}/;
if (!re.test(src)) {
  if (!src.includes("dependencies:")) { console.log("no dependencies block; nothing to strip"); process.exit(0); }
  console.error("dependencies block found but pattern did not match; update strip-mcp-schema.mjs");
  process.exit(1);
}
writeFileSync(file, src.replace(re, ""));
console.log("stripped dependencies block from manage_attributes schema");
