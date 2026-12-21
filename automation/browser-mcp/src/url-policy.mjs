const LOCAL_HOSTS = new Set(["localhost", "localhost.localdomain"]);

export function parseAllowedHosts(value = "") {
  return value.split(",").map((item) => item.trim().toLowerCase()).filter(Boolean);
}

export function isAllowedBrowserUrl(input, allowedHosts) {
  try {
    const url = new URL(input);
    if (url.protocol !== "https:" || url.username || url.password) return false;
    const host = url.hostname.toLowerCase();
    if (LOCAL_HOSTS.has(host) || host.endsWith(".localhost") || host.endsWith(".local")) return false;
    if (/^(\d{1,3}\.){3}\d{1,3}$/.test(host) || host.includes(":")) return false;
    return allowedHosts.some((allowed) => {
      if (allowed.startsWith("*.")) {
        const suffix = allowed.slice(1);
        return host.endsWith(suffix) && host !== suffix.slice(1);
      }
      return host === allowed;
    });
  } catch {
    return false;
  }
}
