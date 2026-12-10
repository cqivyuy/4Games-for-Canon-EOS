-- Tetris for Magic Lantern
-- SET key = exit, use camera dials/joystick (WHEEL_*) or direction keys to play
-- Up   / WHEEL_UP    : rotate
-- Down / WHEEL_DOWN  : soft drop
-- Left / Right / WHEEL_LEFT / WHEEL_RIGHT : move

require("keys")

SW = 720
SH = 480

COLS = 10
ROWS = 20
CELL = 20
BX = 60
BY = 40
BW = COLS * CELL
BH = ROWS * CELL

HX = 360  -- HUD left edge

board = {}
cur = nil
next_piece = nil
score = 0
lines = 0
level = 1
drop_speed = 500
state = "start"      -- start | play | over
scene_dirty = true
timer = 0

SHAPES = {
    I = { {0,0,0,0}, {1,1,1,1}, {0,0,0,0}, {0,0,0,0} },
    O = { {1,1}, {1,1} },
    T = { {0,1,0}, {1,1,1}, {0,0,0} },
    S = { {0,1,1}, {1,1,0}, {0,0,0} },
    Z = { {1,1,0}, {0,1,1}, {0,0,0} },
    J = { {1,0,0}, {1,1,1}, {0,0,0} },
    L = { {0,0,1}, {1,1,1}, {0,0,0} }
}

COLORS = {
    I = COLOR.gray(85),
    O = COLOR.YELLOW,
    T = COLOR.ORANGE,
    S = COLOR.gray(70),
    Z = COLOR.gray(80),
    J = COLOR.gray(55),
    L = COLOR.WHITE
}

TYPES = { "I", "O", "T", "S", "Z", "J", "L" }

function copy_matrix(m)
    local r = {}
    for i = 1, #m do
        r[i] = {}
        for j = 1, #m[i] do
            r[i][j] = m[i][j]
        end
    end
    return r
end

function rotate_cw(m)
    local n = #m
    local r = {}
    for i = 1, n do
        r[i] = {}
        for j = 1, n do
            r[i][j] = 0
        end
    end
    for i = 1, n do
        for j = 1, n do
            r[j][n - i + 1] = m[i][j]
        end
    end
    return r
end

