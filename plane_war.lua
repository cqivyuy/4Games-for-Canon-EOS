-- Plane War for Magic Lantern
-- Player plane moves left/right only, auto-fires bullets upward.
-- Enemies spawn every 3-10s, strafe left/right and shoot downward.
-- Control: joystick / dial / main dial (LEFT/RIGHT or WHEEL_LEFT/RIGHT).
-- SET key = exit.

require("keys")

SW = 720
SH = 480

-- Player
player_x = 360
player_y = 400
player_hw = 18
player_hh = 14
move_speed = 10

-- Entities
bullets = {}        -- player bullets {x, y}
enemies = {}        -- {x, y, vx, fire}
enemy_bullets = {}  -- {x, y}

hp = 3
kills = 0
state = "start"

-- Timing (in ticks; one tick ~= 30ms)
fire_timer = 0
spawn_timer = 0
FIRE_TICKS = 8               -- auto-fire interval (~240ms)
PLAYER_BULLET_SPEED = 12

function upgrade()
    return math.min(4, math.floor(kills / 10))
end

function bullet_cols()
    return 1 + upgrade()
end

function enemy_bullet_speed()
    return 4 + upgrade()
end

function reset_game()
    player_x = 360
    bullets = {}
    enemies = {}
    enemy_bullets = {}
    hp = 3
    kills = 0
    fire_timer = 0
    spawn_timer = math.random(100, 333)
    state = "play"
end

function fire_player()
    local cols = bullet_cols()
    local spacing = 14
    for i = 0, cols - 1 do
        local off = (i - (cols - 1) / 2) * spacing
        table.insert(bullets, { x = player_x + off, y = player_y - 18 })
    end
end

function spawn_enemy()
    local dir = (math.random(0, 1) == 0) and -1 or 1
    local e = {
        x = math.random(40, SW - 40),
        y = math.random(50, 200),
        vx = dir * math.random(1, 3),
        fire = math.random(33, 100)
    }
    table.insert(enemies, e)
end

function update_enemies()
    for _, e in ipairs(enemies) do
        e.x = e.x + e.vx
        if e.x < 30 then e.x = 30; e.vx = -e.vx end
        if e.x > SW - 30 then e.x = SW - 30; e.vx = -e.vx end
        e.fire = e.fire - 1
        if e.fire <= 0 then
            table.insert(enemy_bullets, { x = e.x, y = e.y + 16 })
            e.fire = math.random(33, 100)
        end
    end
end

function update_bullets()
    for i = #bullets, 1, -1 do
        bullets[i].y = bullets[i].y - PLAYER_BULLET_SPEED
        if bullets[i].y < -10 then
            table.remove(bullets, i)
        end
    end
    local es = enemy_bullet_speed()
    for i = #enemy_bullets, 1, -1 do
        enemy_bullets[i].y = enemy_bullets[i].y + es
        if enemy_bullets[i].y > SH + 10 then
            table.remove(enemy_bullets, i)
        end
    end
end

function rects_hit(ax, ay, ahw, ahh, bx, by, bhw, bhh)
    return math.abs(ax - bx) < ahw + bhw and math.abs(ay - by) < ahh + bhh
end

function check_collisions()
    -- player bullets vs enemies
    local i = #bullets
    while i >= 1 do
        local b = bullets[i]
        local hit = false
        for j = #enemies, 1, -1 do
            local e = enemies[j]
            if rects_hit(b.x, b.y, 2, 7, e.x, e.y, 18, 14) then
                table.remove(enemies, j)
                hit = true
                break
            end
        end
        if hit then
            table.remove(bullets, i)
            kills = kills + 1
        end
        i = i - 1
    end

    -- enemy bullets vs player
    for i = #enemy_bullets, 1, -1 do
        local b = enemy_bullets[i]
        if rects_hit(b.x, b.y, 2, 5, player_x, player_y, player_hw, player_hh) then
            table.remove(enemy_bullets, i)
            hp = hp - 1
            if hp <= 0 then
                hp = 0
                state = "over"
            end
        end
    end
end

-- Drawing

function draw_plane(x, y, color, nose_up)
    display.rect(x - 20, y - 3, 40, 7, COLOR.BLACK, color)   -- wings
    display.rect(x - 6, y - 12, 12, 20, COLOR.BLACK, color)  -- body
    if nose_up then
        display.rect(x - 3, y - 16, 6, 5, COLOR.BLACK, color) -- nose
    else
        display.rect(x - 3, y + 13, 6, 5, COLOR.BLACK, color) -- nose down
    end
