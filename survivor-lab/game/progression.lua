local events=require('game.events'); local player=require('game.player'); local M={}
function M.threshold(s) return s.config.xp_base+6*(s.player.level-1) end
function M.upgrade(s,choice)
 local p=s.player
 if choice=='damage' then p.damage_bonus=p.damage_bonus+5
 elseif choice=='haste' then p.haste=p.haste+0.15
 elseif choice=='health' then p.max_hp=p.max_hp+15; p.hp=math.min(player.stat(p,'max_hp'),p.hp+25)
 elseif choice=='armor' then p.armor=p.armor+1
 else error('unknown upgrade') end
 events.emit(s.bus,'upgrade',choice)
end
function M.gain(s,xp)
 local p=s.player; p.xp=p.xp+xp
 while p.xp>=M.threshold(s) do
  p.xp=p.xp-M.threshold(s); p.level=p.level+1
  M.upgrade(s,s.choose(s)); events.emit(s.bus,'level',p.level)
 end
end
return M
