local M={}
function M.new(c) return {x=0,y=0,hp=c.hp,max_hp=c.hp,speed=c.speed,xp=0,level=1,damage_bonus=0,haste=0,armor=0} end
function M.move(p,x,y,dt,bound)
 local length=math.sqrt(x*x+y*y); if length>1 then x,y=x/length,y/length end
 p.x=math.max(-bound,math.min(bound,p.x+x*p.speed*dt)); p.y=math.max(-bound,math.min(bound,p.y+y*p.speed*dt))
end
function M.hurt(p,damage) p.hp=math.max(0,p.hp-math.max(1,damage-p.armor)) end
return M
