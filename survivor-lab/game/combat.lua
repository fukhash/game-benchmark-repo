local events=require('game.events')
local progression=require('game.progression')
local weapons=require('game.weapons')
local modifiers=require('game.modifiers')
local M={}

function M.hit(s,e,raw)
  local amount=raw
  if e.mods then amount=modifiers.value(raw,e.mods,'damage_taken',e) end
  e.hp=e.hp-amount
end

function M.fire(s,dt)
  weapons.update(s,dt,M.hit)
end

function M.resolve_deaths(s)
  local i=1
  while i<=#s.enemies do
    local e=s.enemies[i]
    if e.hp<=0 then
      table.remove(s.enemies,i)
      s.kills=s.kills+1
      if e.boss then s.boss_defeated=true end
      events.emit(s.bus,'kill',e.id)
      progression.gain(s,e.xp or 0)
    else
      i=i+1
    end
  end
end

function M.update(s,dt)
  M.fire(s,dt)
  M.resolve_deaths(s)
end

return M
