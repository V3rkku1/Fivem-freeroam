-- Base schema. MariaDB 10.5+ / MySQL 8+ (uses ROW_NUMBER in leaderboard refresh).

CREATE TABLE IF NOT EXISTS players (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    license     VARCHAR(64)  NOT NULL UNIQUE,
    name        VARCHAR(64)  NOT NULL,
    xp          INT UNSIGNED NOT NULL DEFAULT 0,
    level       SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    money       BIGINT       NOT NULL DEFAULT 0,
    settings    LONGTEXT     NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_seen   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS player_stats (
    player_id          INT UNSIGNED PRIMARY KEY,
    kills              INT UNSIGNED NOT NULL DEFAULT 0,
    deaths             INT UNSIGNED NOT NULL DEFAULT 0,
    wins               INT UNSIGNED NOT NULL DEFAULT 0,
    matches            INT UNSIGNED NOT NULL DEFAULT 0,
    arrests            INT UNSIGNED NOT NULL DEFAULT 0,
    playtime           INT UNSIGNED NOT NULL DEFAULT 0,
    vigilante_level    SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    vigilante_best_ms  INT UNSIGNED NOT NULL DEFAULT 0,
    CONSTRAINT fk_stats_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS player_loadouts (
    player_id  INT UNSIGNED PRIMARY KEY,
    weapons    LONGTEXT NOT NULL,
    CONSTRAINT fk_loadout_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE
);

-- Mirror of fr_garage Config.Properties, upserted on resource start.
CREATE TABLE IF NOT EXISTS properties (
    id     VARCHAR(32) PRIMARY KEY,
    label  VARCHAR(64) NOT NULL,
    tier   VARCHAR(16) NOT NULL,
    price  INT UNSIGNED NOT NULL
);

CREATE TABLE IF NOT EXISTS player_properties (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    player_id     INT UNSIGNED NOT NULL,
    property_id   VARCHAR(32)  NOT NULL,
    is_default    TINYINT(1)   NOT NULL DEFAULT 0,
    access        ENUM('owner', 'party', 'all') NOT NULL DEFAULT 'owner',
    purchased_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_player_property (player_id, property_id),
    CONSTRAINT fk_pp_player FOREIGN KEY (player_id) REFERENCES players (id) ON DELETE CASCADE,
    CONSTRAINT fk_pp_property FOREIGN KEY (property_id) REFERENCES properties (id)
);

CREATE TABLE IF NOT EXISTS owned_vehicles (
    id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    owner           INT UNSIGNED NOT NULL,
    model           VARCHAR(32)  NOT NULL,
    label           VARCHAR(32)  NULL,
    plate           VARCHAR(8)   NOT NULL UNIQUE,
    props           LONGTEXT     NOT NULL,
    garage_id       INT UNSIGNED NULL,
    slot            SMALLINT UNSIGNED NULL,
    status          ENUM('stored', 'out', 'destroyed', 'claiming', 'impounded') NOT NULL DEFAULT 'stored',
    favorite        TINYINT(1)   NOT NULL DEFAULT 0,
    destroyed_by    INT UNSIGNED NULL,
    claim_paid      TINYINT(1)   NOT NULL DEFAULT 0,
    claim_ready_at  DATETIME     NULL,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_garage_slot (garage_id, slot),
    KEY idx_owner (owner),
    CONSTRAINT fk_veh_owner FOREIGN KEY (owner) REFERENCES players (id) ON DELETE CASCADE,
    CONSTRAINT fk_veh_garage FOREIGN KEY (garage_id) REFERENCES player_properties (id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS impound (
    id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    vehicle_id   INT UNSIGNED NOT NULL,
    reason       VARCHAR(64)  NOT NULL,
    fee          INT UNSIGNED NOT NULL,
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    released_at  DATETIME     NULL,
    KEY idx_vehicle (vehicle_id),
    CONSTRAINT fk_impound_vehicle FOREIGN KEY (vehicle_id) REFERENCES owned_vehicles (id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS match_history (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    mode        VARCHAR(32) NOT NULL,
    map         VARCHAR(64) NOT NULL,
    winner      VARCHAR(64) NULL,
    players     LONGTEXT    NOT NULL,
    started_at  DATETIME    NOT NULL,
    ended_at    DATETIME    NOT NULL,
    KEY idx_mode (mode)
);

-- Cached top-N per board, rebuilt by fr_core on an interval.
CREATE TABLE IF NOT EXISTS leaderboards (
    board       VARCHAR(32)  NOT NULL,
    rank_pos    SMALLINT UNSIGNED NOT NULL,
    player_id   INT UNSIGNED NOT NULL,
    name        VARCHAR(64)  NOT NULL,
    value       BIGINT       NOT NULL,
    updated_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (board, rank_pos)
);

CREATE TABLE IF NOT EXISTS bans (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    license     VARCHAR(64)  NOT NULL,
    reason      VARCHAR(255) NOT NULL,
    banned_by   VARCHAR(64)  NOT NULL,
    expires     DATETIME     NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_license (license)
);
