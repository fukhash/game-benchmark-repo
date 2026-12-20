local config=require('game.config'); local player=require('game.player'); local enemies=require('game.enemies'); local combat=require('game.combat'); local events=require('game.events'); local rng=require('game.rng'); local M={}
local function copy(t) local r={}; for k,v in pairs(t) do r[k]=type(v)=='table' and copy(v) or v end; return r end
function M.new(seed,choose)
 local c=copy(config); return {config=c,player=player.new(c.player),random=rng.new(seed),bus=events.new(),enemies={},time=0,next_id=0,kills=0,weapon_timer=0,spawn_timer=0,boss_spawned=false,boss_defeated=false,status='running',choose=choose or function(s) return ({'damage','haste','health','armor'})[(s.player.level-2)%4+1] end}
end
function M.step(s,x,y)
 if s.status~='running' then return end
 local dt=s.config.dt; s.time=s.time+dt; player.move(s.player,x or 0,y or 0,dt,s.config.arena)
 s.spawn_timer=s.spawn_timer-dt
 if s.spawn_timer<=0 and s.time<s.config.duration then enemies.spawn(s,false); s.spawn_timer=s.spawn_timer+math.max(0.5,s.config.spawn_interval-s.time/600) end
 if not s.boss_spawned and s.time>=s.config.duration-60 then enemies.spawn(s,true); s.boss_spawned=true end
 combat.update(s,dt); enemies.update(s,dt)
 if s.player.hp<=0 then s.status='defeat' elseif s.time>=s.config.duration then s.status=s.boss_defeated and 'victory' or 'timeout' end
end
return M
