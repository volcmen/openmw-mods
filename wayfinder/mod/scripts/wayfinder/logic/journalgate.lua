-- Stage conditions are shared by quest discovery and navigation.
local Gate = {}

function Gate.compare(op, a, b)
  if op == '>=' then
    return a >= b
  elseif op == '>' then
    return a > b
  elseif op == '<=' then
    return a <= b
  elseif op == '<' then
    return a < b
  elseif op == '==' or op == '=' then
    return a == b
  elseif op == '~=' or op == '!=' then
    return a ~= b
  end
  return true
end

--- Whether a journal requirement holds; with `any` one of its conditions is enough.
function Gate.holds(req, stageOf)
  for _, r in ipairs(req.any or { req }) do
    if Gate.compare(r.op or '>=', stageOf(r.id) or 0, r.value or 0) then
      return true
    end
  end
  return false
end

return Gate
