-- Cover the counterparty foreign key with an index for lookups and referential checks.
CREATE INDEX IF NOT EXISTS operations_counterparty_organization_id_idx
ON public.operations(counterparty_organization_id)
WHERE counterparty_organization_id IS NOT NULL;
