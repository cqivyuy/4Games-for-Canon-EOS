-- Flappy Bird for Magic Lantern
-- SET key = flap/fly, MENU key = exit
-- Based on the 2048 and Snake ML Lua games

require("keys")

SW = 720
SH = 480
GROUND = 40          -- ground strip height at bottom

-- Bird
bird_x = 160
bird_y = 240
bird_size = 24
vy = 0
gravity = 0.55
flap_power = -8

-- Pipes
pipes = {}
pipe_w = 60
gap_h = 140
pipe_speed = 3
spawn_dist = 240

score = 0
high_score = 0
state = "start"      -- start | play | over

function reset()
    bird_y = 240
    vy = 0
    pipes = {}
    score = 0
    state = "start"
end

function flap()
    vy = flap_power
end

function add_pipe()
    local gap_y = math.random(100, SH - GROUND - 100)
    table.insert(pipes, { x = SW + pipe_w, gap_y = gap_y, scored = false })
end

function draw_background()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    -- ground
    display.rect(0, SH - GROUND, SW, GROUND, COLOR.gray(40), COLOR.gray(40))
    display.rect(0, SH - GROUND, SW, 4, COLOR.gray(70), COLOR.gray(70))
end

function draw_bird()
    local x = bird_x - bird_size / 2
    local y = bird_y - bird_size / 2
    display.rect(x, y, bird_size, bird_size, COLOR.YELLOW, COLOR.YELLOW)
    -- eye
    display.rect(x + bird_size - 10, y + 5, 5, 5, COLOR.BLACK, COLOR.BLACK)
    -- wing
    display.rect(x + 3, y + bird_size - 8, bird_size - 6, 4, COLOR.ORANGE, COLOR.ORANGE)
end

function draw_pipes()
    for _, p in ipairs(pipes) do
        local top_h = p.gap_y - gap_h / 2
        local bottom_y = p.gap_y + gap_h / 2
        -- top pipe body
        display.rect(p.x, 0, pipe_w, top_h, COLOR.gray(60), COLOR.gray(60))
        -- top pipe cap
        display.rect(p.x - 4, top_h - 20, pipe_w + 8, 20, COLOR.gray(70), COLOR.gray(70))
        -- bottom pipe body
        display.rect(p.x, bottom_y, pipe_w, SH - GROUND - bottom_y, COLOR.gray(60), COLOR.gray(60))
        -- bottom pipe cap
        display.rect(p.x - 4, bottom_y, pipe_w + 8, 20, COLOR.gray(70), COLOR.gray(70))
    end
end

function draw_score()
    display.print("SCORE:" .. score, 10, 10, FONT.MED, COLOR.WHITE)
    display.print("BEST:" .. high_score, SW - 160, 10, FONT.MED, COLOR.YELLOW)
end

function check_collision()
    local floor_y = SH - GROUND
    if bird_y - bird_size / 2 < 0 then return true end
    if bird_y + bird_size / 2 > floor_y then return true end
    for _, p in ipairs(pipes) do
        local left = p.x
        local right = p.x + pipe_w
        if bird_x + bird_size / 2 > left and bird_x - bird_size / 2 < right then
            local gap_top = p.gap_y - gap_h / 2
            local gap_bottom = p.gap_y + gap_h / 2
            if bird_y - bird_size / 2 < gap_top or bird_y + bird_size / 2 > gap_bottom then
                return true
            end
        end
    end
    return false
end

function update()
    vy = vy + gravity
    if vy > 10 then vy = 10 end
    bird_y = bird_y + vy

    for _, p in ipairs(pipes) do
        p.x = p.x - pipe_speed
    end
    while #pipes > 0 and pipes[1].x + pipe_w < 0 do
        table.remove(pipes, 1)
    end
    if #pipes == 0 or pipes[#pipes].x < SW - spawn_dist then
        add_pipe()
    end
    for _, p in ipairs(pipes) do
        if not p.scored and p.x + pipe_w < bird_x then
            p.scored = true
            score = score + 1
        end
    end

    if check_collision() then
        state = "over"
        if score > high_score then high_score = score end
    end
end

function draw_start()
    display.rect(0, 0, SW, SH, COLOR.BLACK, COLOR.BLACK)
    display.rect(0, SH - GROUND, SW, GROUND, COLOR.gray(40), COLOR.gray(40))
    display.rect(0, SH - GROUND, SW, 4, COLOR.gray(70), COLOR.gray(70))
    draw_bird()
    display.print("FLAPPY BIRD", 230, 120, FONT.LARGE, COLOR.YELLOW)
    display.print("SET = Fly", 300, 190, FONT.MED, COLOR.WHITE)
    display.print("MENU = Exit", 290, 230, FONT.MED, COLOR.WHITE)
end

function draw_over()
    display.rect(180, 170, 360, 130, COLOR.BLACK, COLOR.BLACK)
    display.rect(180, 170, 360, 130, COLOR.WHITE)
    display.rect(182, 172, 356, 126, COLOR.BLACK, COLOR.BLACK)
    display.print("GAME OVER", 280, 190, FONT.LARGE, COLOR.WHITE)
    display.print("Score:" .. score, 300, 230, FONT.MED, COLOR.YELLOW)
    display.print("SET=Restart  MENU=Exit", 270, 265, FONT.SMALL, COLOR.WHITE)
end

function draw()
    if state == "start" then
        draw_start()
    elseif state == "play" then
        draw_background()
        draw_pipes()
        draw_bird()
        draw_score()
    elseif state == "over" then
        draw_background()
        draw_pipes()
        draw_bird()
        draw_score()
        draw_over()
    end
end

function main()
    reset()
    keys:start()
    menu.block(true)
    sleep(0.5)
    display.clear()

    while menu.visible do
        local k = keys:getkey()

        if state == "start" then
            if k == KEY.SET then
                state = "play"
                flap()
            elseif k == KEY.MENU then
                break
            end
        elseif state == "play" then
            if k == KEY.SET then
                flap()
            elseif k == KEY.MENU then
                break
            end
            update()
        elseif state == "over" then
            if k == KEY.SET then
                reset()
            elseif k == KEY.MENU then
                break
            end
        end

        draw()
        task.yield(30)
    end

    menu.block(false)
    keys:stop()
end

main()
