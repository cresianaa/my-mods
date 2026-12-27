-- Extend the existing party portrait with the ultimate gauge and crown.
local Head = require("UltReady_OrigMainHead")
local ok, Ult = pcall(require, "UltReady_Main")
if ok and type(Ult) == "table" and Ult.Install then
    pcall(Ult.Install, Head)
end
return Head
