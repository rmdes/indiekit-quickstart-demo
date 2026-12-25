// Adds the bar that opens the same page in another look to every page of a
// finished build. After the build, so the theme stays as it is and search
// does not index the bar.
// node switcher.mjs <build directory> <this look> <look=origin>...
import { globSync, readFileSync, writeFileSync } from "node:fs";

const NAMES = { blocks: "Blocks", daybook: "Daybook", front: "Front page" };
const [dir, current, ...looks] = process.argv.slice(2);

if (looks.length < 2) process.exit();

const style = `<style>
.looks{position:fixed;z-index:50;inset:auto 0 .75rem;margin:auto;width:max-content;max-width:calc(100% - 1rem);display:flex;background:#111;color:#fff;border:1px solid #fff;border-radius:2rem;padding:.25rem;font:600 .9375rem/1 system-ui,sans-serif}
.looks a{display:flex;align-items:center;min-height:2.75rem;padding:0 1rem;border-radius:2rem;color:#fff;text-decoration:none;white-space:nowrap}
.looks a:hover{text-decoration:underline}
.looks a[aria-current]{background:#fff;color:#111}
.looks a:focus-visible{outline:3px solid #ffb31a;outline-offset:2px}
html{padding-bottom:4.5rem}
@media print{.looks{display:none}}
</style>`;

for (const file of globSync("**/*.html", { cwd: dir, exclude: ["opengraph/**"] })) {
	const path = file === "404.html" ? "/" : `/${file.replace(/index\.html$/, "")}`;
	const links = looks.map((entry) => {
		const [look, origin] = entry.split("=");
		return `<a href="${encodeURI(origin + path)}"${look === current ? ' aria-current="true"' : ""}>${NAMES[look]}</a>`;
	});
	const html = readFileSync(`${dir}/${file}`, "utf8");
	const end = html.lastIndexOf("</body>");
	if (end === -1) continue;
	writeFileSync(`${dir}/${file}`, `${html.slice(0, end)}${style}<nav class="looks" aria-label="Look of this demo">${links.join("")}</nav>${html.slice(end)}`);
}
