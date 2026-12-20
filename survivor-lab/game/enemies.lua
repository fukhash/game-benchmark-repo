local M={}
function M.spawn(s,boss)
 local angle=s.random()*2*math.pi; local c=s.config.enemy; local scale=1+math.floor(s.time/60)*0.12
 s.next_id=s.next_id+1
 local e={id=s.next_id,x=math.cos(angle)*s.config.arena,y=math.sin(angle)*s.config.arena,hp=c.hp*scale*(boss and 15 or 1),speed=c.speed*(boss and 0.8 or 1),damage=c.damage*(boss and 3 or 1),xp=c.xp*(boss and 10 or 1),cooldown=0,boss=boss or false}
 s.enemies[#s.enemies+1]=e; return e
end
function M.update(s,dt)
 local p=s.player
 for _,e in ipairs(s.enemies) do
  local dx,dy=p.x-e.x,p.y-e.y; local d=math.sqrt(dx*dx+dy*dy)
  if d>1 then local step=math.min(d-1,e.speed*dt); e.x=e.x+dx/d*step; e.y=e.y+dy/d*step end
  e.cooldown=math.max(0,e.cooldown-dt)
  if d<=1.01 and e.cooldown<=0 then require('game.player').hurt(p,e.damage); e.cooldown=1 end
 end
end
return M
