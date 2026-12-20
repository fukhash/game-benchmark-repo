local M={}
local DEFAULT_LIMIT=1000

function M.new(limit)
  return {listeners={},counts={},queue={},depth=0,processed=0,pending=0,overflow=false,limit=limit or DEFAULT_LIMIT}
end

function M.on(bus,name,fn)
  local list=bus.listeners[name]
  if not list then list={}; bus.listeners[name]=list end
  list[#list+1]=fn
  return fn
end

function M.off(bus,name,fn)
  local list=bus.listeners[name]
  if not list then return false end
  for i=1,#list do
    if list[i]==fn then table.remove(list,i); return true end
  end
  return false
end

local function dispatch(bus,name,data)
  bus.counts[name]=(bus.counts[name] or 0)+1
  local list=bus.listeners[name]
  if not list then return end
  local snapshot={}
  for i=1,#list do snapshot[i]=list[i] end
  for i=1,#snapshot do snapshot[i](data) end
end

function M.emit(bus,name,data)
  if bus.depth>0 then
    if bus.processed+bus.pending>=bus.limit then bus.overflow=true; return end
    local queue=bus.queue
    queue[#queue+1]={name=name,data=data}
    bus.pending=bus.pending+1
    return
  end
  bus.depth=bus.depth+1
  bus.processed=0
  bus.pending=0
  local ok,err=pcall(function()
    bus.processed=1
    dispatch(bus,name,data)
    local head=1
    while head<=#bus.queue do
      if bus.processed>=bus.limit then bus.overflow=true; break end
      local item=bus.queue[head]
      head=head+1
      bus.pending=bus.pending-1
      bus.processed=bus.processed+1
      dispatch(bus,item.name,item.data)
    end
    if head<=#bus.queue then bus.overflow=true end
  end)
  bus.queue={}
  bus.pending=0
  bus.depth=bus.depth-1
  bus.processed=0
  if not ok then error(err) end
end

return M
