local sim=require('game.simulation'); local p=require('game.player'); local prog=require('game.progression'); local combat=require('game.combat'); local rng=require('game.rng'); local events=require('game.events'); local count=0
local function test(name,fn) fn(); count=count+1; print('PASS '..name) end
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
test('deterministic RNG',function() local a,b=rng.new(42),rng.new(42); for i=1,100 do eq(a(),b()) end end)
test('independent state',function() local a,b=sim.new(1),sim.new(1); a.config.enemy.hp=1; eq(b.config.enemy.hp,18) end)
test('movement bounds',function() local s=sim.new(); p.move(s.player,1,0,100,30); eq(s.player.x,30) end)
test('armor and health',function() local s=sim.new(); s.player.armor=10; p.hurt(s.player,2); eq(s.player.hp,99); p.hurt(s.player,1000); eq(s.player.hp,0) end)
test('progression carries XP',function() local s=sim.new(); prog.gain(s,31); eq(s.player.level,3); eq(s.player.xp,1); eq(s.player.damage_bonus,5) end)
test('events',function() local b=events.new(); local got=0; events.on(b,'x',function(v) got=v end); events.emit(b,'x',4); eq(got,4); eq(b.counts.x,1) end)
test('combat kill and reward',function() local s=sim.new(); s.enemies={{id=1,x=1,y=0,hp=1,xp=4}}; combat.update(s,.25); eq(#s.enemies,0); eq(s.kills,1); eq(s.player.xp,4) end)
test('terminal state immutable',function() local s=sim.new(); s.status='defeat'; sim.step(s,1,0); eq(s.time,0) end)
test('simulation reproducible',function() local a,b=sim.new(42),sim.new(42); for i=1,2400 do sim.step(a,0,0); sim.step(b,0,0) end; eq(a.status,b.status); eq(a.kills,b.kills); eq(a.player.hp,b.player.hp); assert(a.status~='running') end)

local modifiers=require('game.modifiers'); local status_effects=require('game.status_effects'); local weapons=require('game.weapons')
local function close(a,b) assert(math.abs(a-b)<1e-9,tostring(a)..' ~= '..tostring(b)) end
local function dump(v)
 local tv=type(v)
 if tv=='table' then
  local keys={}; for k in pairs(v) do keys[#keys+1]=k end
  table.sort(keys,function(a,b) local ta,tb=type(a),type(b); if ta==tb then return tostring(a)<tostring(b) end; return ta<tb end)
  local parts={}; for i=1,#keys do local k=keys[i]; parts[#parts+1]=tostring(k)..'='..dump(v[k]) end
  return '{'..table.concat(parts,',')..'}'
 elseif tv=='number' then return string.format('%.17g',v)
 elseif tv=='string' then return string.format('%q',v)
 elseif tv=='boolean' then return tostring(v)
 elseif tv=='function' then return 'fn'
 else return tostring(v) end
end

-- Ticket 1: deterministic core and fixed tick order
test('rng state read and restore',function()
 local r=rng.new(42); for i=1,7 do r() end
 local saved=rng.get_state(r); local r2=rng.new(1); rng.set_state(r2,saved)
 for i=1,20 do eq(r(),r2()) end
end)
test('event handler removal',function()
 local b=events.new(); local hits=0; local h=events.on(b,'x',function() hits=hits+1 end)
 events.off(b,'x',h); events.emit(b,'x',1); eq(hits,0); eq(events.off(b,'x',h),false)
end)
test('nested events queue and drain FIFO',function()
 local b=events.new(); local order={}
 events.on(b,'a',function() order[#order+1]='a1'; events.emit(b,'b',2); events.emit(b,'c',3); order[#order+1]='a2' end)
 events.on(b,'b',function() order[#order+1]='b' end)
 events.on(b,'c',function() order[#order+1]='c' end)
 events.emit(b,'a')
 eq(table.concat(order,','),'a1,a2,b,c'); eq(b.overflow,false); eq(#b.queue,0)
end)
test('event loop guard',function()
 local b=events.new(5); local c=0
 events.on(b,'loop',function() c=c+1; events.emit(b,'loop') end)
 events.emit(b,'loop')
 eq(b.overflow,true); eq(c,5); eq(b.counts.loop,5); eq(#b.queue,0)
end)
test('deterministic full state',function()
 local a,b=sim.new(7),sim.new(7)
 for i=1,240 do sim.step(a,math.cos(i/8),math.sin(i/8)); sim.step(b,math.cos(i/8),math.sin(i/8)) end
 eq(dump(a),dump(b))
end)
test('simulation state isolation',function()
 local a,b=sim.new(7),sim.new(7)
 for i=1,240 do sim.step(a,1,0); sim.step(b,1,0) end
 local before=dump(b)
 modifiers.add(a.player.mods,{stat='speed',kind='flat',value=1})
 a.player.hp=1; a.weapons[1].timer=99; a.config.enemy.hp=999
 if a.enemies[1] then status_effects.apply(a,a.enemies[1],'poison'); a.enemies[1].hp=1 end
 a.kills=12345
 eq(dump(b),before)
end)

-- Ticket 2: modifier engine and player stats
test('modifier calculation order',function()
 local set=modifiers.new()
 modifiers.add(set,{stat='dmg',kind='flat',value=5})
 modifiers.add(set,{stat='dmg',kind='add_pct',value=0.5})
 modifiers.add(set,{stat='dmg',kind='mul',value=2})
 modifiers.add(set,{stat='dmg',kind='mul',value=1.5})
 modifiers.add(set,{stat='other',kind='flat',value=100})
 close(modifiers.value(10,set,'dmg'),60)
 local neg=modifiers.new(); modifiers.add(neg,{stat='x',kind='flat',value=-50})
 eq(modifiers.value(3,neg,'x'),0)
end)
test('modifier conditions',function()
 local set=modifiers.new(); local ctx={active=true}
 modifiers.add(set,{stat='x',kind='flat',value=2,condition=function(c) return c.active end})
 eq(modifiers.value(3,set,'x',ctx),5)
 ctx.active=false; eq(modifiers.value(3,set,'x',ctx),3)
end)
test('modifier removal and expiry',function()
 local set=modifiers.new()
 local m1=modifiers.add(set,{stat='x',kind='flat',value=2})
 modifiers.add(set,{stat='x',kind='flat',value=4})
 eq(modifiers.value(1,set,'x'),7)
 eq(modifiers.remove(set,m1),true); eq(modifiers.value(1,set,'x'),5)
 eq(modifiers.remove(set,m1),false)
 modifiers.add(set,{stat='x',kind='flat',value=3},5)
 eq(modifiers.value(1,set,'x'),8)
 modifiers.expire(set,4.99); eq(modifiers.value(1,set,'x'),8)
 modifiers.expire(set,5); eq(modifiers.value(1,set,'x'),5)
end)
test('player stats through modifiers',function()
 local s=sim.new(); local pl=s.player
 modifiers.add(pl.mods,{stat='speed',kind='add_pct',value=-0.5})
 close(p.stat(pl,'speed'),2.5)
 p.move(pl,1,0,1,30); close(pl.x,2.5)
 modifiers.add(pl.mods,{stat='armor',kind='flat',value=3})
 p.hurt(pl,5); eq(pl.hp,98)
 modifiers.add(pl.mods,{stat='damage',kind='flat',value=4})
 local s2=sim.new(); modifiers.add(s2.player.mods,{stat='damage',kind='flat',value=4})
 s2.enemies={{id=1,x=1,y=0,hp=100,xp=4}}
 combat.update(s2,.25); close(s2.enemies[1].hp,84)
 modifiers.add(s2.player.mods,{stat='haste',kind='flat',value=1})
 close(weapons.cooldown(s2,s2.weapons[1]),0.4)
 modifiers.add(s2.weapons[1].mods,{stat='cooldown',kind='mul',value=1.5})
 close(weapons.cooldown(s2,s2.weapons[1]),0.6)
 modifiers.add(s2.player.mods,{stat='max_hp',kind='flat',value=25})
 eq(p.stat(s2.player,'max_hp'),125)
end)

-- Ticket 3: weapon core with Bolt and Blast
test('weapon instance independence',function()
 local s=sim.new(); s.weapons[2]=weapons.new(s.config.weapons.bolt)
 modifiers.add(s.weapons[1].mods,{stat='damage',kind='flat',value=100})
 close(weapons.damage(s,s.weapons[1]),112); close(weapons.damage(s,s.weapons[2]),12)
 s.weapons[1].timer=5; eq(s.weapons[2].timer,0)
 local s3,s4=sim.new(1),sim.new(1); s3.weapons[1].timer=9; eq(s4.weapons[1].timer,0)
end)
test('weapon cooldown behavior',function()
 local s=sim.new(); s.enemies={}
 combat.update(s,.25); eq(s.weapons[1].timer,0)
 s.enemies={{id=1,x=1,y=0,hp=100,xp=4}}
 combat.update(s,.25); close(s.weapons[1].timer,0.8); eq(s.enemies[1].hp,88)
 combat.update(s,.25); close(s.weapons[1].timer,0.55); eq(s.enemies[1].hp,88)
 combat.update(s,.25); combat.update(s,.25); combat.update(s,.25)
 eq(s.enemies[1].hp,76); close(s.weapons[1].timer,0.8)
end)
test('weapon targeting nearest and tie',function()
 local s=sim.new(); s.enemies={{id=1,x=5,y=0,hp=100,xp=0},{id=2,x=2,y=0,hp=100,xp=0}}
 combat.update(s,.25); eq(s.enemies[1].hp,100); eq(s.enemies[2].hp,88)
 local t=sim.new(); t.enemies={{id=7,x=3,y=0,hp=100,xp=0},{id=4,x=0,y=3,hp=100,xp=0}}
 combat.update(t,.25); eq(t.enemies[1].hp,100); eq(t.enemies[2].hp,88)
 local o=sim.new(); o.enemies={{id=1,x=9.5,y=0,hp=100,xp=0}}
 combat.update(o,.25); eq(o.enemies[1].hp,100); eq(o.weapons[1].timer,0)
end)
test('bolt hits one target only',function()
 local s=sim.new(); s.enemies={{id=1,x=1,y=0,hp=100,xp=0},{id=2,x=1.5,y=0,hp=100,xp=0}}
 combat.update(s,.25); eq(s.enemies[1].hp,88); eq(s.enemies[2].hp,100)
end)
test('blast hits target and radius',function()
 local s=sim.new(); s.weapons[1]=weapons.new(s.config.weapons.blast)
 s.enemies={{id=1,x=2,y=0,hp=100,xp=0},{id=2,x=4,y=0,hp=100,xp=0},{id=3,x=6,y=0,hp=100,xp=0},{id=4,x=2,y=3,hp=100,xp=0}}
 combat.update(s,.25)
 eq(s.enemies[1].hp,92); eq(s.enemies[2].hp,92); eq(s.enemies[3].hp,100); eq(s.enemies[4].hp,92)
end)
test('weapon damage order with vulnerability',function()
 local s=sim.new()
 modifiers.add(s.player.mods,{stat='damage',kind='flat',value=3})
 modifiers.add(s.weapons[1].mods,{stat='damage',kind='add_pct',value=0.5})
 local e={id=1,x=1,y=0,hp=100,xp=4,statuses={},mods=modifiers.new(),resist={}}
 s.enemies={e}
 status_effects.apply(s,e,'vulnerability'); status_effects.apply(s,e,'vulnerability')
 combat.update(s,.25); close(e.hp,73)
end)
test('weapons fire in acquisition order',function()
 local s=sim.new(); s.weapons[2]=weapons.new(s.config.weapons.blast)
 local names={}; events.on(s.bus,'weapon_fired',function(d) names[#names+1]=d.weapon end)
 s.enemies={{id=1,x=2,y=0,hp=1000,xp=0}}
 combat.update(s,.25); eq(table.concat(names,','),'Bolt,Blast')
end)

-- Ticket 4: status effects and resistance
test('poison ticks and expires',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4}; s.enemies={e}
 status_effects.apply(s,e,'poison'); status_effects.apply(s,e,'poison')
 eq(e.statuses.poison.stacks,2)
 for i=1,4 do status_effects.update(s,0.25) end; eq(e.hp,96)
 for i=1,12 do status_effects.update(s,0.25) end
 eq(e.hp,84); eq(e.statuses.poison,nil)
end)
test('burn ticks at half second interval',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4}; s.enemies={e}
 status_effects.apply(s,e,'burn')
 for i=1,2 do status_effects.update(s,0.25) end; close(e.hp,98.5)
 for i=1,4 do status_effects.update(s,0.25) end; close(e.hp,95.5)
 for i=1,6 do status_effects.update(s,0.25) end
 close(e.hp,91); eq(e.statuses.burn,nil)
end)
test('poison stacking limit and refresh',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4}; s.enemies={e}
 for i=1,7 do status_effects.apply(s,e,'poison') end
 eq(e.statuses.poison.stacks,5)
 for i=1,4 do status_effects.update(s,0.25) end; eq(e.hp,90)
 for i=1,8 do status_effects.update(s,0.25) end; eq(e.hp,70)
 status_effects.apply(s,e,'poison')
 eq(e.statuses.poison.stacks,5); eq(e.statuses.poison.age,0); close(e.statuses.poison.remaining,4)
 for i=1,4 do status_effects.update(s,0.25) end; eq(e.hp,60)
end)
test('slow and vulnerability use temporary modifiers',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4}; s.enemies={e}
 status_effects.apply(s,e,'slow'); status_effects.apply(s,e,'slow')
 status_effects.apply(s,e,'vulnerability'); status_effects.apply(s,e,'vulnerability')
 close(modifiers.value(1.5,e.mods,'speed',e),1.05)
 close(modifiers.value(10,e.mods,'damage_taken',e),12)
 for i=1,8 do status_effects.update(s,0.25) end
 eq(e.statuses.slow,nil); close(modifiers.value(1.5,e.mods,'speed',e),1.5)
 close(modifiers.value(10,e.mods,'damage_taken',e),12)
 for i=1,4 do status_effects.update(s,0.25) end
 eq(e.statuses.vulnerability,nil); close(modifiers.value(10,e.mods,'damage_taken',e),10)
end)
test('status resistance scales and blocks',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4,resist={poison=0.5}}; s.enemies={e}
 eq(status_effects.apply(s,e,'poison'),true)
 close(e.statuses.poison.remaining,2)
 for i=1,4 do status_effects.update(s,0.25) end; close(e.hp,99)
 local e2={id=2,x=10,y=0,hp=100,xp=4,resist={poison=0}}; s.enemies={e,e2}
 eq(status_effects.apply(s,e2,'poison'),false); eq(e2.statuses,nil)
end)
test('status expiry processing order',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=1000,xp=4}; s.enemies={e}
 local log={}; events.on(s.bus,'status_expired',function(d) log[#log+1]=d.effect end)
 status_effects.apply(s,e,'poison'); status_effects.apply(s,e,'burn')
 status_effects.apply(s,e,'slow'); status_effects.apply(s,e,'vulnerability')
 for i=1,16 do status_effects.update(s,0.25) end
 eq(table.concat(log,','),'slow,burn,vulnerability,poison')
end)
test('status effects inside a simulation step',function()
 local s=sim.new(); local e={id=1,x=5,y=0,hp=100,xp=4,statuses={},mods=modifiers.new(),resist={}}; s.enemies={e}
 status_effects.apply(s,e,'poison')
 sim.step(s,0,0); close(e.hp,88)
 sim.step(s,0,0); sim.step(s,0,0); sim.step(s,0,0); close(e.hp,86)
end)
test('dead enemies do not act',function()
 local s=sim.new(); local e={id=1,x=1,y=0,hp=1,speed=1.5,damage=50,xp=4,cooldown=0,statuses={},mods=modifiers.new(),resist={}}; s.enemies={e}
 sim.step(s,0,0); eq(e.hp<=0,true); eq(s.player.hp,100); eq(s.kills,1)
end)
test('periodic damage stops at expiry with large step',function()
 local s=sim.new(); local e={id=1,x=10,y=0,hp=100,xp=4}; s.enemies={e}
 status_effects.apply(s,e,'poison')
 status_effects.update(s,5)
 eq(e.hp,92); eq(e.statuses.poison,nil)
end)
test('temporary weapon modifiers expire',function()
 local s=sim.new(); local w=s.weapons[1]
 modifiers.add(w.mods,{stat='damage',kind='flat',value=100},1)
 modifiers.add(w.mods,{stat='damage',kind='flat',value=1})
 close(weapons.damage(s,w),113)
 local other=sim.new(); modifiers.add(other.weapons[1].mods,{stat='damage',kind='flat',value=5},1)
 for i=1,3 do sim.step(s,0,0) end
 close(weapons.damage(s,w),113)
 sim.step(s,0,0)
 close(weapons.damage(s,w),13)
 for i=1,4 do sim.step(other,0,0) end
 close(weapons.damage(other,other.weapons[1]),12)
end)
test('health upgrade uses effective max hp',function()
 local s=sim.new(); local pl=s.player
 modifiers.add(pl.mods,{stat='max_hp',kind='flat',value=25})
 pl.hp=120
 prog.upgrade(s,'health')
 eq(pl.max_hp,115); eq(pl.hp,140); eq(p.stat(pl,'max_hp'),140)
end)
print(count..' tests passed')
