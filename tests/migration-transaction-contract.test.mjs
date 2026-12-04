import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sql = readFileSync(new URL('../supabase/migrations/20261115070000_minimize_company_verification_column_visibility.sql', import.meta.url), 'utf8');
assert.match(sql, /^\s*BEGIN;\s*/i, '150700 must start an explicit transaction');
assert.match(sql, /COMMIT;\s*$/i, '150700 must commit only after all grants succeed');
assert.equal((sql.match(/\bREVOKE SELECT\b/gi) || []).length, 2);
assert.equal((sql.match(/\bGRANT SELECT\s*\(/gi) || []).length, 2);

console.log('Migration 150700 atomicity contract passed');
