CREATE TABLE IF NOT EXISTS city (
  id   SERIAL PRIMARY KEY,
  name VARCHAR(255) NOT NULL
);
CREATE UNIQUE INDEX IF NOT EXISTS city_name_lower_uq ON city (LOWER(name));

INSERT INTO city (name) VALUES ('Cincinnati'), ('London'), ('South Shields'), ('Bécancour'), ('Pune'), ('Mumbai'), ('Kolkata')
ON CONFLICT DO NOTHING;