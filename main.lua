-- TODO: Refactor
-- 1. [ ] Move vectors logic to module
-- 2. [ ] Move update logic to module
-- 3. [ ] Move draw logic to module
-- 4. [ ] Move event handlers logic to module

local SCREEN_WIDTH = 800
local SCREEN_HEIGHT = 600
local SHIP_WIDTH = 50
local SHIP_HEIGHT = 35
local ENEMY_SCALE = 0.7
local SPEED = 200
local CROSS_SIZE = 15
local SPAWN_INTERVAL_IN_SEC = 1
local MAX_HITS = 4
local WHITE_COLOR = { 1, 1, 1 }
local WATERMELON_COLOR = { 239/255, 48/255, 84/255 }
local PLUM_COLOR = { 239/255, 159/255, 218/255 }
local CELADON_COLOR = { 154/255, 239/255, 175/255 }

---@class Thing
---@field x number
---@field y number
---@field width number
---@field height number
---
---@class Cross: Thing

---@class Directable: Thing
---@field direction_x number
---@field direction_y number

---@class Enemy: Directable
---@class Shot: Directable

---@class Gun
---@field type string
---@field bullet_size number
---@field bullet_speed number

---@class Player: Thing
---@field gun Gun
---@field score number
---@field hits number
---@field hit_recently boolean
---@field hit_timer number
---@field shield_time number

---@class Game
---@field state "run" | "over"

---@type Enemy[]
local enemies = {}
---@type Shot[]
local shots = {}

---@type Player

local player = {
  x = SCREEN_WIDTH/2 - SHIP_WIDTH * 0.5,
  y = SCREEN_HEIGHT - SHIP_HEIGHT,
  width = SHIP_WIDTH,
  height = SHIP_HEIGHT,
  gun = {
    type = "pistol",
    bullet_size = 6,
    bullet_speed = 500,
  },
  score = 0,
  hits = 0,
  hit_recently = false,
  hit_timer = 0,
  shield_time = 1,
}

---@type Cross
local cross = {
  x = 0,
  y = 0,
  width = CROSS_SIZE,
  height = CROSS_SIZE,
}

---@type Game
local game = {
  state = "run"
}

local images = {}

local spawn_timer = 0

---@param a Thing
---@param b Thing
---@return boolean
local function get_is_collide(a, b)
  return a.x < b.x + b.width
    and a.x + a.width > b.x
    and a.y < b.y + b.height
    and a.y + a.height > b.y
end

---@param a Thing
---@param b Thing
---@return number, number
local function get_direction_vector(a, b)
  local a_center_x = a.width * 0.5 + a.x
  local a_center_y = a.height * 0.5 + a.y
  local b_center_x = b.width * 0.5 + b.x
  local b_center_y = b.height * 0.5 + b.y

  return b_center_x - a_center_x,
    b_center_y - a_center_y
end

---@param x number
---@param y number
---@return number
local function get_vector_length(x, y)
  return math.sqrt(x * x + y * y)
end

---@param x number
---@param y number
---@param ln number
---@return number, number
local function get_normalized_direction_vector(x, y, ln)
  if ln == 0 then
    return 0, 0
  end

  return x/ln, y/ln
end

---@param to Thing
---@param from Directable
local function direct_to(to, from)
  local dir_v_x, dir_v_y = get_direction_vector(from, to)
  local dir_v_ln = get_vector_length(dir_v_x, dir_v_y)

  dir_v_x, dir_v_y = get_normalized_direction_vector(
    dir_v_x,
    dir_v_y,
    dir_v_ln
  )

  from.direction_x = dir_v_x
  from.direction_y = dir_v_y
end

---@param thing Directable
---@param speed number
---@param dt number
local function move(thing, speed, dt)
  thing.x = thing.x + thing.direction_x * speed * dt
  thing.y = thing.y + thing.direction_y * speed * dt
end

local function create_enemy()
  ---@type Enemy
  local enemy = {
    x = love.math.random(0, SCREEN_WIDTH),
    y = 0,
    width = SHIP_WIDTH * ENEMY_SCALE,
    height = SHIP_HEIGHT * ENEMY_SCALE,
    direction_x = 0,
    direction_y = 0,
  }

  direct_to(player, enemy)
  table.insert(enemies, enemy)
end

---@param x number
---@param y number
local function create_shot(x, y)
  ---@type Shot
  local shot = {
    x = player.x + player.width/2 - player.gun.bullet_size/2,
    y = player.y - 3,
    width = player.gun.bullet_size,
    height = player.gun.bullet_size,
    direction_x = 0,
    direction_y = 0,
  }

  direct_to({
    x = x,
    y = y,
    width = player.gun.bullet_size,
    height = player.gun.bullet_size,
  }, shot)

  table.insert(shots, shot)
