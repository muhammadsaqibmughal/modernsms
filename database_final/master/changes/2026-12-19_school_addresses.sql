-- School web addresses (brightfuture.modernsms.org)
-- * schools.slug becomes the school's address: 3-30 lowercase letters only (no digits, hyphens or symbols)
-- * every school gets its primary subdomain row in school_domains
-- Safe to run once on a database created from the previous master_schema.sql. Runs in one transaction.
BEGIN;

ALTER TABLE schools DROP CONSTRAINT ck_schools_slug;

-- Existing slugs (e.g. green-valley-public-school, e2e-test-school-2) -> letters only; on a clash add the city,
-- then extra letters, so the result is unique without digits.
DO $$
DECLARE
  s RECORD;
  base TEXT;
  candidate TEXT;
  n INT;
BEGIN
  FOR s IN SELECT id, slug, city FROM schools WHERE slug !~ '^[a-z]{3,30}$' ORDER BY tenant_code LOOP
    base := left(regexp_replace(lower(s.slug), '[^a-z]', '', 'g'), 30);
    IF length(base) < 3 THEN base := base || 'school'; END IF;
    candidate := base;
    IF EXISTS (SELECT 1 FROM schools WHERE slug = candidate AND id <> s.id) THEN
      candidate := left(base || regexp_replace(lower(coalesce(s.city, '')), '[^a-z]', '', 'g'), 30);
    END IF;
    n := 0;
    WHILE EXISTS (SELECT 1 FROM schools WHERE slug = candidate AND id <> s.id) LOOP
      candidate := left(base, 29) || chr(97 + n);
      n := n + 1;
    END LOOP;
    UPDATE schools SET slug = candidate, updated_at = now() WHERE id = s.id;
  END LOOP;
END $$;

ALTER TABLE schools ADD CONSTRAINT ck_schools_slug CHECK (slug ~ '^[a-z]{3,30}$');
COMMENT ON COLUMN schools.slug IS 'The school''s web address: brightfuture -> brightfuture.modernsms.org. 3-30 lowercase letters only (no digits or symbols); chosen at registration. Reserved names (www, admin, api ...) are refused by the API.';

-- Primary subdomain for every school that has none (covered by the wildcard DNS record and certificate)
INSERT INTO school_domains (tenant_id, domain, domain_type, is_primary, verification_status, ssl_status, verified_at)
SELECT s.id, s.slug || '.modernsms.org', 'subdomain', TRUE, 'verified', 'active', now()
FROM schools s
WHERE NOT EXISTS (SELECT 1 FROM school_domains d WHERE d.tenant_id = s.id AND d.is_primary);

COMMIT;
