local M={}

function M.new() return {list={}} end

function M.add(set,mod,expires_at)
  if mod.kind~='flat' and mod.kind~='add_pct' and mod.kind~='mul' then
    error('unknown modifier kind: '..tostring(mod.kind))
  end
  local m={stat=mod.stat,kind=mod.kind,value=mod.value,condition=mod.condition,expires_at=expires_at or mod.expires_at}
  set.list[#set.list+1]=m
  return m
end

function M.remove(set,m)
  for i=1,#set.list do
    if set.list[i]==m then table.remove(set.list,i); return true end
  end
  return false
end

function M.expire(set,time)
  local i=1
  while i<=#set.list do
    local m=set.list[i]
    if m.expires_at and time>=m.expires_at then table.remove(set.list,i) else i=i+1 end
  end
end

function M.value(base,set,stat,ctx)
  if not set then return base<0 and 0 or base end
  local list=set.list
  local flat,addpct=0,0
  local mul={}
  for i=1,#list do
    local m=list[i]
    if m.stat==stat and (not m.condition or m.condition(ctx)) then
      if m.kind=='flat' then flat=flat+m.value
      elseif m.kind=='add_pct' then addpct=addpct+m.value
      elseif m.kind=='mul' then mul[#mul+1]=m.value end
    end
  end
  local v=base+flat+base*addpct
  for i=1,#mul do v=v*mul[i] end
  if v<0 then v=0 end
  return v
end

return M
