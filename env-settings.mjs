// Lists in env.sh every setting it does not have yet, empty, with where to get its
// value: the quickstart's .env.example, and extras.json for the plugins that are on.
// Run at every start, so a setting that comes with an update is added too.
import { readFileSync, writeFileSync } from "node:fs";
import { addSettings } from "./bootstrap.lib.mjs";

const [envFile, exampleFile, extrasFile] = process.argv.slice(2);

// Set by start.sh, or meant for Docker Compose.
const NOT_HERE = ["SITE_URL", "SITE_HOST", "SECRET", "PASSWORD_SECRET", "UID_GID", "DEMO", "HTTP_PORT", "HTTPS_PORT"];

const env = readFileSync(envFile, "utf8");
const has = (name) => new RegExp(`^\\s*(export\\s+)?${name}=`, "m").test(env);
const extras = JSON.parse(readFileSync(extrasFile, "utf8"));
const nameIn = (line) => line.match(/^([A-Z][A-Z0-9_]*)=/)?.[1];

// A paragraph is a comment and the settings it is about.
const missing = addSettings(readFileSync(exampleFile, "utf8"), Object.keys(extras), extras)
	.split(/\n{2,}/)
	.map((paragraph) => paragraph.split("\n").filter((line) => !nameIn(line) || !(has(nameIn(line)) || NOT_HERE.includes(nameIn(line)))))
	.filter((lines) => lines.some(nameIn))
	.map((lines) => lines.map((line) => (nameIn(line) ? `export ${nameIn(line)}=''` : line)).join("\n"));

if (missing.length > 0) {
	writeFileSync(envFile, `${env.trimEnd()}\n\n${missing.join("\n\n")}\n`);
	console.log(`env.sh: listed ${missing.join("\n").match(/^export /gm).length} more settings`);
}
