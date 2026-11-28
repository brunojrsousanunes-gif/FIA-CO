import assert from 'node:assert/strict';
import { buildDocumentRequirementRequest } from '../core/identity/document-requirements.mjs';

const account = buildDocumentRequirementRequest({ task: 'account' });
assert.equal(account.documentTier, 'D1_BASIC');
assert.deepEqual(account.documents, []);
assert.equal(account.permissionGrant, false);
assert.equal(account.verificationPerformed, false);
assert.equal(account.persistencePerformed, false);

const provider = buildDocumentRequirementRequest({
  task: 'service_provider',
  conditions: { requiresFormalQualification: true, requiresInsuranceProof: true }
});
assert.deepEqual(provider.documents.map(item => item.key), ['business_activity_proof', 'insurance_evidence']);
assert.ok(provider.documents.every(item => item.required && item.reviewRequired));
assert.ok(provider.optionalProfileFields.every(item => item.required === false && item.voluntary === true));

const transport = buildDocumentRequirementRequest({
  task: 'transport_provider',
  conditions: { requiresTransportAuthorization: true, requiresInsuranceProof: true, requiresVehicleProof: true }
});
assert.deepEqual(transport.documents.map(item => item.key), [
  'transport_authorization', 'insurance_evidence', 'vehicle_capacity_proof'
]);

const relationship = buildDocumentRequirementRequest({ task: 'organization_relationship' });
assert.deepEqual(relationship.documents, []);
assert.deepEqual(relationship.requiredControls.map(item => item.key), ['organization_admin_approval']);

const highRisk = buildDocumentRequirementRequest({ task: 'high_risk_authority' });
assert.deepEqual(highRisk.documents.map(item => item.key), ['representation_authority']);
assert.deepEqual(highRisk.requiredControls.map(item => item.key), ['authorized_reviewer_approval']);

const verified = buildDocumentRequirementRequest({
  task: 'service_provider',
  conditions: { requiresFormalQualification: true, requiresInsuranceProof: true },
  alreadyVerifiedDocuments: ['business_activity_proof']
});
assert.deepEqual(verified.documents.map(item => item.key), ['insurance_evidence']);

assert.throws(() => buildDocumentRequirementRequest({ task: 'unknown' }), /UNSUPPORTED_DOCUMENT_TASK/);
assert.throws(() => buildDocumentRequirementRequest({ task: 'account', alreadyVerifiedDocuments: 'business_activity_proof' }), /VERIFIED_DOCUMENTS_MUST_BE_ARRAY/);
assert.throws(() => buildDocumentRequirementRequest({ task: 'account', alreadyVerifiedDocuments: ['<script>'] }), /INVALID_DOCUMENT_KEY/);

console.log('Document requirement policy passed');
