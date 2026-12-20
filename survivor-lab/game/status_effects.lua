local modifiers=require('game.modifiers')
local events=require('game.events')
local M={}

M.order={'poison','burn','slow','vulnerability'}
local PERIODIC={poison=true,burn=true}

local function prepare(e)
  if not e.statuses then e.statuses={} end
  if not e.mods then e.mods=modifiers.new() end
end

function M.resistance(e,name)
  if e.resist and e.resist[name]~=nil then return e.resist[name] end
  return 1
end

function M.apply(s,e,name)
  local cfg=s.config.status[name]
  if not cfg then error('unknown status effect: '..tostring(name)) end
  local res=M.resistance(e,name)
  if res<=0 then return false end
  prepare(e)
  local st=e.statuses[name]
  if not st then st={stacks=0,remaining=0,age=0,next_tick=0,duration=0,mod=nil}; e.statuses[name]=st end
  local limit=cfg.max_stacks or 1
  if st.stacks<limit then st.stacks=st.stacks+1 end
  st.duration=cfg.duration*res
  st.remaining=st.duration
  st.age=0
  st.next_tick=cfg.tick_interval or 0
  if name=='slow' or name=='vulnerability' then
    local value=cfg.amount*st.stacks
    if name=='slow' then value=-value end
    local stat=name=='slow' and 'speed' or 'damage_taken'
    if st.mod then
      st.mod.value=value
      st.mod.expires_at=s.time+st.remaining
    else
      st.mod=modifiers.add(e.mods,{stat=stat,kind='add_pct',value=value},s.time+st.remaining)
    end
  end
  events.emit(s.bus,'status_applied',{enemy=e.id,effect=name,stacks=st.stacks})
  return true
end

function M.update(s,dt)
  for i=1,#s.enemies do
    local e=s.enemies[i]
    if e.statuses then
      for j=1,#M.order do
        local name=M.order[j]
        local st=e.statuses[name]
        if st then
          local cfg=s.config.status[name]
          local res=M.resistance(e,name)
          st.age=st.age+dt
          if PERIODIC[name] and cfg.tick_interval and cfg.tick_interval>0 then
            while st.age>=st.next_tick and st.next_tick<=st.duration do
              e.hp=e.hp-cfg.damage_per_stack*st.stacks*res
              st.next_tick=st.next_tick+cfg.tick_interval
            end
          end
          st.remaining=st.remaining-dt
          if st.mod then st.mod.expires_at=s.time+st.remaining end
          if st.remaining<=0 then
            e.statuses[name]=nil
            if st.mod then modifiers.remove(e.mods,st.mod) end
            events.emit(s.bus,'status_expired',{enemy=e.id,effect=name})
          end
        end
      end
    end
  end
end

return M
