local modifiers=require('game.modifiers')
local events=require('game.events')
local player=require('game.player')
local M={}

function M.new(def)
  return {
    name=def.name,kind=def.kind,damage=def.damage,interval=def.interval,
    range=def.range,radius=def.radius or 0,timer=0,mods=modifiers.new(),
  }
end

function M.damage(s,w)
  local base=w.damage+player.stat(s.player,'damage')
  return modifiers.value(base,w.mods,'damage',s.player)
end

function M.cooldown(s,w)
  local haste=player.stat(s.player,'haste')
  local base=w.interval/(1+haste)
  return modifiers.value(base,w.mods,'cooldown',s.player)
end

function M.find_target(s,w)
  local p=s.player
  local best,target=nil,nil
  local range2=w.range*w.range
  for i=1,#s.enemies do
    local e=s.enemies[i]
    if e.hp>0 then
      local dx,dy=e.x-p.x,e.y-p.y
      local d=dx*dx+dy*dy
      if d<=range2 and (not target or d<best or (d==best and e.id<target.id)) then
        target=e; best=d
      end
    end
  end
  return target
end

function M.update(s,dt,hit)
  local list=s.weapons or {}
  for i=1,#list do
    local w=list[i]
    w.timer=math.max(0,w.timer-dt)
    if w.timer<=0 then
      local target=M.find_target(s,w)
      if target then
        if w.kind=='projectile' then
          hit(s,target,M.damage(s,w))
        elseif w.kind=='area' then
          local amount=M.damage(s,w)
          local r2=w.radius*w.radius
          local victims={}
          for j=1,#s.enemies do
            local e=s.enemies[j]
            if e.hp>0 then
              local dx,dy=e.x-target.x,e.y-target.y
              if e==target or dx*dx+dy*dy<=r2 then victims[#victims+1]=e end
            end
          end
          for j=1,#victims do hit(s,victims[j],amount) end
        else
          error('unknown weapon kind: '..tostring(w.kind))
        end
        events.emit(s.bus,'shot',target.id)
        events.emit(s.bus,'weapon_fired',{weapon=w.name,target=target.id})
        w.timer=M.cooldown(s,w)
      end
    end
  end
end

return M
