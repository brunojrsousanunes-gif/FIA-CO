/**
 * A guest evidence object is downloadable only after malware scanning and
 * metadata removal have both completed successfully.
 *
 * @param {{scan_status?: unknown, metadata_status?: unknown, object_path?: unknown, sanitized_object_path?: unknown} | null | undefined} evidence
 */
export function isEvidenceReadyForDownload(evidence) {
  return evidence?.scan_status === "clean" &&
    evidence?.metadata_status === "stripped" &&
    typeof evidence?.object_path === "string" &&
    typeof evidence?.sanitized_object_path === "string" &&
    evidence.sanitized_object_path.length > 0 &&
    evidence.sanitized_object_path !== evidence.object_path;
}
