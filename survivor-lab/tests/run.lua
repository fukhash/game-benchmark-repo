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
print(count..' tests passed')
