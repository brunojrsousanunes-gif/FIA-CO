import test from "node:test";
import assert from "node:assert/strict";
import { isAllowedBrowserUrl, parseAllowedHosts } from "../src/url-policy.mjs";

test("accepts HTTPS URLs on exact allowlisted hosts", () => {
  const hosts = parseAllowedHosts("fia-co.pages.dev,github.com");
  assert.equal(isAllowedBrowserUrl("https://github.com/org/repo", hosts), true);
  assert.equal(isAllowedBrowserUrl("https://fia-co.pages.dev/", hosts), true);
});

test("supports explicit subdomain wildcard without matching lookalikes", () => {
  const hosts = parseAllowedHosts("*.fia-co.pages.dev");
  assert.equal(isAllowedBrowserUrl("https://preview.fia-co.pages.dev", hosts), true);
  assert.equal(isAllowedBrowserUrl("https://fia-co.pages.dev", hosts), false);
  assert.equal(isAllowedBrowserUrl("https://fia-co.pages.dev.attacker.test", hosts), false);
});

test("rejects non-HTTPS, credentials, local and unlisted destinations", () => {
  const hosts = parseAllowedHosts("github.com");
  for (const url of [
    "http://github.com",
    "https://user:pass@github.com",
    "https://localhost",
    "https://127.0.0.1",
    "https://169.254.169.254/latest/meta-data",
    "https://attacker.test"
  ]) assert.equal(isAllowedBrowserUrl(url, hosts), false, url);
});

test("fails closed for malformed URL and empty allowlist", () => {
  assert.equal(isAllowedBrowserUrl("not a url", parseAllowedHosts("github.com")), false);
  assert.equal(isAllowedBrowserUrl("https://github.com", parseAllowedHosts("")), false);
});
