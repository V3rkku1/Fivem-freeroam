-- Applies migrations/NNN_*.sql once each, in order, then sets GlobalState.frDb so other resources can use the DB.
-- Skipped: down-migrations. Never edit an applied file; add a new numbered one.
-- shortcut: explicit list because FXServer cannot list resource folders; append new migration names here.
local MIGRATIONS = { '001_init', '002_character_houses', '003_office_safe', '004_economy' }

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS schema_migrations (
        version VARCHAR(64) PRIMARY KEY, applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)]])

    for _, version in ipairs(MIGRATIONS) do
        if not MySQL.scalar.await('SELECT 1 FROM schema_migrations WHERE version = ?', { version }) then
            local sql = LoadResourceFile(GetCurrentResourceName(), ('migrations/%s.sql'):format(version))
            local ok, err = pcall(function()
                for stmt in (sql:gsub('%-%-[^\n]*', '')):gmatch('[^;]+') do
                    if stmt:find('%S') then MySQL.query.await(stmt) end
                end
            end)
            if not ok then
                return print(('^1[fr_data] migration %s failed: %s^0'):format(version, err))
            end
            MySQL.insert.await('INSERT INTO schema_migrations (version) VALUES (?)', { version })
            print(('^2[fr_data] applied %s^0'):format(version))
        end
    end
    GlobalState.frDb = true
end)
