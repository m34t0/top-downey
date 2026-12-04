local SHIP_WIDTH = 50
local SHIP_HEIGHT = 35
local ENEMY_SCALE = 0.7
local SPEED = 200
local CROSS_SIZE = 15
local SPAWN_INTERVAL_IN_SEC = 1
local WHITE_COLOR = { 1, 1, 1 }
local WATERMELON_COLOR = { 239/255, 48/255, 84/255 }
local DARK_SLATE_GREY_COLOR = { 37/255, 68/255, 65/255 }

---@class Thing
---@field x number
---@field y number
---@field width number
---@field height number

---@class Enemy: Thing

---@class Gun
---@field type string
---@field bullet_size number
---@field bullet_speed number

---@class Cross: Thing

---@class Shot: Thing
---@field direction_x number
---@field direction_y number

---@class Player: Thing
---@field is_collide boolean
---@field gun Gun

---@type Enemy[]
local enemies = {}
---@type Shot[]
local shots = {}

---@type Player
local player = {
  x = 0,
  y = 0,
  width = SHIP_WIDTH,
  height = SHIP_HEIGHT,
  is_collide = false,
  gun = {
    type = "pistol",
    bullet_size = 6,
    bullet_speed = 500,
  },
}

---@type Cross
local cross = {
  x = 0,
  y = 0,
  width = CROSS_SIZE,
  height = CROSS_SIZE,
}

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

local function create_enemy()
  ---@type Enemy
  local enemy = {
    x = love.math.random(0, 800),
    y = 0,
    width = SHIP_WIDTH * ENEMY_SCALE,
    height = SHIP_HEIGHT * ENEMY_SCALE,
  }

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

  -- TODO: move to function and use it also in love.update for enemies
  local shot_dir_vec_x, shot_dir_vec_y = get_direction_vector(shot, {
    x = x,
    y = y,
    width = player.gun.bullet_size,
    height = player.gun.bullet_size,
  })

  local shot_dir_vec_ln = get_vector_length(shot_dir_vec_x, shot_dir_vec_y)

  shot_dir_vec_x, shot_dir_vec_y = get_normalized_direction_vector(
    shot_dir_vec_x,
    shot_dir_vec_y,
    shot_dir_vec_ln
  )

  shot.direction_x = shot_dir_vec_x * player.gun.bullet_speed
  shot.direction_y = shot_dir_vec_y * player.gun.bullet_speed

  table.insert(shots, shot)
end

function love.load()
  love.graphics.setNewFont(12)
  love.graphics.setBackgroundColor(0.47, 0.72, 0.88)
  love.mouse.setVisible(false)

  create_enemy()
  create_enemy()
  create_enemy()
end

function love.update(dt)
  local m_x, m_y = love.mouse.getPosition()

  cross.x = m_x - CROSS_SIZE/2
  cross.y = m_y - CROSS_SIZE/2

  player.x = 800/2 - SHIP_WIDTH * 0.5
  player.y = 600 - SHIP_HEIGHT * 0.5
  player.is_collide = false

  for _, enemy in ipairs(enemies) do
    local enemy_dir_vec_x, enemy_dir_vec_y = get_direction_vector(enemy, player)
    local enemy_dir_vec_ln = get_vector_length(enemy_dir_vec_x, enemy_dir_vec_y)

    enemy_dir_vec_x, enemy_dir_vec_y = get_normalized_direction_vector(
      enemy_dir_vec_x,
      enemy_dir_vec_y,
      enemy_dir_vec_ln
    )

    local enemy_x = enemy_dir_vec_x * SPEED
    local enemy_y = enemy_dir_vec_y * SPEED

    enemy.x = enemy.x + enemy_x * dt
    enemy.y = enemy.y + enemy_y * dt

    if get_is_collide(player, enemy) then
      player.is_collide = true
    end
  end

  for shot_i, shot in ipairs(shots) do
    local shot_x = shot.x + shot.direction_x * dt
    local shot_y = shot.y + shot.direction_y * dt

    shot.x = shot_x
    shot.y = shot_y

    for enemy_i = #enemies, 1, -1 do
      local enemy = enemies[enemy_i]

      if get_is_collide(shot, enemy) then
        table.remove(enemies, enemy_i)
        table.remove(shots, shot_i)
      end
    end
  end

  spawn_timer = spawn_timer + dt

  if spawn_timer >= SPAWN_INTERVAL_IN_SEC then
    create_enemy()
    spawn_timer = spawn_timer - SPAWN_INTERVAL_IN_SEC
  end
end

function love.mousepressed(x, y, button)
  if button == 1 then
    create_shot(x, y)
  end
end

function love.draw()
  local delta = love.timer.getAverageDelta()
  -- Display the frame time in milliseconds for convenience.
  -- A lower frame time means more frames per second.
  love.graphics.print(string.format("Average frame time: %.3f ms", 1000 * delta), 10, 10)
  love.graphics.print(string.format("Time in seconds: %.1f ms", love.timer.getTime()), 10, 40)

  if player.is_collide then
    love.graphics.print("collide", 10, 70)
    love.graphics.setColor(WATERMELON_COLOR)
  else
    love.graphics.print("not collide", 10, 70)
    love.graphics.setColor(DARK_SLATE_GREY_COLOR)
  end
  love.graphics.rectangle("fill", player.x, player.y, player.width, player.height)

  love.graphics.setColor(WHITE_COLOR)
  love.graphics.rectangle("fill", cross.x, cross.y, cross.width, cross.height)

  love.graphics.setColor(DARK_SLATE_GREY_COLOR)
  for _, enemy in ipairs(enemies) do
    love.graphics.rectangle("line", enemy.x, enemy.y, enemy.width, enemy.height)
  end

  love.graphics.setColor(DARK_SLATE_GREY_COLOR)
  for _, shot in ipairs(shots) do
    love.graphics.rectangle("fill", shot.x, shot.y, shot.width, shot.height)
  end
end
