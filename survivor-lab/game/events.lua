local M={}
function M.new() return {listeners={}, counts={}} end
function M.on(bus,name,fn) local list=bus.listeners[name] or {}; bus.listeners[name]=list; list[#list+1]=fn end
function M.emit(bus,name,data) bus.counts[name]=(bus.counts[name] or 0)+1; for _,fn in ipairs(bus.listeners[name] or {}) do fn(data) end end
return M
