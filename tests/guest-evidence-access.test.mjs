import assert from "node:assert/strict";
import { isEvidenceReadyForDownload } from "../supabase/functions/guest-collaboration/evidence-access.mjs";

const cases = [
  [{ scan_status: "pending_scan", metadata_status: "not_processed" }, false],
  [{ scan_status: "clean", metadata_status: "not_processed" }, false],
  [{ scan_status: "clean", metadata_status: "processed" }, false],
  [{ scan_status: "rejected", metadata_status: "stripped" }, false],
  [{ scan_status: "pending_scan", metadata_status: "stripped" }, false],
  [{ scan_status: "clean", metadata_status: "stripped" }, true],
  [null, false],
  [undefined, false],
];

for (const [evidence, expected] of cases) {
  assert.equal(isEvidenceReadyForDownload(evidence), expected);
}

console.log("guest-evidence-access: PASS");
