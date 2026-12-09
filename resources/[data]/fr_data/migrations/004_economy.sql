-- Cash vs bank (GTA Online style) and a JSON column for inventory, owned weapons, daily objectives, bad sport.
-- Existing balances move to the bank; `money` is now cash on hand.

ALTER TABLE players ADD COLUMN IF NOT EXISTS bank BIGINT NOT NULL DEFAULT 0;
ALTER TABLE players ADD COLUMN IF NOT EXISTS extra LONGTEXT NULL;
UPDATE players SET bank = bank + money, money = 0;
