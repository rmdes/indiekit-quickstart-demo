// Gives each extra something to show: at the first start, or after its data was
// removed. What was changed in Indiekit since is left alone.
import { readFileSync } from "node:fs";
import { MongoClient } from "mongodb";

const read = (name) => readFileSync(new URL(name, import.meta.url), "utf8");
const now = new Date().toISOString();

const FEEDS = [
	["https://www.w3.org/blog/feed/", "W3C", "https://www.w3.org/blog/"],
	["https://webkit.org/feed/", "WebKit", "https://webkit.org/blog/"],
	["https://indieweb.org/this-week/feed.xml", "This Week in the IndieWeb", "https://indieweb.org/this-week/"],
];

const seeds = {
	podrollMeta: [{ key: "settings", episodesUrl: "", opmlUrl: "", opmlUpload: read("podcasts.opml") }],
	blogrollSources: [{ _id: "demo", type: "opml_file", name: "Demo", url: null, opmlContent: read("blogs.opml"), categoryPrefix: "", enabled: true, syncInterval: 60, lastSyncAt: null, lastSyncError: null, createdAt: now, updatedAt: now }],
	rssFeeds: FEEDS.map(([url, title, siteUrl]) => ({ _id: url, url, title, siteUrl, description: "", imageUrl: null, enabled: true, addedAt: now, lastFetchedAt: null, lastError: null, itemCount: 0 })),
	cvData: [{ skillTypes: {}, interestTypes: {}, ...JSON.parse(read("cv.json")), _id: "cv" }],
};

const client = await MongoClient.connect(process.env.MONGO_URL);
for (const [name, documents] of Object.entries(seeds)) {
	const collection = client.db().collection(name);
	if (await collection.countDocuments({}, { limit: 1 })) continue;
	await collection.insertMany(documents);
	console.log(`seed: ${name}`);
}
await client.close();
