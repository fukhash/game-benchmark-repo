local events=require('game.events'); local progression=require('game.progression'); local M={}
function M.update(s,dt)
 s.weapon_timer=math.max(0,s.weapon_timer-dt); if s.weapon_timer>0 then return end
 local p,c=s.player,s.config.weapon; local target,best=nil,c.range*c.range
 for _,e in ipairs(s.enemies) do local d=(e.x-p.x)^2+(e.y-p.y)^2; if d<=best and (not target or d<best or e.id<target.id) then target,best=e,d end end
 if not target then return end
 target.hp=target.hp-c.damage-p.damage_bonus; s.weapon_timer=c.interval/(1+p.haste); events.emit(s.bus,'shot',target.id)
 if target.hp<=0 then
  for i,e in ipairs(s.enemies) do if e==target then table.remove(s.enemies,i); break end end
  s.kills=s.kills+1; if target.boss then s.boss_defeated=true end
  events.emit(s.bus,'kill',target.id); progression.gain(s,target.xp)
 end
end
return M