end

---@param x number
---@param y number
---@param button number
local function handle_mousepressed(x, y, button)
  if game.state == "over" then
    enemies = {}
    shots = {}
    player.hits = 0
    player.hit_recently = false
    player.hit_timer = 0
    game.state = "run"

    return
  end

  if button == 1 then
    create_shot(x, y)
  end
end

---@param dt number
local function handle_keypressed(dt)
  if love.keyboard.isDown("w") then
    player.y = math.max(player.y - SPEED * dt, 0)
  end

  if love.keyboard.isDown("a") then
    player.x = math.max(player.x - SPEED * dt, 0)
  end

  if love.keyboard.isDown("s") then
    player.y = math.min(player.y + SPEED * dt, SCREEN_HEIGHT - SHIP_HEIGHT)
  end

  if love.keyboard.isDown("d") then
    player.x = math.min(player.x + SPEED * dt, SCREEN_WIDTH - SHIP_WIDTH)
  end
end

function love.load()
  love.graphics.setNewFont(12)
  love.graphics.setBackgroundColor(0.47, 0.72, 0.88)
  love.mouse.setVisible(false)

  images.space = love.graphics.newImage("assets/Space.png")
  images.heart = love.graphics.newImage("assets/Heart.png")
end

function love.update(dt)
  if game.state == "over" then
    return
  end

  handle_keypressed(dt)

  local m_x, m_y = love.mouse.getPosition()

  cross.x = m_x - CROSS_SIZE/2
  cross.y = m_y - CROSS_SIZE/2

  for enemy_i, enemy in ipairs(enemies) do
    direct_to(player, enemy)
    move(enemy, SPEED, dt)

    if get_is_collide(player, enemy) then
      if not player.hit_recently then
        player.hits = player.hits + 1
        player.hit_recently = true
      end
      table.remove(enemies, enemy_i)
    end
  end

  for shot_i, shot in ipairs(shots) do
    move(shot, player.gun.bullet_speed, dt)

    if shot.x > SCREEN_WIDTH or shot.x < 0 or shot.y > SCREEN_HEIGHT or shot.y < 0 then
      table.remove(shots, shot_i)
      goto continue
    end

    -- Iterate from the end of the array
    for enemy_i = #enemies, 1, -1 do
      local enemy = enemies[enemy_i]

      if get_is_collide(shot, enemy) then
        player.score = player.score + 1
        table.remove(enemies, enemy_i)
        table.remove(shots, shot_i)
      end
    end
    ::continue::
  end

  spawn_timer = spawn_timer + dt

  if player.hit_recently then
    player.hit_timer = player.hit_timer + dt

    if player.hit_timer >= player.shield_time then
      player.hit_recently = false
      player.hit_timer = 0
    end
  end

  if spawn_timer >= SPAWN_INTERVAL_IN_SEC then
    create_enemy()
    spawn_timer = spawn_timer - SPAWN_INTERVAL_IN_SEC
  end

  if player.hits >= MAX_HITS then
    game.state = "over"
  end
end

function love.mousepressed(x, y, button)
  handle_mousepressed(x, y, button)
end

function love.draw()
  love.graphics.draw(images.space, 0, 0, 0, SCREEN_WIDTH/images.space:getWidth(), SCREEN_HEIGHT/images.space:getHeight())

  for i=player.hits, MAX_HITS-1 do
    love.graphics.draw(images.heart, 60 - (i*15), 10, 0, 0.25, 0.2)
  end

  local delta = love.timer.getAverageDelta()
  -- Display the frame time in milliseconds for convenience.
  -- A lower frame time means more frames per second.
  love.graphics.print(string.format("Average frame time: %.3f ms", 1000 * delta), 10, 40)
  love.graphics.print(string.format("Time in seconds: %.1f s", love.timer.getTime()), 10, 70)

  if game.state == "over" then
    love.graphics.print("GAME OVER", SCREEN_WIDTH/2 - 25, SCREEN_HEIGHT/2 - 10)
  else
    if player.hit_recently then
      love.graphics.setColor(WATERMELON_COLOR)
    else
      love.graphics.setColor(PLUM_COLOR)
    end
    love.graphics.rectangle("fill", player.x, player.y, player.width, player.height)

    love.graphics.setColor(CELADON_COLOR)
    for _, enemy in ipairs(enemies) do
      love.graphics.rectangle("line", enemy.x, enemy.y, enemy.width, enemy.height)
    end

    love.graphics.setColor(PLUM_COLOR)
    for _, shot in ipairs(shots) do
      love.graphics.rectangle("fill", shot.x, shot.y, shot.width, shot.height)
    end

    love.graphics.setColor(WHITE_COLOR)
    love.graphics.rectangle("fill", cross.x, cross.y, cross.width, cross.height)
  end
end
