-- 2D Maze for Magic Lantern
-- Randomly generated level (recursive-backtracking maze)
-- Joystick / direction keys to move, SET key to exit

require("keys")

SW = 720
SH = 480

W = 20              -- maze cells horizontally
H = 12              -- maze cells vertically
CELL = 16
grid_w = 2 * W + 1
grid_h = 2 * H + 1
BX = (SW - grid_w * CELL) / 2
BY = (SH - grid_h * CELL) / 2

maze = {}
px = 1              -- player cell col (1..W)
py = 1              -- player cell row (1..H)
level = 1
state = "start"     -- start | play | win
scene_dirty = true

function generate_maze()
    maze = {}
    for r = 1, grid_h do
        maze[r] = {}
        for c = 1, grid_w do
            maze[r][c] = 0
        end
    end

    local visited = {}
    for i = 1, H do
        visited[i] = {}
        for j = 1, W do
            visited[i][j] = false
        end
    end

    local stack = { { y = 1, x = 1 } }
    visited[1][1] = true
    maze[1][1] = 1

    local dirs = {
        { dy = -1, dx = 0 },
        { dy = 1,  dx = 0 },
        { dy = 0,  dx = -1 },
        { dy = 0,  dx = 1 }
    }

    while #stack > 0 do
        local cur = stack[#stack]
        local cy, cx = cur.y, cur.x
        local options = {}
        for _, d in ipairs(dirs) do
            local ny = cy + d.dy
            local nx = cx + d.dx
            if ny >= 1 and ny <= H and nx >= 1 and nx <= W and not visited[ny][nx] then
                table.insert(options, { dy = d.dy, dx = d.dx })
            end
        end
        if #options > 0 then
            local pick = options[math.random(1, #options)]
            local ny = cy + pick.dy
            local nx = cx + pick.dx
            -- carve the wall between current and target cell
            maze[2 * cy - 1 + pick.dy][2 * cx - 1 + pick.dx] = 1
            -- carve the target cell
            maze[2 * ny - 1][2 * nx - 1] = 1
            visited[ny][nx] = true
            table.insert(stack, { y = ny, x = nx })
        else
            table.remove(stack)
        end
    end
end

function new_level()
    generate_maze()
    px = 1
    py = 1
    state = "play"
    scene_dirty = true
end

function cell_px(cx)
    return BX + (2 * cx - 2) * CELL
end

function cell_py(cy)
    return BY + (2 * cy - 2) * CELL
end

function try_move(dy, dx)
    local ny = py + dy
    local nx = px + dx
    if ny < 1 or ny > H or nx < 1 or nx > W then
        return false
    end
    if maze[2 * py - 1 + dy][2 * px - 1 + dx] == 1 then
        py = ny
        px = nx
        return true
    end
    return false
end

function draw_walls()
    for r = 1, grid_h do
        for c = 1, grid_w do
            if maze[r][c] == 0 then
                display.rect(BX + (c - 1) * CELL, BY + (r - 1) * CELL, CELL, CELL, COLOR.gray(60), COLOR.gray(60))
            end
        end
    end
end

function draw_goal()
    display.rect(cell_px(W), cell_py(H), CELL, CELL, COLOR.WHITE, COLOR.WHITE)
end

function draw_player()
    display.rect(cell_px(px), cell_py(py), CELL, CELL, COLOR.BLACK, COLOR.YELLOW)
end

function draw_hud()
    display.print("MAZE", 32, 6, FONT.MED, COLOR.YELLOW)
    display.print("LEVEL:" .. level, 560, 6, FONT.MED, COLOR.WHITE)
    display.print("Up/Down/Left/Right=Move  SET=Exit", 120, 450, FONT.SMALL, COLOR.gray(80))
end

function draw_scene_full()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    draw_hud()
    draw_walls()
    draw_goal()
    draw_player()
end

function draw_start()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    display.rect(200, 150, 320, 170, COLOR.WHITE)
    display.rect(202, 152, 316, 166, COLOR.BLACK, COLOR.BLACK)
    display.print("MAZE", 320, 180, FONT.LARGE, COLOR.YELLOW)
    display.print("Up = Start", 300, 230, FONT.MED, COLOR.WHITE)
    display.print("SET = Exit", 300, 265, FONT.MED, COLOR.WHITE)
end

function draw_win()
    display.rect(200, 180, 320, 110, COLOR.WHITE)
    display.rect(202, 182, 316, 106, COLOR.BLACK, COLOR.BLACK)
    display.print("YOU WIN!", 290, 200, FONT.LARGE, COLOR.YELLOW)
    display.print("Up=Next  SET=Exit", 270, 250, FONT.MED, COLOR.WHITE)
end

function main()
    keys:start()
    menu.block(true)
    sleep(0.5)
    display.clear()

    state = "start"
    level = 1
    scene_dirty = true

    while menu.visible do
        local k = keys:getkey()

        if state == "start" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                new_level()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        elseif state == "play" then
            local opx, opy = px, py
            local moved = false
            if k == KEY.LEFT or k == KEY.WHEEL_LEFT then
                moved = try_move(0, -1)
            elseif k == KEY.RIGHT or k == KEY.WHEEL_RIGHT then
                moved = try_move(0, 1)
            elseif k == KEY.UP or k == KEY.WHEEL_UP then
                moved = try_move(-1, 0)
            elseif k == KEY.DOWN or k == KEY.WHEEL_DOWN then
                moved = try_move(1, 0)
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end

            if moved then
                -- erase old player cell (reveals the corridor), draw new one
                display.rect(cell_px(opx), cell_py(opy), CELL, CELL, COLOR.BLACK, COLOR.BLACK)
                draw_player()
                if px == W and py == H then
                    state = "win"
                    scene_dirty = true
                end
            end
        elseif state == "win" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                level = level + 1
                new_level()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        end

        if scene_dirty then
            scene_dirty = false
            if state == "start" then
                draw_start()
            elseif state == "play" then
                draw_scene_full()
            elseif state == "win" then
                draw_scene_full()
                draw_win()
            end
        end

        task.yield(30)
    end

    menu.block(false)
    keys:stop()
end

main()
