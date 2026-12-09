-- Character name + appearance, and apartments (fr_housing).

ALTER TABLE players ADD COLUMN IF NOT EXISTS char_name VARCHAR(32) NULL;
ALTER TABLE players ADD COLUMN IF NOT EXISTS appearance LONGTEXT NULL;

CREATE TABLE IF NOT EXISTS player_houses (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    player_id     INT UNSIGNED NOT NULL,
    house_id      VARCHAR(32)  NOT NULL,
    purchased_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_player_house (player_id, house_id),
    CONSTRAINT fk_house_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE
);