function random_type()
    return TYPES[math.random(1, #TYPES)]
end

function collides(m, px, py)
    for r = 1, #m do
        for c = 1, #m[r] do
            if m[r][c] == 1 then
                local bx = px + c - 1
                local by = py + r - 1
                if bx < 0 or bx >= COLS or by >= ROWS then
                    return true
                end
                if by >= 0 and board[by + 1][bx + 1] ~= 0 then
                    return true
                end
            end
        end
    end
    return false
end

function spawn_piece()
    local t = next_piece
    cur = {
        type = t,
        m = copy_matrix(SHAPES[t]),
        x = math.floor((COLS - #SHAPES[t]) / 2),
        y = 0
    }
    next_piece = random_type()
    if collides(cur.m, cur.x, cur.y) then
        state = "over"
    end
end

function reset_game()
    board = {}
    for r = 1, ROWS do
        board[r] = {}
        for c = 1, COLS do
            board[r][c] = 0
        end
    end
    score = 0
    lines = 0
    level = 1
    drop_speed = 500
    timer = 0
    next_piece = random_type()
    spawn_piece()
    state = "play"
    scene_dirty = true
end

function move_left()
    if not collides(cur.m, cur.x - 1, cur.y) then
        cur.x = cur.x - 1
        return true
    end
    return false
end

function move_right()
    if not collides(cur.m, cur.x + 1, cur.y) then
        cur.x = cur.x + 1
        return true
    end
    return false
end

function move_down()
    if not collides(cur.m, cur.x, cur.y + 1) then
        cur.y = cur.y + 1
        return true
    else
        lock_piece()
        return false
    end
end

function rotate_piece()
    local rm = rotate_cw(cur.m)
    local kicks = { 0, -1, 1, -2, 2 }
    for _, kk in ipairs(kicks) do
        if not collides(rm, cur.x + kk, cur.y) then
            cur.m = rm
            cur.x = cur.x + kk
            return true
        end
    end
    return false
end

function lock_piece()
    for r = 1, #cur.m do
        for c = 1, #cur.m[r] do
            if cur.m[r][c] == 1 then
                local bx = cur.x + c - 1
                local by = cur.y + r - 1
                if by >= 0 then
                    board[by + 1][bx + 1] = cur.type
                end
            end
        end
    end
    clear_lines()
    spawn_piece()
    scene_dirty = true
end

function clear_lines()
    local cleared = 0
    local r = ROWS
    while r >= 1 do
        local full = true
        for c = 1, COLS do
            if board[r][c] == 0 then
                full = false
                break
            end
        end
        if full then
            for rr = r, 2, -1 do
                for c = 1, COLS do
                    board[rr][c] = board[rr - 1][c]
                end
            end
            for c = 1, COLS do
                board[1][c] = 0
            end
            cleared = cleared + 1
        else
            r = r - 1
        end
    end
    if cleared > 0 then
        local pts = { 0, 100, 300, 500, 800 }
        score = score + (pts[cleared + 1] or 800)
        lines = lines + cleared
        level = math.floor(lines / 10) + 1
        drop_speed = math.max(80, 500 - (level - 1) * 40)
    end
end

-- Drawing

function draw_block(x, y, color)
    display.rect(x, y, CELL, CELL, COLOR.BLACK, color)
end

function draw_board_border()
    display.rect(BX - 4, BY - 4, BW + 8, BH + 8, COLOR.WHITE)
    display.rect(BX - 2, BY - 2, BW + 4, BH + 4, COLOR.BLACK, COLOR.BLACK)
end

function draw_board()
    draw_board_border()
    for r = 1, ROWS do
        for c = 1, COLS do
            local v = board[r][c]
            if v ~= 0 then
                draw_block(BX + (c - 1) * CELL, BY + (r - 1) * CELL, COLORS[v])
            end
        end
    end
end

function draw_piece_at(m, px, py, color)
    for r = 1, #m do
        for c = 1, #m[r] do
            if m[r][c] == 1 then
                local bx = px + c - 1
                local by = py + r - 1
                if by >= 0 and by < ROWS and bx >= 0 and bx < COLS then
                    draw_block(BX + bx * CELL, BY + by * CELL, color)
                end
            end
        end
    end
end

function draw_hud()
    display.print("SCORE", HX, 85, FONT.MED, COLOR.YELLOW)
    display.print(tostring(score), HX, 115, FONT.LARGE, COLOR.WHITE)

    display.print("NEXT", HX, 155, FONT.MED, COLOR.YELLOW)
    display.rect(HX - 10, 180, 130, 130, COLOR.WHITE)
    display.rect(HX - 8, 182, 126, 126, COLOR.BLACK, COLOR.BLACK)
    local m = SHAPES[next_piece]
    local color = COLORS[next_piece]
    local pw = #m * CELL
    local ph = #m * CELL
    local ox = (HX - 10) + (130 - pw) / 2
    local oy = 180 + (130 - ph) / 2
    for r = 1, #m do
        for c = 1, #m[r] do
            if m[r][c] == 1 then
                draw_block(ox + (c - 1) * CELL, oy + (r - 1) * CELL, color)
            end
        end
    end

    display.print("LINES", HX, 345, FONT.MED, COLOR.YELLOW)
    display.print(tostring(lines), HX, 375, FONT.MED, COLOR.WHITE)
    display.print("LEVEL", HX + 130, 345, FONT.MED, COLOR.YELLOW)
    display.print(tostring(level), HX + 130, 375, FONT.MED, COLOR.WHITE)
end

function draw_controls()
    display.print("Up=Rotate Down=Drop Left/Right=Move SET=Exit", 60, 452, FONT.SMALL, COLOR.gray(80))
end

function draw_start_overlay()
    display.rect(180, 150, 360, 170, COLOR.WHITE)
    display.rect(182, 152, 356, 166, COLOR.BLACK, COLOR.BLACK)
    display.print("TETRIS", 300, 180, FONT.LARGE, COLOR.YELLOW)
    display.print("Up = Start", 300, 230, FONT.MED, COLOR.WHITE)
    display.print("SET = Exit", 300, 265, FONT.MED, COLOR.WHITE)
end

function draw_over_overlay()
    display.rect(200, 180, 320, 110, COLOR.WHITE)
    display.rect(202, 182, 316, 106, COLOR.BLACK, COLOR.BLACK)
    display.print("GAME OVER", 270, 200, FONT.LARGE, COLOR.WHITE)
    display.print("Score:" .. score, 300, 240, FONT.MED, COLOR.YELLOW)
    display.print("Up=Restart SET=Exit", 250, 270, FONT.SMALL, COLOR.WHITE)
end

function draw_scene()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    if state == "start" then
        draw_board_border()
        draw_start_overlay()
    else
        display.print("TETRIS", HX, 40, FONT.LARGE, COLOR.YELLOW)
        draw_board()
        if state == "play" and cur then
            draw_piece_at(cur.m, cur.x, cur.y, COLORS[cur.type])
        end
        draw_hud()
        draw_controls()
        if state == "over" then
            draw_over_overlay()
        end
    end
end

function main()
    keys:start()
    menu.block(true)
    sleep(0.5)
    display.clear()

    state = "start"
    scene_dirty = true
    timer = 0

    while menu.visible do
        local k = keys:getkey()

        if state == "start" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                reset_game()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        elseif state == "play" then
            if k == KEY.LEFT or k == KEY.WHEEL_LEFT then
                if move_left() then scene_dirty = true end
            elseif k == KEY.RIGHT or k == KEY.WHEEL_RIGHT then
                if move_right() then scene_dirty = true end
            elseif k == KEY.UP or k == KEY.WHEEL_UP then
                if rotate_piece() then scene_dirty = true end
            elseif k == KEY.DOWN or k == KEY.WHEEL_DOWN then
                move_down()
                scene_dirty = true
                timer = 0
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end

            timer = timer + 30
            if timer >= drop_speed then
                timer = 0
                move_down()
                scene_dirty = true
            end
        elseif state == "over" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                reset_game()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        end

        if scene_dirty then
            scene_dirty = false
            draw_scene()
        end

        task.yield(30)
    end

    menu.block(false)
    keys:stop()
end

main()
