/**
 * A guest evidence object is downloadable only after malware scanning and
 * metadata removal have both completed successfully.
 *
 * @param {{scan_status?: unknown, metadata_status?: unknown} | null | undefined} evidence
 */
export function isEvidenceReadyForDownload(evidence) {
  return evidence?.scan_status === "clean" &&
    evidence?.metadata_status === "stripped";
}