end

function draw_player_plane()
    draw_plane(player_x, player_y, COLOR.YELLOW, true)
end

function draw_enemies()
    for _, e in ipairs(enemies) do
        draw_plane(e.x, e.y, COLOR.ORANGE, false)
    end
end

function draw_bullets()
    for _, b in ipairs(bullets) do
        display.rect(b.x - 2, b.y - 7, 4, 14, COLOR.WHITE, COLOR.WHITE)
    end
    for _, b in ipairs(enemy_bullets) do
        display.rect(b.x - 2, b.y - 5, 4, 10, COLOR.ORANGE, COLOR.ORANGE)
    end
end

function draw_hud()
    display.print("HP", 20, 6, FONT.MED, COLOR.WHITE)
    for i = 1, 3 do
        local hx = 20 + (i - 1) * 26
        if i <= hp then
            display.rect(hx, 8, 18, 18, COLOR.BLACK, COLOR.YELLOW)
        else
            display.rect(hx, 8, 18, 18, COLOR.gray(40), COLOR.gray(40))
        end
    end
    display.print("KILLS:" .. kills, 160, 8, FONT.MED, COLOR.WHITE)
    display.print("POWER:" .. bullet_cols(), 360, 8, FONT.MED, COLOR.YELLOW)
    display.print("SET=Exit", 650, 8, FONT.SMALL, COLOR.gray(80))
    display.print("Joystick/MainWheel/Dial=Move  SET=Exit", 140, 460, FONT.SMALL, COLOR.gray(80))
end

function draw_scene()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    draw_hud()
    draw_player_plane()
    draw_enemies()
    draw_bullets()
end

function draw_start()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    display.rect(200, 150, 320, 170, COLOR.WHITE)
    display.rect(202, 152, 316, 166, COLOR.BLACK, COLOR.BLACK)
    display.print("PLANE WAR", 260, 180, FONT.LARGE, COLOR.YELLOW)
    display.print("Up = Start", 300, 230, FONT.MED, COLOR.WHITE)
    display.print("SET = Exit", 300, 265, FONT.MED, COLOR.WHITE)
    display.print("Move: Joystick / MainWheel / Dial", 190, 340, FONT.MED, COLOR.gray(80))
end

function draw_over()
    display.rect(200, 170, 320, 130, COLOR.WHITE)
    display.rect(202, 172, 316, 126, COLOR.BLACK, COLOR.BLACK)
    display.print("GAME OVER", 270, 190, FONT.LARGE, COLOR.WHITE)
    display.print("Kills:" .. kills, 300, 230, FONT.MED, COLOR.YELLOW)
    display.print("Up=Restart SET=Exit", 250, 260, FONT.SMALL, COLOR.WHITE)
end

function main()
    keys:start()
    menu.block(true)
    sleep(0.5)
    display.clear()

    state = "start"

    while menu.visible do
        local k = keys:getkey()

        if state == "start" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                reset_game()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        elseif state == "play" then
            -- joystick (LEFT/RIGHT), shutter dial (WHEEL_LEFT/RIGHT), main dial (WHEEL_UP/DOWN)
            if k == KEY.LEFT or k == KEY.WHEEL_LEFT or k == KEY.WHEEL_UP then
                player_x = player_x - move_speed
            elseif k == KEY.RIGHT or k == KEY.WHEEL_RIGHT or k == KEY.WHEEL_DOWN then
                player_x = player_x + move_speed
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
            if player_x < 20 then player_x = 20 end
            if player_x > SW - 20 then player_x = SW - 20 end

            -- auto fire
            fire_timer = fire_timer - 1
            if fire_timer <= 0 then
                fire_player()
                fire_timer = FIRE_TICKS
            end

            -- spawn enemies (3-10s, max 5 on screen)
            spawn_timer = spawn_timer - 1
            if spawn_timer <= 0 then
                if #enemies < 5 then
                    spawn_enemy()
                end
                spawn_timer = math.random(100, 333)
            end

            update_enemies()
            update_bullets()
            check_collisions()
        elseif state == "over" then
            if k == KEY.UP or k == KEY.WHEEL_UP then
                reset_game()
            elseif k == KEY.SET or k == KEY.MENU then
                break
            end
        end

        if state == "start" then
            draw_start()
        elseif state == "play" then
            draw_scene()
        else
            draw_scene()
            draw_over()
        end

        task.yield(30)
    end

    menu.block(false)
    keys:stop()
end

main()
