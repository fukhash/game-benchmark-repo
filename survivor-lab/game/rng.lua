local M={}
local MODULUS=2147483647

local function normalize(seed)
  local state=math.floor(seed or 1)%MODULUS
  if state<0 then state=state+MODULUS end
  if state==0 then state=1 end
  return state
end

function M.new(seed)
  local r={state=normalize(seed)}
  function r:next()
    self.state=(self.state*16807)%MODULUS
    return self.state/MODULUS
  end
  return setmetatable(r,{__call=function(self) return self:next() end})
end

function M.get_state(r) return r.state end

function M.set_state(r,state)
  r.state=normalize(state)
  return r
end

return M
