local modifiers=require('game.modifiers')
local M={}
local BASE={damage='damage_bonus',haste='haste',armor='armor',speed='speed',max_hp='max_hp'}

function M.new(c)
  return {x=0,y=0,hp=c.hp,max_hp=c.hp,speed=c.speed,xp=0,level=1,damage_bonus=0,haste=0,armor=0,mods=modifiers.new()}
end

function M.stat(p,name)
  local field=BASE[name]
  if not field then error('unknown player stat: '..tostring(name)) end
  if not p.mods then p.mods=modifiers.new() end
  return modifiers.value(p[field],p.mods,name,p)
end

function M.move(p,x,y,dt,bound)
  local length=math.sqrt(x*x+y*y); if length>1 then x,y=x/length,y/length end
  local speed=M.stat(p,'speed')
  p.x=math.max(-bound,math.min(bound,p.x+x*speed*dt)); p.y=math.max(-bound,math.min(bound,p.y+y*speed*dt))
end

function M.hurt(p,damage)
  local armor=M.stat(p,'armor')
  p.hp=math.max(0,p.hp-math.max(1,damage-armor))
end

return M
