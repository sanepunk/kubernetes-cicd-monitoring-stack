CREATE TABLE IF NOT EXISTS city (
  id              SERIAL PRIMARY KEY,
  name            VARCHAR(255) NOT NULL,
  code            VARCHAR(50),
  area            NUMERIC,
  population      INTEGER,
  countries_count INTEGER,
  density         NUMERIC
);

CREATE UNIQUE INDEX IF NOT EXISTS city_name_lower_uq ON city (LOWER(name));

INSERT INTO city (name, code, area, population, countries_count, density) VALUES
  ('Cincinnati', 'CIN', 206.0, 309317, 1, 1501.54),
  ('London', 'LON', 1572.0, 8982000, 1, 5712.98),
  ('South Shields', 'STS', 8.3, 75700, 1, 9119.28),
  ('Bécancour', 'BEC', 1143.8, 13400, 1, 11.71),
  ('Pune', 'PUN', 516.0, 6987000, 1, 13540.70),
  ('Mumbai', 'MUM', 603.0, 12440000, 1, 20630.18),
  ('Kolkata', 'KOL', 206.0, 4497000, 1, 21830.10)
ON CONFLICT DO NOTHING;