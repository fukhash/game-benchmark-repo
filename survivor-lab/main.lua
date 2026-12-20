local sim=require('game.simulation'); local seed=tonumber(arg[1]) or 42; local s=sim.new(seed); local next_report=0
while s.status=='running' do
 local p=s.player; local angle=s.time/12; local tx,ty=12*math.cos(angle),12*math.sin(angle); local dx,dy=tx-p.x,ty-p.y
 sim.step(s,dx,dy)
 if s.time>=next_report or s.status~='running' then print(string.format('t=%6.1f hp=%5.1f level=%2d kills=%3d enemies=%3d status=%s',s.time,p.hp,p.level,s.kills,#s.enemies,s.status)); next_report=next_report+30 end
end
