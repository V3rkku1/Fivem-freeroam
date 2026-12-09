-- Spawn layout helpers for mode configs.
GMU = {}

-- n points on a circle around c, each facing the centre (GTA heading: 0 = north, counter-clockwise).
function GMU.ring(c, r, n)
    local out = {}
    for i = 1, n do
        local a = (i / n) * math.pi * 2
        local x, y = c.x + math.cos(a) * r, c.y + math.sin(a) * r
        out[i] = vector4(x, y, c.z, math.deg(math.atan(-(c.x - x), c.y - y)))
    end
    return out
end

-- Two-wide starting grid behind a line at s (vector4), rows `gap` metres apart.
function GMU.grid(s, n, gap)
    local h = math.rad(s.w)
    local fx, fy, rx, ry = -math.sin(h), math.cos(h), math.cos(h), math.sin(h)
    local out = {}
    for i = 1, n do
        local row, side = (i - 1) // 2, (i % 2 == 1) and -3.0 or 3.0
        out[i] = vector4(s.x - fx * row * (gap or 8.0) + rx * side, s.y - fy * row * (gap or 8.0) + ry * side, s.z, s.w)
    end
    return out
end
