-- Executive office business safe (fr_housing): when the safe was last emptied.

ALTER TABLE player_houses ADD COLUMN IF NOT EXISTS safe_at TIMESTAMP NULL DEFAULT NULL;
